"""Snímky z tools/replay.sh: složí je na listy a porovná dvě verze (docs/specs/084-replay.md).

replay_sheets.py sheets SLOŽKA              listy po dvanácti snímcích vedle složky
replay_sheets.py compare STARÁ NOVÁ VÝSTUP  co vypadá jinak, a vedle sebe minule, teď a rozdíl
"""

import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

PER_SHEET = 12
COLUMNS = 3
WIDTH = 640
# O kolik stupňů šedi se musí bod lišit, aby se počítal, a kolik procent plochy už je změna.
TONE = 12
CHANGED = 1.0
MOST_CHANGES = 8


def put_together(pictures: list[tuple[str, Image.Image]], columns: int, to: Path) -> None:
    small = [
        (name, image.resize((WIDTH, image.height * WIDTH // image.width)))
        for name, image in pictures
    ]
    height = max(image.height for _, image in small)
    sheet = Image.new("RGB", (columns * WIDTH, -(-len(small) // columns) * height))
    draw = ImageDraw.Draw(sheet)
    for i, (name, image) in enumerate(small):
        x, y = i % columns * WIDTH, i // columns * height
        sheet.paste(image, (x, y))
        draw.rectangle((x, y + height - 22, x + 10 + 9 * len(name), y + height), fill="black")
        draw.text((x + 5, y + height - 20), name, fill="white", font_size=15)
    sheet.save(to)


def sheets(folder: Path) -> None:
    files = sorted(folder.glob("*.png"))
    for start in range(0, len(files), PER_SHEET):
        to = folder.with_name(f"{folder.name}-{start // PER_SHEET + 1}.png")
        part = files[start : start + PER_SHEET]
        put_together([(f.stem, Image.open(f).convert("RGB")) for f in part], COLUMNS, to)
    count = -(-len(files) // PER_SHEET)
    print(f"Snímky: {folder}-1.png až -{count}.png" if files else f"{folder.name}: žádné snímky")


def compare(old: Path, new: Path, to: Path) -> None:
    changes = []
    names = sorted({f.name for folder in (old, new) for f in folder.glob("*.png")})
    for name in names:
        if not (old / name).exists() or not (new / name).exists():
            print(f"{name}: je jen v {'nové' if (new / name).exists() else 'minulé'} verzi")
            continue
        before, after = (Image.open(folder / name).convert("RGB") for folder in (old, new))
        grey = ImageChops.difference(before, after).convert("L")
        counts = grey.histogram()
        percent = 100.0 * sum(counts[TONE + 1 :]) / sum(counts)
        if percent > CHANGED:
            mask = grey.point(lambda tone: 255 if tone > TONE else 0)
            changes.append((percent, name[:-4], before, after, mask.convert("RGB")))
    changes.sort(key=lambda change: -change[0])
    print(f"Vzhled: z {len(names)} míst se změnilo {len(changes)}" + (f", {to}" if changes else ""))
    if changes:
        print("  " + ", ".join(f"{name} {percent:.0f} %" for percent, name, *_ in changes))
        rows = []
        for _, name, before, after, mask in changes[:MOST_CHANGES]:
            rows += [(f"{name} minule", before), (f"{name} ted", after), ("rozdil", mask)]
        put_together(rows, 3, to)


if __name__ == "__main__":
    command, *paths = sys.argv[1:]
    {"sheets": sheets, "compare": compare}[command](*map(Path, paths))
