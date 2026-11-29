#!/usr/bin/env python3
"""Tone down RigFx brightness now that particles render at their true size."""
p = "/home/claude/ashroot/src/fx/RigFx.gd"
s = open(p).read()
reps = [
    ("Color(color.r * 1.6, color.g * 1.6, color.b * 1.6, 0.3)", "Color(color.r * 1.2, color.g * 1.2, color.b * 1.2, 0.14)"),
    ("0.07 * size * h() / 1.8, 0.05, 0.0, 3.0)", "0.07 * size * h() / 1.8, 0.05, 0.0, 2.0)"),
    ("(0.1 + noise_amt * 0.25) * h() / 1.8, 0.0, 2.2)", "(0.1 + noise_amt * 0.25) * h() / 1.8, 0.0, 1.6)"),
    ("0.26 * size * h() / 1.8, 0.07 * h() / 1.8, 1.6 * size, 2.6)", "0.2 * size * h() / 1.8, 0.07 * h() / 1.8, 1.6 * size, 1.2)"),
    ("Fx.glow_mat(color.lightened(0.2), 3.2)", "Fx.glow_mat(color.lightened(0.2), 2.0)"),
    ("0.08 * size * h() / 1.8, 0.02, 0.0, 2.2)", "0.08 * size * h() / 1.8, 0.02, 0.0, 1.6)"),
    ("Fx.glow_mat(Color(1, 1, 1, 1), 2.4)", "Fx.glow_mat(Color(1, 1, 1, 1), 1.9)"),
    ("var w := 0.011 * h() * size", "var w := 0.016 * h() * size"),
    ("var w := 0.008 * h() * size", "var w := 0.017 * h() * size"),
]
for a, b in reps:
    if a not in s:
        print("MISSING:", a)
    s = s.replace(a, b)
open(p, "w").write(s)
t = "/home/claude/ashroot/src/fx/Trail.gd"
s = open(t).read()
s = s.replace("Fx.glow_mat(Color(1, 1, 1, 1), 2.2)", "Fx.glow_mat(Color(1, 1, 1, 1), 1.7)")
open(t, "w").write(s)
print("done")
