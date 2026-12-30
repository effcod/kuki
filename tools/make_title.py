#!/usr/bin/env python3
"""Vyrobí obrázky pro úvodní obrazovku: baculatá písmena nadpisu, vajíčko místo tečky nad i a motýlka.

Použití: .venv/bin/python tools/make_title.py
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage

ASSETS = Path(__file__).resolve().parent.parent / "assets"
SCALE = 2
INK = (74, 42, 20)
CREAM = (255, 246, 222)
# Písmo se kreslí větší a zmenší se, okraje jsou pak hladké.
FONT_SIZE = 460 * SCALE
MARGIN = 60 * SCALE
FATTER = 7 * SCALE
INK_WIDTH, CREAM_WIDTH, DEPTH = 11 * SCALE, 9 * SCALE, 15 * SCALE
# soubor: (znak, barva nahoře, barva dole)
LETTERS = {
    "title_k_big": ("K", (255, 138, 104), (226, 44, 58)),
    "title_u": ("u", (255, 226, 92), (250, 146, 22)),
    "title_k_small": ("k", (120, 232, 214), (16, 146, 176)),
    "title_i": ("ı", (206, 164, 255), (118, 74, 214)),
}


def grown(mask: np.ndarray, by: float) -> np.ndarray:
    """Tvar rozšířený na všechny strany, s hladkým okrajem."""
    return np.clip(by + 1.0 - ndimage.distance_transform_edt(~mask), 0.0, 1.0)


def layer(alpha: np.ndarray, color: np.ndarray | tuple) -> Image.Image:
    pixels = np.zeros((*alpha.shape, 4))
    pixels[..., :3] = color
    pixels[..., 3] = alpha * 255
    return Image.fromarray(np.clip(pixels, 0, 255).astype(np.uint8), "RGBA")


def puffy(mask: np.ndarray, top: tuple, bottom: tuple, roundness: float) -> np.ndarray:
    """Barva nafouknutého tvaru: přechod shora dolů, světlo zleva shora a lesk."""
    inside = np.clip(ndimage.distance_transform_edt(mask) / roundness, 0.0, 1.0)
    height = ndimage.gaussian_filter(np.sqrt(1.0 - (1.0 - inside) ** 2), roundness * 0.16) * roundness
    down, right = np.gradient(height)
    length = np.sqrt(down**2 + right**2 + 1.0)
    light = (0.45 * right + 0.75 * down + 0.6) / length
    rows = np.flatnonzero(mask.any(axis=1))
    fall = np.clip((np.arange(mask.shape[0]) - rows[0]) / (rows[-1] - rows[0]), 0, 1)[:, None, None]
    color = np.array(top) * (1 - fall) + np.array(bottom) * fall
    color = color * np.clip(0.66 + 0.56 * light, 0.55, 1.12)[..., None]
    gloss = np.clip((light - 0.86) / 0.1, 0, 1)[..., None] * 0.62
    return color * (1 - gloss) + 255.0 * gloss


def sticker(mask: np.ndarray, color: np.ndarray) -> Image.Image:
    """Tvar s tmavým obrysem, tloušťkou dolů a světlým lemem, který ho oddělí od trávy."""
    outline = grown(mask, INK_WIDTH)
    thick = outline.copy()
    for step in range(1, DEPTH + 1):
        thick[step:] = np.maximum(thick[step:], outline[:-step])
    picture = layer(grown(thick > 0.5, CREAM_WIDTH), CREAM)
    shadow = Image.new("RGBA", picture.size, (30, 50, 10, 0))
    shadow.putalpha(picture.getchannel("A").filter(ImageFilter.GaussianBlur(7 * SCALE)).point(lambda a: a * 0.45))
    whole = Image.new("RGBA", picture.size)
    whole.alpha_composite(shadow, (0, 8 * SCALE))
    for part in (picture, layer(thick, INK), layer(grown(mask, 0.0), color)):
        whole.alpha_composite(part)
    return whole


def letter(char: str, top: tuple, bottom: tuple) -> Image.Image:
    font = ImageFont.truetype(str(ASSETS / "fonts/baloo2.ttf"), FONT_SIZE // 2)
    font.set_variation_by_axes([800])
    left, up, right, down = font.getbbox(char, anchor="ls")
    paper = Image.new("L", (int(right - left) + 2 * MARGIN, int(down - up) + 2 * MARGIN))
    ImageDraw.Draw(paper).text((MARGIN - left, MARGIN - up), char, 255, font, anchor="ls")
    mask = grown(np.array(paper) > 127, FATTER) > 0.5
    return sticker(mask, puffy(mask, top, bottom, 26 * SCALE))


def egg() -> Image.Image:
    width, height = 66 * SCALE, 80 * SCALE
    y, x = np.mgrid[0:height + 2 * MARGIN, 0:width + 2 * MARGIN].astype(float)
    x = (x - MARGIN - width / 2) / (width / 2)
    y = (y - MARGIN - height / 2) / (height / 2)
    mask = (x / (1.0 + 0.16 * y)) ** 2 + y**2 < 1.0
    color = puffy(mask, (255, 250, 232), (246, 206, 150), 34 * SCALE)
    for spot_x, spot_y, radius in ((-0.42, 0.3, 0.17), (0.34, -0.3, 0.14), (0.42, 0.42, 0.2), (-0.1, 0.68, 0.12), (-0.2, -0.55, 0.1)):
        spot = np.clip((radius - np.hypot(x - spot_x, (y - spot_y) * 1.2)) * 14, 0, 1)[..., None] * 0.75
        color = color * (1 - spot) + np.array((226, 142, 84)) * spot
    return sticker(mask, color)


def curve(points: list) -> list:
    """Uzavřená hladká křivka, která prochází všemi body."""
    count = len(points)
    smooth = []
    for i in range(count):
        a, b, c, d = (np.array(points[(i + k) % count], float) for k in (-1, 0, 1, 2))
        for t in np.linspace(0, 1, 24, endpoint=False):
            smooth.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t**2 + (3 * b - a - 3 * c + d) * t**3)))
    return smooth


def filled(size: tuple, points: list) -> np.ndarray:
    paper = Image.new("L", size)
    ImageDraw.Draw(paper).polygon(points, fill=255)
    return np.array(paper) > 127


def butterfly_wing() -> Image.Image:
    """Pravá křídla, kořen je uprostřed levého okraje. Levá jsou ve hře zrcadlově."""
    k, size = 8, (110 * 8, 150 * 8)
    parts = (
        (curve([(0, 84), (14, 78), (52, 80), (78, 100), (72, 130), (46, 142), (22, 120)]), (255, 190, 60), (240, 110, 30)),
        (curve([(0, 80), (12, 46), (44, 14), (84, 6), (102, 22), (92, 58), (58, 82), (20, 86)]), (255, 214, 84), (246, 118, 28)),
    )
    wing = Image.new("RGBA", size)
    for points, top, bottom in parts:
        mask = filled(size, [(x * k, y * k) for x, y in points])
        depth = ndimage.distance_transform_edt(mask)
        color = puffy(mask, top, bottom, 10 * k)
        y, x = np.mgrid[0:size[1], 0:size[0]] / k
        # Tmavý lem je širší na konci křídla a jsou v něm světlé tečky.
        border = depth < (3.0 + 8.0 * np.clip((x - 30) / 60, 0, 1)) * k
        angle = np.arctan2(y - 82, x)
        veins = (np.abs((angle * 4.2) % 1.0 - 0.5) * np.hypot(x, y - 82) < 1.6) & (x > 26)
        color[border | veins] = INK
        beads = (np.abs((angle * 6.5) % 1.0 - 0.5) < 0.2) & (np.abs(depth / k - 5.0) < 1.9) & (x > 56)
        color[beads] = CREAM
        wing.alpha_composite(layer(grown(mask, 0.0), color))
    return wing.resize((size[0] // k, size[1] // k), Image.LANCZOS)


def butterfly_body() -> Image.Image:
    k = 8
    paper = Image.new("RGBA", (60 * k, 110 * k))
    draw = ImageDraw.Draw(paper)
    for side in (-1, 1):
        feeler = [((30 + side * (2 + 17 * t**1.4)) * k, (36 - 27 * t) * k) for t in np.linspace(0, 1, 30)]
        draw.line(feeler, fill=INK, width=2 * k, joint="curve")
        x, y = feeler[-1]
        draw.ellipse((x - 2.6 * k, y - 2.6 * k, x + 2.6 * k, y + 2.6 * k), fill=INK)
    for x, y, wide, high in ((30, 82, 5.0, 24), (30, 56, 6.5, 13), (30, 40, 7.0, 7.0)):
        draw.ellipse(((x - wide) * k, (y - high) * k, (x + wide) * k, (y + high) * k), fill=INK)
        draw.ellipse(((x - wide * 0.55) * k, (y - high * 0.75) * k, (x + wide * 0.1) * k, (y + high * 0.4) * k), fill=(134, 84, 48))
    return paper.resize((60, 110), Image.LANCZOS)


def main() -> None:
    pictures = {f"ui/{name}": (letter(*look), f"písmeno „{look[0]}“ v nadpisu".replace("ı", "i")) for name, look in LETTERS.items()}
    pictures["ui/title_egg"] = (egg(), "vajíčko místo tečky nad i v nadpisu")
    pictures["animals/butterfly_wing"] = (butterfly_wing(), "pravá křídla motýlka")
    pictures["animals/butterfly_body"] = (butterfly_body(), "tělo motýlka s tykadly")
    catalog_file = ASSETS / "catalog.json"
    catalog = json.loads(catalog_file.read_text())
    for name, (picture, description) in pictures.items():
        if name.startswith("ui/"):
            picture = picture.resize((picture.width // SCALE, picture.height // SCALE), Image.LANCZOS)
            picture = picture.crop(picture.getbbox())
        picture.save(ASSETS / f"{name}.png", optimize=True)
        catalog[f"{name}.png"] = {
            "description": description, "origin": "vyrobeno pro hru, písmena podle písma Baloo 2" if "písmeno" in description else "vyrobeno pro hru",
            "tool": "tools/make_title.py", "license": "vlastní", "date": "2026-12-29", "size": list(picture.size)}
        print(name, picture.size)
    catalog_file.write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + "\n")


if __name__ == "__main__":
    main()
