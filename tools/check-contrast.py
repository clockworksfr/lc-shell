#!/usr/bin/env python3
"""Checks the contrast of every theme palette (theme/defs), dark and light:
text roles at 4.5:1 on the surfaces they are painted on, marks (LEDs, chart
series) at 3:1. Exits 1 when a pair is too low.
Run after changing a palette: python3 tools/check-contrast.py [--all]
"""

import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
THEMES = ["Classic", "Constellation", "Facade", "Modulaire", "Matrix"]
TEXT, MARK = 4.5, 3.0

# (roles, the roles they are painted on, ratio). A role a palette doesn't
# have is skipped.
PAIRS = [
    (["ink", "soft", "accent", "urgent", "warn", "ok", "alert"], ["surface", "screen"], TEXT),
    (["ink", "soft"], ["surface2"], TEXT),
    (["onAccent"], ["accent"], TEXT),
    (["onVivid"], ["vivid"], TEXT),
    (["caution"], ["screen"], TEXT),
    (["keyInk"], ["keyTop", "keyBottom"], TEXT),
    (["lcdInk"], ["lcd"], TEXT),
    (["lcdAmberInk"], ["lcdAmber"], TEXT),
    (["cardInk", "cardSoft", "urgent", "warn"], ["card", "cardBlock"], TEXT),
    (["series1", "series2", "series3", "series4", "ledOk", "ledWarn", "ledUrgent"], ["surface"], MARK),
]


def parse(value):
    """#RRGGBB / #AARRGGBB → (r, g, b, a), 0..1."""
    digits = value.lstrip("#")
    alpha = 1.0
    if len(digits) == 8:
        alpha = int(digits[:2], 16) / 255
        digits = digits[2:]
    return tuple(int(digits[i:i + 2], 16) / 255 for i in (0, 2, 4)) + (alpha,)


def luminance(rgb):
    linear = [v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4 for v in rgb]
    return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]


def contrast(front, back):
    f, b = parse(front), parse(back)
    mixed = [c * f[3] + d * (1 - f[3]) for c, d in zip(f[:3], b[:3])]
    high, low = sorted((luminance(mixed), luminance(b[:3])), reverse=True)
    return (high + 0.05) / (low + 0.05)


def palettes(theme):
    text = open(os.path.join(ROOT, "theme", "defs", f"{theme}.qml"), encoding="utf-8").read()
    for variant in ("dark", "light"):
        block = re.search(rf"\b{variant}: \{{(.*?)\n {{16}}\}}", text, re.S).group(1)
        yield variant, dict(re.findall(r'^\s*(\w+): "(#[0-9A-Fa-f]{6,8})"', block, re.M))


low = checked = 0
for theme in THEMES:
    for variant, colors in palettes(theme):
        for roles, backs, wanted in PAIRS:
            for role in roles:
                for back in backs:
                    if role not in colors or back not in colors:
                        continue
                    ratio = contrast(colors[role], colors[back])
                    checked += 1
                    low += ratio < wanted
                    if ratio < wanted or "--all" in sys.argv:
                        print(f"{'LOW' if ratio < wanted else 'ok ':3} {theme} {variant}: {role} on {back} {ratio:.2f} (wanted {wanted})")
print(f"{checked} pairs, {low} too low")
sys.exit(1 if low else 0)
