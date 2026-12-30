#!/usr/bin/env python3
"""Namaluje opakovatelné textury země: hustou nízkou trávu, kyprou hlínu a hladký šum pro skvrny, mraky a vodu.

Použití: .venv/bin/python tools/make_ground.py
Obrázek je kreslený tak, jak ho vidí šikmá kamera. Na zem ho natáhne world/ground.gdshader.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "assets/ground"
SIZE, OVER = 1024, 2
WIDE = SIZE * OVER
random = np.random.default_rng(5)


def waves(count: int, highest: int) -> np.ndarray:
    """Měkké skvrny od -1 do 1, které na sebe na okrajích navazují."""
    y, x = np.mgrid[0:SIZE, 0:SIZE] / SIZE * 2 * np.pi
    total = np.zeros((SIZE, SIZE))
    for _ in range(count):
        a, b = random.integers(-highest, highest + 1, 2)
        total += np.sin(a * x + b * y + random.random() * 6.3)
    return total / np.abs(total).max()


def mix(low, high, share):
    return np.array(low) + (np.array(high) - np.array(low)) * np.asarray(share)[..., None]


def repeated(at_x: float, at_y: float, reach: float):
    """Tah u okraje se nakreslí i na protější straně, aby textura navazovala."""
    for dx in (-WIDE, 0, WIDE):
        for dy in (-WIDE, 0, WIDE):
            x, y = at_x + dx, at_y + dy
            if -reach < x < WIDE + reach and -reach < y < WIDE + reach:
                yield x, y


def grass() -> Image.Image:
    patches, light = waves(14, 4), waves(14, 5)
    base = mix((96, 146, 52), (122, 172, 66), patches * 0.5 + 0.5)
    canvas = Image.fromarray(base.astype("uint8")).resize((WIDE, WIDE), Image.BILINEAR)
    draw = ImageDraw.Draw(canvas)
    blades = 15000
    for y in np.sort(random.random(blades)) * WIDE:
        x = random.random() * WIDE
        row, column = int(y / OVER) % SIZE, int(x / OVER) % SIZE
        tone = 0.5 + 0.32 * light[row, column] + random.normal() * 0.17
        color = tuple(int(v) for v in mix((84, 134, 44), (152, 196, 84), np.clip(tone, 0, 1)))
        height = random.uniform(16, 34) * OVER * (0.85 + 0.25 * patches[row, column])
        lean = random.normal() * 9 * OVER
        half = random.uniform(1.5, 2.7) * OVER
        for px, py in repeated(x, y, 60 * OVER):
            middle = (px + lean * 0.35, py - height * 0.55)
            tip = (px + lean, py - height)
            shape = [(px - half, py), (middle[0] - half * 0.8, middle[1]), tip,
                     (middle[0] + half * 0.8, middle[1]), (px + half, py)]
            draw.polygon(shape, fill=color)
    return canvas.resize((SIZE, SIZE), Image.LANCZOS)


def soil() -> Image.Image:
    base = mix((92, 58, 34), (122, 80, 48), waves(14, 6) * 0.5 + 0.5)
    canvas = Image.fromarray(base.astype("uint8")).resize((WIDE, WIDE), Image.BILINEAR)
    draw = ImageDraw.Draw(canvas)
    lumps = 2300
    for y in np.sort(random.random(lumps)) * WIDE:
        x = random.random() * WIDE
        size = random.gamma(3.0, 4.2) * OVER + 4 * OVER
        is_stone = random.random() < 0.035
        low, high = ((128, 116, 100), (176, 164, 146)) if is_stone else ((96, 60, 35), (152, 104, 64))
        color = mix(low, high, random.random())
        angles = np.linspace(0, 2 * np.pi, 11, endpoint=False)
        rim = random.uniform(0.78, 1.1, 11)
        for px, py in repeated(x, y, 80 * OVER):
            def blob(scale, dx, dy, shade):
                points = [(px + dx * size + np.cos(a) * r * size * scale,
                           py + dy * size + np.sin(a) * r * size * scale * 0.72)
                          for a, r in zip(angles, rim)]
                draw.polygon(points, fill=tuple(int(v) for v in np.clip(color * shade, 0, 255)))
            blob(1.0, 0.08, 0.2, 0.55)
            blob(0.95, 0.0, 0.0, 0.92)
            blob(0.6, -0.12, -0.16, 1.14)
    for _ in range(90):  # kořínky a stébla
        x, y, turn = random.random() * WIDE, random.random() * WIDE, random.random() * 6.3
        for px, py in repeated(x, y, 80 * OVER):
            points = [(px + t * np.cos(turn + t / 60) , py + t * 0.7 * np.sin(turn + t / 60))
                      for t in np.linspace(0, 34 * OVER, 7)]
            draw.line(points, fill=(186, 150, 98), width=2 * OVER)
    return canvas.resize((SIZE, SIZE), Image.LANCZOS).filter(ImageFilter.GaussianBlur(0.5))


def noise() -> Image.Image:
    """Náhodné hodnoty na mřížce 64 × 64 s hladkými přechody. Shader je čte místo toho, aby je počítal."""
    cells, size = 64, 512
    grid = np.random.default_rng(4).random((cells, cells))
    at = (np.arange(size) + 0.5) * cells / size - 0.5
    cell = np.floor(at).astype(int)
    share = at - cell
    share = share * share * (3 - 2 * share)
    rows = grid[cell % cells] * (1 - share)[:, None] + grid[(cell + 1) % cells] * share[:, None]
    smooth = rows[:, cell % cells] * (1 - share) + rows[:, (cell + 1) % cells] * share
    return Image.fromarray((smooth * 255).round().astype("uint8"))


OUT.mkdir(parents=True, exist_ok=True)
for name, paint in (("grass", grass), ("soil", soil), ("noise", noise)):
    paint().save(OUT / f"{name}.png")
print("Hotovo.")
