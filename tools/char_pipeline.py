#!/usr/bin/env python3
"""Stage B of the ASHROOT Meshy pipeline: rig every character on a Mixamo-compatible skeleton,
request each animation as its own fast single-action task (all in parallel), then merge the clips
into one GLB per character (HTTP range requests fetch only the keyframes) and recompress textures.

State lives in char_state.json; nothing is ever submitted twice. CLI calls run in a thread pool.
"""
import json
import os
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0, "/home/claude/scripts")
ROOT = "/home/claude/pipeline"
STATE = os.path.join(ROOT, "char_state.json")
STAGE_A = os.path.join(ROOT, "state.json")
OUT = os.path.join(ROOT, "chars")
FINAL = os.path.join(ROOT, "final_chars")
LOG = os.path.join(ROOT, "logs", "chars.log")
STATUS = os.path.join(ROOT, "char_status.txt")
MAX_ACTIVE = int(os.environ.get("MESHY_MAX_ACTIVE", "40"))

KITS = {
    "PLAYER": {"idle": 0, "walk": 613, "run": 664, "attack1": 97, "attack2": 92, "attack3": 240, "heavy": 242,
               "dodge": 158, "hit": 178, "death": 8, "rise": 344, "drink": 342, "cast": 125},
    "MOB": {"idle": 11, "walk": 669, "run": 673, "attack1": 4, "attack2": 219, "throw": 239, "shoot": 226,
            "roar": 17, "hit": 178, "death": 189},
    "CASTER": {"idle": 251, "walk": 626, "run": 664, "cast1": 129, "cast2": 133, "slam": 127, "summon": 131,
               "hit": 179, "death": 186},
    "GOLEM": {"idle": 245, "walk": 669, "attack1": 128, "slam": 127, "attack2": 214, "roar": 17, "hit": 179, "death": 187},
    "BOSS": {"idle": 89, "walk": 112, "run": 673, "attack1": 242, "spin": 238, "combo": 105, "sweep": 102,
             "taunt": 88, "cast": 125, "slam": 127, "hit": 178, "death": 8},
    "NPC": {"idle": 0, "idle2": 243, "drink": 342, "wave": 28},
}
CHARS = {
    "knight": (1.85, "PLAYER", 4096), "nightfox": (1.7, "PLAYER", 4096), "unwritten": (1.8, "PLAYER", 4096),
    "goblin": (1.2, "MOB", 2048), "skeleton": (1.8, "MOB", 2048), "gloomtaken": (1.9, "MOB", 2048),
    "crimsontaken": (1.9, "MOB", 2048), "beastfolk": (2.1, "MOB", 2048),
    "cultist": (1.9, "CASTER", 2048), "priest": (1.9, "CASTER", 4096),
    "golem_emerald": (2.6, "GOLEM", 2048), "golem_amethyst": (2.6, "GOLEM", 2048), "golem_sapphire": (2.6, "GOLEM", 2048),
    "golem_obsidian": (2.6, "GOLEM", 2048), "golem_topaz": (2.6, "GOLEM", 2048), "golem_frost": (2.6, "GOLEM", 2048),
    "paladin": (2.3, "BOSS", 4096), "gloom_champion": (2.1, "BOSS", 2048), "crimson_ascendant": (2.2, "BOSS", 4096),
    "ascended": (2.4, "BOSS", 4096),
    "warden": (1.7, "NPC", 2048),
    # the Knight out of his plate: the body the separate armour pieces are worn on
    "knight_body": (1.85, "PLAYER", 4096),
}


def log(msg):
    with open(LOG, "a") as fh:
        fh.write(f"{time.strftime('%H:%M:%S')} {msg}\n")


def load(path, default):
    try:
        with open(path) as fh:
            return json.load(fh)
    except Exception:  # noqa: BLE001
        return default


def save(state):
    tmp = STATE + ".tmp"
    with open(tmp, "w") as fh:
        json.dump(state, fh, indent=1)
    os.replace(tmp, STATE)


def meshy(args, timeout=180):
    try:
        p = subprocess.run(["meshy"] + args + ["--format", "json"], capture_output=True, text=True, timeout=timeout)
    except subprocess.TimeoutExpired:
        return 124, None
    try:
        return p.returncode, json.loads(p.stdout)
    except Exception:  # noqa: BLE001
        return p.returncode, None


def submit(args):
    code, doc = meshy(args + ["--async"])
    res = (doc or {}).get("result") or {}
    tid = res.get("task_id") or (res.get("submission") or {}).get("task_id")
    if code == 0 and tid:
        return tid, None
    if code == 10:
        return None, "submission_unknown"
    return None, f"code={code} {json.dumps((doc or {}).get('error'))[:200]}"


def poll(resource, tid):
    _code, doc = meshy([resource, "get", tid, "--include-raw"])
    return ((doc or {}).get("result") or {}).get("task") if doc else None


def curl(url, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    r = subprocess.run(["curl", "-s", "-L", "--max-time", "1200", "--retry", "3", "-o", path + ".part", url])
    if r.returncode == 0 and os.path.exists(path + ".part") and os.path.getsize(path + ".part") > 1000:
        os.replace(path + ".part", path)
        return True
    return False


def finalize(cid, rig_url, clips, max_tex):
    """Merge clips into the rig and write the optimised final GLB. Runs in a worker thread."""
    rig_path = os.path.join(OUT, cid, "rig.glb")
    if not os.path.exists(rig_path):
        if not curl(rig_url, rig_path):
            return "rig download failed"
    merged = os.path.join(OUT, cid, "merged.glb")
    args = [sys.executable, "/home/claude/scripts/anim_merge.py", rig_path, merged] + [f"{n}={u}" for n, u in clips]
    r = subprocess.run(args, capture_output=True, text=True)
    if r.returncode != 0:
        return "merge failed: " + (r.stderr or r.stdout)[-300:]
    log(f"{cid} MERGED {r.stdout.strip()[:400]}")
    os.makedirs(FINAL, exist_ok=True)
    final = os.path.join(FINAL, cid + ".glb")
    r = subprocess.run([sys.executable, "/home/claude/scripts/glb_optimize.py", merged, final, "--max", str(max_tex)],
                       capture_output=True, text=True)
    if r.returncode != 0:
        return "optimize failed: " + r.stderr[-300:]
    log(f"{cid} FINAL {r.stdout.strip()[:300]}")
    try:
        os.remove(merged)
    except OSError:
        pass
    return None


def main():
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(os.path.dirname(LOG), exist_ok=True)
    log("char pipeline start (threaded)")
    pool = ThreadPoolExecutor(14)
    heavy = ThreadPoolExecutor(3)
    finalizing = {}
    while True:
        state = load(STATE, {})
        stage_a = load(STAGE_A, {})
        active = 0
        for cid in CHARS:
            st = state.setdefault(cid, {"model_task": None, "rig": None, "clips": {}, "final": False, "failed": None, "credits": 0})
            if st["rig"] and st["rig"].get("status") in ("PENDING", "IN_PROGRESS"):
                active += 1
            for c in st["clips"].values():
                if c.get("status") in ("PENDING", "IN_PROGRESS"):
                    active += 1
        budget = MAX_ACTIVE - active
        jobs = []
        pending = False
        for cid, (height, kit, max_tex) in CHARS.items():
            st = state[cid]
            if st["final"] or st["failed"]:
                continue
            pending = True
            if cid in finalizing:
                fut = finalizing[cid]
                if fut.done():
                    err = fut.result()
                    del finalizing[cid]
                    if err:
                        st["failed"] = err
                        log(f"{cid} FAILED {err}")
                    else:
                        st["final"] = True
                        ok = [n for n, c in st["clips"].items() if c.get("status") == "SUCCEEDED"]
                        log(f"{cid} DONE clips={len(ok)}/{len(KITS[kit])} credits={st['credits']}")
                continue
            if not st["model_task"]:
                a = stage_a.get(cid) or {}
                for t in a.get("tasks") or []:
                    if t and t.get("op") in ("i23d", "remesh") and t.get("status") == "SUCCEEDED":
                        st["model_task"] = t["task_id"]
                if not st["model_task"]:
                    continue
            if not st["rig"]:
                if budget <= 0:
                    continue
                budget -= 1
                skel = st.get("skeleton", "mixamo")
                args = ["rigging", "create", "--input-task-id", st["model_task"], "--height-meters", str(height)]
                if skel != "meshyrig":
                    args += ["--data", json.dumps({"skeleton_template": skel})]
                jobs.append(("rig_submit", cid, skel, pool.submit(submit, args)))
                continue
            if st["rig"].get("status") != "SUCCEEDED":
                jobs.append(("rig_poll", cid, None, pool.submit(poll, "rigging", st["rig"]["task_id"])))
                continue
            all_done = True
            for name, action in KITS[kit].items():
                c = st["clips"].get(name)
                if c is None:
                    all_done = False
                    if budget <= 0:
                        continue
                    budget -= 1
                    jobs.append(("clip_submit", cid, (name, action),
                                 pool.submit(submit, ["animate", "create", "--rig-task-id", st["rig"]["task_id"], "--action-id", str(action)])))
                elif c.get("status") in ("PENDING", "IN_PROGRESS"):
                    all_done = False
                    jobs.append(("clip_poll", cid, name, pool.submit(poll, "animate", c["task_id"])))
                elif c.get("status") in ("FAILED", "CANCELED", "ERROR") and c.get("tries", 1) < 2:
                    all_done = False
                    if budget <= 0:
                        continue
                    budget -= 1
                    c["tries"] = c.get("tries", 1) + 1
                    c["status"] = "RETRY"
                    jobs.append(("clip_submit", cid, (name, action),
                                 pool.submit(submit, ["animate", "create", "--rig-task-id", st["rig"]["task_id"], "--action-id", str(action)])))
            if all_done:
                clips = [(n, c["url"]) for n, c in st["clips"].items() if c.get("status") == "SUCCEEDED" and c.get("url")]
                finalizing[cid] = heavy.submit(finalize, cid, st["rig"]["url"], clips, max_tex)
                log(f"{cid} finalizing with {len(clips)} clips")
        for kind, cid, extra, fut in jobs:
            st = state[cid]
            try:
                res = fut.result()
            except Exception as exc:  # noqa: BLE001
                log(f"{cid} {kind} exception {exc}")
                continue
            if kind == "rig_submit":
                tid, err = res
                if tid:
                    st["rig"] = {"task_id": tid, "status": "PENDING", "skeleton": extra}
                    log(f"{cid} rig submitted {tid} ({extra})")
                else:
                    st["failed"] = "rig submit " + str(err)
                    log(f"{cid} FAILED {st['failed']}")
            elif kind == "rig_poll":
                task = res
                if not task:
                    continue
                st["rig"]["status"] = task.get("status")
                if task.get("status") == "SUCCEEDED":
                    r = (task.get("raw") or {}).get("result") or {}
                    st["rig"]["url"] = r.get("rigged_character_glb_url")
                    st["credits"] += task.get("consumed_credits") or 0
                    log(f"{cid} rig SUCCEEDED")
                elif task.get("status") in ("FAILED", "CANCELED"):
                    msg = json.dumps((task.get("raw") or {}).get("task_error"))[:200]
                    if st["rig"].get("skeleton") == "mixamo":
                        log(f"{cid} mixamo rig failed ({msg}); retrying with meshyrig")
                        st["skeleton"] = "meshyrig"
                        st["rig"] = None
                    else:
                        st["failed"] = "rig failed " + msg
                        log(f"{cid} FAILED {st['failed']}")
            elif kind == "clip_submit":
                name, action = extra
                tid, err = res
                tries = (st["clips"].get(name) or {}).get("tries", 1)
                if tid:
                    st["clips"][name] = {"task_id": tid, "status": "PENDING", "action": action, "tries": tries}
                else:
                    st["clips"][name] = {"status": "ERROR", "error": str(err), "action": action, "tries": tries}
                    log(f"{cid} clip {name} submit error {err}")
            elif kind == "clip_poll":
                task = res
                if not task:
                    continue
                c = st["clips"][extra]
                c["status"] = task.get("status")
                if c["status"] == "SUCCEEDED":
                    r = (task.get("raw") or {}).get("result") or {}
                    c["url"] = r.get("animation_glb_url")
                    st["credits"] += task.get("consumed_credits") or 0
                elif c["status"] in ("FAILED", "CANCELED"):
                    log(f"{cid} clip {extra} {c['status']}")
        save(state)
        lines = []
        for cid in CHARS:
            st = state[cid]
            n_ok = sum(1 for c in st["clips"].values() if c.get("status") == "SUCCEEDED")
            if st["final"]:
                tag = "DONE"
            elif st["failed"]:
                tag = "FAIL " + str(st["failed"])[:80]
            else:
                tag = f"rig={(st['rig'] or {}).get('status')} clips={n_ok}/{len(KITS[CHARS[cid][1]])}" + (" finalizing" if cid in finalizing else "")
            lines.append(f"{cid:<20} {tag}")
        with open(STATUS, "w") as fh:
            done_n = sum(1 for c in CHARS if state[c]["final"])
            total = sum(state[c]["credits"] for c in CHARS)
            fh.write(f"{time.strftime('%H:%M:%S')} chars={len(CHARS)} done={done_n} credits={total}\n")
            fh.write("\n".join(lines) + "\n")
        if os.path.exists(os.path.join(ROOT, "STOP_CHARS")) or (not pending and not finalizing):
            log("exit")
            return
        time.sleep(5)


if __name__ == "__main__":
    main()
