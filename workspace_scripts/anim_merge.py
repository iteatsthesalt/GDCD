#!/usr/bin/env python3
"""Merge single-clip animation GLBs into one rigged GLB.

Usage: anim_merge.py <base_rig.glb> <out.glb> NAME=<url-or-path> [NAME=<url-or-path> ...]

Only the animation data of each clip file is read. For http(s) sources it is fetched with HTTP
range requests (JSON chunk + the byte span that holds the keyframes), so the multi-megabyte mesh
and textures inside every clip file are never downloaded.
"""
import json
import struct
import subprocess
import sys

sys.path.insert(0, "/home/claude/scripts")
from glb_optimize import read_glb, write_glb  # noqa: E402


def http_range(url, start, end):
    r = subprocess.run(["curl", "-s", "-L", "--max-time", "300", "--retry", "3", "-r", f"{start}-{end}", url],
                       capture_output=True)
    if r.returncode != 0:
        raise RuntimeError(f"curl failed {r.returncode}")
    return r.stdout


class Source:
    """Random access to a GLB that is either a local file or a remote URL."""

    def __init__(self, src):
        self.src = src
        self.remote = src.startswith("http")
        head = self.read(0, 20)
        magic, _ver, self.total = struct.unpack_from("<4sII", head, 0)
        if magic != b"glTF":
            raise RuntimeError("not a GLB (expired or wrong URL?)")
        self.json_len, ctype = struct.unpack_from("<II", head, 12)
        self.doc = json.loads(self.read(20, self.json_len))
        self.bin_start = 20 + self.json_len + 8

    def read(self, offset, length):
        if self.remote:
            data = http_range(self.src, offset, offset + length - 1)
        else:
            with open(self.src, "rb") as fh:
                fh.seek(offset)
                data = fh.read(length)
        if len(data) != length:
            raise RuntimeError(f"short read {len(data)} != {length}")
        return data

    def read_views(self, view_ids):
        """Return {view_id: bytes}, fetching one coalesced span per cluster of views."""
        views = self.doc["bufferViews"]
        spans = sorted((views[v].get("byteOffset", 0), views[v]["byteLength"], v) for v in set(view_ids))
        out = {}
        cluster = []
        for off, ln, v in spans:
            if cluster and off - (cluster[-1][0] + cluster[-1][1]) > 262144:
                self._fetch_cluster(cluster, out)
                cluster = []
            cluster.append((off, ln, v))
        if cluster:
            self._fetch_cluster(cluster, out)
        return out

    def _fetch_cluster(self, cluster, out):
        start = cluster[0][0]
        end = max(o + l for o, l, _ in cluster)
        blob = self.read(self.bin_start + start, end - start)
        for off, ln, v in cluster:
            out[v] = blob[off - start: off - start + ln]


def merge(base_path, out_path, clips):
    doc, binchunk = read_glb(base_path)
    out = bytearray(binchunk)
    name_to_node = {n.get("name"): i for i, n in enumerate(doc["nodes"])}
    doc["animations"] = []
    report = []
    for clip_name, src in clips:
        s = Source(src)
        sdoc = s.doc
        anims = sdoc.get("animations") or []
        if not anims:
            report.append(f"{clip_name}: NO ANIMATION")
            continue
        anim = max(anims, key=lambda a: len(a.get("channels", [])))
        acc_ids = set()
        for smp in anim["samplers"]:
            acc_ids.add(smp["input"])
            acc_ids.add(smp["output"])
        view_ids = [sdoc["accessors"][a]["bufferView"] for a in acc_ids]
        blobs = s.read_views(view_ids)
        view_map = {}
        for v, blob in blobs.items():
            while len(out) % 4:
                out.append(0)
            nv = {"buffer": 0, "byteOffset": len(out), "byteLength": len(blob)}
            if "byteStride" in sdoc["bufferViews"][v]:
                nv["byteStride"] = sdoc["bufferViews"][v]["byteStride"]
            out.extend(blob)
            doc["bufferViews"].append(nv)
            view_map[v] = len(doc["bufferViews"]) - 1
        acc_map = {}
        for a in acc_ids:
            na = dict(sdoc["accessors"][a])
            na["bufferView"] = view_map[na["bufferView"]]
            doc["accessors"].append(na)
            acc_map[a] = len(doc["accessors"]) - 1
        samplers = []
        for smp in anim["samplers"]:
            ns = dict(smp)
            ns["input"] = acc_map[smp["input"]]
            ns["output"] = acc_map[smp["output"]]
            samplers.append(ns)
        channels = []
        skipped = 0
        for ch in anim["channels"]:
            src_node = ch["target"].get("node")
            nm = sdoc["nodes"][src_node].get("name") if src_node is not None else None
            if nm not in name_to_node:
                skipped += 1
                continue
            channels.append({"sampler": ch["sampler"], "target": {"node": name_to_node[nm], "path": ch["target"]["path"]}})
        doc["animations"].append({"name": clip_name, "samplers": samplers, "channels": channels})
        t_in = sdoc["accessors"][anim["samplers"][0]["input"]]
        length = (t_in.get("max") or [0])[0]
        report.append(f"{clip_name}: {len(channels)}ch {length:.2f}s" + (f" skipped={skipped}" if skipped else ""))
    doc["buffers"][0]["byteLength"] = len(out)
    total = write_glb(out_path, doc, bytes(out))
    print(f"{out_path.split('/')[-1]}: {total / 1e6:.1f}MB clips={len(doc['animations'])} | " + "; ".join(report))


if __name__ == "__main__":
    pairs = []
    for arg in sys.argv[3:]:
        k, v = arg.split("=", 1)
        pairs.append((k, v))
    merge(sys.argv[1], sys.argv[2], pairs)
