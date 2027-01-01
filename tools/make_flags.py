#!/usr/bin/env python3
"""Vyrobí vlaječky k výběru jazyka: vlnící se obdélník se stejným obrysem a leskem jako ikony.

Použití: .venv/bin/python tools/make_flags.py
"""
import json
import math
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/ui"
INK = "#4a2a14"
# Barvy jsou o kousek teplejší než na skutečné vlajce, aby seděly k malované louce.
WHITE, RED, BLUE = "#fffaf0", "#dd3343", "#2f5fb3"
# Půl šířky a výšky v plátně 120 × 120, stejně jako FLAG v ui/language_switch.gd.
HALF_WIDTH, HALF_HEIGHT = 51.6, 36.0
WAVE = 3.5


def at(x: float, y: float) -> str:
    """Bod vlajky (-1 až 1) na plátně, i s vlnou."""
    return f"{60 + HALF_WIDTH * x:.1f} {60 + (HALF_HEIGHT - WAVE) * y + WAVE * math.sin(math.pi * x):.1f}"


def area(corners: list[tuple[float, float]], color: str) -> str:
    """Plocha s rovnými stranami. Každá se rozdělí, aby se vlnila s látkou."""
    points = []
    for (x1, y1), (x2, y2) in zip(corners, corners[1:] + corners[:1]):
        points += [at(x1 + (x2 - x1) * i / 12, y1 + (y2 - y1) * i / 12) for i in range(12)]
    return f'<path d="M{" L".join(points)}Z" fill="{color}"/>'


def stripe(x1: float, y1: float, x2: float, y2: float, wide: float, color: str) -> str:
    """Pruh mezi dvěma body, tloušťka je v bodech plátna."""
    dx, dy = (x2 - x1) * HALF_WIDTH, (y2 - y1) * HALF_HEIGHT
    length = math.hypot(dx, dy)
    nx, ny = -dy / length * wide / 2 / HALF_WIDTH, dx / length * wide / 2 / HALF_HEIGHT
    return area([(x1 + nx, y1 + ny), (x2 + nx, y2 + ny), (x2 - nx, y2 - ny), (x1 - nx, y1 - ny)], color)


CZECH = (area([(-1, -1), (1, -1), (1, 0), (-1, 0)], WHITE) + area([(-1, 0), (1, 0), (1, 1), (-1, 1)], RED)
         + area([(-1, -1), (0, 0), (-1, 1)], BLUE))
# Šikmé červené pruhy jsou na skutečné vlajce posunuté, v téhle velikosti by to vypadalo jako chyba.
BRITISH = (area([(-1, -1), (1, -1), (1, 1), (-1, 1)], BLUE)
           + "".join(stripe(-1.1, -1.1 * s, 1.1, 1.1 * s, 15, WHITE) for s in (1, -1))
           + "".join(stripe(-1.1, -1.1 * s, 1.1, 1.1 * s, 5, RED) for s in (1, -1))
           + stripe(0, -1.1, 0, 1.1, 25, WHITE) + stripe(-1.1, 0, 1.1, 0, 25, WHITE)
           + stripe(0, -1.1, 0, 1.1, 14, RED) + stripe(-1.1, 0, 1.1, 0, 14, RED))
FLAGS = {"flag_cs": (CZECH, "česká vlajka, hra česky"), "flag_en": (BRITISH, "britská vlajka, hra anglicky")}


def outline() -> str:
    """Obrys celé vlajky se zakulacenými rohy."""
    edge = [i / 12 for i in range(-11, 12)]
    top, bottom = [at(x, -1) for x in edge], [at(x, 1) for x in reversed(edge)]
    return (f"M{at(-1, -0.8)} Q{at(-1, -1)} {top[0]} L{' L'.join(top[1:])} Q{at(1, -1)} {at(1, -0.8)} "
            f"L{at(1, 0.8)} Q{at(1, 1)} {bottom[0]} L{' L'.join(bottom[1:])} Q{at(-1, 1)} {at(-1, 0.8)}Z")


def main() -> None:
    catalog_file = ROOT / "assets/catalog.json"
    catalog = json.loads(catalog_file.read_text())
    # Světlo na hřebenu vlny a stín v jejím dolíku.
    folds = ('<linearGradient id="folds" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#fff" stop-opacity="0"/>'
             '<stop offset=".25" stop-color="#fff" stop-opacity=".3"/><stop offset=".5" stop-color="#fff" stop-opacity="0"/>'
             f'<stop offset=".75" stop-color="{INK}" stop-opacity=".25"/><stop offset="1" stop-color="{INK}" stop-opacity="0"/>'
             "</linearGradient>")
    for name, (picture, description) in FLAGS.items():
        (OUT / f"{name}.svg").write_text(
            f'<svg xmlns="http://www.w3.org/2000/svg" width="192" height="192" viewBox="0 0 120 120">'
            f'<defs>{folds}<clipPath id="flag"><path d="{outline()}"/></clipPath></defs>'
            f'<g clip-path="url(#flag)">{picture}<path d="{outline()}" fill="url(#folds)"/></g>'
            f'<path d="{outline()}" fill="none" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/></svg>\n')
        made = catalog.get(f"ui/{name}.svg", {}).get("date", date.today().isoformat())
        catalog[f"ui/{name}.svg"] = {
            "description": f"vlaječka: {description}", "origin": "vyrobeno pro hru", "tool": "tools/make_flags.py",
            "license": "vlastní", "date": made, "size": [192, 192]}
    catalog_file.write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + "\n")
    print(f"Hotovo, {len(FLAGS)} vlaječky.")


main()
