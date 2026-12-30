#!/usr/bin/env python3
"""Vyrobí věci do lesa v levelu 3: keř s pruty, houští, tmavý smrk a medvědí stopy.

Keř a houští jsou složené z koruny dubu a kapradí zadavatele.
Použití: .venv/bin/python tools/make_forest_props.py [složka s obrázky, obvykle ../kuratka]
"""
import json
import math

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from prepare_pictures import ASSETS, TOOL, spread_edge_color

OAK = "prepared/environment/trees/oak.png"
SCALE = 4
BARK, BARK_LIGHT, INK = (122, 80, 46, 255), (170, 120, 74, 255), (58, 38, 22, 255)


def crown() -> Image.Image:
    """Listí dubu bez kmene a větví."""
    picture = Image.open(ASSETS / "scenery/oak.png").convert("RGBA")
    pixels = np.array(picture).astype(int)
    red, green, blue = pixels[..., 0], pixels[..., 1], pixels[..., 2]
    height, width = green.shape
    leaf = (green > red + 6) & (green > blue) & (pixels[..., 3] > 60)
    leaf[int(height * 0.68):] = False
    # Zacelí obrysy a žíly v listí, tenké zbytky u větví naopak zmizí.
    mask = Image.fromarray((leaf * 255).astype("uint8"))
    mask = mask.filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.MinFilter(13)).filter(ImageFilter.MaxFilter(9))
    alpha = np.minimum(np.array(mask.filter(ImageFilter.GaussianBlur(0.8))), pixels[..., 3])
    pixels[..., 3] = alpha
    cut = Image.fromarray(pixels.astype("uint8"))
    return cut.crop(cut.getbbox())


def faded_foot(picture: Image.Image) -> Image.Image:
    """Spodek se plynule ztratí v trávě."""
    pixels = np.array(picture).astype(float)
    up = 1 - np.arange(pixels.shape[0])[:, None] / pixels.shape[0]
    pixels[..., 3] *= np.clip(up / 0.07, 0, 1)
    return Image.fromarray(pixels.astype("uint8"))


def tinted(picture: Image.Image, tint: tuple[float, float, float]) -> Image.Image:
    pixels = np.array(picture).astype(float)
    pixels[..., :3] *= tint
    return Image.fromarray(pixels.clip(0, 255).astype("uint8"))


def leaves(canvas: Image.Image, crown_picture: Image.Image, spots: list) -> None:
    """Chomáče listí: střed, šířka, zrcadlení a odstín, odzadu dopředu."""
    for x, y, width, flip, tint in spots:
        part = crown_picture.resize((width, round(crown_picture.height * width / crown_picture.width)), Image.LANCZOS)
        if flip:
            part = part.transpose(Image.FLIP_LEFT_RIGHT)
        canvas.alpha_composite(tinted(part, tint), (int(x - part.width / 2), int(y - part.height / 2)))


def sticks(size: tuple[int, int], rods: list) -> Image.Image:
    """Rovné pruty, které z keře trčí: pata, špička a tloušťka."""
    big = Image.new("RGBA", (size[0] * SCALE, size[1] * SCALE), (*BARK[:3], 0))
    draw = ImageDraw.Draw(big)
    for (ax, ay), (bx, by), thick in rods:
        for extra, color, shift in ((3.2, INK, 0), (0, BARK, 0), (-thick * 0.6, BARK_LIGHT, -thick * 0.18)):
            line = [((ax + shift) * SCALE, ay * SCALE), ((bx + shift) * SCALE, by * SCALE)]
            draw.line(line, fill=color, width=max(1, round((thick + extra) * SCALE)))
            if shift == 0:
                radius = (thick + extra) / 2 * SCALE
                draw.ellipse([line[1][0] - radius, line[1][1] - radius, line[1][0] + radius, line[1][1] + radius], fill=color)
    return big.resize(size, Image.LANCZOS)


def bush(cut: bool = False) -> Image.Image:
    """Keř s pruty. Uříznutý nemá ten nejdelší uprostřed."""
    size = (340, 330)
    canvas = Image.new("RGBA", size, (90, 140, 60, 0))
    rods = [((150, 240), (92, 40), 5), ((190, 240), (248, 52), 5), ((130, 240), (48, 92), 4), ((215, 240), (296, 104), 4)]
    if not cut:
        rods.append(((172, 240), (176, 10), 7))
    canvas.alpha_composite(sticks(size, rods))
    green = crown()
    light, middle = (1.16, 1.12, 0.92), (1.02, 1.03, 0.9)
    leaves(canvas, green, [(105, 190, 190, False, middle), (240, 192, 190, True, middle), (170, 160, 190, True, light),
                           (100, 246, 190, True, middle), (245, 246, 185, False, middle), (172, 238, 230, False, light)])
    return faded_foot(canvas.crop(canvas.getbbox()))


def thicket() -> Image.Image:
    """Široké tmavé houští s dírou dole uprostřed, kam se vejde kuřátko."""
    size = (600, 380)
    canvas = Image.new("RGBA", size, (50, 80, 40, 0))
    green = crown()
    back, front = (0.62, 0.74, 0.62), (0.8, 0.9, 0.72)
    leaves(canvas, green, [(130, 150, 250, False, back), (300, 120, 300, True, back), (470, 150, 250, True, back),
                           (210, 190, 260, True, back), (390, 190, 260, False, back)])
    hole = Image.new("RGBA", size, (16, 26, 14, 0))
    ImageDraw.Draw(hole).ellipse([218, 185, 382, 400], fill=(16, 26, 14, 235))
    canvas.alpha_composite(hole.filter(ImageFilter.GaussianBlur(9)))
    canvas.alpha_composite(sticks(size, [((205, 350), (330, 178), 5), ((395, 352), (268, 186), 5), ((186, 300), (250, 172), 4)]))
    leaves(canvas, green, [(110, 280, 230, True, front), (490, 280, 230, False, front), (200, 190, 170, False, front),
                           (400, 188, 175, True, front), (300, 158, 190, False, front)])
    fern = Image.open(ASSETS / "plants/fern.png").convert("RGBA")
    for x, width in ((186, 120), (420, 125)):
        part = fern.resize((width, round(fern.height * width / fern.width)), Image.LANCZOS)
        canvas.alpha_composite(tinted(part, front), (x - width // 2, 352 - part.height))
    return faded_foot(canvas.crop(canvas.getbbox()))


def dark_spruce() -> Image.Image:
    return tinted(Image.open(ASSETS / "scenery/spruce.png").convert("RGBA"), (0.42, 0.52, 0.58))


def paw_prints() -> Image.Image:
    """Medvědí stopy jdoucí zleva doprava, v pohledu kamery."""
    width, height = 420, 150
    big = Image.new("RGBA", (width * SCALE, height * SCALE), (62, 42, 26, 0))
    draw = ImageDraw.Draw(big)

    def oval(x: float, y: float, rx: float, ry: float, color: tuple) -> None:
        draw.ellipse([(x - rx) * SCALE, (y - ry) * SCALE, (x + rx) * SCALE, (y + ry) * SCALE], fill=color)

    for x, y in ((50, 98), (150, 48), (255, 100), (355, 50)):
        for grow, color in ((3, (112, 80, 50, 120)), (0, (62, 42, 26, 215))):
            oval(x, y, 21 + grow, 21 + grow, color)
            for i in range(5):
                angle = math.radians(-64 + 32 * i)
                oval(x + math.cos(angle) * 35, y + math.sin(angle) * 30, 7.5 + grow, 6.5 + grow, color)
                oval(x + math.cos(angle) * 48, y + math.sin(angle) * 41, 3.5 + grow / 2, 2.2 + grow / 2, color)
    return big.resize((width, height), Image.LANCZOS)


def main() -> None:
    made = f"složeno z obrázku zadavatele, kuratka/{OAK}"
    tool = f"{TOOL.split(',')[0]}, složení tools/make_forest_props.py"
    pictures = {
        "scenery/bush": (bush(), "keř s rovnými pruty", made, tool),
        "scenery/bush_cut": (bush(cut=True), "keř, ze kterého kuřátko uřízlo dřívko", made, tool),
        "scenery/thicket": (thicket(), "houští s úkrytem", made, tool),
        "scenery/spruce_dark": (dark_spruce(), "smrk z tmavého lesa", "obrázek zadavatele, kuratka/prepared/environment/trees/spruce.png", tool),
        "scenery/bear_prints": (paw_prints(), "medvědí stopy", "vyrobeno pro hru", "tools/make_forest_props.py"),
    }
    catalog_file = ASSETS / "catalog.json"
    catalog = json.loads(catalog_file.read_text())
    for name, (picture, description, origin, used) in pictures.items():
        spread_edge_color(picture).save(ASSETS / f"{name}.png")
        catalog[f"{name}.png"] = {"description": description, "origin": origin, "tool": used,
                                  "license": "vlastní", "date": "2026-12-29", "size": list(picture.size)}
    catalog_file.write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + "\n")
    print(f"Hotovo, {len(pictures)} obrázků.")


if __name__ == "__main__":
    main()
