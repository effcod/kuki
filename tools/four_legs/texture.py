"""Rozložení hodnot z vrcholů modelu do textury a její uložení. Potřebuje scipy, v Blenderu proto neběží."""
import numpy as np
from PIL import Image
from scipy import ndimage as nd

from common import spots_of_faces


def spread(every, uv, loops, corners, size):
    """Hodnoty vrcholů pro každý bod textury a které body jsou použité."""
    values = np.zeros((size, size, every.shape[1]))
    used, overlap = np.zeros((size, size), bool), 0
    for face, x, y, share in spots_of_faces(uv, loops, size):
        overlap += ((share.min(-1) > 0.05) & used[y, x]).sum()
        inside = (share.min(-1) > -0.001) & ~used[y, x]
        values[y[inside], x[inside]] = share[inside] @ every[corners[face]]
        used[y[inside], x[inside]] = True
    # Trojúhelníky užší než bod textury a okraje ostrůvků: dostanou okolní volné body, jinak by z nich byly tečky cizí barvy.
    steps = [(i / 9, j / 9, (9 - i - j) / 9) for i in range(10) for j in range(10 - i)]
    for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
        for share in steps:
            spots = np.floor(np.einsum("k,nkj->nj", share, uv[loops]) * size).astype(int) + (dx, dy)
            x, y = spots.clip(0, size - 1).T
            free = ~used[y, x]
            values[y[free], x[free]] = np.einsum("k,nkj->nj", share, every[corners[free]])
            used[y[free], x[free]] = True
    print(f"Překryv v textuře: {overlap / used.sum():.2%}, využito {used.mean():.0%}")
    return values[used], used


def save(color, used, path, shrink=1):
    """Uloží texturu, okolí ostrůvků dostane jejich barvu. Větší kresba se zmenší, čáry jsou pak hladké."""
    size = len(used)
    texture = np.zeros((size, size, 3))
    texture[used] = np.clip(color, 0, 1)
    index = nd.distance_transform_edt(~used, return_distances=False, return_indices=True)
    texture = texture[tuple(index)]
    if shrink > 1:
        texture = texture.reshape(size // shrink, shrink, size // shrink, shrink, 3).mean((1, 3))
    Image.fromarray((texture[::-1] * 255).round().astype("uint8")).save(path)
