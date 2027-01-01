#!/usr/bin/env python3
"""Vyrobí dočasné pípání kuřátka, pískání myšky, volání veverky, kvákání žáby a mávnutí křídel. Nahradí ho hlasy nahrané doma (viz Z1 v docs/decisions.md).

Použití: .venv/bin/python tools/make_chirps.py
"""
import wave
from pathlib import Path

import numpy as np

RATE = 44100
OUT = Path(__file__).resolve().parent.parent / "assets/sounds"
# Každé pípnutí: začátek a konec výšky v Hz, délka a mezera za ním v sekundách, hlasitost.
CHIRPS = {
    "animals/squeak": [(5200, 6300, 0.05, 0.05, 0.7), (5400, 6600, 0.05, 0.07, 0.8), (5600, 4900, 0.12, 0.0, 0.9)],
    "animals/squirrel": [(1900, 1500, 0.05, 0.07, 0.8), (1950, 1500, 0.05, 0.07, 0.9), (2000, 1500, 0.05, 0.12, 1.0), (2300, 1700, 0.09, 0.0, 0.9)],
    "chick/happy": [(2600, 3900, 0.09, 0.04, 0.8), (2900, 4200, 0.09, 0.04, 0.9), (3100, 4600, 0.13, 0.0, 1.0)],
    "chick/alert": [(3000, 4400, 0.07, 0.05, 1.0), (3400, 4900, 0.10, 0.0, 1.0)],
    "chick/sad": [(3300, 2500, 0.16, 0.08, 0.7), (2900, 2000, 0.24, 0.0, 0.6)],
    "chick/eat": [(2700, 3100, 0.05, 0.09, 0.6), (2600, 3000, 0.05, 0.09, 0.6), (2800, 3700, 0.08, 0.0, 0.8)],
    "chick/hungry": [(2700, 3600, 0.12, 0.06, 0.8), (2700, 3700, 0.12, 0.06, 0.9), (2800, 3300, 0.26, 0.0, 1.0)],
    "chick/sleepy": [(2600, 2000, 0.30, 0.15, 0.4), (2300, 1700, 0.40, 0.0, 0.3)],
}


def chirp(start: float, end: float, seconds: float, loudness: float) -> np.ndarray:
    t = np.linspace(0.0, 1.0, int(RATE * seconds), endpoint=False)
    # Výška se prohne nahoru, jinak pípnutí zní jako budík.
    pitch = start + (end - start) * t + 350.0 * np.sin(np.pi * t)
    phase = 2 * np.pi * np.cumsum(pitch) / RATE
    voice = np.sin(phase) + 0.25 * np.sin(2 * phase) + 0.08 * np.sin(3 * phase)
    return voice * np.sin(np.pi * t) ** 0.7 * loudness


def croak(pitch: float = 440.0, seconds: float = 0.55) -> np.ndarray:
    """Zakvákání, které je zároveň čistý tón. Hra ho přehrává v různých výškách."""
    t = np.arange(int(RATE * seconds)) / RATE
    bend = pitch * (1.0 - 0.05 * np.exp(-t * 30))
    phase = 2 * np.pi * np.cumsum(bend) / RATE
    voice = np.sin(phase) + 0.45 * np.sin(2 * phase) + 0.22 * np.sin(3 * phase) + 0.1 * np.sin(5 * phase)
    # Na začátku drnčí jako žába, pak doznívá jako xylofon.
    rattle = 1.0 - 0.6 * np.exp(-t * 7) * (0.5 + 0.5 * np.sin(2 * np.pi * 34 * t))
    return voice * rattle * np.minimum(t / 0.008, 1.0) * np.exp(-t * 6.5) * (1 - t / seconds) * 0.85


def whoosh(low: float, high: float, seconds: float, loudness: float) -> np.ndarray:
    """Vzduch pod křídlem: šum jen mezi low a high Hz, který rychle zesílí a pomaleji dozní."""
    count = int(RATE * seconds)
    spectrum = np.fft.rfft(np.random.default_rng(64).standard_normal(count))
    pitch = np.fft.rfftfreq(count, 1 / RATE)
    spectrum *= 1 / (1 + (low / np.maximum(pitch, 1.0)) ** 4) / (1 + (pitch / high) ** 4)
    air = np.fft.irfft(spectrum, count)
    t = np.arange(count) / count
    return air / np.abs(air).max() * np.sin(np.pi * t**0.6) ** 2 * loudness


SOUNDS = {
    name: np.concatenate(
        [np.concatenate([chirp(a, b, s, v), np.zeros(int(RATE * gap))]) for a, b, s, gap, v in parts]
    )
    for name, parts in CHIRPS.items()
}
SOUNDS["animals/frog"] = croak()
# Křídla zaberou dolů a tišeji se vrátí nahoru.
SOUNDS["chick/flap"] = np.concatenate([whoosh(250, 1500, 0.16, 1.4), whoosh(500, 2600, 0.14, 0.7)])
for name, sound in SOUNDS.items():
    samples = (sound / 1.4 * 0.6 * 32767).astype("<i2")
    target = OUT / f"{name}.wav"
    target.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(target), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(samples.tobytes())
