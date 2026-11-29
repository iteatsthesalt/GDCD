#!/usr/bin/env python3
"""Split the project into the fewest archives under an upload limit.

Reads the single archive (dist/ASHROOT_godot_project.zip) for each entry's compressed size, puts
the game itself (everything that is not a model) in part 1, then packs the models first-fit by
size. Every part unpacks into the same ASHROOT/ folder. Afterwards checks that the parts together
hold exactly the entries of the single archive, with the same checksums.

Usage: make_parts.py [limit_mib=470]
"""
import os
import sys
import zipfile

SRC = "/home/claude/ashroot"
OUT = "/home/claude/dist"
SINGLE = os.path.join(OUT, "ASHROOT_godot_project.zip")
TOP = "ASHROOT/"
MIB = 1048576.0


def main():
    cap = float(sys.argv[1]) * MIB if len(sys.argv) > 1 else 470 * MIB
    single = zipfile.ZipFile(SINGLE)
    entries = [i for i in single.infolist() if not i.is_dir()]
    cost = {i.filename: i.compress_size + len(i.filename) * 2 + 120 for i in entries}   # data + headers
    crc = {i.filename: i.CRC for i in entries}
    game = [i.filename for i in entries if not i.filename.endswith(".glb")]
    models = sorted((i.filename for i in entries if i.filename.endswith(".glb")), key=lambda n: -cost[n])
    bins = [list(game)]
    load = [sum(cost[n] for n in game)]
    for n in models:
        for b in range(len(bins)):
            if load[b] + cost[n] <= cap:
                bins[b].append(n)
                load[b] += cost[n]
                break
        else:
            bins.append([n])
            load.append(cost[n])
    total = len(bins)
    # remove parts from earlier runs
    for f in os.listdir(OUT):
        if f.startswith("ASHROOT_part") and f.endswith(".zip"):
            os.remove(os.path.join(OUT, f))
    seen = {}
    paths = []
    for b, names in enumerate(bins, 1):
        path = os.path.join(OUT, "ASHROOT_part%d_of_%d.zip" % (b, total))
        with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as z:
            for n in sorted(names):
                z.write(os.path.join(SRC, n[len(TOP):]), n)
        with zipfile.ZipFile(path) as z:
            bad = z.testzip()
            for i in z.infolist():
                seen[i.filename] = i.CRC
        size = os.path.getsize(path)
        paths.append(path)
        print("%s: %d files, %.1f MiB%s%s" % (os.path.basename(path), len(names), size / MIB,
              "" if bad is None else "  CORRUPT " + bad, "" if size < 500 * MIB else "  OVER THE LIMIT"))
    same = seen == crc
    print("parts together: %d entries; identical to the single archive (names and checksums): %s" % (len(seen), same))
    if not same:
        print("  missing:", sorted(set(crc) - set(seen))[:5], " extra:", sorted(set(seen) - set(crc))[:5],
              " changed:", [n for n in crc if n in seen and seen[n] != crc[n]][:5])
    print("part 1 holds project.godot:", any(n == TOP + "project.godot" for n in bins[0]))


if __name__ == "__main__":
    main()
