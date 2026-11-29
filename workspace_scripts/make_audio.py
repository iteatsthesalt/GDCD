#!/usr/bin/env python3
"""Synthesises every sound and music loop for ASHROOT (no samples, no third-party audio).
Usage: make_audio.py <out_dir>
"""
import os, sys, wave, subprocess
import numpy as np
from scipy import signal

SR = 44100
OUT = sys.argv[1] if len(sys.argv) > 1 else "/home/claude/ashroot/assets/audio"
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)


def t_(dur):
    return np.arange(int(SR * dur)) / SR


def noise(dur):
    return rng.uniform(-1, 1, int(SR * dur))


def env(n, a=0.005, d=0.1, curve=3.0):
    """attack / exponential decay envelope over n samples"""
    x = np.arange(n) / SR
    e = np.exp(-x * curve / max(d, 1e-4))
    att = np.clip(x / max(a, 1e-5), 0, 1)
    return e * att


def lp(x, f, order=2):
    b, a = signal.butter(order, min(f, SR * 0.45) / (SR / 2), "low")
    return signal.lfilter(b, a, x)


def hp(x, f, order=2):
    b, a = signal.butter(order, max(f, 10) / (SR / 2), "high")
    return signal.lfilter(b, a, x)


def bp(x, f1, f2, order=2):
    b, a = signal.butter(order, [max(f1, 10) / (SR / 2), min(f2, SR * 0.45) / (SR / 2)], "band")
    return signal.lfilter(b, a, x)


def sweep_bp(x, f_start, f_end, q=3.0, block=256):
    """band-pass whose centre moves from f_start to f_end"""
    out = np.zeros_like(x)
    n = len(x)
    zi = None
    for i in range(0, n, block):
        k = i / max(n - 1, 1)
        f = f_start * (f_end / f_start) ** k
        b, a = signal.iirpeak(min(f, SR * 0.45) / (SR / 2), q)
        seg = x[i:i + block]
        if zi is None:
            zi = signal.lfilter_zi(b, a) * 0
        y, zi = signal.lfilter(b, a, seg, zi=zi)
        out[i:i + block] = y
    return out


def sine(f, dur, phase=0.0):
    return np.sin(2 * np.pi * f * t_(dur) + phase)


def chirp(f0, f1, dur, kind="exp"):
    t = t_(dur)
    if kind == "exp":
        k = (f1 / f0) ** (1 / dur)
        ph = 2 * np.pi * f0 * (k ** t - 1) / np.log(k) if abs(f1 - f0) > 1e-6 else 2 * np.pi * f0 * t
    else:
        ph = 2 * np.pi * (f0 * t + (f1 - f0) * t * t / (2 * dur))
    return np.sin(ph)


def pad_to(x, n):
    if len(x) >= n:
        return x[:n]
    return np.concatenate([x, np.zeros(n - len(x))])


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[:len(p)] += p
    return out


def at(x, offset, total=None):
    pre = np.zeros(int(SR * offset))
    y = np.concatenate([pre, x])
    return pad_to(y, int(SR * total)) if total else y


def norm(x, peak=0.9):
    m = np.max(np.abs(x)) + 1e-9
    return x * (peak / m)


def fade(x, a=0.003, r=0.02):
    n = len(x)
    na, nr = int(SR * a), int(SR * r)
    y = x.copy()
    if na > 0:
        y[:na] *= np.linspace(0, 1, na)
    if nr > 0:
        y[-nr:] *= np.linspace(1, 0, nr)
    return y


def reverb(x, decay=1.4, wet=0.3, seed=1):
    r = np.random.default_rng(seed)
    n = int(SR * decay)
    ir = r.uniform(-1, 1, n) * np.exp(-np.arange(n) / SR * 6.0 / decay)
    ir = lp(ir, 5000)
    tail = signal.fftconvolve(x, ir)[:len(x) + n]
    tail *= wet / (np.max(np.abs(tail)) + 1e-9) * np.max(np.abs(x))
    return mix(x, tail)


def write_wav(name, x, stereo=False, peak=0.9):
    x = norm(x, peak) if peak else x
    data = np.clip(x, -1, 1)
    pcm = (data * 32767).astype("<i2")
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(2 if stereo else 1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    return path


# ---------------------------------------------------------------------------------------- sfx
def sfx():
    out = {}
    # footsteps / movement
    out["step"] = fade(lp(noise(0.07), 900) * env(int(SR * 0.07), 0.002, 0.03) + sine(70, 0.07) * env(int(SR * 0.07), 0.001, 0.02) * 0.6)
    out["dodge"] = fade(sweep_bp(noise(0.22), 500, 2600, 2.0) * env(int(SR * 0.22), 0.03, 0.12, 2.0))
    out["swing"] = fade(sweep_bp(noise(0.2), 900, 3200, 3.0) * env(int(SR * 0.2), 0.04, 0.1, 2.5))
    out["swing_heavy"] = fade(mix(sweep_bp(noise(0.36), 300, 1800, 2.5) * env(int(SR * 0.36), 0.09, 0.2, 2.5),
                                  chirp(160, 70, 0.36) * env(int(SR * 0.36), 0.08, 0.2) * 0.35))
    out["throw"] = fade(sweep_bp(noise(0.18), 1400, 500, 3.0) * env(int(SR * 0.18), 0.02, 0.1, 2.0))
    # impacts
    n = int(SR * 0.14)
    out["hit"] = fade(mix(hp(noise(0.14), 1200) * env(n, 0.001, 0.035) * 0.8, chirp(210, 70, 0.14) * env(n, 0.001, 0.06)))
    n = int(SR * 0.3)
    out["hit_heavy"] = fade(mix(noise(0.3) * env(n, 0.001, 0.05) * 0.7, chirp(160, 42, 0.3) * env(n, 0.001, 0.14) * 1.2,
                                bp(noise(0.3), 2000, 6000) * env(n, 0.001, 0.02) * 0.6))
    n = int(SR * 0.3)
    out["hurt"] = fade(mix(chirp(320, 110, 0.3) * env(n, 0.002, 0.12) * 0.8, lp(noise(0.3), 700) * env(n, 0.001, 0.07)))
    n = int(SR * 0.5)
    out["enemy_die"] = fade(mix(lp(noise(0.5), 1400) * env(n, 0.005, 0.22) * (0.6 + 0.4 * np.sign(sine(28, 0.5))),
                                chirp(140, 38, 0.5) * env(n, 0.002, 0.2) * 0.9))
    n = int(SR * 0.9)
    out["slam"] = fade(reverb(mix(chirp(110, 28, 0.9) * env(n, 0.001, 0.4) * 1.3, lp(noise(0.9), 500) * env(n, 0.002, 0.35),
                                  hp(noise(0.9), 2500) * env(n, 0.001, 0.03) * 0.5), 0.9, 0.25))
    # voices
    n = int(SR * 0.95)
    t = t_(0.95)
    growl = signal.sawtooth(2 * np.pi * (95 - 30 * t) * t + 3.0 * np.sin(2 * np.pi * 31 * t)) * 0.7 + noise(0.95) * 0.5
    out["roar"] = fade(reverb(mix(bp(growl, 250, 900) * 1.2, bp(growl, 1100, 2400) * 0.5) * env(n, 0.08, 0.6, 2.0), 0.8, 0.2))
    n = int(SR * 1.1)
    t = t_(1.1)
    wail = np.sin(2 * np.pi * (520 + 90 * np.sin(2 * np.pi * 3.1 * t) - 140 * t) * t)
    out["ghost"] = fade(reverb((wail * 0.5 + bp(noise(1.1), 700, 1600) * 0.5) * np.sin(np.pi * t / 1.1) ** 1.5, 1.6, 0.5), 0.02, 0.3)
    # ranged / magic
    n = int(SR * 0.22)
    out["shoot"] = fade(mix(chirp(900, 240, 0.22) * env(n, 0.001, 0.05) * 0.7, sweep_bp(noise(0.22), 3000, 900, 3.0) * env(n, 0.004, 0.09)))
    n = int(SR * 0.6)
    t = t_(0.6)
    shimmer = sum(np.sin(2 * np.pi * f * (1 + 0.5 * t) * t) / (i + 1) for i, f in enumerate([440, 663, 880, 1326]))
    out["cast"] = fade(reverb(shimmer * np.sin(np.pi * t / 0.6) ** 0.7 * 0.5 + sweep_bp(noise(0.6), 800, 5000, 4.0) * 0.4 * (t / 0.6), 1.0, 0.35))
    n = int(SR * 0.45)
    out["burst"] = fade(reverb(mix(sweep_bp(noise(0.45), 2400, 300, 1.5) * env(n, 0.004, 0.2), chirp(260, 60, 0.45) * env(n, 0.002, 0.12) * 0.8), 0.7, 0.25))
    n = int(SR * 0.25)
    out["spikes"] = fade(mix(chirp(2400, 4200, 0.25) * env(n, 0.001, 0.08) * 0.5, hp(noise(0.25), 5000) * env(n, 0.001, 0.05) * 0.8,
                             sine(3140, 0.25) * env(n, 0.001, 0.12) * 0.3))
    # pickups / rewards
    def chime(freqs, dur, gap=0.07, decay=0.25, fm=0.0):
        total = dur + gap * len(freqs)
        y = np.zeros(int(SR * total))
        for i, f in enumerate(freqs):
            nn = int(SR * dur)
            tt = np.arange(nn) / SR
            tone = np.sin(2 * np.pi * f * tt + fm * np.sin(2 * np.pi * f * 2.76 * tt)) + 0.35 * np.sin(2 * np.pi * f * 2.0 * tt)
            tone *= env(nn, 0.002, decay)
            s = int(SR * gap * i)
            y[s:s + nn] += tone
        return y
    out["ember"] = fade(chime([1318.5, 1976.0], 0.16, 0.035, 0.07, 0.6))
    out["flask"] = fade(reverb(mix(at(chime([523.3, 659.3, 784.0], 0.3, 0.06, 0.16, 0.3), 0.12),
                                   lp(noise(0.3), 500) * (0.5 + 0.5 * np.sign(sine(14, 0.3))) * env(int(SR * 0.3), 0.01, 0.2) * 0.8), 0.8, 0.25))
    out["levelup"] = fade(reverb(chime([523.3, 659.3, 784.0, 1046.5, 1318.5], 0.5, 0.085, 0.3, 0.4), 1.4, 0.4))
    out["buy"] = fade(reverb(chime([784.0, 987.8, 1174.7, 1568.0], 0.45, 0.06, 0.28, 0.8), 1.3, 0.4))
    out["tame"] = fade(reverb(chime([392.0, 493.9, 587.3, 784.0], 0.6, 0.12, 0.4, 0.2), 1.5, 0.45))
    out["chest"] = fade(reverb(mix(bp(signal.sawtooth(2 * np.pi * 70 * t_(0.35)) * (0.5 + 0.5 * sine(9, 0.35)), 200, 900) * env(int(SR * 0.35), 0.05, 0.3, 1.5) * 0.7,
                                   at(chime([659.3, 880.0, 1318.5], 0.4, 0.07, 0.25, 0.5), 0.3)), 1.0, 0.3))
    dep = np.zeros(int(SR * 1.3))
    for i in range(14):
        f = rng.choice([1046.5, 1318.5, 1568.0, 1976.0, 2349.3])
        c = chime([f], 0.14, 0, 0.06, 0.5) * 0.5
        s = int(SR * (0.04 * i + rng.uniform(0, 0.03)))
        dep[s:s + len(c)] += c[:len(dep) - s]
    out["deposit"] = fade(reverb(mix(dep, at(chirp(90, 180, 0.6) * env(int(SR * 0.6), 0.2, 0.4, 2.0) * 0.8, 0.5)), 1.4, 0.4))
    # ui
    out["ui_move"] = fade(sine(880, 0.04) * env(int(SR * 0.04), 0.001, 0.015), 0.001, 0.005)
    out["ui_click"] = fade(mix(sine(660, 0.09) * env(int(SR * 0.09), 0.001, 0.03), sine(990, 0.09) * env(int(SR * 0.09), 0.001, 0.02) * 0.5), 0.001, 0.01)
    out["ui_back"] = fade(mix(sine(440, 0.1) * env(int(SR * 0.1), 0.001, 0.04), sine(330, 0.1) * env(int(SR * 0.1), 0.001, 0.05) * 0.6), 0.001, 0.01)
    out["ui_open"] = fade(sweep_bp(noise(0.25), 400, 2400, 2.0) * env(int(SR * 0.25), 0.06, 0.14, 2.0) * 0.8 + chirp(300, 600, 0.25) * env(int(SR * 0.25), 0.02, 0.1) * 0.3)
    out["deny"] = fade(mix(sine(150, 0.14), sine(155, 0.14) * 0.8) * env(int(SR * 0.14), 0.002, 0.06))
    out["heartbeat"] = fade(mix(chirp(90, 45, 0.16) * env(int(SR * 0.16), 0.004, 0.06), at(chirp(75, 40, 0.18) * env(int(SR * 0.18), 0.004, 0.07) * 0.8, 0.2)))
    # big moments
    n = int(SR * 1.8)
    t = t_(1.8)
    out["death"] = fade(reverb(mix(chirp(90, 30, 1.8) * env(n, 0.002, 0.9, 2.2) * 1.2, lp(noise(1.8), 400) * env(n, 0.002, 0.5) * 0.8,
                                   (np.sin(2 * np.pi * 220 * t) + np.sin(2 * np.pi * 233.1 * t)) * np.exp(-t * 1.6) * 0.35), 2.2, 0.5), 0.002, 0.4)
    n = int(SR * 1.3)
    t = t_(1.3)
    out["fall"] = fade(mix(chirp(900, 160, 1.3) * (t / 1.3) ** 0.4 * (1 - t / 1.3) ** 0.3 * 0.5,
                           sweep_bp(noise(1.3), 2200, 300, 1.5) * np.sin(np.pi * t / 1.3) * 0.9), 0.02, 0.2)
    n = int(SR * 1.6)
    t = t_(1.6)
    swell = sum(np.sin(2 * np.pi * f * t) for f in [110, 164.8, 220, 329.6, 440]) * (t / 1.6) ** 1.5
    out["weapon"] = fade(reverb(mix(swell * 0.25, at(chime([880, 1318.5, 1760], 0.7, 0.05, 0.5, 1.0), 0.9, 1.9),
                                    sweep_bp(noise(1.6), 300, 6000, 2.0) * (t / 1.6) ** 2 * 0.5), 2.0, 0.45), 0.02, 0.3)
    n = int(SR * 2.6)
    t = t_(2.6)
    crack = np.zeros(n)
    for i in range(22):
        s = int(SR * rng.uniform(0, 1.9))
        ln = int(SR * rng.uniform(0.03, 0.12))
        crack[s:s + ln] += rng.uniform(-1, 1, ln)[:n - s] * np.exp(-np.arange(min(ln, n - s)) / SR * 40) * rng.uniform(0.4, 1.0)
    out["collapse"] = fade(reverb(mix(lp(noise(2.6), 160) * np.sin(np.pi * t / 2.6) ** 0.6 * 2.2, hp(crack, 600) * 0.8,
                                      chirp(70, 25, 2.6) * np.sin(np.pi * t / 2.6) * 0.9), 2.0, 0.35), 0.05, 0.5)
    n = int(SR * 2.6)
    t = t_(2.6)
    brass = sum(signal.sawtooth(2 * np.pi * f * t) for f in [55, 55.4, 82.4, 110.3])
    out["boss_intro"] = fade(reverb(mix(lp(brass, 600) * (t / 2.6) ** 1.2 * 0.3, at(chirp(120, 30, 0.9) * env(int(SR * 0.9), 0.001, 0.4) * 1.4, 1.7, 2.6),
                                        at(noise(0.5) * env(int(SR * 0.5), 0.001, 0.12) * 0.6, 1.7, 2.6)), 2.2, 0.45), 0.05, 0.4)
    n = int(SR * 2.0)
    t = t_(2.0)
    dis = sum(np.sin(2 * np.pi * f * t + 2.0 * np.sin(2 * np.pi * 5.3 * t)) for f in [146.8, 155.6, 207.7, 311.1])
    out["lord"] = fade(reverb(mix(dis * np.sin(np.pi * t / 2.0) ** 0.8 * 0.3, sweep_bp(noise(2.0), 200, 3000, 2.0) * (t / 2.0) * 0.5,
                                  at(chirp(100, 35, 0.5) * env(int(SR * 0.5), 0.001, 0.25) * 1.2, 1.4, 2.0)), 2.0, 0.5), 0.05, 0.4)
    n = int(SR * 3.2)
    t = t_(3.2)
    chord = sum(np.sin(2 * np.pi * f * t) / (1 + i * 0.3) for i, f in enumerate([146.8, 220.0, 293.7, 349.2, 440.0, 587.3]))
    out["rise"] = fade(reverb(mix(chord * (t / 3.2) ** 2.2 * 0.22, sweep_bp(noise(3.2), 150, 5000, 1.5) * (t / 3.2) ** 2.5 * 0.6,
                                  at(chime([587.3, 880.0, 1174.7], 0.9, 0.09, 0.7, 0.6), 2.5, 3.8)), 2.4, 0.5), 0.1, 0.5)
    n = int(SR * 1.4)
    t = t_(1.4)
    out["rootway"] = fade(reverb(mix(chirp(240, 60, 1.4) * np.sin(np.pi * t / 1.4) * 0.6, sweep_bp(noise(1.4), 1800, 200, 1.5) * np.sin(np.pi * t / 1.4) * 0.8), 1.6, 0.45), 0.05, 0.3)
    n = int(SR * 0.7)
    t = t_(0.7)
    out["pit"] = fade(reverb((np.sin(2 * np.pi * 62 * t) + 0.5 * np.sin(2 * np.pi * 93 * t)) * np.sin(np.pi * t / 0.7) ** 2 * 0.8, 1.2, 0.4), 0.05, 0.2)
    for k, v in out.items():
        write_wav(k, v)
    return list(out.keys())


# -------------------------------------------------------------------------------------- music
NOTE = {"C": -9, "C#": -8, "D": -7, "D#": -6, "E": -5, "F": -4, "F#": -3, "G": -2, "G#": -1, "A": 0, "A#": 1, "B": 2}


def hz(name):
    """'D3', 'A#2' -> frequency"""
    pitch, octave = name[:-1], int(name[-1])
    return 440.0 * 2 ** ((NOTE[pitch] + (octave - 4) * 12) / 12.0)


def pad(freqs, dur, bright=900.0, detune=0.004, seed=0, attack=2.0, release=3.0):
    r = np.random.default_rng(seed)
    t = t_(dur)
    L = np.zeros(len(t))
    R = np.zeros(len(t))
    for f in freqs:
        for v in range(3):
            d = 1 + r.uniform(-detune, detune)
            ph = r.uniform(0, 6.28)
            w = sum(np.sin(2 * np.pi * f * d * h * t + ph * h) / h ** 1.4 for h in (1, 2, 3, 4, 5))
            pan = r.uniform(0.2, 0.8)
            L += w * (1 - pan)
            R += w * pan
    a = np.clip(t / attack, 0, 1) * np.clip((dur - t) / release, 0, 1)
    return np.stack([lp(L, bright) * a, lp(R, bright) * a])


def bell(f, dur=2.5, fm=1.4, seed=0):
    t = t_(dur)
    y = np.sin(2 * np.pi * f * t + fm * np.exp(-t * 3) * np.sin(2 * np.pi * f * 2.76 * t)) * np.exp(-t * 2.2)
    y += 0.3 * np.sin(2 * np.pi * f * 2.0 * t) * np.exp(-t * 4)
    return y * np.clip(t / 0.004, 0, 1)


def place(buf, mono, when, gain=1.0, pan=0.5):
    s = int(SR * when)
    n = min(len(mono), buf.shape[1] - s)
    if n <= 0:
        return
    buf[0, s:s + n] += mono[:n] * gain * (1 - pan)
    buf[1, s:s + n] += mono[:n] * gain * pan


def stereo_reverb(buf, decay=2.4, wet=0.35):
    return np.stack([reverb(buf[0], decay, wet, 11)[:buf.shape[1]], reverb(buf[1], decay, wet, 23)[:buf.shape[1]]])


def loopify(buf, loop_len, xfade=4.0):
    """Cross-fade the tail back into the head so the loop has no seam."""
    n = int(SR * loop_len)
    x = int(SR * xfade)
    out = buf[:, :n].copy()
    tail = buf[:, n:n + x]
    k = tail.shape[1]
    w = np.linspace(0, 1, k)
    out[:, :k] = out[:, :k] * np.sqrt(w) + tail * np.sqrt(1 - w)
    return out


def kick(dur=0.35, f0=110, f1=38):
    n = int(SR * dur)
    return chirp(f0, f1, dur) * env(n, 0.001, 0.12)


def track(name, chords, bar=8.0, bright=800.0, bells=None, pulse=None, drone=None, noise_bed=0.0, seed=0, wet=0.4):
    loop_len = bar * len(chords)
    total = loop_len + 5.0
    buf = np.zeros((2, int(SR * total)))
    r = np.random.default_rng(seed)
    seq = chords + [chords[0]]
    for i, ch in enumerate(seq):
        p = pad([hz(n) for n in ch], bar + 2.5, bright, seed=seed * 10 + i, attack=2.5, release=3.0)
        s = int(SR * i * bar)
        n = min(p.shape[1], buf.shape[1] - s)
        buf[:, s:s + n] += p[:, :n] * 0.11
    if drone:
        t = t_(total)
        d = sum(np.sin(2 * np.pi * hz(n) * t + r.uniform(0, 6)) for n in drone) * (0.75 + 0.25 * np.sin(2 * np.pi * 0.07 * t))
        buf += np.stack([d, d]) * 0.09
    if bells:
        for i, ch in enumerate(seq):
            for b in range(bells.get("per_bar", 2)):
                nname = bells["notes"][r.integers(0, len(bells["notes"]))]
                when = i * bar + r.uniform(0.3, bar - 1.0)
                if when < total - 3:
                    place(buf, bell(hz(nname), 3.0, bells.get("fm", 1.4)), when, bells.get("gain", 0.12), r.uniform(0.25, 0.75))
    if pulse:
        step = pulse["step"]
        k = 0
        when = 0.0
        while when < total - 1:
            pat = pulse["pattern"][k % len(pulse["pattern"])]
            if pat > 0:
                place(buf, kick(0.4, pulse.get("f0", 100), pulse.get("f1", 36)), when, pulse.get("gain", 0.5) * pat)
            if pulse.get("hat") and k % 2 == 1:
                h = hp(noise(0.06), 6000) * env(int(SR * 0.06), 0.001, 0.02)
                place(buf, h, when, 0.07, 0.6)
            when += step
            k += 1
    if noise_bed > 0:
        t = t_(total)
        nb = np.stack([lp(noise(total), 500), lp(noise(total), 500)]) * (0.6 + 0.4 * np.sin(2 * np.pi * 0.05 * t)) * noise_bed
        buf += nb
    buf = stereo_reverb(buf, 2.6, wet)
    buf = loopify(buf, loop_len, 4.5)
    buf = buf / (np.max(np.abs(buf)) + 1e-9) * 0.8
    inter = np.empty(buf.shape[1] * 2)
    inter[0::2] = buf[0]
    inter[1::2] = buf[1]
    wav = write_wav(name, inter, stereo=True, peak=None)
    ogg = wav[:-4] + ".ogg"
    res = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "3", ogg])
    if res.returncode == 0 and os.path.exists(ogg) and os.path.getsize(ogg) > 10000:
        os.remove(wav)
        return ogg
    return wav


def music():
    made = []
    made.append(track("mus_title", [["D2", "A2", "D3", "F3", "A3"], ["A#1", "F2", "A#2", "D3", "F3"], ["F2", "C3", "F3", "A3"], ["C2", "G2", "C3", "E3", "G3"]],
                      bar=9.0, bright=900, bells={"notes": ["D4", "F4", "A4", "C5", "D5", "E4"], "per_bar": 2, "gain": 0.13}, drone=["D1"], seed=1, wet=0.45))
    made.append(track("mus_town", [["D2", "A2", "F3", "A3", "D4"], ["A#1", "A#2", "D3", "F3"], ["F2", "A2", "C3", "F3", "A3"], ["A1", "E2", "A2", "C#3", "E3"]],
                      bar=8.0, bright=1300, bells={"notes": ["D4", "F4", "A4", "D5", "C5", "E5"], "per_bar": 3, "gain": 0.1, "fm": 0.6}, seed=2, wet=0.4))
    made.append(track("mus_mine", [["E1", "B1", "E2", "G2", "B2"], ["C2", "G2", "C3", "E3"], ["E1", "B1", "E2", "F#2", "B2"], ["D2", "A2", "D3", "F#3"]],
                      bar=9.0, bright=650, bells={"notes": ["B4", "E5", "G5", "F#5", "B5"], "per_bar": 2, "gain": 0.07, "fm": 2.6}, drone=["E1"],
                      pulse={"step": 1.5, "pattern": [1, 0, 0, 0.5, 0, 0], "gain": 0.3, "f0": 70, "f1": 34}, noise_bed=0.035, seed=3, wet=0.5))
    made.append(track("mus_cata", [["C2", "G2", "C3", "D#3", "G3"], ["G#1", "D#2", "G#2", "C3", "D#3"], ["F1", "C2", "F2", "G#2", "C3"], ["G1", "D2", "G2", "B2", "D3"]],
                      bar=9.0, bright=700, bells={"notes": ["C3", "G3", "C4", "D#4"], "per_bar": 1, "gain": 0.16, "fm": 3.2}, drone=["C1"],
                      pulse={"step": 2.25, "pattern": [1, 0, 0.6, 0], "gain": 0.32, "f0": 60, "f1": 30}, noise_bed=0.03, seed=4, wet=0.55))
    made.append(track("mus_root", [["F#1", "C#2", "F#2", "A2", "C3"], ["D2", "A2", "D3", "F3", "G#3"], ["F#1", "C#2", "E2", "A2", "C3"], ["B1", "F2", "B2", "D3"]],
                      bar=8.0, bright=1000, bells={"notes": ["C#5", "F#5", "A5", "C5", "G#4", "E5"], "per_bar": 3, "gain": 0.07, "fm": 4.0}, drone=["F#1", "C2"],
                      pulse={"step": 1.0, "pattern": [1, 0.4, 0, 0.4, 0.7, 0, 0.4, 0], "gain": 0.26, "f0": 80, "f1": 40}, noise_bed=0.04, seed=5, wet=0.5))
    made.append(track("mus_boss", [["D1", "D2", "A2", "D3", "F3"], ["D1", "D2", "A#2", "D3", "F3"], ["C1", "C2", "G2", "C3", "D#3"], ["A0", "A1", "E2", "A2", "C#3"]],
                      bar=4.0, bright=1500, bells={"notes": ["D4", "F4", "A4", "D5"], "per_bar": 2, "gain": 0.08, "fm": 2.0}, drone=["D1"],
                      pulse={"step": 0.25, "pattern": [1, 0, 0.5, 0, 0.8, 0, 0.5, 0.5, 1, 0, 0.5, 0, 0.8, 0.5, 0.5, 0.7], "gain": 0.5, "f0": 120, "f1": 40, "hat": True},
                      noise_bed=0.02, seed=6, wet=0.3))
    return made


if __name__ == "__main__":
    names = sfx()
    print("sfx:", len(names), " ".join(names))
    tracks = music()
    for p in tracks:
        print("music:", os.path.basename(p), round(os.path.getsize(p) / 1e6, 2), "MB")
