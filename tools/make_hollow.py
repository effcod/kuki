"""Vyrobí důlek v zemi, který zůstane po odvaleném kameni.

Použití: .venv/bin/python tools/make_hollow.py (vychází z assets/ground/soil.png, viz make_ground.py)
"""

from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

from painting import save_all

ROOT = Path(__file__).resolve().parent.parent
# Důlek leží na zemi naplocho, 320 × 240 bodů hlíny je 1,44 × 1,5 metru.
CUT, SIZE = (320, 240), (320, 320)


def hollow() -> Image.Image:
    earth = Image.open(ROOT / "assets/ground/soil.png").convert("RGB").crop((60, 80, 60 + CUT[0], 80 + CUT[1]))
    pixels = np.asarray(earth.resize(SIZE, Image.LANCZOS)).astype(float)
    y, x = np.mgrid[-1:1:SIZE[1] * 1j, -1:1:SIZE[0] * 1j]
    rough = Image.fromarray(np.random.default_rng(31).integers(0, 255, (SIZE[1], SIZE[0]), dtype="uint8"))
    rough = np.asarray(rough.filter(ImageFilter.GaussianBlur(9))).astype(float)
    rough = (rough - rough.mean()) / rough.std()
    away = np.hypot(x, y) + 0.025 * rough
    # Vzadu je pod okrajem stín, vepředu na dno dopadá světlo. Kolem je nakypřený světlejší val.
    inside = np.clip((0.72 - away) / 0.16, 0, 1)
    lit = 0.34 + 0.34 * np.clip(y + 0.35, 0, 1)
    light = 1.16 * (1 - inside) + lit * inside
    alpha = np.clip((0.89 - away) / 0.07, 0, 1) * 255
    return Image.fromarray(np.dstack([(pixels * light[..., None]).clip(0, 255), alpha]).astype("uint8"), "RGBA")


if __name__ == "__main__":
    save_all({"scenery/hollow": (hollow(), "důlek po odvaleném kameni, leží naplocho", "vyrobeno pro hru", "")},
             "tools/make_ground.py, tools/make_hollow.py")
