"""Míry mámy slepičky: co je odečtené z tvaru, co z obrázku a kde má klouby.

Osy: x na levý bok, y nahoru, z dopředu, střed tvaru v nule. Celý tvar měří na výšku 1.91.
Místa na obrázku jsou v bodech.
"""

import numpy as np

HEIGHT = 1.9
# Kolik bodů obrázku má jednotka tvaru (z kamery, ze které tvar sedí na obrázek).
PIXELS = 465.0

# Obrysy těla změřené na tvaru: výška, nejzadnější a nejpřednější místo, půlka šířky.
TORSO = (
    (-0.64, 0.04, 0.04, 0.0),
    (-0.625, -0.13, 0.21, 0.19),
    (-0.6, -0.24, 0.33, 0.28),
    (-0.5, -0.41, 0.495, 0.405),
    (-0.4, -0.49, 0.595, 0.465),
    (-0.3, -0.54, 0.66, 0.487),
    (-0.2, -0.567, 0.7, 0.492),
    (-0.1, -0.58, 0.712, 0.487),
    (0.0, -0.575, 0.696, 0.468),
    (0.1, -0.545, 0.64, 0.42),
    (0.2, -0.47, 0.5, 0.32),
    (0.27, -0.35, 0.3, 0.19),
    (0.295, -0.1, -0.1, 0.0),
)
NECK = (
    (-0.1, 0.3, 0.3, 0.0),
    (0.0, 0.05, 0.6, 0.35),
    (0.1, -0.02, 0.662, 0.395),
    (0.2, -0.02, 0.638, 0.345),
    (0.3, 0.005, 0.604, 0.3),
    (0.4, 0.04, 0.592, 0.272),
    (0.5, 0.062, 0.598, 0.262),
    (0.6, 0.088, 0.592, 0.247),
    (0.7, 0.135, 0.548, 0.212),
    (0.76, 0.185, 0.49, 0.16),
    (0.8, 0.26, 0.41, 0.085),
    (0.812, 0.335, 0.335, 0.0),
)
# Zadeček se zvedá k ocasu: střed, poloměry a náklon ve stupních.
RUMP = ((0.0, 0.17, -0.38), (0.14, 0.23, 0.17), 32)
# Kde začíná hlava a její osa (z).
HEAD_AXIS = 0.33

# Obrys křídla na obrázku a otáčivý bod (rameno). Křídlo je o něco delší, aby obejmulo kuřátka.
WING = (
    (446, 492), (436, 515), (434, 540), (441, 570), (460, 602), (492, 628), (540, 641), (600, 638), (650, 627),
    (690, 604), (715, 576), (731, 543), (722, 535), (708, 532), (722, 524), (727, 513), (715, 503), (690, 499),
    (660, 490), (625, 470), (590, 450), (545, 438), (500, 444), (465, 464),
)
WING_LONGER = 1.12
# Obrys hřebínku a jednoho laloku na obrázku.
COMB = (
    (291, 183), (281, 160), (274, 130), (273, 103), (283, 90), (297, 92), (308, 100), (314, 75), (326, 57),
    (344, 50), (361, 57), (370, 76), (374, 88), (388, 80), (404, 84), (410, 97), (408, 110), (422, 118),
    (426, 130), (415, 139), (395, 132), (370, 126), (345, 127), (322, 140), (304, 163),
)
WATTLE = (
    (284, 322), (296, 306), (312, 303), (324, 318), (332, 342), (331, 366), (318, 382), (300, 384), (287, 374),
    (281, 352),
)

# Pírka ocasu na levé straně: kořen a špička (výška, z), půlka šířky, vyklonění do strany, natočení, sytost hnědé.
TAIL = (
    ((0.18, -0.34), (0.5, -0.46), 0.066, 10, 15, 0.5),
    ((0.13, -0.36), (0.6, -0.6), 0.088, 9, 25, 1.0),
    ((0.09, -0.37), (0.49, -0.7), 0.085, 17, 30, 1.0),
    ((0.05, -0.38), (0.34, -0.75), 0.08, 23, 35, 0.95),
    ((0.0, -0.38), (0.18, -0.75), 0.08, 25, 42, 0.8),
)
# Pírka uprostřed jsou plochou dozadu, zezadu zakryjí mezeru mezi levou a pravou půlkou.
TAIL_MIDDLE = (
    ((0.15, -0.36), (0.63, -0.57), 0.1, 0, 90, 1.0),
    ((0.08, -0.38), (0.43, -0.71), 0.11, 0, 90, 0.95),
    ((0.0, -0.39), (0.24, -0.76), 0.11, 0, 90, 0.85),
    ((-0.03, -0.39), (0.06, -0.73), 0.095, 0, 90, 0.6),
)

# Klouby: začátek kosti a rodič. Všechny kosti míří nahoru, jejich osy jsou proto osy modelu.
BONES = {
    "body": ((0.0, -0.25, -0.02), None),
    "chest": ((0.0, 0.0, 0.12), "body"),
    "neck": ((0.0, 0.2, 0.27), "chest"),
    "head": ((0.0, 0.46, 0.31), "neck"),
    "jaw": ((0.0, 0.552, 0.54), "head"),
    "tail": ((0.0, 0.1, -0.36), "body"),
    "wing_l_1": ((0.36, 0.05, 0.09), "chest"),
    "wing_l_2": ((0.41, 0.02, -0.2), "wing_l_1"),
    "leg_l_1": ((0.2, -0.46, 0.05), "body"),
    "leg_l_2": ((0.2, -0.7, 0.05), "leg_l_1"),
    "foot_l": ((0.2, -0.89, 0.04), "leg_l_2"),
}


def bones():
    """Kosti obou stran."""
    plan = {}
    for name, (spot, parent) in BONES.items():
        plan[name] = (np.array(spot), parent)
    for name, (spot, parent) in BONES.items():
        if "_l" in name:
            plan[name.replace("_l", "_r")] = (np.array(spot) * [-1, 1, 1], parent.replace("_l", "_r"))
    return plan


def outline(rows, height):
    """Zadek, předek a půlka šířky trupu nebo krku v dané výšce."""
    rows = np.array(rows)
    return [np.interp(height, rows[:, 0], rows[:, i]) for i in (1, 2, 3)]
