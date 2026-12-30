#!/usr/bin/env python3
"""Vyrobí věci k veverčinu úkolu: dřívko, prkénko, otevřený pařez, jeho víko a zvuk klepání.
Patří sem i zhasnutá lucerna na louku.

Použití: .venv/bin/python tools/make_story_props.py
"""
import json
import wave
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ASSETS = Path(__file__).resolve().parent.parent / "assets"
SCALE = 4
INK = (62, 34, 20, 255)
# Řezná plocha na obrázku pařezu: střed a poloosy v bodech.
TOP, TOP_RADII = (83.0, 22.5), (38.0, 17.0)
RATE = 44100
# Skla na obrázku lucerny: vlevo, nahoře, vpravo a dole v bodech.
LANTERN_GLASS = (107, 56, 138, 85)


def canvas(width: int, height: int) -> Image.Image:
    return Image.new("RGBA", (width * SCALE, height * SCALE))


def finish(picture: Image.Image) -> Image.Image:
    small = picture.resize((picture.width // SCALE, picture.height // SCALE), Image.LANCZOS)
    return small.crop(small.getbbox())


def scaled(points: list) -> list:
    return [(x * SCALE, y * SCALE) for x, y in points]


def limb(draw: ImageDraw.ImageDraw, points: list, widths: list, color: tuple, grow: float = 0.0) -> None:
    """Větev jako řada kruhů, která se plynule zužuje."""
    for (a, b), (wide, thin) in zip(zip(points, points[1:]), zip(widths, widths[1:])):
        for t in np.linspace(0, 1, 160):
            x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
            r = (wide + (thin - wide) * t) / 2 + grow
            draw.ellipse([(x - r) * SCALE, (y - r) * SCALE, (x + r) * SCALE, (y + r) * SCALE], fill=color)


def stick() -> Image.Image:
    picture = canvas(230, 110)
    draw = ImageDraw.Draw(picture)
    limbs = [([(18, 84), (70, 70), (130, 62), (212, 36)], [21, 19, 17, 11]),
             ([(128, 62), (146, 36), (152, 18)], [14, 10, 7]), ([(74, 70), (92, 88)], [12, 8])]
    for color, grow, shift in ((INK, 2.6, 0), ((126, 78, 44, 255), 0, 0), ((166, 110, 64, 255), -3.2, -2)):
        for points, widths in limbs:
            limb(draw, [(x, y + shift) for x, y in points], widths, color, grow)
    for line in ([(34, 78), (66, 69)], [(82, 68), (116, 62)], [(146, 55), (178, 45)]):
        draw.line(scaled(line), fill=(206, 152, 98, 255), width=2 * SCALE)
    draw.ellipse([9 * SCALE, 74 * SCALE, 25 * SCALE, 95 * SCALE], fill=(222, 178, 120, 255), outline=INK, width=2 * SCALE)
    draw.ellipse([14 * SCALE, 80 * SCALE, 20 * SCALE, 89 * SCALE], outline=(160, 108, 62, 255), width=SCALE)
    leaf = scaled([(152, 19), (160, 8), (174, 5), (188, 10), (180, 20), (166, 24)])
    draw.polygon(leaf, fill=(132, 178, 62, 255))
    draw.line(leaf + leaf[:2], fill=INK, width=2 * SCALE, joint="curve")
    draw.line(scaled([(154, 18), (180, 12)]), fill=(84, 126, 40, 255), width=SCALE)
    return finish(picture)


def board() -> Image.Image:
    """Prkénko před dutinu, stlučené z dřívka."""
    picture = canvas(220, 80)
    draw = ImageDraw.Draw(picture)
    for x in (44, 176):
        limb(draw, [(x, 8), (x + 2, 72)], [15, 15], INK, 2.4)
        limb(draw, [(x, 8), (x + 2, 72)], [15, 15], (132, 84, 48, 255))
    for y, tilt in ((26, -3), (52, 2)):
        points = scaled([(8, y - 10), (120, y - 12 + tilt), (212, y - 9 + tilt), (214, y + 10 + tilt), (110, y + 11), (6, y + 10)])
        draw.polygon(points, fill=(196, 142, 86, 255))
        draw.line(points + points[:2], fill=INK, width=3 * SCALE, joint="curve")
        draw.line(scaled([(16, y - 5), (204, y - 5 + tilt)]), fill=(228, 182, 124, 255), width=2 * SCALE)
        for start, end in ((22, 88), (104, 150), (164, 200)):
            draw.line(scaled([(start, y + 3), (end, y + 3 + tilt / 2)]), fill=(150, 100, 58, 255), width=SCALE)
    for x in (44, 176):
        for y in (26, 52):
            draw.ellipse([(x - 4) * SCALE, (y - 4) * SCALE, (x + 4) * SCALE, (y + 4) * SCALE], fill=(110, 68, 38, 255), outline=INK, width=SCALE)
    return finish(picture)


def ellipse_mask(size: tuple, center: tuple, radii: tuple, blur: float) -> Image.Image:
    mask = Image.new("L", size, 0)
    (x, y), (a, b) = center, radii
    ImageDraw.Draw(mask).ellipse([(x - a) * SCALE, (y - b) * SCALE, (x + a) * SCALE, (y + b) * SCALE], fill=255)
    return mask.filter(ImageFilter.GaussianBlur(blur))


def stump_and_lid() -> tuple[Image.Image, Image.Image]:
    """Z obrázku zavřeného pařezu vyřízne víko a pod ním namaluje dutinu."""
    closed = Image.open(ASSETS / "scenery/stump.png").convert("RGBA")
    big = closed.resize((closed.width * SCALE, closed.height * SCALE), Image.LANCZOS)
    (x, y), (a, b) = TOP, TOP_RADII
    opened = big.copy()
    opened.paste(INK, mask=ellipse_mask(big.size, TOP, (a - 1, b - 1), 1.5))
    # Zadní stěna dutiny je nahoře světlejší, dno se ztrácí ve tmě.
    rows = np.clip((np.arange(big.height) / SCALE - (y - b)) / (2 * b), 0, 1)[:, None, None]
    wall = np.array([134, 86, 50]) * (1 - rows) ** 1.3 + np.array([34, 20, 14])
    inside = Image.fromarray(np.broadcast_to(wall, (big.height, big.width, 3)).clip(0, 255).astype("uint8"))
    opened.paste(inside, mask=ellipse_mask(big.size, TOP, (a - 3, b - 3), 1.5))

    thick = 7
    lid = Image.new("RGBA", (big.width, big.height + thick * SCALE))
    for color, grow in ((INK, 1.6), ((126, 78, 44, 255), 0.0)):
        for down in np.linspace(0, thick, thick * SCALE):
            lid.paste(color, mask=ellipse_mask(lid.size, (x, y + down), (a + grow, b + grow), 1.0))
    top = Image.new("RGBA", lid.size)
    top.paste(big)
    lid.paste(top, mask=ellipse_mask(lid.size, TOP, (a - 0.5, b - 0.5), 1.5))
    return finish(opened), finish(lid)


def dark_lantern() -> Image.Image:
    """Zhasnutá lucerna: skla na obrázku lucerny svítí, tady jsou šedomodrá."""
    pixels = np.array(Image.open(ASSETS / "scenery/lantern.png").convert("RGBA")).astype(float)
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


def knock() -> np.ndarray:
    """Dvakrát zaťukat na duté dřevo."""
    t = np.arange(int(RATE * 0.2)) / RATE
    tones = ((210, 26, 1.0), (437, 40, 0.5), (820, 70, 0.25))
    hit = sum(np.sin(2 * np.pi * f * t) * np.exp(-t * fade) * loud for f, fade, loud in tones)
    hit += np.random.default_rng(5).normal(0, 0.5, t.size) * np.exp(-t * 400)
    return np.concatenate([hit, hit * 0.85, np.zeros(RATE // 20)])


def main() -> None:
    opened, lid = stump_and_lid()
    pictures = {
        "scenery/stick": (stick(), "dřívko, které kuřátko nosí veverce", "vyrobeno pro hru"),
        "scenery/board": (board(), "prkénko před dutinou, zastaví oříšky", "vyrobeno pro hru"),
        "scenery/stump_open": (opened, "otevřený pařez, uvnitř byl srp", "úprava obrázku scenery/stump.png"),
        "scenery/stump_lid": (lid, "víko pařezu", "úprava obrázku scenery/stump.png"),
        "scenery/lantern_dark": (dark_lantern(), "zhasnutá lucerna na větvi", "úprava obrázku scenery/lantern.png"),
    }
    catalog_file = ASSETS / "catalog.json"
    catalog = json.loads(catalog_file.read_text())
    entry = {"tool": "tools/make_story_props.py", "license": "vlastní", "date": "2026-12-29"}
    newer = {"scenery/lantern_dark": {"date": "2026-12-30"}}
    for name, (picture, description, origin) in pictures.items():
        picture.save(ASSETS / f"{name}.png")
        catalog[f"{name}.png"] = {"description": description, "origin": origin, **entry, **newer.get(name, {}),
                                  "size": list(picture.size)}
    sound = knock()
    with wave.open(str(ASSETS / "sounds/meadow/knock.wav"), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes((sound / np.abs(sound).max() * 0.8 * 32767).astype("<i2").tobytes())
    catalog["sounds/meadow/knock.wav"] = {
        "description": "duté zaťukání na pařez", "origin": "vyrobeno pro hru", **entry,
        "size": [round(len(sound) / RATE, 2)]}
    catalog_file.write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + "\n")
    print(f"Hotovo, {len(pictures)} obrázky a zvuk.")


if __name__ == "__main__":
    main()
