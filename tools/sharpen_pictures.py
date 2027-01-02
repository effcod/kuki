#!/usr/bin/env python3
"""Dosadí do hry ostřejší obrázky, 2,5krát až 3krát větší než ty z tools/prepare_pictures.py a make_story_props.py.

Zvětšené předlohy jsou v tools/pictures/sharp. Vznikly z malých obrázků nástrojem Real-ESRGAN (x4plus_anime_6B)
a zmenšením na velikost, která ve hře ještě něco přidá. Když se malý obrázek změní, zvětšit se musí znovu.
Pouští se až po skriptech, které malé obrázky vyrábějí, jinak by je přepsaly.

Použití: .venv/bin/python tools/sharpen_pictures.py
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

from prepare_pictures import without_light_edge

ROOT = Path(__file__).resolve().parent.parent
ASSETS, SHARP = ROOT / "assets", ROOT / "tools/pictures/sharp"
# U paty mají na předloze šedou trávu, na louce musí být zelená. Číslo je výška, od které dolů se barví.
GREY_GRASS = {"hollow_tree": 0.62, "lantern": 0.62, "mailbox": 0.62}
# Od jaké světlosti je na kraji rostlin zbytek papíru. Světlejší než listy a květy na jejich kraji.
PAPER = 150
ENLARGED = "zvětšeno Real-ESRGAN (BSD-3), tools/sharpen_pictures.py"
DATE = "2026-12-30"
# Skla na obrázku lucerny: vlevo, nahoře, vpravo a dole v bodech.
LANTERN_GLASS = (267, 140, 345, 213)


def without_paper(rgb: np.ndarray, alpha: np.ndarray, is_light: bool) -> tuple[np.ndarray, np.ndarray]:
    """Obrys v předloze je tmavý, všechno světlé hned za ním je zbytek papíru."""
    edge = ndimage.distance_transform_edt(alpha > 0.5) < 5.5
    paper = edge & (rgb.min(-1) > 0.40) & (rgb.max(-1) - rgb.min(-1) < 0.30) & (not is_light)
    nearest = ndimage.distance_transform_edt(paper | (alpha < 0.5), return_distances=False, return_indices=True)
    inner = rgb[nearest[0], nearest[1]]
    rgb = np.where(paper[..., None], inner * 0.8, rgb)
    alpha = np.clip((ndimage.gaussian_filter(alpha, 0.9) - 0.55) / 0.4, 0, 1) * np.clip(alpha * 3, 0, 1)
    return np.where((alpha < 0.02)[..., None], inner, rgb), alpha


def with_green_grass(rgb: np.ndarray, below: float) -> np.ndarray:
    down = np.linspace(0, 1, rgb.shape[0])[:, None]
    red, green, blue = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    most, least = rgb.max(-1), rgb.min(-1)
    share = np.clip((0.34 - (most - least) / np.maximum(most, 0.01)) / 0.10, 0, 1)
    share = share * np.clip((most - 0.20) / 0.12, 0, 1) * (down > below)
    share = share * np.clip((green - red + 0.005) / 0.02, 0, 1) * np.clip((green - blue) / 0.02, 0, 1)
    meadow = np.clip(rgb.mean(-1)[..., None] * np.array([0.80, 1.22, 0.42]), 0, 1)
    return rgb * (1 - share[..., None]) + meadow * share[..., None]


def sharpened(name: str) -> Image.Image:
    pixels = np.asarray(Image.open(SHARP / f"{name}.png").convert("RGBA"), float) / 255
    rgb, alpha = pixels[..., :3], pixels[..., 3]
    folder, what = name.split("/")
    if folder == "scenery":
        rgb, alpha = without_paper(rgb, alpha, what == "mailbox")
    if what in GREY_GRASS:
        rgb = with_green_grass(rgb, GREY_GRASS[what])
    picture = Image.fromarray((np.dstack([rgb, alpha]) * 255 + 0.5).astype("uint8"))
    return without_light_edge(picture, PAPER) if folder == "plants" else picture


def dark_lantern(lantern: Image.Image) -> Image.Image:
    """Zhasnutá lucerna: skla na obrázku lucerny svítí, tady jsou šedomodrá."""
    pixels = np.array(lantern).astype(float)
    red, green, blue = pixels[..., 0], pixels[..., 1], pixels[..., 2]
    left, top, right, bottom = LANTERN_GLASS
    glass = np.clip(((red + green) / 2 - 120) / 60, 0, 1)
    area = np.zeros(glass.shape)
    area[top:bottom, left:right] = 1
    glass = (glass * area)[..., None]
    bright = np.clip((0.3 * red + 0.45 * green + 0.25 * blue - 120) / 120, 0, 1)[..., None]
    unlit = np.array([72.0, 88.0, 98.0]) + bright * np.array([62.0, 66.0, 64.0])
    # Rámečky kolem skel osvětluje plamen, bez něj jsou hnědé jako stříška.
    warm = (np.clip((red - blue - 60) / 60, 0, 1) * area)[..., None]
    pixels[..., :3] = pixels[..., :3] * (1 - 0.35 * warm)
    pixels[..., :3] = pixels[..., :3] * (1 - glass) + unlit * glass
    return Image.fromarray(pixels.clip(0, 255).astype("uint8"))


def main() -> None:
    catalog_file = ASSETS / "catalog.json"
    catalog = json.loads(catalog_file.read_text())
    names = sorted(str(file.relative_to(SHARP).with_suffix("")) for file in SHARP.rglob("*.png"))
    for name in names:
        picture = sharpened(name)
        picture.save(ASSETS / f"{name}.png")
        entry = catalog[f"{name}.png"]
        made = entry["tool"].split(", " + ENLARGED)[0]
        entry |= {"tool": f"{made}, {ENLARGED}", "date": DATE, "size": list(picture.size)}
    dark = dark_lantern(Image.open(ASSETS / "scenery/lantern.png").convert("RGBA"))
    dark.save(ASSETS / "scenery/lantern_dark.png")
    catalog["scenery/lantern_dark.png"] = {
        "description": "zhasnutá lucerna na větvi", "origin": "úprava obrázku scenery/lantern.png",
        "tool": "tools/sharpen_pictures.py", "license": "vlastní", "date": DATE, "size": list(dark.size)}
    catalog_file.write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + "\n")
    print(f"Hotovo, {len(names) + 1} obrázků.")


if __name__ == "__main__":
    main()
