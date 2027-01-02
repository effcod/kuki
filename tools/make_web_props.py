#!/usr/bin/env python3
"""Vyrobí věci do levelu 2: vysokou trávu, hnízdo v trávě, pavučinu a žábu.

Použití: .venv/bin/python tools/make_web_props.py [složka s obrázky, obvykle ../kuratka]
"""
import json
import math

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from prepare_pictures import (ASSETS, SOURCE, TOOL, biggest_part, in_meadow_green, spread_edge_color,
                              with_soft_foot, without_light_leftovers)

SCALE = 4
FROG = "uploaded/zaba.png"
GRASS = "prepared/environment/grass_tiles/trava2_03.png"

# Poloviční pavučina: paprsky, které míří doprava víc než takhle, jsou uříznuté.
HALF_ENDS = 0.25
# Volná vlákna na řezu v dílech obrázku: odkud visí, kam až dosáhnou a jak velké je očko na konci.
LOOSE = ((0.57, 0.18, 0.66, 0.34, 0.035), (0.53, 0.33, 0.6, 0.52, 0.035), (0.505, 0.5, 0.63, 0.68, 0.04),
         (0.54, 0.7, 0.62, 0.83, 0.03))


def animal(source: str, right: int, width: int) -> Image.Image:
    """Zvíře z bílého pozadí. Bílá uvnitř obrysu (bříško, oči) zůstane."""
    picture = Image.open(SOURCE / source).convert("RGB").crop((0, 0, right, 576))
    marked = picture.copy()
    ImageDraw.floodfill(marked, (2, 2), (255, 0, 255), thresh=60)
    outside = (np.array(marked) == (255, 0, 255)).all(-1)
    alpha = Image.fromarray((~outside * 255).astype("uint8")).filter(ImageFilter.MinFilter(3))
    cut = picture.convert("RGBA")
    cut.putalpha(alpha.filter(ImageFilter.GaussianBlur(0.8)))
    cut = biggest_part(cut)
    cut = cut.crop(cut.getbbox())
    return cut.resize((width, round(cut.height * width / cut.width)), Image.LANCZOS)


def tall_grass() -> Image.Image:
    picture = without_light_leftovers(Image.open(SOURCE / GRASS).convert("RGBA"), 170)
    picture = picture.crop(picture.getbbox())
    pixels = np.array(with_soft_foot(in_meadow_green(picture))).astype(float)
    # Tmavší než louka, aby bylo na první pohled vidět, že se tudy neprojde.
    # Spodek je oblý a roztřepený, jinak by trsy vedle sebe tvořily rovné hrany.
    height, width = pixels.shape[:2]
    side = np.abs(np.linspace(-1, 1, width))
    jitter = np.convolve(np.random.default_rng(4).random(width + 2), np.ones(3) / 3, "valid") * 0.2
    up = 1 - np.arange(height)[:, None] / height
    pixels[..., 3] *= np.clip((up - 0.42 * side**2.5 - jitter) / 0.1, 0, 1)
    pixels[..., :3] *= (0.66, 0.78, 0.66)
    return Image.fromarray(pixels.astype("uint8"))


def web(torn: bool = False, half: bool = False) -> Image.Image:
    """Pavučina: paprsky ze středu a mezi nimi prověšená vlákna. Roztržená má uprostřed díru,
    z poloviční zbyla celá jen levá strana a po řezu z ní visí volná vlákna."""
    size = 320
    picture = Image.new("RGBA", (size * SCALE, size * SCALE), (255, 255, 255, 0))
    draw = ImageDraw.Draw(picture)
    random = np.random.default_rng(3)
    spokes = 14
    angles = [math.tau * (i + random.uniform(-0.18, 0.18)) / spokes for i in range(spokes)]
    ends = [size * 0.49 * random.uniform(0.86, 1.0) for _ in angles]

    def at(angle: float, out: float) -> tuple[float, float]:
        return (size / 2 + math.cos(angle) * out) * SCALE, (size / 2 + math.sin(angle) * out) * SCALE

    def is_cut(i: int) -> bool:
        return half and math.cos(angles[i]) > HALF_ENDS

    for i, (angle, end) in enumerate(zip(angles, ends)):
        if is_cut(i):
            continue
        start = end * random.uniform(0.5, 0.75) if torn else 0
        draw.line([at(angle, start), at(angle, end)], fill=(255, 255, 255, 235), width=int(1.9 * SCALE))
    for ring in np.linspace(0.12, 0.9, 9):
        for i in range(spokes):
            if torn and (ring < 0.7 or random.random() < 0.35):
                continue
            j = (i + 1) % spokes
            if is_cut(i) or is_cut(j):
                continue
            a, b = at(angles[i], ends[i] * ring), at(angles[j], ends[j] * ring)
            middle = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
            center = (size / 2 * SCALE, size / 2 * SCALE)
            dip = (middle[0] + (center[0] - middle[0]) * 0.22, middle[1] + (center[1] - middle[1]) * 0.22)
            curve = [((1 - t) ** 2 * a[0] + 2 * t * (1 - t) * dip[0] + t * t * b[0],
                      (1 - t) ** 2 * a[1] + 2 * t * (1 - t) * dip[1] + t * t * b[1]) for t in np.linspace(0, 1, 9)]
            draw.line(curve, fill=(255, 255, 255, 220), width=int(1.4 * SCALE), joint="curve")
    if half:
        for x, y, to_x, to_y, curl in LOOSE:
            # Vlákno se prověsí dolů a na konci se stočí do očka.
            thread = [(x + (to_x - x) * (1 - (1 - t) ** 2), y + (to_y - y) * t * t) for t in np.linspace(0, 1, 14)]
            thread += [(to_x - curl * (1 - math.cos(t)) * (1 - t / 12), to_y + curl * math.sin(t) * (1 - t / 12))
                       for t in np.linspace(0.3, 5.0, 16)]
            draw.line([(a * size * SCALE, b * size * SCALE) for a, b in thread],
                      fill=(255, 255, 255, 235), width=int(1.9 * SCALE), joint="curve")
    small = picture.resize((size, size), Image.LANCZOS)
    # Jemný tmavý obrys, aby byla vlákna vidět i na světlé louce.
    edge = small.getchannel("A").filter(ImageFilter.GaussianBlur(1.6)).point(lambda a: min(150, a * 2))
    under = Image.new("RGBA", small.size, (52, 62, 58, 0))
    under.putalpha(edge)
    under.alpha_composite(small)
    return under


def main() -> None:
    flux = "FLUX.2 klein 4B, výřez tools/make_web_props.py"
    pictures = {
        "plants/tall_grass": (tall_grass(), "vysoká tráva, neprůchozí trs", f"obrázek zadavatele, kuratka/{GRASS}", TOOL, "vlastní"),
        "scenery/web": (web(), "pavučina", "vyrobeno pro hru", "tools/make_web_props.py", "vlastní"),
        "scenery/web_torn": (web(torn=True), "pavučina roztržená srpem", "vyrobeno pro hru", "tools/make_web_props.py", "vlastní"),
        "scenery/web_half": (web(half=True), "pavučina s odříznutou pravou polovinou", "vyrobeno pro hru", "tools/make_web_props.py", "vlastní"),
        "animals/frog": (animal(FROG, 1024, 300), "zpívající žába", f"vyrobeno pro hru, kuratka/{FROG}", flux, "vlastní"),
    }
    catalog_file = ASSETS / "catalog.json"
    catalog = json.loads(catalog_file.read_text())
    for name, (picture, description, origin, tool, rights) in pictures.items():
        spread_edge_color(picture).save(ASSETS / f"{name}.png")
        catalog[f"{name}.png"] = {"description": description, "origin": origin, "tool": tool,
                                  "license": rights, "date": "2026-12-29", "size": list(picture.size)}
    catalog_file.write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + "\n")
    print(f"Hotovo, {len(pictures)} obrázků.")


if __name__ == "__main__":
    main()
