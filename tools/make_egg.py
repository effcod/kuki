#!/usr/bin/env python3
"""Barvy vajíčka pro obě kuřátka, praskliny a zvuky líhnutí. Tvar vajíčka staví world/egg_body.gd.

Použití: .venv/bin/python tools/make_egg.py
"""
import json
import math
import wave
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets"
SIZE, BIG = 512, 3
SPOTS = {"red": ("#d9402f", "#c23325", "#ea6a4e"),
         "rainbow": ("#e8453c", "#f59a2e", "#f3cf3a", "#5cb85c", "#3f8fd8", "#8a5cc8")}
# Zubatý okraj čepičky, stejný jako SEAM, TOOTH a TEETH ve world/egg_body.gd.
SEAM, TOOTH, TEETH = 1.2, 0.13, 9
RATE = 44100


def seam(turn: float) -> float:
    """Kde je okraj čepičky: úhel od vršku vajíčka. turn je díl otočky, 0.5 je vpředu."""
    return SEAM + TOOTH * (4 * abs((turn * TEETH) % 1.0 - 0.5) - 1)


def speckled(colors: tuple) -> Image.Image:
    y, x = np.mgrid[0:SIZE, 0:SIZE] / SIZE
    around, down = x * 2 * math.pi, y * math.pi
    points = np.dstack([np.sin(down) * np.sin(around), np.cos(down), np.sin(down) * np.cos(around)])
    pixels = np.ones((SIZE, SIZE, 3)) * [255, 243, 220]
    random = np.random.default_rng(9)
    for i in range(90):
        center = random.normal(size=3)
        center /= np.linalg.norm(center)
        wobble = 1 + 0.18 * np.sin(around * 5 + i) * np.cos(down * 6 + i)
        far = np.linalg.norm(points - center, axis=2) / (random.uniform(0.04, 0.13) * wobble)
        share = np.clip((1 - far) * 6, 0, 0.88)[..., None]
        color = np.array([int(colors[i % len(colors)][j:j + 2], 16) for j in (1, 3, 5)])
        pixels = pixels * (1 - share) + color * share
    return Image.fromarray(pixels.astype("uint8"))


def cracks() -> Image.Image:
    """Tři praskliny po sobě v červené, zelené a modré, v průhlednosti kousek, který vypadne."""
    side = SIZE * BIG
    layers = [Image.new("L", (side, side), 0) for _ in range(4)]
    pens = [ImageDraw.Draw(layer) for layer in layers]
    spot = lambda turn, down: (turn * side, down / math.pi * side)
    for pen, reach in zip(pens, (0.1, 0.24, 0.5)):
        steps = [0.5 + reach * (i / 200 - 1) for i in range(401)]
        pen.line([spot(t, seam(t)) for t in steps], fill=255, width=9)
    branches = (
        ((0.47, 1.25), (0.455, 1.5), (0.475, 1.68), (0.46, 1.85)), ((0.53, 1.2), (0.545, 1.0), (0.53, 0.82)),
        ((0.62, 1.2), (0.605, 1.45), (0.63, 1.62), (0.615, 1.9)), ((0.4, 1.2), (0.385, 0.95), (0.41, 0.75)),
        ((0.33, 1.2), (0.35, 1.5), (0.325, 1.75)), ((0.56, 1.25), (0.555, 1.6), (0.575, 1.9), (0.56, 2.15)),
    )
    for i, branch in enumerate(branches):
        pens[i // 2].line([spot(*point) for point in branch], fill=255, width=7, joint="curve")
    hole = [(0.42, seam(0.42) + 0.1)] + [(0.42 + i * 0.01, seam(0.42 + i * 0.01) + 0.02) for i in range(17)]
    hole += [(0.59, 0.98), (0.565, 0.8), (0.53, 0.86), (0.5, 0.7), (0.46, 0.82), (0.435, 0.76), (0.41, 0.98)]
    pens[3].polygon([spot(*point) for point in hole], fill=255)
    small = [layer.resize((SIZE, SIZE), Image.LANCZOS) for layer in layers]
    return Image.merge("RGBA", small)


def chirp(start: float, end: float, seconds: float, loudness: float, tremble: float = 0.0) -> np.ndarray:
    t = np.linspace(0.0, 1.0, int(RATE * seconds), endpoint=False)
    pitch = start + (end - start) * t + 350.0 * np.sin(np.pi * t) + tremble * np.sin(2 * np.pi * 17 * seconds * t)
    phase = 2 * np.pi * np.cumsum(pitch) / RATE
    voice = np.sin(phase) + 0.25 * np.sin(2 * phase) + 0.08 * np.sin(3 * phase)
    return voice * np.sin(np.pi * t) ** 0.7 * loudness / 1.4


def silence(seconds: float) -> np.ndarray:
    return np.zeros(int(RATE * seconds))


def crack(seed: int, snaps: int) -> np.ndarray:
    random = np.random.default_rng(seed)
    sound = silence(0.35)
    for _ in range(snaps):
        at, length = int(random.uniform(0, 0.18) * RATE), int(random.uniform(0.004, 0.018) * RATE)
        t = np.arange(length * 4) / length
        snap = random.normal(size=t.size) * np.exp(-t * 2.2) * random.uniform(0.3, 0.9)
        snap[1:] -= 0.6 * snap[:-1]
        sound[at:at + t.size] += snap[:sound.size - at]
    return sound


def owl() -> np.ndarray:
    def hoot(seconds: float, loudness: float) -> np.ndarray:
        t = np.linspace(0, 1, int(RATE * seconds), endpoint=False)
        phase = 2 * np.pi * np.cumsum(390 - 40 * t + 14 * np.sin(np.pi * t)) / RATE
        return (np.sin(phase) + 0.16 * np.sin(2 * phase)) * np.sin(np.pi * t) ** 0.6 * loudness
    dry = np.concatenate([hoot(0.28, 0.7), silence(0.16), hoot(0.7, 1.0), silence(0.8)])
    # Ozvěna v noční krajině.
    for delay, share in ((0.17, 0.35), (0.31, 0.2), (0.52, 0.1)):
        shift = int(delay * RATE)
        dry[shift:] += dry[:-shift] * share
    return dry


def wind() -> np.ndarray:
    """Smyčka: šum složený z tónů, které se do ní vejdou celé, proto není slyšet spoj."""
    seconds, random = 8, np.random.default_rng(3)
    count = RATE * seconds
    tone = np.fft.rfftfreq(count, 1 / RATE)
    shape = np.exp(-((np.log(np.maximum(tone, 1)) - math.log(330)) / 0.55) ** 2)
    noise = np.fft.irfft(shape * np.exp(2j * np.pi * random.random(tone.size)), count)
    t = np.arange(count) / count
    gust = 0.55 + 0.3 * np.sin(2 * np.pi * t) + 0.15 * np.sin(2 * np.pi * 3 * t + 1)
    return noise / np.abs(noise).max() * gust


def music_box(notes: tuple) -> np.ndarray:
    length = max(at for at, _ in notes) + 2.4
    sound = silence(length)
    for at, pitch in notes:
        start = int(at * RATE)
        t = np.arange(sound.size - start) / RATE
        frequency = 440 * 2 ** ((pitch - 69) / 12)
        for part, share, fade in ((1, 1.0, 2.4), (2, 0.25, 3.5), (5.4, 0.12, 9.0)):
            sound[start:] += np.sin(2 * np.pi * frequency * part * t) * np.exp(-t * fade) * share * 0.3
    return sound * np.minimum(1, (length - np.arange(sound.size) / RATE) * 3)


def muffled(sound: np.ndarray) -> np.ndarray:
    tones = np.fft.rfft(np.concatenate([sound, silence(0.1)]))
    frequency = np.fft.rfftfreq(sound.size + int(RATE * 0.1), 1 / RATE)
    return np.fft.irfft(tones / (1 + (frequency / 1300) ** 2))


join = lambda *parts: np.concatenate(parts)
SOUNDS = {
    "chick/in_egg": (muffled(join(chirp(2700, 3300, 0.1, 1), silence(0.09), chirp(2800, 3500, 0.12, 1))), "tlumené pípnutí z vajíčka"),
    "chick/first_peep": (join(chirp(2600, 4300, 0.14, 0.9), silence(0.12), chirp(3000, 4700, 0.2, 1)), "první pípnutí"),
    "chick/call": (join(chirp(2700, 2900, 0.12, 0.8), silence(0.07), chirp(2800, 4400, 0.26, 1)), "tázavé pípnutí, je tu někdo?"),
    "chick/scared": (join(*[part for i in range(4) for part in (chirp(3600 + 150 * i, 4900, 0.06, 1), silence(0.025))]), "vyděšené pípnutí"),
    "chick/sob_1": (join(chirp(3500, 2500, 0.3, 1, 130), silence(0.1), chirp(3200, 2200, 0.38, 0.9, 150)), "smutné pískání"),
    "chick/sob_2": (join(chirp(3300, 3500, 0.12, 0.7), silence(0.05), chirp(3300, 3400, 0.12, 0.7), silence(0.05), chirp(3500, 2100, 0.5, 1, 170)), "smutné pískání"),
    "chick/sob_3": (join(chirp(3000, 2100, 0.45, 0.9, 120), silence(0.16), chirp(2500, 1900, 0.3, 0.5)), "smutné pískání"),
    "home/crack_1": (crack(1, 5), "prasknutí skořápky"),
    "home/crack_2": (crack(2, 9), "prasknutí skořápky"),
    "home/crack_3": (crack(5, 18), "rozlomení skořápky"),
    "home/owl": (owl(), "zahoukání sovy"),
    "home/wind": (wind(), "večerní vítr, smyčka"),
    "home/photo": (music_box(((0, 76), (0.42, 79), (0.84, 84), (1.5, 83), (1.92, 79), (2.7, 76))), "hrací strojek u fotografie rodiny"),
    "home/mystery": (music_box(((0, 76), (0.2, 79), (0.4, 84), (0.6, 88), (1.0, 90), (1.0, 84))), "hrací strojek, fotografie se změnila"),
}


def main() -> None:
    catalog_file = ASSETS / "catalog.json"
    catalog = json.loads(catalog_file.read_text())
    entry = {"origin": "vyrobeno pro hru", "tool": "tools/make_egg.py", "license": "vlastní", "date": "2026-12-29"}
    pictures = {f"chicks/egg_{name}.png": (speckled(colors), "skořápka vajíčka") for name, colors in SPOTS.items()}
    pictures["chicks/egg_cracks.png"] = (cracks(), "praskliny vajíčka, v průhlednosti kousek, který vypadne")
    for name, (picture, description) in pictures.items():
        picture.save(ASSETS / name)
        catalog[name] = {"description": description, **entry, "size": list(picture.size)}
    for name, (sound, description) in SOUNDS.items():
        target = ASSETS / f"sounds/{name}.wav"
        target.parent.mkdir(parents=True, exist_ok=True)
        samples = (sound / max(1.0, np.abs(sound).max()) * 0.6 * 32767).astype("<i2")
        with wave.open(str(target), "wb") as file:
            file.setnchannels(1)
            file.setsampwidth(2)
            file.setframerate(RATE)
            file.writeframes(samples.tobytes())
        catalog[f"sounds/{name}.wav"] = {"description": f"dočasný zvuk: {description}", **entry, "size": [round(sound.size / RATE, 2)]}
    catalog_file.write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + "\n")
    print(f"Hotovo, {len(pictures)} obrázky a {len(SOUNDS)} zvuků.")


if __name__ == "__main__":
    main()
