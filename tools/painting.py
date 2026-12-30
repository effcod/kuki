"""Malování předmětů ve stylu obrázků zadavatele: tmavý obrys, měkké stíny, světlo zleva shora.

Používají ho make_wolf_props.py a make_bear_props.py. Souřadnice jsou v bodech hotového obrázku,
kreslí se SCALE× větší a zmenší se až na konci.
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

from prepare_pictures import SOURCE, spread_edge_color, without_light_edge

OUTPUT = Path(__file__).resolve().parent.parent / "assets"
SCALE = 4
INK = (46, 28, 18)
LIGHT = np.array([-0.45, -0.68, 0.58])
SHEET = SOURCE / "uploaded/forest_big.png"
# Kde leží předlohy na listu forest_big.png, čtyřikrát zvětšené.
CUTS = {
    "hollow_tree": (0, 0, 1600, 1968),
    "oak": (1600, 0, 3144, 1632),
    "stump": (0, 1968, 752, 3088),
    "nest": (752, 1968, 1792, 2640),
    "log": (1792, 1968, 2888, 2616),
    "leaves": (752, 2640, 1528, 2928),
    "acorns": (1528, 2640, 2216, 2960),
}


def canvas(size: tuple[int, int]) -> Image.Image:
    return Image.new("RGBA", (size[0] * SCALE, size[1] * SCALE), (*INK, 0))


def small(picture: Image.Image) -> Image.Image:
    """Hotový obrázek ve výsledné velikosti."""
    return picture.resize((picture.width // SCALE, picture.height // SCALE), Image.LANCZOS)


def curve(points: list, closed: bool = False, steps: int = 14) -> np.ndarray:
    """Hladká křivka, která projde všemi body."""
    dots = np.array(points, float)
    count = len(dots)
    ends = dots[np.arange(-1, count + 2) % count] if closed else np.vstack([dots[:1], dots, dots[-1:]])
    t = np.linspace(0, 1, steps, endpoint=False)[:, None]
    parts = []
    for a, b, c, d in zip(ends, ends[1:], ends[2:], ends[3:]):
        parts.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t**2 + (3 * b - a - 3 * c + d) * t**3))
    return np.vstack(parts if closed else [*parts, dots[-1:]])


def filled(size: tuple[int, int], points, smooth: bool = True) -> np.ndarray:
    """Plocha uvnitř obrysu."""
    mask = Image.new("L", (size[0] * SCALE, size[1] * SCALE), 0)
    outline = curve(points, closed=True) if smooth else np.array(points, float)
    ImageDraw.Draw(mask).polygon([(x * SCALE, y * SCALE) for x, y in outline], fill=255)
    return np.array(mask) > 127


def oval(size: tuple[int, int], x: float, y: float, rx: float, ry: float, turn: float = 0.0) -> np.ndarray:
    angles = np.linspace(0, 2 * np.pi, 90, endpoint=False)
    ax, ay = np.cos(angles) * rx, np.sin(angles) * ry
    c, s = np.cos(turn), np.sin(turn)
    return filled(size, np.stack([x + ax * c - ay * s, y + ax * s + ay * c], 1), smooth=False)


def band(size: tuple[int, int], points, widths) -> np.ndarray:
    """Pruh podél křivky, který se plynule zužuje. widths jsou tloušťky v bodech křivky."""
    line = curve(points, steps=60)
    wide = np.interp(np.linspace(0, 1, len(line)), np.linspace(0, 1, len(widths)), widths)
    mask = Image.new("L", (size[0] * SCALE, size[1] * SCALE), 0)
    draw = ImageDraw.Draw(mask)
    for (x, y), width in zip(line * SCALE, wide * SCALE / 2):
        draw.ellipse([x - width, y - width, x + width, y + width], fill=255)
    return np.array(mask) > 127


def grain(shape: tuple[int, int], long: float, across: float, turn: float, seed: int) -> np.ndarray:
    """Šmouhy štětce od -1 do 1, protažené směrem turn (ve stupních)."""
    side = int(np.hypot(*shape)) + 8 if turn else max(shape) + 8
    noise = np.random.default_rng(seed).normal(size=(side, side))
    noise = ndimage.gaussian_filter(noise, (across * SCALE, long * SCALE))
    noise = ndimage.rotate(noise, -turn, reshape=False, order=1, mode="reflect") if turn else noise
    top, left = (side - shape[0]) // 2, (side - shape[1]) // 2
    noise = noise[top:top + shape[0], left:left + shape[1]]
    return np.clip(noise / (noise.std() * 2 + 1e-9), -1, 1)


def paint(picture: Image.Image, mask: np.ndarray, colors: list, bulge: float = 8, ink: float = 1.5,
          strokes: np.ndarray | None = None, rough: float = 0.12, seed: int = 1, shift: float = 0.0) -> None:
    """Namaluje plochu: colors od stínu po světlo, bulge jak daleko od kraje se plocha zakulacuje."""
    rows, columns = np.nonzero(mask)
    if not rows.size:
        return
    # Počítá se jen kousek kolem plochy, celé plátno by trvalo dlouho.
    gap = 2 * SCALE
    top, left = max(0, rows.min() - gap), max(0, columns.min() - gap)
    area = np.s_[top:rows.max() + gap, left:columns.max() + gap]
    mask = mask[area]
    strokes = strokes[area] if strokes is not None else None
    deep = ndimage.distance_transform_edt(np.pad(mask, 1))[1:-1, 1:-1] / SCALE
    near = np.clip(deep / bulge, 0, 1)
    height = ndimage.gaussian_filter(np.sqrt(1 - (1 - near) ** 2) * bulge, SCALE * 0.8)
    down, right = np.gradient(height, 1 / SCALE)
    length = np.sqrt(down**2 + right**2 + 1)
    light = (-right * LIGHT[0] - down * LIGHT[1] + LIGHT[2]) / length
    light = 0.12 + 0.72 * light + shift
    light = light + rough * (strokes if strokes is not None else grain(mask.shape, 5, 2, 20, seed))
    # Zčásti schodovité tóny, jako když se barva nanáší po vrstvách.
    steps = len(colors) * 1.6
    light = np.clip(0.55 * light + 0.45 * np.round(light * steps) / steps, 0, 1)
    ramp = np.array(colors, float)
    place = np.linspace(0, 1, len(ramp))
    color = np.stack([np.interp(light, place, ramp[:, i]) for i in range(3)], -1)
    color = ndimage.gaussian_filter(color, (SCALE * 0.35, SCALE * 0.35, 0))
    # Obrys má živou tloušťku jako tah perem.
    line = ink * (1 + 0.3 * grain(mask.shape, 6, 6, 0, seed + 50))
    edge = np.clip((line - deep) * SCALE * 0.7 + 0.5, 0, 1)[..., None] if ink else 0.0
    color = color * (1 - edge) + np.array(INK) * edge
    layer = np.dstack([color, mask * 255.0]).clip(0, 255).astype("uint8")
    picture.alpha_composite(Image.fromarray(layer), (int(left), int(top)))


def stroke(picture: Image.Image, points, width: float, color: tuple, clip: np.ndarray | None = None) -> None:
    """Tah štětcem se ztenčenými konci."""
    size = (picture.width // SCALE, picture.height // SCALE)
    mask = band(size, points, [width * 0.25, width, width, width * 0.25])
    if clip is not None:
        mask &= clip
    alpha = color[3] if len(color) > 3 else 255
    layer = Image.new("RGBA", picture.size, (*color[:3], 0))
    layer.putalpha(Image.fromarray((mask * float(alpha)).astype("uint8")))
    picture.alpha_composite(layer)


def glow(picture: Image.Image, mask: np.ndarray, color: tuple, blur: float) -> None:
    """Měkká skvrna, jen uvnitř toho, co už je namalované."""
    soft = ndimage.gaussian_filter(mask.astype(float), blur * SCALE) * color[3]
    pixels = np.array(picture).astype(float)
    share = (soft / 255)[..., None]
    pixels[..., :3] = pixels[..., :3] * (1 - share) + np.array(color[:3]) * share
    picture.paste(Image.fromarray(pixels.clip(0, 255).astype("uint8")))


def cut_out(name: str, holes: bool = True) -> Image.Image:
    """Předloha z listu bez bílého pozadí. holes smaže i bílá místa uzavřená uvnitř kresby."""
    picture = Image.open(SHEET).convert("RGBA").crop(CUTS[name])
    if holes:
        pixels = np.array(picture)
        white = pixels[..., :3].min(-1) > 246
        spots, count = ndimage.label(white)
        sizes = ndimage.sum(white, spots, np.arange(count + 1))
        pixels[(sizes > 60)[spots] & white, 3] = 0
        picture = Image.fromarray(pixels)
    return without_light_edge(picture, white=236, ink=40)


def part_of(picture: Image.Image, outline: list, smooth: bool = True, blur: float = 1.0) -> Image.Image:
    """Kus obrázku uvnitř obrysu, oříznutý. Body obrysu jsou v bodech obrázku."""
    mask = Image.new("L", picture.size, 0)
    points = curve(outline, closed=True) if smooth else outline
    ImageDraw.Draw(mask).polygon([tuple(p) for p in points], fill=255)
    alpha = np.minimum(np.array(mask.filter(ImageFilter.GaussianBlur(blur))), np.array(picture.getchannel("A")))
    part = picture.copy()
    part.putalpha(Image.fromarray(alpha))
    return part.crop(part.getbbox())


def blended(picture: Image.Image, mask: np.ndarray, soft: float = 2.0) -> Image.Image:
    """Zamaluje místo barvami z okolí, plynule jako rozpitá barva."""
    pixels = np.array(picture).astype(float)
    known = (~mask & (pixels[..., 3] > 250)).astype(float)
    color, weight = np.zeros(pixels.shape[:2] + (3,)), np.zeros(pixels.shape[:2])
    # Od nejbližšího okolí po široké, bližší barvy mají přednost.
    for reach in (4, 9, 20, 45):
        share = ndimage.gaussian_filter(known, reach)
        rest = (1 - weight) * np.clip(share * 6, 0, 1)
        near = ndimage.gaussian_filter(pixels[..., :3] * known[..., None], (reach, reach, 0))
        color += near / np.maximum(share, 1e-6)[..., None] * rest[..., None]
        weight += rest
    color /= np.maximum(weight, 1e-6)[..., None]
    edge = ndimage.gaussian_filter(mask.astype(float), soft)[..., None]
    edge = np.where(mask[..., None], np.maximum(edge, 0.999), edge)
    pixels[..., :3] = pixels[..., :3] * (1 - edge) + color * edge
    return Image.fromarray(pixels.clip(0, 255).astype("uint8"))


def scaled_to(picture: Image.Image, width: float) -> Image.Image:
    return picture.resize((round(width), round(picture.height * width / picture.width)), Image.LANCZOS)


def save_all(pictures: dict[str, tuple], tool: str) -> None:
    """Uloží obrázky a zapíše je do katalogu. pictures: jméno → obrázek, popis, původ, čím vznikl."""
    file = OUTPUT / "catalog.json"
    catalog = json.loads(file.read_text()) if file.exists() else {}
    for name, (picture, description, origin, used) in pictures.items():
        target = OUTPUT / f"{name}.png"
        target.parent.mkdir(parents=True, exist_ok=True)
        spread_edge_color(picture).save(target)
        old = catalog.get(f"{name}.png", {})
        catalog[f"{name}.png"] = {"description": description, "origin": origin, "tool": f"{used}{tool}",
                                  "license": "vlastní", "date": old.get("date", "2026-12-30"),
                                  "size": list(picture.size)}
    file.write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + "\n")
    print(f"Hotovo, {len(pictures)} obrázků.")
