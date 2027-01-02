#!/usr/bin/env python3
"""Nakreslí vlašský ořech, který veverka hodí kuřátku za nalitou vodu.

Použití: .venv/bin/python tools/make_walnut.py
"""
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

from painting import save_all

# Kreslí se třikrát větší, hrany se zmenšením vyhladí.
SIZE = 184
BIG = SIZE * 3
INK = np.array([62, 34, 18])
DARK, MIDDLE, LIGHT = np.array([136, 84, 42]), np.array([204, 148, 84]), np.array([242, 202, 138])
CREASE = np.array([112, 68, 34])
# Vrásky od švu k okraji, v podílech poloměru. Každá půlka má jiné, souměrný ořech vypadal jako obličej.
WRINKLES = [
    [(0.16, -0.70), (0.30, -0.56), (0.30, -0.40), (0.46, -0.28), (0.44, -0.12)],
    [(0.38, -0.72), (0.50, -0.56), (0.66, -0.50)],
    [(0.50, -0.42), (0.64, -0.28), (0.82, -0.26)],
    [(0.16, -0.20), (0.28, -0.08), (0.30, 0.08), (0.46, 0.16), (0.60, 0.06), (0.84, 0.10)],
    [(0.62, -0.12), (0.74, -0.06)],
    [(0.16, 0.20), (0.26, 0.32), (0.44, 0.34), (0.56, 0.46)],
    [(0.62, 0.24), (0.70, 0.36), (0.68, 0.48)],
    [(0.16, 0.56), (0.30, 0.58), (0.40, 0.72)],
    [(-0.10, -0.52), (-0.24, -0.44), (-0.40, -0.52), (-0.50, -0.68)],
    [(-0.22, -0.74), (-0.34, -0.70)],
    [(-0.80, -0.34), (-0.64, -0.30), (-0.56, -0.40)],
    [(-0.10, -0.14), (-0.26, -0.20), (-0.40, -0.12), (-0.44, 0.04), (-0.60, 0.08), (-0.84, -0.04)],
    [(-0.08, 0.14), (-0.22, 0.12), (-0.30, 0.24), (-0.48, 0.28), (-0.56, 0.42), (-0.70, 0.42)],
    [(-0.70, 0.22), (-0.82, 0.26)],
    [(-0.10, 0.46), (-0.24, 0.48), (-0.34, 0.62), (-0.46, 0.64)],
    [(-0.12, 0.74), (-0.22, 0.80)],
]


def smooth(points: list[tuple[float, float]]) -> np.ndarray:
    """Oblá čára přes body (Catmull-Rom)."""
    p = np.array([points[0], *points, points[-1]], float)
    t = np.linspace(0, 1, 30)[:, None]
    parts = [0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t**2 + (3 * b - a - 3 * c + d) * t**3)
             for a, b, c, d in zip(p, p[1:], p[2:], p[3:])]
    return np.concatenate(parts)


def groove(x: np.ndarray, y: np.ndarray, line: np.ndarray, width: float) -> np.ndarray:
    """Jak moc je bod v rýze, 0 až 1. Ke koncům se zužuje."""
    share = np.zeros_like(x)
    for i, (px, py) in enumerate(line):
        thin = width * (0.45 + 0.55 * np.sin(np.pi * i / (len(line) - 1)))
        share = np.maximum(share, np.clip(1.5 - np.hypot(x - px, y - py) / thin, 0, 1))
    return share


def walnut() -> Image.Image:
    y, x = np.mgrid[0:BIG, 0:BIG] / (BIG / 2) - 1
    angle = np.arctan2(y, x)
    # Skoro kulatý, nahoře u švu malá špička a po obvodu mírné hrbolky.
    edge = 0.95 + 0.006 * np.sin(angle * 11 + 0.6) + 0.035 * np.exp(-((angle + np.pi / 2) / 0.16) ** 2)
    far = np.hypot(x * 1.02, y) / edge
    marks = np.zeros_like(x)
    for line in WRINKLES:
        marks = np.maximum(marks, groove(x, y, smooth(line), 0.024))
    bend = 0.05 * np.sin((y + 1) * np.pi / 2)
    seam = np.clip(1.5 - np.abs(x - bend) / 0.022, 0, 1)
    ridge = np.exp(-((np.abs(x - bend) - 0.085) / 0.04) ** 2)
    light = 0.62 - 0.34 * x - 0.44 * y - 0.42 * far**3
    # Pod každou rýhou je světlejší hrana, skořápka tak vypadá hrbolatá.
    light += 0.30 * np.clip(np.roll(gaussian_filter(marks, 5), (9, 7), (0, 1)) - marks, 0, 1) + 0.20 * ridge
    light = np.clip(light, 0, 1)[..., None]
    color = np.where(light < 0.5, DARK + (MIDDLE - DARK) * light * 2, MIDDLE + (LIGHT - MIDDLE) * (light * 2 - 1))
    creases = 0.8 * marks[..., None]
    color = color * (1 - creases) + CREASE * creases
    dark = np.maximum(0.85 * seam, np.clip((far - 0.925) / 0.025, 0, 1))[..., None]
    color = color * (1 - dark) + INK * dark
    alpha = np.where(far <= 1, 255.0, 0.0)[..., None]
    picture = Image.fromarray(np.concatenate([color, alpha], -1).clip(0, 255).astype("uint8"))
    picture = picture.crop(picture.getbbox())
    return picture.resize((picture.width // 3, picture.height // 3), Image.Resampling.LANCZOS)


if __name__ == "__main__":
    save_all({"scenery/walnut": (walnut(), "vlašský ořech", "nakresleno kódem", "")}, "tools/make_walnut.py")
