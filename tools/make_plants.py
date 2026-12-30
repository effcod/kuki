#!/usr/bin/env python3
"""Namaluje trsy trávy, rákos a lekníny ve stejných barvách, jako má zem louky.

Použití: .venv/bin/python tools/make_plants.py
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
OVER = 4
# Barvy stébel jsou stejné jako v tools/make_ground.py, jen konečky jsou o trochu světlejší.
LOW, HIGH, TIP = (88, 142, 46), (140, 186, 74), (172, 212, 100)


def mix(low, high, share: float) -> tuple[int, ...]:
    return tuple(int(a + (b - a) * share) for a, b in zip(low, high))


def blade(draw: ImageDraw.ImageDraw, x: float, y: float, height: float, lean: float, half: float, tone: float) -> None:
    """Prohnuté stéblo, od paty ke špičce světlejší."""
    steps = 9
    middle = [(x + lean * t**1.8, y - height * (t - 0.12 * abs(lean) / height * t * t)) for t in np.linspace(0, 1, steps)]
    body = mix(LOW, HIGH, tone)
    for i in range(steps - 1):
        (ax, ay), (bx, by) = middle[i], middle[i + 1]
        a, b = half * (1 - i / steps) ** 0.7, half * (1 - (i + 1) / steps) ** 0.7
        draw.polygon([(ax - a, ay), (bx - b, by), (bx + b, by), (ax + a, ay)], fill=mix(body, TIP, 0.75 * i / steps))


def faded_foot(picture: Image.Image, share: float) -> Image.Image:
    """Pata se ztratí v louce, trs pak nevypadá přilepený."""
    pixels = np.array(picture).astype(float)
    up = 1 - np.arange(pixels.shape[0])[:, None] / pixels.shape[0]
    pixels[..., 3] *= np.clip(up / share, 0, 1)
    return Image.fromarray(pixels.astype("uint8"))


def tuft(seed: int, width: int, height: int, count: int, spread: float) -> Image.Image:
    random = np.random.default_rng(seed)
    canvas = Image.new("RGBA", (width * OVER, height * OVER), (*HIGH, 0))
    draw = ImageDraw.Draw(canvas)
    for depth in np.sort(random.random(count)):
        side = float(np.clip(random.normal() * 0.36, -0.9, 0.9))
        x = width * (0.5 + side * 0.40)
        # Uprostřed jsou stébla vyšší, trs má proto oblý obrys.
        tall = height * (0.92 - 0.55 * side * side) * random.uniform(0.6, 1.0)
        y = height * (0.86 + 0.13 * depth * (1 - abs(side) * 0.6))
        lean = width * spread * side + random.normal() * width * 0.05
        lean = float(np.clip(lean, 4 - x, width - 4 - x))
        tone = float(np.clip(0.25 + 0.55 * depth + random.normal() * 0.18, 0, 1))
        blade(draw, x * OVER, y * OVER, tall * OVER * 0.95, lean * OVER, random.uniform(2.2, 3.6) * OVER, tone)
    return faded_foot(canvas.resize((width, height), Image.LANCZOS), 0.16)


def reeds() -> Image.Image:
    width, height = 200, 300
    random = np.random.default_rng(8)
    picture = tuft(21, width, height, 46, 0.26)
    canvas = picture.resize((width * OVER, height * OVER), Image.LANCZOS)
    draw = ImageDraw.Draw(canvas)
    for x, top, lean in ((62, 62, -10), (98, 22, 3), (134, 78, 12)):
        at = lambda t: ((x + lean * t) * OVER, (height * 0.9 + (top - height * 0.9) * t) * OVER)
        draw.line([at(t) for t in np.linspace(0, 1, 9)], fill=(104, 142, 58, 255), width=4 * OVER, joint="curve")
        cx, cy = at(1.0)
        draw.rounded_rectangle([cx - 8 * OVER, cy, cx + 8 * OVER, cy + 46 * OVER], 8 * OVER, fill=(112, 70, 40, 255))
        draw.rounded_rectangle([cx - 5 * OVER, cy + 4 * OVER, cx - 1 * OVER, cy + 38 * OVER], 2 * OVER, fill=(150, 100, 62, 255))
        draw.line([(cx, cy), (cx + random.uniform(-2, 2) * OVER, cy - 14 * OVER)], fill=(150, 168, 84, 255), width=3 * OVER)
    return faded_foot(canvas.resize((width, height), Image.LANCZOS), 0.1)


def lily() -> Image.Image:
    width, height = 220, 120
    canvas = Image.new("RGBA", (width * OVER, height * OVER), (*LOW, 0))
    draw = ImageDraw.Draw(canvas)

    def oval(x, y, rx, ry, color, start=0, end=360):
        draw.pieslice([(x - rx) * OVER, (y - ry) * OVER, (x + rx) * OVER, (y + ry) * OVER], start, end, fill=color)

    for x, y, rx, notch in ((70, 78, 54, 300), (158, 88, 42, 210), (140, 48, 34, 20)):
        oval(x, y + 5, rx, rx * 0.5, (30, 92, 120, 110))
        oval(x, y, rx, rx * 0.5, (70, 128, 56, 255), notch + 16, notch + 344)
        oval(x, y - 2, rx * 0.9, rx * 0.43, (106, 164, 74, 255), notch + 20, notch + 340)
    for turn, color in ((0, (244, 190, 208, 255)), (0.5, (255, 224, 232, 255))):
        for i in range(8):
            angle = 2 * np.pi * (i + turn) / 8
            reach = 17 if turn == 0 else 10
            oval(72 + np.cos(angle) * reach, 64 + np.sin(angle) * reach * 0.55, 9, 7, color)
    oval(72, 62, 7, 5, (250, 200, 80, 255))
    return canvas.resize((width, height), Image.LANCZOS)


def pad() -> Image.Image:
    """Velký leknín shora. Ve hře leží na hladině, do hloubky ho zploští kamera."""
    size = 256
    canvas = Image.new("RGBA", (size * OVER, size * OVER), (*LOW, 0))
    draw = ImageDraw.Draw(canvas)
    middle = size / 2

    def leaf(out: float, color, notch: float) -> None:
        # Okraj je trochu zvlněný a vepředu má leknín výřez.
        points = [(middle * OVER, middle * OVER)]
        for step in range(181):
            angle = np.radians(90 + notch + (360 - 2 * notch) * step / 180)
            reach = (out + 1.8 * np.sin(angle * 7)) * OVER
            points.append((middle * OVER + np.cos(angle) * reach, middle * OVER + np.sin(angle) * reach))
        draw.polygon(points, fill=color)

    leaf(124, (34, 84, 62, 255), 10)
    leaf(119, (74, 132, 58, 255), 11)
    leaf(108, (100, 160, 72, 255), 13)
    leaf(70, (112, 172, 80, 255), 19)
    for step in range(11):
        angle = np.radians(90 + 32 + 296 * step / 10)
        ends = [(middle + np.cos(angle) * r, middle + np.sin(angle) * r) for r in (10, 104)]
        draw.line([(x * OVER, y * OVER) for x, y in ends], fill=(146, 196, 104, 255), width=3 * OVER)
    return canvas.resize((size, size), Image.LANCZOS)


PLANTS = {
    "tuft": ("nízký trs trávy", lambda: tuft(3, 200, 96, 44, 0.42)),
    "tuft_wide": ("široký nízký trs trávy", lambda: tuft(6, 260, 90, 62, 0.36)),
    "meadow_grass": ("vysoká luční tráva", lambda: tuft(12, 230, 210, 84, 0.34)),
    "reeds": ("rákos s orobincem", reeds),
    "lily": ("lekníny na hladině", lily),
    "pad": ("velký leknín, po kterém se dá skákat", pad),
}


def main() -> None:
    catalog_file = ROOT / "assets/catalog.json"
    catalog = json.loads(catalog_file.read_text())
    for name, (description, paint) in PLANTS.items():
        picture = paint()
        picture.save(ROOT / f"assets/plants/{name}.png")
        catalog[f"plants/{name}.png"] = {
            "description": description, "origin": "vyrobeno pro hru", "tool": "tools/make_plants.py",
            "license": "vlastní", "date": "2026-12-29", "size": list(picture.size)}
    catalog_file.write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + "\n")
    print(f"Hotovo, {len(PLANTS)} rostlin.")


main()
