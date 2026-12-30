#!/usr/bin/env python3
"""Vyrobí všechny zvuky pro levely 3 a 4 do assets/sounds/ a změří je.

Potřebuje numpy, scipy a soundfile. Zdrojové nahrávky (jen CC0) nejdřív stáhne fetch_forest_sounds.py.
Použití: python tools/make_forest_sounds.py složka-se-zdroji [výstupní složka]. Vedle složky se zdroji čeká balíček Kenney ve zvuky/rpg/
"""
import json
import math
import sys
from fractions import Fraction
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy.signal import butter, lfilter, resample_poly, sosfilt, sosfiltfilt

RATE = 44100
SOURCES = Path(sys.argv[1])
KENNEY = SOURCES.parent / "zvuky/rpg/OGG"
OUT = Path(sys.argv[2] if len(sys.argv) > 2 else Path(__file__).resolve().parent.parent / "assets/sounds")
PEAK = 10 ** (-1.5 / 20)
TIGER = SOURCES / "commons/439280_schots_angry-tiger.wav"
SNORE = SOURCES / "commons/Joseph_Sardin_-_Ronflements.oga"
LEAVES = SOURCES / "commons/Joseph_Sardin_-_Pas_dans_les_feuilles.ogg"
LOCK = SOURCES / "commons/342706_spacejoe_lock-3-open-lock-3.wav"
PADLOCK = SOURCES / "commons/342618_spacejoe_lock-1-close-lock-3.wav"
CAMP = SOURCES / "komiku-camp"


# --- základní stavebnice -------------------------------------------------------------------------
def times(seconds: float) -> np.ndarray:
    return np.arange(int(RATE * seconds)) / RATE


def noise(seconds: float, seed: int) -> np.ndarray:
    return np.random.default_rng(seed).normal(0, 1, int(RATE * seconds))


def band(x: np.ndarray, low: float, high: float, order: int = 2) -> np.ndarray:
    return sosfilt(butter(order, [low, high], "bandpass", fs=RATE, output="sos"), x)


def lowpass(x: np.ndarray, high: float, order: int = 2) -> np.ndarray:
    return sosfilt(butter(order, high, "lowpass", fs=RATE, output="sos"), x)


def highpass(x: np.ndarray, low: float, order: int = 2) -> np.ndarray:
    return sosfilt(butter(order, low, "highpass", fs=RATE, output="sos"), x)


def curve(seconds: float, points: list) -> np.ndarray:
    """Plynulá křivka přes body (čas 0 až 1, hodnota)."""
    at, values = zip(*points)
    raw = np.interp(np.linspace(0, 1, int(RATE * seconds)), at, values)
    width = max(3, len(raw) // 20)
    padded = np.pad(raw, width, mode="edge")
    return np.convolve(padded, np.hanning(width) / np.hanning(width).sum(), "same")[width:-width]


def at(total: float, *parts: tuple) -> np.ndarray:
    """Složí zvuky na časovou osu: (začátek v s, hlasitost, zvuk)."""
    out = np.zeros(int(RATE * total))
    for start, loud, sound in parts:
        a = int(start * RATE)
        piece = sound[: len(out) - a]
        out[a : a + len(piece)] += piece * loud
    return out


def load(path: Path, start: float = 0.0, end: float | None = None, speed: float = 1.0) -> np.ndarray:
    """Výřez nahrávky v mono, srovnaný na špičku 1. speed < 1 zpomalí a prohloubí."""
    x, rate = sf.read(path, always_2d=True)
    x = x[int(start * rate) : int(end * rate) if end else None].mean(1)
    ratio = Fraction(RATE / rate / speed).limit_denominator(400)
    x = resample_poly(x, ratio.numerator, ratio.denominator)
    x = x - x.mean()
    return fade(x / np.abs(x).max(), 0.004, 0.01)


def kenney(name: str, speed: float = 1.0) -> np.ndarray:
    return load(KENNEY / f"{name}.ogg", speed=speed)


def fade(x: np.ndarray, start: float, end: float) -> np.ndarray:
    x = x.copy()
    a, b = min(len(x), int(start * RATE)), min(len(x), int(end * RATE))
    x[:a] *= 0.5 - 0.5 * np.cos(np.pi * np.arange(a) / a)
    x[len(x) - b :] *= 0.5 + 0.5 * np.cos(np.pi * np.arange(1, b + 1) / b)
    return x


def voice(pitch: np.ndarray, formants: list, loud: np.ndarray, breath: float = 0.0, seed: int = 1,
          tilt: float = 1.0, rough: float = 0.0) -> np.ndarray:
    """Zvířecí hlas: harmonické tóny zesílené podle rezonancí tlamy (střed, šířka, síla) a trocha dechu."""
    rng = np.random.default_rng(seed)
    shake = lowpass(rng.normal(0, 1, len(pitch)), 60)
    pitch = pitch * (1 + 0.006 * shake / (np.abs(shake).max() + 1e-9) * (1 + 6 * rough))
    phase = 2 * np.pi * np.cumsum(pitch) / RATE

    def mouth(f: np.ndarray) -> np.ndarray:
        return sum(g * np.exp(-0.5 * ((f - c) / w) ** 2) for c, w, g in formants) + 0.02

    out = np.zeros(len(pitch))
    for h in range(1, int(9000 / pitch.min()) + 1):
        f = pitch * h
        out += np.sin(h * phase) * mouth(f) / h**tilt * np.clip((12000 - f) / 3000, 0, 1)
    out /= np.abs(out).max()
    if rough:
        grit = lowpass(rng.normal(0, 1, len(out)), 45)
        out *= 1 - rough * np.clip(0.5 + grit / np.abs(grit).max(), 0, 1)
    if breath:
        air = rng.normal(0, 1, len(out))
        air = sum(g * band(air, max(80, c - w), c + w) for c, w, g in formants)
        out += breath * air / np.abs(air).max()
    return out * loud


def bell(freq: float, seconds: float, decay: float, partials: tuple = ((1, 1.0), (2, 0.35), (3.01, 0.12), (4.2, 0.05))) -> np.ndarray:
    t = times(seconds)
    tone = sum(g * np.sin(2 * np.pi * freq * k * t) * np.exp(-t * decay * (0.6 + 0.4 * k)) for k, g in partials)
    return fade(tone, 0.003, 0.04)


# --- vlk -----------------------------------------------------------------------------------------
def wolf_whimper() -> np.ndarray:
    muzzle = [(900, 260, 1.0), (1900, 400, 0.3), (3100, 500, 0.1)]
    parts = []
    for i, (start, long, high, low, loud) in enumerate([(0.0, 0.34, 980, 640, 0.75), (0.46, 0.26, 900, 620, 0.6), (0.80, 0.62, 1060, 520, 1.0)]):
        pitch = curve(long, [(0, high * 0.82), (0.18, high), (0.6, (high + low) / 2), (1, low)])
        pitch *= 1 + 0.025 * np.sin(2 * np.pi * 9 * times(long))[: len(pitch)]
        shape = curve(long, [(0, 0), (0.12, 1), (0.6, 0.7), (1, 0)])
        parts.append((start, loud, voice(pitch, muzzle, shape, 0.05, 10 + i, 1.4)))
    return at(1.45, *parts)


def wolf_growl() -> np.ndarray:
    throat = load(TIGER, 49.42, 51.0, 1.22)
    t = np.arange(len(throat)) / RATE
    rattle = 0.65 + 0.35 * np.sin(2 * np.pi * (27 * t + 0.6 * np.sin(2 * np.pi * 1.7 * t)))
    return fade(lowpass(highpass(throat * rattle, 90), 3800), 0.09, 0.35)


def wolf_bite() -> np.ndarray:
    """Kreslené klapnutí: švih, zuby o sebe a krátké odskočení."""
    swish = band(noise(0.09, 21), 900, 3500) * np.linspace(0, 1, int(RATE * 0.09)) ** 2
    t = times(0.10)
    teeth = sum(g * np.sin(2 * np.pi * f * t) * np.exp(-t * d) for f, d, g in ((1250, 70, 1), (2130, 95, 0.7), (3370, 130, 0.4)))
    teeth += noise(0.10, 22) * np.exp(-t * 500) * 0.8
    pop_t = times(0.14)
    pop = np.sin(2 * np.pi * np.cumsum(150 + 420 * np.exp(-pop_t * 38)) / RATE) * np.exp(-pop_t * 26)
    return at(0.36, (0, 0.25 / np.abs(swish).max(), swish), (0.085, 0.5, teeth), (0.085, 0.8, kenney("chop", 1.15)[int(RATE * 0.04) :]), (0.09, 0.75, pop))


def wolf_bark() -> np.ndarray:
    muzzle = [(750, 280, 1.0), (1500, 380, 0.7), (2700, 600, 0.3)]
    parts = []
    for i, (start, base, loud) in enumerate([(0.0, 330, 0.85), (0.25, 360, 0.95), (0.56, 400, 1.0)]):
        long = 0.17
        pitch = curve(long, [(0, base * 0.8), (0.25, base * 1.45), (0.6, base * 1.2), (1, base * 0.7)])
        shape = curve(long, [(0, 0), (0.08, 1), (0.45, 0.75), (1, 0)])
        parts.append((start, loud, voice(pitch, muzzle, shape, 0.35, 30 + i, 0.6, 0.35)))
    return at(0.76, *parts)


def wolf_howl() -> np.ndarray:
    long = 2.0
    pitch = curve(long, [(0, 300), (0.13, 400), (0.28, 520), (0.62, 530), (0.82, 470), (1, 350)])
    t = np.arange(len(pitch)) / RATE
    pitch *= 1 + 0.010 * np.sin(2 * np.pi * 5.2 * t) * np.clip(t - 0.5, 0, 1)
    shape = curve(long, [(0, 0), (0.12, 0.6), (0.32, 1), (0.65, 0.9), (0.85, 0.45), (1, 0)])
    howl = voice(pitch, [(520, 190, 1.0), (1050, 260, 0.35), (2200, 500, 0.06)], shape, 0.03, 40, 1.0)
    return at(2.45, (0, 1, howl), (0.17, 0.16, lowpass(howl, 1200)), (0.31, 0.10, lowpass(howl, 900)))


# --- medvěd --------------------------------------------------------------------------------------
def bear_snore() -> np.ndarray:
    """Jeden nádech a výdech. Smyčka začíná i končí v tichu mezi nimi."""
    snore = lowpass(load(SNORE, 23.95, 26.35, 0.72), 2600)
    out_t = np.linspace(0, 1, int(RATE * 1.5))
    puff = band(noise(1.5, 50), 180, 900) * np.sin(np.pi * out_t) ** 2
    puff /= np.abs(puff).max()
    return at(5.2, (0.1, 1.0, fade(snore, 0.15, 0.3)), (3.45, 0.22, puff))


def bear_grumble() -> np.ndarray:
    return fade(lowpass(load(TIGER, 10.95, 12.35, 0.80), 1500), 0.12, 0.45)


def bear_roar() -> np.ndarray:
    roar = load(TIGER, 16.5, 17.95, 0.78)
    return fade(lowpass(highpass(roar, 70), 3000), 0.04, 0.7)


def bear_stomp() -> np.ndarray:
    t = times(0.45)
    thump = np.sin(2 * np.pi * np.cumsum(58 + 90 * np.exp(-t * 28)) / RATE) * np.exp(-t * 11)
    second = np.sin(2 * np.pi * np.cumsum(116 + 160 * np.exp(-t * 28)) / RATE) * np.exp(-t * 16)
    dirt = lowpass(noise(0.45, 60), 700) * np.exp(-t * 24)
    return at(0.5, (0, 0.8, thump), (0, 0.55, second), (0, 0.5 / np.abs(dirt).max(), dirt), (0.0, 0.35, kenney("dropLeather", 0.85)[int(RATE * 0.12) :]))


# --- máma slepička -------------------------------------------------------------------------------
BEAK = [(850, 230, 1.0), (1750, 330, 0.55), (3000, 500, 0.2)]


def cluck(base: float, long: float, seed: int, rise: float = 1.12) -> np.ndarray:
    pitch = curve(long, [(0, base), (0.25, base * rise), (1, base * 0.78)])
    shape = curve(long, [(0, 0), (0.1, 1), (0.4, 0.6), (1, 0)])
    return voice(pitch, BEAK, shape, 0.12, seed, 0.7, 0.2)


def hen_soft() -> np.ndarray:
    return lowpass(at(0.75, (0, 0.8, cluck(400, 0.10, 70)), (0.2, 0.7, cluck(380, 0.09, 71)), (0.46, 1.0, cluck(420, 0.16, 72))), 3500)


def hen_happy() -> np.ndarray:
    parts = [(start, loud, cluck(base, 0.09, 80 + i)) for i, (start, base, loud) in enumerate(
        [(0.0, 430, 0.7), (0.16, 450, 0.75), (0.31, 440, 0.7), (0.45, 480, 0.85), (1.12, 460, 0.7), (1.27, 480, 0.75), (1.41, 520, 0.8)])]
    call = curve(0.42, [(0, 480), (0.3, 780), (0.7, 820), (1, 620)])
    shape = curve(0.42, [(0, 0), (0.1, 0.8), (0.5, 1), (1, 0)])
    parts.append((0.6, 1.0, voice(call, BEAK, shape, 0.12, 90, 0.7, 0.25)))
    return at(1.55, *parts)


# --- včely, píšťalka, les ------------------------------------------------------------------------
def bees(seconds: float = 4.0) -> np.ndarray:
    """Roj z dvanácti včel. Všechna kolísání mají celý počet period, takže smyčka navazuje."""
    rng = np.random.default_rng(100)
    t = times(seconds)
    swarm = np.zeros(len(t))
    for _ in range(12):
        base = round(rng.uniform(165, 265) * seconds) / seconds
        wobble = sum(rng.uniform(0.3, 1) * np.sin(2 * np.pi * (k * t / seconds + rng.uniform())) for k in (1, 2, 3, 5, 9))
        phase = 2 * np.pi * base * t + 2 * np.pi * rng.uniform() + 5.0 * wobble
        near = 0.55 + 0.45 * np.sin(2 * np.pi * (rng.integers(1, 5) * t / seconds + rng.uniform()))
        swarm += near * sum(np.sin(h * phase) / h**0.8 for h in range(1, 16))
    # Filtr projede smyčku dvakrát a nechá druhý průchod, aby švu nezůstal náběh.
    return band(np.tile(swarm, 2), 150, 3500)[len(t) :]


def whistle() -> np.ndarray:
    long = 0.62
    pitch = curve(long, [(0, 1750), (0.12, 2250), (0.45, 2300), (0.62, 2280), (1, 2650)])
    t = np.arange(len(pitch)) / RATE
    phase = 2 * np.pi * np.cumsum(pitch * (1 + 0.012 * np.sin(2 * np.pi * 22 * t))) / RATE
    shape = curve(long, [(0, 0), (0.08, 1), (0.85, 0.9), (1, 0)])
    tone = np.sin(phase) + 0.16 * np.sin(2 * phase) + 0.05 * np.sin(3 * phase)
    air = band(noise(long, 110), 1800, 5000)[: len(tone)]
    out = (tone + 0.12 * air / np.abs(air).max()) * shape
    return at(0.85, (0, 1, out), (0.09, 0.10, out), (0.16, 0.05, out))


def crack(seed: int, low: float) -> np.ndarray:
    t = times(0.12)
    ring = sum(g * np.sin(2 * np.pi * low * k * t) * np.exp(-t * d) for k, d, g in ((1, 60, 1), (1.73, 90, 0.7), (2.9, 140, 0.5)))
    return ring * 0.7 + noise(0.12, seed) * np.exp(-t * 320)


def twig_snap() -> np.ndarray:
    return at(0.34, (0.0, 0.3, crack(120, 1500)), (0.035, 0.45, crack(121, 1250)), (0.075, 1.0, crack(122, 880)),
              (0.075, 0.5, kenney("chop", 1.4)[int(RATE * 0.035) :]), (0.13, 0.25, crack(123, 1900)), (0.19, 0.12, crack(124, 2300)))


def leaves_rustle() -> np.ndarray:
    return fade(highpass(load(LEAVES, 0.0, 1.0), 400, 4), 0.05, 0.2)


# --- rybaření ------------------------------------------------------------------------------------
def drop(start: float, end: float, seconds: float, decay: float) -> np.ndarray:
    t = times(seconds)
    pitch = start + (end - start) * (t / seconds) ** 0.6
    return fade(np.sin(2 * np.pi * np.cumsum(pitch) / RATE) * np.exp(-t * decay), 0.003, 0.02)


def splash(seconds: float, seed: int, decay: float, high: float = 5500) -> np.ndarray:
    t = times(seconds)
    rng = np.random.default_rng(seed)
    water = band(rng.normal(0, 1, len(t)), 450, high) * np.exp(-t * decay) * (1 - np.exp(-t * 250))
    water /= np.abs(water).max()
    for _ in range(int(26 * seconds)):
        start = rng.uniform(0.02, seconds * 0.75)
        f = rng.uniform(700, 2200)
        bubble = drop(f, f * rng.uniform(1.2, 1.7), 0.05, 60) * rng.uniform(0.08, 0.3) * math.exp(-start * decay * 0.4)
        a = int(start * RATE)
        water[a : a + len(bubble)] += bubble[: len(water) - a]
    return water


def rod_cast() -> np.ndarray:
    """Švihnutí prutu a odvíjení vlasce, které se zpomaluje."""
    swing = noise(0.34, 130)
    half = curve(0.34, [(0, 0), (0.55, 1), (0.75, 0.6), (1, 0)])
    swing = (band(swing, 500, 1400) * half + band(swing, 1400, 4200) * half**3 * 1.3)
    parts, moment, step = [(0, 0.9 / np.abs(swing).max(), swing)], 0.26, 0.016
    while moment < 0.95:
        parts.append((moment, 0.20 * (1.1 - moment), crack(131, 2600)[: int(RATE * 0.03)]))
        moment, step = moment + step, step * 1.055
    return at(1.05, *parts)


def float_plop() -> np.ndarray:
    return at(0.55, (0, 0.9, drop(330, 900, 0.16, 16)), (0, 0.30, splash(0.35, 140, 14)), (0.17, 0.45, drop(520, 1150, 0.10, 26)))


def fish_out() -> np.ndarray:
    flaps = [(start, loud, lowpass(noise(0.06, seed), 1500) * np.exp(-times(0.06) * 60) / 3) for start, loud, seed in ((0.52, 0.6, 151), (0.66, 0.5, 152), (0.77, 0.4, 153))]
    return at(1.15, (0, 0.5, drop(260, 700, 0.18, 12)), (0.03, 0.9, splash(0.95, 150, 5.5)), *flaps)


# --- past, úl, kláda, foťák ----------------------------------------------------------------------
def lock_click() -> np.ndarray:
    return highpass(at(0.42, (0, 0.45, load(PADLOCK, 0.225, 0.33)), (0.14, 1.0, load(LOCK, 0.11, 0.267))), 250, 4)


def trap_open() -> np.ndarray:
    t = times(0.45)
    spring = np.sin(2 * np.pi * np.cumsum(420 + 60 * np.sin(2 * np.pi * 24 * t) * np.exp(-t * 7)) / RATE) * np.exp(-t * 9)
    jaw = sum(g * np.sin(2 * np.pi * f * t) * np.exp(-t * d) for f, d, g in ((610, 14, 1), (1475, 18, 0.6), (2630, 26, 0.35)))
    latch = kenney("metalLatch")[int(RATE * 0.035) :]
    return at(0.95, (0, 0.9, latch), (0.04, 0.45, kenney("creak3", 0.9)), (0.33, 1.0, kenney("metalLatch", 0.7)[int(RATE * 0.05) :]),
              (0.34, 0.25, jaw), (0.35, 0.22, spring))


def hive_fall() -> np.ndarray:
    t = times(0.4)
    thud = np.sin(2 * np.pi * np.cumsum(95 + 130 * np.exp(-t * 30)) / RATE) * np.exp(-t * 13)
    angry = bees()[: int(RATE * 1.0)] * curve(1.0, [(0, 0), (0.25, 1), (0.6, 0.7), (1, 0)])
    return at(1.3, (0, 0.9, thud), (0, 0.6, kenney("dropLeather", 0.9)[int(RATE * 0.11) :]), (0.01, 0.4, crack(160, 700)),
              (0.09, 0.25, crack(161, 950)), (0.17, 0.15, crack(162, 1300)), (0.2, 0.35 / np.abs(angry).max(), angry))


def log_drag() -> np.ndarray:
    long = 1.9
    pulls = curve(long, [(0, 0), (0.1, 1), (0.3, 0.75), (0.42, 0.25), (0.55, 1), (0.8, 0.8), (1, 0)])
    raw = noise(long, 170)
    grains = np.clip(lowpass(np.abs(noise(long, 171)), 35) * 1.25 - 0.55, 0, None)
    scrape = band(raw, 130, 900) + 0.5 * band(raw, 900, 2600) * grains / grains.max()
    scrape *= pulls * (0.5 + 0.5 * grains / grains.max())
    # Kláda drhne o zem trhaně, proto do šumu patří i jednotlivá dřevěná drcnutí.
    rng, bumps, moment = np.random.default_rng(172), [], 0.08
    while moment < long - 0.2:
        loud = 0.75 * pulls[int(moment * RATE)] * rng.uniform(0.4, 1)
        bumps.append((moment, loud, lowpass(crack(int(rng.integers(1000)), rng.uniform(170, 420)), 1400)))
        moment += rng.uniform(0.03, 0.09)
    return at(long, *bumps, (0, 0.6 / np.abs(scrape).max(), scrape), (0.12, 0.30, kenney("creak1", 0.6)), (1.0, 0.28, kenney("creak2", 0.62)))


def camera() -> np.ndarray:
    """Cvaknutí závěrky, měkké bouchnutí blesku a slabé pískání nabíjení."""
    shut = highpass(load(PADLOCK, 0.44, 0.52), 250)
    t = times(0.30)
    flash = band(noise(0.30, 180), 700, 6000) * np.exp(-t * 17) * (1 - np.exp(-t * 300))
    long = 0.75
    pitch = curve(long, [(0, 2200), (0.5, 4200), (1, 5200)])
    charge = np.sin(2 * np.pi * np.cumsum(pitch) / RATE) * curve(long, [(0, 0), (0.15, 1), (0.6, 0.6), (1, 0)])
    return at(1.1, (0, 0.9, shut), (0.02, 0.55 / np.abs(flash).max(), flash), (0.13, 0.75, kenney("metalLatch", 1.5)[int(RATE * 0.02) :]), (0.25, 0.035, charge))


# --- srdíčka -------------------------------------------------------------------------------------
def heart_lost() -> np.ndarray:
    notes = [(0.0, 0.9, 392.0), (0.17, 0.85, 311.1), (0.36, 1.0, 261.6)]
    return lowpass(at(1.15, *[(s, g, bell(f, 0.7, 6.5)) for s, g, f in notes]), 2500)


def heart_gained() -> np.ndarray:
    notes = [(0.0, 0.7, 523.3), (0.11, 0.75, 659.3), (0.22, 0.8, 784.0), (0.35, 1.0, 1046.5)]
    return at(1.35, *[(s, g, bell(f, 0.95, 4.5)) for s, g, f in notes])


# --- hudba ---------------------------------------------------------------------------------------
def music_loop(path: Path, start: float, period: float, speed: float = 1.0, even: float = 0.0) -> np.ndarray:
    """Skladba se po period vteřinách opakuje. Smyčka začíná na dobu start a její konec se na 30 ms prolne
    s tím, co v originálu začátku předchází, takže přechod je plynulý na vzorek přesně."""
    x, rate = sf.read(path, always_2d=True)
    n, blend, first = int(period * rate), int(0.03 * rate), int(start * rate)
    # Smyčka začíná těsně před dobou, aby šev nepadl na úder bubnu.
    loop = x[first : first + n].copy()
    mix = np.linspace(0, np.pi / 2, blend)[:, None]
    loop[-blend:] = loop[-blend:] * np.cos(mix) + x[first - blend : first] * np.sin(mix)
    if even:
        # Klidná skladba má hlasitější prostředek, pomalu ho ztlumíme.
        window = np.hanning(4 * rate)
        power = np.fft.irfft(np.fft.rfft((loop**2).mean(1)) * np.fft.rfft(window / window.sum(), n), n)
        level = np.roll(np.sqrt(np.maximum(power, 1e-9)), -2 * rate)
        loop *= (level.mean() / level)[:, None] ** even
    if speed != 1.0:
        ratio = Fraction(1 / speed).limit_denominator(200)
        pad = rate
        wrapped = np.concatenate([loop[-pad:], loop, loop[:pad]])
        size = round(n * float(ratio))
        start = round(pad * float(ratio))
        loop = resample_poly(wrapped, ratio.numerator, ratio.denominator, axis=0)[start : start + size]
    return loop


# --- měření a zápis ------------------------------------------------------------------------------
def weighted(x: np.ndarray) -> np.ndarray:
    """Váhový filtr K podle ITU-R BS.1770."""
    k, vh, q = math.tan(math.pi * 1681.974450955533 / RATE), 10 ** (3.999843853973347 / 20), 0.7071752369554196
    vb, a0 = vh**0.4996667741545416, 1 + k / q + k * k
    x = lfilter([(vh + vb * k / q + k * k) / a0, 2 * (k * k - vh) / a0, (vh - vb * k / q + k * k) / a0],
                [1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0], x, axis=0)
    k, q = math.tan(math.pi * 38.13547087602444 / RATE), 0.5003270373238773
    a0 = 1 + k / q + k * k
    return lfilter([1, -2, 1], [1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0], x, axis=0)


def blocks(x: np.ndarray) -> np.ndarray:
    x = x.reshape(len(x), -1)
    size, hop = int(0.4 * RATE), int(0.1 * RATE)
    power = (weighted(np.vstack([x, np.zeros((size, x.shape[1]))])) ** 2).sum(1)
    total = np.concatenate([[0], np.cumsum(power)])
    return np.array([(total[i + size] - total[i]) / size for i in range(0, len(power) - size, hop)]) + 1e-12


def loudest(x: np.ndarray) -> float:
    """Nejhlasitějších 0,4 s v LUFS. Pro krátké zvuky, kde celková hlasitost nedává smysl."""
    return float(-0.691 + 10 * np.log10(blocks(x).max()))


def overall(x: np.ndarray) -> float:
    """Celková hlasitost v LUFS (BS.1770, s oběma branami)."""
    power = blocks(x)
    power = power[-0.691 + 10 * np.log10(power) > -70]
    gate = -0.691 + 10 * np.log10(power.mean()) - 10
    return float(-0.691 + 10 * np.log10(power[-0.691 + 10 * np.log10(power) > gate].mean()))


def limited(x: np.ndarray) -> np.ndarray:
    """Měkký omezovač špiček: ztlumí jen okolí špičky, nic neořízne."""
    top = np.abs(x.reshape(len(x), -1)).max(1)
    need = np.minimum(1, PEAK / np.maximum(top, 1e-9))
    if need.min() >= 1:
        return x
    reach = int(0.004 * RATE)
    held = np.array([need[max(0, i - reach) : i + reach + 1].min() for i in range(len(need))]) if len(need) < 400000 else need
    window = np.hanning(reach) / np.hanning(reach).sum()
    gain = np.convolve(np.pad(held, reach, mode="edge"), window, "same")[reach:-reach]
    return np.clip(x * (gain if x.ndim == 1 else gain[:, None]), -PEAK, PEAK)


def write_music(target: Path, sound: np.ndarray) -> None:
    """Uloží smyčku jako Ogg. Komprese okraje souboru lehce posune, proto se šev několikrát doladí."""
    ramp = np.linspace(0, 1, RATE // 50)[:, None] ** 2
    for _ in range(6):
        # Po blocích: jeden velký zápis do Vorbisu umí libsndfile shodit.
        with sf.SoundFile(target, "w", RATE, sound.shape[1], format="OGG", subtype="VORBIS", compression_level=0.4) as file:
            for i in range(0, len(sound), 8192):
                file.write(sound[i : i + 8192])
        done, _ = sf.read(target, always_2d=True)
        # O kolik se začátek liší od toho, kam konec míří.
        gap = done[0] - (2 * done[-1] - done[-2])
        if np.abs(gap).max() < 0.0015:
            return
        sound = sound.copy()
        sound[-len(ramp) :] += ramp * gap / 2
        sound[: len(ramp)] -= ramp[::-1] * gap / 2


def trimmed(x: np.ndarray) -> np.ndarray:
    loud = np.flatnonzero(np.abs(x) > np.abs(x).max() * 0.004)
    return x[max(0, loud[0] - int(0.002 * RATE)) : loud[-1] + int(0.02 * RATE)]


# Soubor: (výroba, druh, cílová hlasitost v LUFS). Ťuknutí a cvaknutí mají cíl nižší, jinak by se musela ořezat.
VOICE, KNOCK = -16.0, -20.0
SOUNDS = {
    "wolf/whimper.wav": (wolf_whimper, "zvuk", VOICE),
    "wolf/growl.wav": (wolf_growl, "zvuk", VOICE),
    "wolf/bite.wav": (wolf_bite, "zvuk", KNOCK),
    "wolf/bark_happy.wav": (wolf_bark, "zvuk", VOICE),
    "wolf/howl.wav": (wolf_howl, "zvuk", VOICE),
    "bear/snore_loop.wav": (bear_snore, "smyčka", VOICE),
    "bear/grumble.wav": (bear_grumble, "zvuk", VOICE),
    "bear/roar.wav": (bear_roar, "zvuk", VOICE),
    "bear/stomp.wav": (bear_stomp, "zvuk", KNOCK),
    "hen/cluck_soft.wav": (hen_soft, "zvuk", VOICE),
    "hen/cluck_happy.wav": (hen_happy, "zvuk", VOICE),
    "forest/bees_loop.wav": (bees, "smyčka", VOICE),
    "forest/whistle.wav": (whistle, "zvuk", VOICE),
    "forest/twig_snap.wav": (twig_snap, "zvuk", KNOCK),
    "forest/leaves_rustle.wav": (leaves_rustle, "zvuk", KNOCK),
    "forest/rod_cast.wav": (rod_cast, "zvuk", KNOCK),
    "forest/float_plop.wav": (float_plop, "zvuk", KNOCK),
    "forest/fish_out.wav": (fish_out, "zvuk", KNOCK),
    "forest/lock_click.wav": (lock_click, "zvuk", KNOCK),
    "forest/trap_open.wav": (trap_open, "zvuk", KNOCK),
    "forest/hive_fall.wav": (hive_fall, "zvuk", KNOCK),
    "forest/log_drag.wav": (log_drag, "zvuk", KNOCK),
    "home/camera_flash.wav": (camera, "zvuk", KNOCK),
    "music/heart_lost.wav": (heart_lost, "zvuk", VOICE),
    "music/heart_gained.wav": (heart_gained, "zvuk", VOICE),
    "music/chase_loop.ogg": (lambda: music_loop(CAMP / "03.flac", 2.97, 18.0), "hudba", -17.0),
    # O půltón rychleji: 72 s se zkrátí na 68 s.
    "music/family_loop.ogg": (lambda: music_loop(CAMP / "34.flac", 7.97, 72.0, 2 ** (1 / 12), 0.7), "hudba", -17.0),
}


def main() -> None:
    report = {}
    for name, (make, kind, goal) in SOUNDS.items():
        sound = make()
        if kind == "zvuk":
            sound = fade(trimmed(highpass(sound, 35)), 0.002, 0.02)
        elif kind == "smyčka":
            sound = sound - sound.mean()
        measure = overall if kind == "hudba" else loudest
        for _ in range(4):
            sound = limited(sound * 10 ** ((goal - measure(sound)) / 20))
        target = OUT / name
        target.parent.mkdir(parents=True, exist_ok=True)
        if kind == "hudba":
            write_music(target, sound)
        else:
            sf.write(target, np.round(sound * 32767).astype("int16"), RATE, subtype="PCM_16")
        final, _ = sf.read(target, always_2d=True)
        report[name] = {
            "druh": kind, "délka_s": round(len(final) / RATE, 2), "vzorků": len(final), "kanály": final.shape[1],
            "špička_dBFS": round(20 * math.log10(np.abs(final).max()), 1), "nejhlasitější_LUFS": round(loudest(final), 1),
            "celková_LUFS": round(overall(final), 1), "okraje": [round(float(np.abs(final[0]).max()), 4), round(float(np.abs(final[-1]).max()), 4)],
        }
        print(name, report[name])
    (OUT.parent / "mereni.json").write_text(json.dumps(report, ensure_ascii=False, indent=1) + "\n")


if __name__ == "__main__":
    main()
