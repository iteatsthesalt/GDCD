#!/usr/bin/env python3
"""Numbers for every game sound (nobody can listen here): length, loudness, share of silence, clipping.
Flags anything that looks broken. usage: wav_stats.py [name ...]
"""
import glob
import os
import sys
import wave

import numpy as np

D = "/home/claude/ashroot/assets/audio"
names = sys.argv[1:]
files = sorted(glob.glob(os.path.join(D, "*.wav")))
bad = 0
rows = []
for f in files:
    n = os.path.basename(f)[:-4]
    if names and n not in names:
        continue
    with wave.open(f, "rb") as w:
        ch, sr, frames = w.getnchannels(), w.getframerate(), w.getnframes()
        x = np.frombuffer(w.readframes(frames), dtype="<i2").astype(np.float64) / 32768.0
    if ch == 2:
        x = x.reshape(-1, 2).mean(axis=1)
    dur = frames / sr
    peak = float(np.max(np.abs(x))) if len(x) else 0.0
    rms = float(np.sqrt(np.mean(x * x))) if len(x) else 0.0
    quiet = float(np.mean(np.abs(x) < 0.003))
    clip = float(np.mean(np.abs(x) > 0.985))
    dc = float(abs(np.mean(x)))
    flag = ""
    if not np.isfinite(rms) or rms < 0.008 or peak < 0.2:
        flag += " SILENT?"
    if clip > 0.01:
        flag += " CLIPS"
    if dc > 0.03:
        flag += " DC"
    if quiet > 0.8 and dur < 3:
        flag += " MOSTLY-SILENT"
    if flag:
        bad += 1
    rows.append("%-14s %5.2fs peak %.2f rms %.3f quiet %2.0f%%%s" % (n, dur, peak, rms, quiet * 100, flag))
only_flagged = len(rows) > 40 and not names
for r in rows:
    if not only_flagged or r.rstrip().endswith(("?", "S", "C", "T")):
        print(r)
print("sounds checked: %d, flagged: %d" % (len(rows), bad))
