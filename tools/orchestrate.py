#!/usr/bin/env python3
"""Meshy asset pipeline orchestrator for ASHROOT.

Reads manifest.json (hot-reloaded every loop), runs each asset's ordered steps through meshy-cli,
persists every task id in state.json BEFORE moving on (so nothing is ever submitted twice), and
downloads the outputs into out/<asset_id>/.

Step ops:  t2i | i23d | remesh | rig | anim
"""
import json
import os
import subprocess
import sys
import time

ROOT = "/home/claude/pipeline"
MANIFEST = os.path.join(ROOT, "manifest.json")
STATE = os.path.join(ROOT, "state.json")
OUT = os.path.join(ROOT, "out")
LOG = os.path.join(ROOT, "logs", "pipeline.log")
STATUS = os.path.join(ROOT, "status.txt")
MAX_ACTIVE = int(os.environ.get("MESHY_MAX_ACTIVE", "10"))
POLL_SECONDS = 10

RESOURCE = {"t2i": "text-to-image", "i2i": "image-to-image", "i23d": "image-to-3d", "remesh": "remesh",
            "rig": "rigging", "anim": "animate", "retex": "retexture"}
CUR_STATE = {}


class NotReady(Exception):
    """The step needs a model from another asset that has not finished yet."""


def log(msg):
    line = f"{time.strftime('%H:%M:%S')} {msg}"
    with open(LOG, "a") as fh:
        fh.write(line + "\n")


def load_json(path, default):
    try:
        with open(path) as fh:
            return json.load(fh)
    except Exception:  # noqa: BLE001
        return default


def save_state(state):
    tmp = STATE + ".tmp"
    with open(tmp, "w") as fh:
        json.dump(state, fh, indent=1)
    os.replace(tmp, STATE)


def meshy(args, timeout=180):
    """Run meshy-cli; return (exit_code, parsed_json_or_None, stderr_tail)."""
    try:
        p = subprocess.run(["meshy"] + args + ["--format", "json"], capture_output=True, text=True, timeout=timeout)
    except subprocess.TimeoutExpired:
        return 124, None, "timeout"
    doc = None
    try:
        doc = json.loads(p.stdout)
    except Exception:  # noqa: BLE001
        pass
    return p.returncode, doc, (p.stderr or "")[-400:]


def prev_task(asset_state, step_index, want_ops):
    """Find the most recent earlier step whose op is in want_ops; return its task id."""
    for i in range(step_index - 1, -1, -1):
        t = asset_state["tasks"][i]
        if t and t.get("op") in want_ops and t.get("task_id"):
            return t["task_id"]
    return None


def build_args(asset, st, idx):
    step = asset["steps"][idx]
    op = step["op"]
    if op == "t2i":
        args = ["text-to-image", "create", "--prompt", step["prompt"], "--ai-model", step.get("model", "gpt-image-2-5-flare")]
        if step.get("pose"):
            args += ["--pose-mode", step["pose"]]
        else:
            args += ["--aspect-ratio", step.get("aspect", "1:1")]
        return args
    if op == "i2i":
        return ["image-to-image", "create", "--prompt", step["prompt"], "--input-task-id", step["from"]["task"],
                "--ai-model", step.get("model", "gpt-image-2-5-sunburst"), "--aspect-ratio", step.get("aspect", "3:4")]
    if op == "i23d":
        args = ["image-to-3d", "create"]
        src = step.get("from", "prev")
        if src == "prev":
            args += ["--input-task-id", prev_task(st, idx, {"t2i", "i2i"})]
        elif "task" in src:
            args += ["--input-task-id", src["task"]]
        else:
            args += ["--image-url", src["file"]]
        data = {}
        if step.get("smart"):
            args += ["--model-type", "smart-topology", "--target-polycount", str(step.get("polycount", 30000))]
        elif step.get("polycount"):
            data.update({"should_remesh": True, "target_polycount": int(step["polycount"]), "topology": "triangle"})
        args += ["--texture-resolution", step.get("tex", "2k"), "--enable-pbr", "true", "--target-formats", "glb"]
        if step.get("pose"):
            args += ["--pose-mode", step["pose"]]
        if step.get("texture_prompt"):
            args += ["--texture-prompt", step["texture_prompt"]]
        if data:
            args += ["--data", json.dumps(data)]
        return args
    if op == "remesh":
        src = step.get("from", "prev")
        tid = prev_task(st, idx, {"i23d", "remesh"}) if src == "prev" else src["task"]
        return ["remesh", "create", "--input-task-id", tid, "--target-polycount", str(step["polycount"]),
                "--topology", "triangle", "--target-formats", "glb"]
    if op == "rig":
        src = step.get("from", "prev")
        tid = prev_task(st, idx, {"i23d", "remesh"}) if src == "prev" else src["task"]
        args = ["rigging", "create", "--input-task-id", tid, "--height-meters", str(step.get("height", 1.8))]
        if step.get("skeleton"):
            args += ["--data", json.dumps({"skeleton_template": step["skeleton"]})]
        return args
    if op == "anim":
        tid = prev_task(st, idx, {"rig"})
        return ["animate", "create", "--rig-task-id", tid, "--action-ids", ",".join(str(a) for a in step["actions"])]
    if op == "retex":
        # a new skin for another asset's model: same shape, same UVs, new textures
        src = CUR_STATE.get(step["from"]["asset"]) or {}
        if src.get("failed"):
            raise ValueError("the model it re-skins failed")
        tid = None
        for t in src.get("tasks") or []:
            if t and t.get("op") in ("i23d", "remesh") and t.get("status") == "SUCCEEDED":
                tid = t["task_id"]
        if not tid:
            raise NotReady()
        return ["retexture", "create", "--input-task-id", tid, "--text-style-prompt", step["prompt"],
                "--enable-original-uv", "true", "--enable-pbr", "true",
                "--texture-resolution", step.get("tex", "2k"), "--target-formats", "glb"]
    raise ValueError(op)


def curl(url, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp = path + ".part"
    r = subprocess.run(["curl", "-s", "-L", "--max-time", "900", "--retry", "3", "-o", tmp, url])
    if r.returncode == 0 and os.path.exists(tmp) and os.path.getsize(tmp) > 1000:
        os.replace(tmp, path)
        return True
    return False


def harvest(asset_id, idx, op, task, step):
    """Download the outputs of a finished step."""
    raw = task.get("raw") or {}
    d = os.path.join(OUT, asset_id)
    os.makedirs(d, exist_ok=True)
    with open(os.path.join(d, f"task_{idx}_{op}.json"), "w") as fh:
        json.dump(raw, fh, indent=1)
    got = []
    if op in ("t2i", "i2i"):
        urls = task.get("image_urls") or raw.get("image_urls") or []
        if urls and curl(urls[0], os.path.join(d, "concept.png")):
            got.append("concept.png")
    elif op in ("i23d", "remesh", "retex"):
        url = (task.get("model_urls") or raw.get("model_urls") or {}).get("glb")
        name = step.get("save", "model.glb")
        if url and curl(url, os.path.join(d, name)):
            got.append(name)
        thumb = raw.get("thumbnail_url")
        if thumb:
            curl(thumb, os.path.join(d, f"thumb_{op}.png"))
    elif op == "rig":
        res = raw.get("result") or {}
        url = res.get("rigged_character_glb_url")
        if url and step.get("save_rig", True) and curl(url, os.path.join(d, "rig.glb")):
            got.append("rig.glb")
    elif op == "anim":
        res = raw.get("result") or {}
        url = res.get("animation_glb_url")
        if url and curl(url, os.path.join(d, step.get("save", "anim.glb"))):
            got.append(step.get("save", "anim.glb"))
    return got


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(os.path.dirname(LOG), exist_ok=True)
    log("orchestrator start")
    while True:
        manifest = load_json(MANIFEST, {"assets": []})
        state = load_json(STATE, {})
        assets = manifest.get("assets", [])
        active = 0
        pending_work = False
        lines = []
        # first pass: poll running tasks
        for asset in assets:
            aid = asset["id"]
            st = state.setdefault(aid, {"step": 0, "tasks": [], "done": False, "failed": None, "credits": 0})
            while len(st["tasks"]) < len(asset["steps"]):
                st["tasks"].append(None)
            if st["done"] or st["failed"]:
                continue
            idx = st["step"]
            if idx >= len(asset["steps"]):
                st["done"] = True
                continue
            cur = st["tasks"][idx]
            if cur and cur.get("task_id") and cur.get("status") not in ("SUCCEEDED", "FAILED", "CANCELED"):
                active += 1
                op = cur["op"]
                code, doc, err = meshy([RESOURCE[op], "get", cur["task_id"], "--include-raw"])
                task = ((doc or {}).get("result") or {}).get("task") if doc else None
                if not task:
                    log(f"{aid} step{idx} {op} poll problem code={code} {err[-120:]}")
                    continue
                cur["status"] = task.get("status")
                cur["progress"] = task.get("progress")
                if cur["status"] == "SUCCEEDED":
                    active -= 1
                    cur["credits"] = task.get("consumed_credits")
                    st["credits"] += task.get("consumed_credits") or 0
                    got = harvest(aid, idx, op, task, asset["steps"][idx])
                    cur["files"] = got
                    log(f"{aid} step{idx} {op} SUCCEEDED credits={cur['credits']} files={got}")
                    st["step"] = idx + 1
                    if st["step"] >= len(asset["steps"]):
                        st["done"] = True
                        log(f"{aid} DONE total_credits={st['credits']}")
                elif cur["status"] in ("FAILED", "CANCELED"):
                    active -= 1
                    msg = json.dumps((task.get("raw") or {}).get("task_error") or task.get("task_error"))[:300]
                    st["failed"] = f"step{idx} {op} {cur['status']} {msg}"
                    log(f"{aid} FAILED {st['failed']}")
                save_state(state)
        CUR_STATE.clear()
        CUR_STATE.update(state)
        # second pass: submit next steps
        for asset in assets:
            aid = asset["id"]
            st = state[aid]
            if st["done"] or st["failed"]:
                continue
            idx = st["step"]
            cur = st["tasks"][idx]
            if cur and cur.get("task_id"):
                pending_work = True
                continue
            if cur and cur.get("unknown"):
                continue
            pending_work = True
            if active >= MAX_ACTIVE:
                continue
            op = asset["steps"][idx]["op"]
            if os.path.exists(os.path.join(ROOT, "HOLD_" + op)):
                continue
            try:
                args = build_args(asset, st, idx)
            except NotReady:
                continue
            except Exception as exc:  # noqa: BLE001
                st["failed"] = f"step{idx} {op} build_args {exc}"
                log(f"{aid} FAILED {st['failed']}")
                save_state(state)
                continue
            if None in args:
                st["failed"] = f"step{idx} {op} missing input task"
                log(f"{aid} FAILED {st['failed']}")
                save_state(state)
                continue
            code, doc, err = meshy(args + ["--async"])
            res = (doc or {}).get("result") or {}
            tid = res.get("task_id") or (res.get("submission") or {}).get("task_id")
            if code == 0 and tid:
                st["tasks"][idx] = {"op": op, "task_id": tid, "status": "PENDING"}
                active += 1
                log(f"{aid} step{idx} {op} submitted {tid}")
            elif code == 10:
                st["tasks"][idx] = {"op": op, "unknown": True}
                st["failed"] = f"step{idx} {op} submission_unknown (reconcile by hand)"
                log(f"{aid} FAILED {st['failed']}")
            elif code in (6,):
                log(f"{aid} step{idx} {op} rate-limited; retry later")
            else:
                emsg = json.dumps((doc or {}).get("error"))[:300] if doc else err[-200:]
                st["failed"] = f"step{idx} {op} submit code={code} {emsg}"
                log(f"{aid} FAILED {st['failed']}")
            save_state(state)
        # status file
        total = sum((state[a["id"]]["credits"] or 0) for a in assets)
        for asset in assets:
            st = state[asset["id"]]
            if st["done"]:
                tag = "DONE"
            elif st["failed"]:
                tag = "FAIL " + st["failed"][:90]
            else:
                cur = st["tasks"][st["step"]] if st["step"] < len(st["tasks"]) else None
                tag = f"step {st['step']}/{len(asset['steps'])} " + (f"{cur['op']} {cur.get('status')} {cur.get('progress')}%" if cur else "queued")
            lines.append(f"{asset['id']:<26} {tag}")
        done_n = sum(1 for a in assets if state[a["id"]]["done"])
        fail_n = sum(1 for a in assets if state[a["id"]]["failed"])
        with open(STATUS, "w") as fh:
            fh.write(f"{time.strftime('%H:%M:%S')} assets={len(assets)} done={done_n} failed={fail_n} active={active} credits={total}\n")
            fh.write("\n".join(lines) + "\n")
        save_state(state)
        if os.path.exists(os.path.join(ROOT, "STOP")):
            log("STOP file found; exiting")
            return
        if not pending_work and manifest.get("exit_when_idle"):
            log("idle; exiting")
            return
        time.sleep(POLL_SECONDS)


if __name__ == "__main__":
    sys.exit(main())
