#!/usr/bin/env python3
"""Vyrobí ikony hry jako SVG se stejným obrysem a stínováním, aby ladily s malovanou loukou.

Použití: .venv/bin/python tools/make_icons.py
"""
import json
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/ui"
INK = "#4a2a14"
LINE = f'stroke="{INK}" stroke-width="5" stroke-linejoin="round" stroke-linecap="round"'
# jméno: (světlá nahoře, tmavá dole)
COLORS = {
    "gold": ("#ffe27a", "#f39a1e"), "red": ("#ff8a80", "#d92f45"), "blue": ("#a8e6ff", "#2f8fd6"),
    "night": ("#c9d2ff", "#6474cf"), "pink": ("#ffc0b5", "#df7568"), "soil": ("#a86f42", "#6b4022"),
    "wood": ("#d9a066", "#9a5f30"), "leaf": ("#b7de6a", "#5f9e34"), "cream": ("#fffaf0", "#f1dcb4"),
    "stone": ("#dcd8cc", "#948f84"), "steel": ("#f4f8fa", "#93a5b0"),
}
# Tyhle barvy dostane jen ikona, která je používá. Starším ikonám se tak soubor nezmění.
MORE_COLORS = {
    "beige": ("#ffeecb", "#e3b673"), "teal": ("#3fa07f", "#14504b"), "autumn": ("#ffb347", "#d9601f"),
    "wolf": ("#7d8798", "#434a59"), "muzzle": ("#c3cad4", "#8b94a3"), "bear": ("#b9794a", "#7a4725"),
    "tan": ("#f3d3a0", "#cf9d62"), "mouse": ("#c9c6ce", "#8b8794"),
    "snow": ("#ffffff", "#dbe6f7"), "beetle": ("#6fa8f5", "#2450b0"),
    "rust": ("#d9803c", "#98481c"),
}


def shape(path: str, color: str, extra: str = LINE) -> str:
    return f'<path d="{path}" fill="url(#{color})" {extra}/>'


def shine(path: str, width: int = 5, opacity: float = 0.75) -> str:
    return (f'<path d="{path}" fill="none" stroke="#fff" stroke-opacity="{opacity}" '
            f'stroke-width="{width}" stroke-linecap="round"/>')


def drop(x: float, y: float, s: float) -> str:
    path = (f"M{x} {y - 30 * s} C{x + 8 * s} {y - 14 * s} {x + 22 * s} {y - 2 * s} {x + 22 * s} {y + 12 * s} "
            f"A{22 * s} {22 * s} 0 0 1 {x - 22 * s} {y + 12 * s} "
            f"C{x - 22 * s} {y - 2 * s} {x - 8 * s} {y - 14 * s} {x} {y - 30 * s}Z")
    return shape(path, "blue") + shine(f"M{x - 12 * s} {y + 10 * s} q1 {10 * s} {9 * s} {13 * s}")


def foot(x: float, y: float, s: float) -> str:
    toes = [(-22, 20), (0, 28), (22, 20)]
    lines = "".join(f"M{x} {y} L{x + a * s} {y + b * s} " for a, b in toes) + f"M{x} {y} L{x} {y - 34 * s}"
    return (f'<path d="{lines}" fill="none" stroke="{INK}" stroke-width="{17 * s}" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<path d="{lines}" fill="none" stroke="#ffab2e" stroke-width="{9 * s}" stroke-linecap="round" stroke-linejoin="round"/>')


def wing(x: float, y: float, side: int) -> str:
    p = lambda a, b: f"{x + a * side} {y + b}"
    return shape(f"M{p(0, 10)} C{p(4, -26)} {p(34, -38)} {p(52, -34)} C{p(50, -24)} {p(46, -20)} {p(42, -16)} "
                 f"C{p(44, -8)} {p(38, -2)} {p(32, 0)} C{p(32, 8)} {p(24, 14)} {p(16, 14)} C{p(12, 20)} {p(4, 18)} {p(0, 10)}Z", "red")


def finger(path: str, width: int, ink: int) -> str:
    return (f'<path d="{path}" fill="none" stroke="{INK}" stroke-width="{width + 2 * ink}" stroke-linecap="round"/>'
            f'<path d="{path}" fill="none" stroke="url(#skin)" stroke-width="{width}" stroke-linecap="round"/>')


# Spokojené kuřátko a na jeho hlavičce ruka. Barva kůže je společná pro celou ruku, proto má přechod podle plátna.
chick_face = (shape("M13 77 A39 39 0 0 1 91 77 C91 108 73 116 52 116 S13 108 13 77Z", "gold")
              + f'<path d="M26 84 q6.5 -12.5 13 0 M65 84 q6.5 -12.5 13 0" fill="none" {LINE}/>'
              + '<path d="M20 96.5 a6 4.3 0 0 1 12 0 a6 4.3 0 0 1 -12 0z M72 96.5 a6 4.3 0 0 1 12 0 a6 4.3 0 0 1 -12 0z" fill="#ff8a6b" fill-opacity=".85"/>'
              + shape("M44 89 Q52 82 60 89 L52 100Z", "red", LINE.replace('"5"', '"4"')))
PALM = "M70 16 C82 8 92 9 102 14 L106 38 C100 48 88 52 77 48 C66 42 62 25 70 16Z"
FINGERS = ["M78 22 Q52 8 32 20", "M76 29 Q42 18 21 34", "M76 38 Q44 30 25 47", "M82 46 Q56 41 42 56"]
# Prsty mají kolem dokola silný obrys, mezi sebou tenčí, aby se v malém neslily.
hand = ('<linearGradient id="skin" gradientUnits="userSpaceOnUse" x1="0" y1="14" x2="0" y2="96">'
        '<stop offset="0" stop-color="#ffe3c4"/><stop offset="1" stop-color="#f2ad78"/></linearGradient>'
        + shape(PALM, "skin", LINE.replace('"5"', '"10"')) + finger("M96 44 Q94 56 82 63", 12, 5)
        + "".join(finger(path, 11, 5) for path in FINGERS) + "".join(finger(path, 11, 3) for path in FINGERS)
        + shape(PALM, "skin", "")
        + shape("M96 7 C100 5 105 4 109 4 C116 16 117 31 114 45 C109 47 104 47 100 46 C104 34 103 20 96 7Z", "blue")
        + f'<path d="M83 52.6 Q89 53 92.5 49.5" fill="none" {LINE}/>' + shine("M80 18 q7 -4 14 -2", 4, 0.7))
# Ukazováček, který ťuká na vajíčko. Špička je vlevo nahoře, kolem ní se rozbíhají vlnky.
FIST = "M56 62 C66 50 86 50 96 60 C106 71 104 90 93 98 C82 105 66 101 58 91 C50 81 49 70 56 62Z"
tap = (hand.split("</linearGradient>")[0].replace('y1="14"', 'y1="24"') + "</linearGradient>"
       + shape("M88 96 L102 80 L114 94 L100 110Z", "blue") + shape(FIST, "skin", LINE.replace('"5"', '"10"'))
       + finger("M38 38 L66 70", 15, 5) + finger("M58 88 Q50 82 54 73", 11, 5) + shape(FIST, "skin", "")
       + finger("M38 38 L66 70", 15, 0) + f'<path d="M66 97 Q58 90 63 81 M78 99 Q70 92 75 84" fill="none" {LINE}/>'
       + shine("M36 35 l8 9", 4, 0.8)
       + f'<path d="M12 40 A27 27 0 0 1 40 12 M20 62 L10 68 M62 20 L68 10" fill="none" '
       + LINE.replace('"5"', '"7"') + "/>")
# Tatáž ruka bez vlnek, prst leží na obrazovce a táhne. Špička je na stejném místě jako u ťuknutí.
drag = tap.split('<path d="M12 40')[0]


# Klávesa se šipkou. Zelená šipka nahoru je skok, tahle je proto hnědá. Je nakreslená dolů, ostatní směry jsou jen otočená šipka.
def keycap(turn: int) -> str:
    return (shape("M20 10 H100 C108 10 112 14 112 22 V98 C112 106 108 112 100 112 H20 C12 112 8 106 8 98 V22 C8 14 12 10 20 10 Z", "wood")
            + shape("M26 10 H94 C100 10 103 13 103 19 V85 C103 91 100 94 94 94 H26 C20 94 17 91 17 85 V19 C17 13 20 10 26 10 Z", "cream", thin(3))
            + f'<g transform="rotate({turn} 60 52)">' + shape("M60 82 L30 50 H48 V24 H72 V50 H90 Z", "soil") + "</g>")


WORM = "M22 78 C30 44 48 44 54 66 S78 92 88 58"
worm = (f'<path d="{WORM}" fill="none" stroke="{INK}" stroke-width="27" stroke-linecap="round"/>'
        f'<path d="{WORM}" fill="none" stroke="#ef9488" stroke-width="18" stroke-linecap="round"/>'
        f'<path d="{WORM}" fill="none" stroke="#ffc4b8" stroke-width="5" stroke-linecap="round" transform="translate(-3 -4)"/>'
        f'<circle cx="86" cy="46" r="17" fill="url(#pink)" {LINE}/><circle cx="81" cy="43" r="3.4" fill="{INK}"/>'
        f'<circle cx="93" cy="43" r="3.4" fill="{INK}"/><path d="M81 52 q6 6 12 0" fill="none" stroke="{INK}" stroke-width="3" stroke-linecap="round"/>')
trough = (shape("M18 66 L102 66 C102 92 88 104 60 104 S18 92 18 66Z", "wood")
          + shape("M12 56 h96 a6 6 0 0 1 0 14 h-96 a6 6 0 0 1 0 -14z", "wood")
          + f'<path d="M34 82 h30 M56 92 h26" stroke="{INK}" stroke-opacity=".45" stroke-width="3" stroke-linecap="round"/>')
branch = (shape("M8 84 L62 56 L66 26 L78 24 L80 48 L108 30 L114 42 L22 100 C14 104 4 92 8 84Z", "wood")
          + f'<path d="M26 88 L56 71 M76 58 L94 47" stroke="{INK}" stroke-opacity=".45" stroke-width="4" stroke-linecap="round"/>'
          + shape("M72 26 C58 22 56 8 66 4 C80 6 82 18 72 26Z", "leaf"))
stump = (shape("M28 54 C30 80 22 94 8 106 H112 C98 94 90 80 92 54 Z", "soil") + shape("M28 54 a32 14 0 0 1 64 0 a32 14 0 0 1 -64 0z", "wood")
         + f'<path d="M46 54 a14 5 0 0 1 28 0 a14 5 0 0 1 -28 0z" fill="none" stroke="{INK}" stroke-opacity=".5" stroke-width="3"/>')
rays = "".join(f'<path d="M60 13 L67 27 L53 27Z" fill="url(#gold)" {LINE} stroke-width="4" transform="rotate({a} 60 60)"/>'
               for a in range(0, 360, 45))
mound = shape("M10 104 C16 80 34 70 60 70 S104 80 110 104 Z", "soil") + shine("M34 84 q12 -7 24 -7", 4, 0.35)

pebble = shape("M22 100 C10 76 26 46 52 42 C80 38 106 62 104 88 C103 98 98 104 90 104 H32 C28 104 24 103 22 100Z", "stone")
HEART = "M60 104 C20 76 12 56 14 40 C17 18 46 12 60 36 C74 12 103 18 106 40 C108 56 100 76 60 104Z"


# Pruhů je jen pět a jsou syté, aby byly poznat i v malém.
RAINBOW = ["#ff4f4a", "#ffc21f", "#3fb84f", "#3a86f0", "#a24fe0"]
rainbow_heart = (f'<clipPath id="heart"><path d="{HEART}"/></clipPath><g clip-path="url(#heart)">'
                 + "".join(f'<rect x="-20" y="{8 + 20 * i}" width="160" height="21" fill="{color}"/>'
                           for i, color in enumerate(RAINBOW))
                 + f'</g><path d="{HEART}" fill="none" {LINE}/>' + shine("M28 44 q2 -14 16 -15", 7))
# Pruhy jdou po těle, ohraničuje je stejná čára jako obyčejnou žížalku.
rainbow_worm = (worm.replace('stroke="#ef9488"', 'stroke="url(#rainbow)"').replace("#ffc4b8", "#ffffff").replace("url(#pink)", "url(#red)")
                + '<linearGradient id="rainbow" gradientUnits="userSpaceOnUse" x1="94" y1="0" x2="14" y2="0">'
                + "".join(f'<stop offset="{i / (len(RAINBOW) - 1)}" stop-color="{color}"/>' for i, color in enumerate(RAINBOW))
                + "</linearGradient>")


def thin(width: float) -> str:
    return LINE.replace('"5"', f'"{width}"')


def oval(x: float, y: float, rx: float, ry: float, fill: str, extra: str = LINE) -> str:
    return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{fill}" {extra}/>'


def stroke(path: str, width: float = 5, opacity: float = 1.0) -> str:
    return (f'<path d="{path}" fill="none" stroke="{INK}" stroke-opacity="{opacity}" stroke-width="{width}" '
            'stroke-linecap="round" stroke-linejoin="round"/>')


def both(part: str) -> str:
    """Stejná věc vlevo i zrcadlově vpravo."""
    return part + f'<g transform="translate(120 0) scale(-1 1)">{part}</g>'


def framed(picture: str) -> str:
    """Obrázek v dřevěném rámečku. Rám leží navrchu, takže zakryje, co z obrázku přečnívá."""
    return ('<path d="M16 16 H104 V104 H16 Z" fill="#fff6e0"/><g transform="translate(0 6)">' + picture + "</g>"
            + shape("M13 5 H107 A8 8 0 0 1 115 13 V107 A8 8 0 0 1 107 115 H13 A8 8 0 0 1 5 107 V13 A8 8 0 0 1 13 5 Z "
                    "M19 19 V101 H101 V19 Z", "wood", thin(4) + ' fill-rule="evenodd"')
            + shine("M14 12 H60", 3, 0.5))


# Stejná schránka jako u domečku: vlevo čelo se štěrbinou, vpravo zvednutý červený praporek.
mailbox = (shape("M52 74 H70 V114 H52 Z", "soil")
           + shape("M34 24 H82 C98 24 108 36 108 52 V80 H34 Z", "wood")
           + stroke("M66 40 H100 M66 66 H102", 3, 0.4)
           + shape("M10 80 V50 C10 34 20 24 34 24 S58 34 58 50 V80 Z", "tan")
           + stroke("M22 50 H46", 7) + shine("M20 38 C23 33 28 31 33 31", 4, 0.6)
           + shape("M80 58 V6 H108 V24 H89 V58 Z", "red", thin(4)) + oval(84.5, 59, 6, 6, "url(#stone)", thin(4)))
joy = (shape("M58 28 C44 24 40 12 46 5 C54 6 58 10 61 16 C64 9 71 6 78 9 C80 20 72 27 62 28 Z", "gold")
       + shape("M12 68 A48 46 0 0 1 108 68 C108 102 86 114 60 114 S12 102 12 68Z", "gold")
       + stroke("M27 67 q9 -17 18 0 M75 67 q9 -17 18 0", 6)
       + "".join(oval(x, 82, 8, 5.5, "#ff8a6b", 'fill-opacity=".85"') for x in (27, 93))
       + shape("M45 76 Q60 84 75 76 C75 94 68 101 60 101 S45 94 45 76Z", "red", thin(4))
       + shape("M42 76 Q60 60 78 76 Q60 86 42 76Z", "autumn", thin(4)))
fish = (shape("M46 34 C56 14 74 14 84 22 L78 44 Z", "gold") + shape("M52 84 C56 98 66 102 76 100 L74 80 Z", "gold")
        + shape("M80 60 C92 52 102 40 114 34 C108 52 108 68 114 86 C102 80 92 68 80 60 Z", "gold")
        + shape("M6 62 C18 36 44 28 62 32 C78 36 88 48 94 60 C86 74 76 86 60 90 C40 92 16 84 6 62 Z", "blue")
        + stroke("M46 42 Q58 60 46 80", 4) + stroke("M62 50 q7 10 0 20 M75 52 q5 8 0 16", 4, 0.45)
        + f'<circle cx="28" cy="55" r="5.5" fill="{INK}"/><circle cx="26.3" cy="53" r="1.9" fill="#fff"/>'
        + stroke("M10 67 q8 5 14 1", 4) + shine("M34 40 q14 -5 26 -1"))
rod = (stroke("M90 14 V74", 4) + shape("M4 104 L84 8 Q92 4 96 12 L20 114 C12 118 0 112 4 104 Z", "wood")
       + stroke("M30 80 L40 88 M37 71 L47 79", 4)
       + stroke("M90 80 V92 A14 14 0 0 1 62 92 L62 86", 14)
       + '<path d="M90 80 V92 A14 14 0 0 1 62 92 L62 86" fill="none" stroke="#c9d6de" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>'
       + oval(90, 58, 11, 13, "#fffaf0", thin(4)) + shape("M79 58 A11 13 0 0 1 101 58 Z", "red", thin(4)))
bite = ('<g transform="rotate(14 60 60)">' + stroke("M60 22 V6", 9) + oval(60, 54, 29, 33, "url(#cream)")
        + shape("M31 54 A29 33 0 0 1 89 54 Z", "red") + shine("M42 46 q3 -13 13 -15", 6) + "</g>"
        + shape("M4 84 C16 72 26 72 38 81 S62 90 76 81 S104 72 116 84 V96 C104 112 82 116 60 116 S16 112 4 96 Z", "blue")
        + shine("M22 96 q14 -7 26 1 M66 101 q14 5 28 -4", 5, 0.8)
        + drop(16, 52, 0.42) + drop(105, 50, 0.42))
mouse = (both(shape("M30 12 A25 25 0 1 0 30 62 A25 25 0 1 0 30 12 Z", "mouse") + oval(30, 38, 14, 15, "url(#pink)", ""))
         + shape("M60 34 C82 34 94 52 92 70 C92 92 76 107 60 107 C44 107 28 92 28 70 C26 52 38 34 60 34 Z", "mouse")
         + both(stroke("M38 88 L14 82 M39 96 L18 102", 4)
                + f'<circle cx="45" cy="68" r="7" fill="{INK}"/><circle cx="43" cy="65.5" r="2.3" fill="#fff"/>')
         + oval(60, 91, 9.5, 7.5, "url(#pink)", thin(4)) + shine("M46 46 q8 -5 17 -4", 5, 0.5))
whistle = ('<g transform="translate(5 0) scale(.92) rotate(-10 60 60)">' + stroke("M56 28 L50 12 M74 26 V8 M92 28 L98 12", 7)
           + shape("M44 44 H114 V66 H79 C80 70 80 74 79 78 A36 36 0 1 1 44 44 Z", "red")
           + shape("M62 44 H80 L70 58 Z", "soil", thin(4)) + oval(44, 80, 13, 13, "url(#soil)", thin(4))
           + shine("M20 74 q2 -13 14 -19", 5) + "</g>")
feather = ('<g transform="rotate(38 60 60)">' + stroke("M60 84 C60 98 57 108 52 118", 9)
           + shape("M70 0 C88 20 92 44 85 62 L74 60 L82 71 C80 78 77 82 73 86 C78 92 72 98 66 94 C62 101 53 99 53 92 "
                   "C45 95 40 88 45 82 C41 79 39 75 38 71 L48 66 L36 61 C32 38 46 12 70 0 Z", "rust")
           + '<path d="M69 4 C78 14 84 25 86 36 Q76 27 65 30 Q53 28 42 38 C46 23 56 11 69 4 Z" fill="#5e2810" fill-opacity=".5"/>'
           + '<path d="M68 14 C62 36 60 60 60 88" fill="none" stroke="#ffd9a8" stroke-width="5" stroke-linecap="round"/></g>')
feather_green = (stroke("M32 92 C30 102 26 110 20 116", 9)
                 + shape("M18 86 C2 42 34 2 78 5 C102 7 116 26 115 58 C108 46 101 39 92 36 L95 50 L82 37 C75 37 70 40 66 45 "
                         "L68 58 L58 53 C53 61 50 69 49 77 L41 74 L46 88 C47 95 40 99 35 95 C28 100 20 95 18 86 Z", "teal")
                 + '<path d="M32 90 C24 56 40 21 76 20 C90 20 101 28 107 40" fill="none" stroke="#bfe8cf" stroke-width="4.5" stroke-linecap="round"/>')
white_feather = ('<g transform="rotate(14 60 60)">' + stroke("M60 88 C60 100 59 108 57 117", 9)
                 + shape("M66 1 C88 18 95 44 88 66 L75 62 L84 76 C80 86 74 93 66 97 C61 101 56 100 52 96 C45 92 39 85 36 77 "
                         "L48 70 L33 66 C28 40 42 14 66 1 Z", "snow")
                 + '<path d="M66 14 C60 38 59 62 60 92" fill="none" stroke="#9db2d6" stroke-width="4.5" stroke-linecap="round"/></g>')
leaf = ('<g transform="rotate(18 60 60)">' + stroke("M60 84 C60 98 58 106 54 114", 8)
        + shape("M60 4 L71 25 L84 18 L81 42 L95 32 L98 42 L114 42 L103 57 L110 66 L84 79 L87 91 L60 87 "
                "L33 91 L36 79 L10 66 L17 57 L6 42 L22 42 L25 32 L39 42 L36 18 L49 25 Z", "autumn")
        + stroke("M60 86 V30 M60 80 L88 52 M60 80 L32 52", 4, 0.6) + "</g>")
mother = (shape("M78 82 C88 74 94 62 104 58 L104 102 H80 Z", "wood", thin(4))
          + shape("M42 34 C34 22 44 14 51 21 C54 10 67 11 67 22 C76 18 82 28 74 37 Z", "red", thin(4))
          + shape("M24 104 C22 88 34 78 36 58 C36 40 45 31 57 31 C71 31 80 42 80 56 C80 74 98 84 98 104 Z", "beige", thin(4))
          + shape("M38 62 C28 64 28 82 37 82 C44 82 45 70 44 62 Z", "red", thin(3.5))
          + shape("M40 48 L22 58 L42 65 Z", "autumn", thin(4))
          + f'<circle cx="54" cy="50" r="5" fill="{INK}"/>' + oval(64, 62, 6, 4.5, "#ff8a6b", 'fill-opacity=".8"'))
father = (shape("M52 104 C46 84 48 66 44 54 C38 34 18 30 8 44 L10 104 H52 Z", "teal", thin(4))
          + stroke("M34 104 C36 84 34 66 22 54", 4, 0.6)
          + shape("M50 42 C36 34 40 20 51 24 C48 8 63 6 67 18 C73 6 87 11 83 23 C94 22 95 36 83 42 Z", "red", thin(4))
          + shape("M36 104 C36 90 46 78 47 60 C47 44 55 35 67 35 C80 35 87 45 87 58 C87 78 95 88 96 104 Z", "autumn", thin(4))
          + shape("M80 64 C76 74 77 90 85 90 C94 90 95 74 90 64 Z", "red", thin(3.5))
          + shape("M84 49 L106 59 L84 67 Z", "gold", thin(4)) + f'<circle cx="73" cy="53" r="5" fill="{INK}"/>')


def beetle_legs(width: float, color: str) -> str:
    return "".join(f'<path d="M{60 + 26 * s} {y} L{60 + 46 * s} {y + bend} L{60 + 52 * s} {y + 2.4 * bend}" fill="none" '
                   f'stroke="{color}" stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round"/>'
                   for s in (-1, 1) for y, bend in ((58, -7), (76, 3), (92, 8)))


beetle = (beetle_legs(15, INK) + beetle_legs(6, "#ffab2e")
          + both(shape("M50 34 C30 32 22 16 36 4 C34 14 40 18 47 17 C43 11 45 6 50 5 C50 14 56 20 58 32 Z", "gold"))
          + oval(60, 42, 21, 16, "url(#beetle)")
          + shape("M60 52 C86 50 96 68 93 86 C90 106 76 115 60 115 C44 115 30 106 27 86 C24 68 34 50 60 52 Z", "beetle")
          + stroke("M60 54 V113", 4) + both(oval(48, 38, 7.5, 8.5, "#fff", thin(3)) + oval(49, 37, 3.6, 4.4, INK, ""))
          + shine("M37 84 q-1 -15 11 -21", 6, 0.65))


def band(x: float, y: float, half: float, high: float) -> str:
    r = high / 2
    return shape(f"M{x - half + r} {y} H{x + half - r} A{r} {r} 0 0 1 {x + half - r} {y + high} "
                 f"H{x - half + r} A{r} {r} 0 0 1 {x - half + r} {y} Z", "gold")


hive = (band(48, 14, 22, 24) + band(48, 34, 35, 26) + band(48, 86, 34, 26) + band(48, 58, 43, 30)
        + oval(48, 82, 13, 14, "url(#soil)")
        + oval(86, 18, 9, 14, "#eaf7ff", thin(4) + ' transform="rotate(-24 86 18)"')
        + oval(101, 20, 8, 12, "#eaf7ff", thin(4) + ' transform="rotate(20 101 20)"')
        + oval(93, 40, 22, 15, "url(#gold)") + stroke("M92 28 V52 M103 30 V50", 6)
        + f'<circle cx="80" cy="38" r="3.4" fill="{INK}"/>')
wolf = (both(shape("M20 62 L16 6 L56 32 Z", "wolf") + '<path d="M28 44 L26 22 L42 33 Z" fill="#e2a59b"/>')
        + shape("M60 27 C78 27 93 36 98 52 L114 76 L99 78 L101 92 L86 92 C78 106 69 114 60 114 S42 106 34 92 L19 92 "
                "L21 78 L6 76 L22 52 C27 36 42 27 60 27 Z", "wolf")
        + shape("M60 62 C68 66 82 76 82 88 C80 102 70 109 60 109 S40 102 38 88 C38 76 52 66 60 62 Z", "muzzle", "")
        + both(oval(39, 60, 8.5, 7.5, "#ffc84a", thin(4)) + f'<circle cx="41" cy="60" r="3.8" fill="{INK}"/>')
        + f'<path d="M48 78 Q60 70 72 78 Q70 89 60 91 Q50 89 48 78 Z" fill="{INK}"/>' + stroke("M60 88 V95 M48 95 Q54 102 60 95 Q66 102 72 95", 4))
bear = (both(shape("M28 8 A21 21 0 1 0 28 50 A21 21 0 1 0 28 8 Z", "bear") + oval(28, 30, 10.5, 11, "url(#tan)", ""))
        + shape("M60 18 C92 18 110 42 110 68 C110 98 88 112 60 112 S10 98 10 68 C10 42 28 18 60 18 Z", "bear")
        + oval(60, 86, 28, 22, "url(#tan)", thin(4))
        + both(f'<circle cx="36" cy="58" r="6.5" fill="{INK}"/><circle cx="34" cy="55.5" r="2.2" fill="#fff"/>')
        + oval(60, 76, 12, 8.5, INK, "") + stroke("M60 82 V92 M47 92 Q53 100 60 92 Q67 100 73 92", 4)
        + shine("M32 38 q9 -9 22 -10", 5, 0.4))
pencil = ('<g transform="rotate(45 60 60)">' + shape("M44 20 C44 6 76 6 76 20 V30 H44 Z", "red") + shape("M44 30 H76 V84 H44 Z", "gold")
          + shape("M44 84 H76 L60 114 Z", "cream") + f'<path d="M54 103 H66 L60 114 Z" fill="{INK}" {LINE}/>'
          + shine("M54 38 V74", 6, 0.7) + "</g>")
# Smutný smajlík. Samotná kapka by vypadala jako voda nebo žízeň.
sad = (f'<circle cx="60" cy="60" r="50" fill="url(#gold)" {LINE}/>' + shine("M22 48 A42 42 0 0 1 46 22")
       + oval(42, 56, 6, 8, INK, "") + oval(78, 56, 6, 8, INK, "")
       + stroke("M28 44 Q36 40 45 34 M92 44 Q84 40 75 34", 6) + stroke("M40 90 Q60 70 80 90", 7) + drop(90, 80, 0.62))
# Pípající kuřátko: otevřený zobáček a od něj vlnky zvuku.
peep = (shape("M10 78 A40 40 0 0 1 90 78 C90 108 72 116 50 116 S10 108 10 78Z", "gold")
        + shape("M44 40 C34 34 34 22 40 18 C48 20 50 28 51 34 C54 28 60 26 65 29 C65 36 58 41 50 41 Z", "gold")
        + "".join(oval(x, 74, 5.5, 7, INK, "") for x in (28, 70)) + shape("M34 90 Q50 72 66 90 Q50 112 34 90Z", "red")
        + shape("M32 88 L49 72 L68 88 Q50 82 32 88Z", "autumn", thin(4))
        + f'<path d="M84 44 Q92 34 88 22 M98 52 Q112 34 104 12" fill="none" {LINE.replace(chr(34) + "5" + chr(34), chr(34) + "8" + chr(34))}/>')
# Nota, která vyletí nad louku. Je světlá, tmavá by v trávě nebyla vidět.
tune = "".join(
    f'<path d="M44 88 V28 L94 16 V76" fill="none" stroke="{color}" stroke-width="{width}" stroke-linejoin="round" stroke-linecap="round"/>'
    + oval(33, 90, 15 + more, 12 + more, color, "") + oval(83, 78, 15 + more, 12 + more, color, "")
    for color, width, more in ((INK, 24, 6), ("#ffe58a", 13, 0)))
# Náročnost: nízký kopeček a vysoká skalnatá hora, na obojím je vlajka, kam se dá dojít.
def flag(x: float, y: float) -> str:
    return (f'<path d="M{x} {y} V{y - 34}" fill="none" stroke="{INK}" stroke-width="6" stroke-linecap="round"/>'
            + shape(f"M{x} {y - 34} L{x + 26} {y - 25} L{x} {y - 15} Z", "red", thin(4)))


easy = (flag(60, 66) + shape("M6 102 C22 70 42 62 60 62 S98 70 114 102 Q60 112 6 102 Z", "leaf")
        + shine("M28 86 C36 76 46 72 56 71", 5, 0.6))
hard = (flag(62, 40) + shape("M4 106 L30 66 L40 74 L62 36 L82 68 L90 60 L116 106 Q60 114 4 106 Z", "stone")
        + shape("M62 36 L77 60 L68 57 L61 66 L53 58 L46 63 Z", "cream", thin(4))
        + stroke("M36 104 L46 88 M76 100 L68 86 M94 98 L88 86", 4))
# Znovu od začátku: vajíčko, ze kterého se kuřátko líhne, a kolem něj šipka zpátky.
again = (f'<path d="M34 24 A44 44 0 1 0 86 24" fill="none" stroke="{INK}" stroke-width="19" stroke-linecap="round"/>'
         '<path d="M34 24 A44 44 0 1 0 86 24" fill="none" stroke="#ff9d3c" stroke-width="10" stroke-linecap="round"/>'
         + shape("M12 34 L44 4 L50 38 Z", "autumn")
         + shape("M60 30 C76 30 85 52 85 66 C85 82 74 90 60 90 S35 82 35 66 C35 52 44 30 60 30 Z", "cream")
         + "".join(oval(x, y, 4, 4, "#e9a86a", "") for x, y in ((52, 54), (70, 62), (56, 76))) + shine("M44 60 q2 -14 10 -20", 4, 0.8))
# Smazat hru: koš a v něm to, co kuřátko našlo.
erase = (f'<g transform="translate(6 -6) rotate(-18 40 40) scale(.58)">{feather}</g>'
         + shape("M82 6 L89 20 L105 22 L93 33 L96 49 L82 41 L68 49 L71 33 L59 22 L75 20 Z", "gold")
         + shape("M20 48 H100 L92 108 C92 114 28 114 28 108 Z", "steel") + shape("M12 40 H108 V54 H12 Z", "stone")
         + stroke("M42 68 L45 98 M60 68 V98 M78 68 L75 98", 6))
ICONS = {
    "push": pebble + shine("M36 66 q8 -12 22 -13", 6, 0.6)
    + shape("M8 22 H52 V8 L84 31 L52 54 V40 H8 Z", "gold"),
    "sickle": shape("M44 74 C22 40 50 8 92 14 C108 17 114 28 114 40 C98 24 60 24 60 66 Z", "steel")
    + shine("M46 54 C42 34 60 22 82 22", 4, 0.8)
    + shape("M40 66 L64 78 L36 112 C28 116 16 110 18 100 Z", "wood"),
    "cut": shape("M14 110 C20 88 18 70 10 52 C28 66 32 82 32 96 C36 78 44 66 58 58 C48 78 50 96 54 110 Z", "leaf")
    + shape("M66 110 C66 98 72 88 84 80 C80 92 82 100 88 110 Z", "leaf")
    + shape("M52 58 C40 32 60 8 94 12 C108 15 114 25 114 36 C100 23 68 24 66 52 Z", "steel")
    + shape("M48 52 L70 62 L58 86 C52 90 40 86 42 76 Z", "wood"),
    "key": f'<g transform="rotate(-45 60 60)">'
    + shape("M50 51 A24 24 0 1 0 50 69 H80 V86 H91 V69 H99 V81 H110 V51 Z M37 60 A9 9 0 1 0 19 60 A9 9 0 1 0 37 60 Z", "gold", LINE + ' fill-rule="evenodd"')
    + shine("M54 56 H100", 4, 0.7) + "</g>",
    "note": f'<path d="M44 88 V26 L96 14 V76" fill="none" stroke="{INK}" stroke-width="18" stroke-linejoin="round"/>'
    f'<path d="M44 88 V26 L96 14 V76" fill="none" stroke="#5f9e34" stroke-width="8" stroke-linejoin="round"/>'
    + shape("M44 24 L96 12 V32 L44 44 Z", "leaf")
    + shape("M50 90 a18 14 -18 1 1 -36 4 a18 14 -18 1 1 36 -4z", "leaf") + shape("M102 78 a18 14 -18 1 1 -36 4 a18 14 -18 1 1 36 -4z", "leaf"),
    "stick": branch,
    "give": f'<g transform="translate(6 46) scale(.9 .72)">{branch}</g>' + shape("M46 6 H74 V32 H92 L60 62 L28 32 H46 Z", "gold"),
    "knock": stump + f'<path d="M22 34 q-9 -12 0 -24 M98 34 q9 -12 0 -24 M44 24 V8 M60 20 V4 M76 24 V8" fill="none" {LINE} stroke-width="7"/>',
    "energy": shape("M70 8 L26 68 H54 L44 112 L94 48 H64 Z", "gold") + shine("M64 26 L42 58"),
    "heart": shape(HEART, "red")
    + shine("M28 44 q2 -14 16 -15", 7),
    # Duhové srdíčko: pruhy pod stejným obrysem a leskem.
    "heart_rainbow": rainbow_heart,
    "pet": chick_face + hand,
    "tap": tap, "drag": drag,
    "press_down": keycap(0), "press_left": keycap(90), "press_up": keycap(180), "press_right": keycap(270),
    "sleep": shape("M74 12 A50 50 0 1 0 108 76 A40 40 0 0 1 74 12Z", "night") + shine("M30 52 q4 -18 20 -26", 5, 0.6)
    + shape("M94 18 l4 10 10 4 -10 4 -4 10 -4 -10 -10 -4 10 -4z", "gold", LINE.replace('"5"', '"3"')),
    "sun": rays + f'<circle cx="60" cy="60" r="29" fill="url(#gold)" {LINE}/>' + shine("M42 56 q3 -13 16 -15"),
    "dig": mound + foot(60, 52, 1.05),
    "jump": shape("M60 8 L94 46 H75 V72 H45 V46 H26 Z", "leaf") + shine("M58 20 L42 38")
    + shape("M22 98 C26 82 46 82 60 90 C74 82 94 82 98 98 Z", "leaf"),
    "fly": wing(62, 62, 1) + wing(58, 62, -1) + shape("M60 40 C74 44 78 66 60 86 C42 66 46 44 60 40Z", "red")
    + f'<path d="M34 100 h20 M66 100 h20 M50 110 h20" stroke="{INK}" stroke-opacity=".55" stroke-width="5" stroke-linecap="round"/>',
    "drink": shape("M8 92 C24 80 36 80 52 90 S84 100 112 86 V110 H8 Z", "blue")
    + drop(60, 46, 1.25),
    "pour": trough + drop(60, 28, 0.85),
    "water": drop(60, 58, 1.55),
    "thirsty": trough + f'<path d="M26 63 h68" stroke="#6b4022" stroke-width="5" stroke-linecap="round"/>' + drop(60, 28, 0.78),
    "skip": shape("M16 26 L58 60 L16 94 Z", "gold") + shape("M58 26 L100 60 L58 94 Z", "gold") + shine("M24 40 L38 51", 5, 0.7),
    "play": shape("M30 14 L104 60 L30 106 Z", "leaf") + shine("M39 32 L62 47", 6, 0.7),
    "leave": shape("M14 10 H70 V110 H14 Z", "wood") + shape("M24 20 H60 V110 H24 Z", "cream", thin(3))
    + shape("M46 48 H78 V28 L112 63 L78 98 V78 H46 Z", "red") + shine("M52 56 H82", 5, 0.6),
    "sad": sad,
    "eye": shape("M8 62 C28 26 92 26 112 62 C92 98 28 98 8 62Z", "cream") + oval(60, 62, 24, 24, "url(#autumn)")
           + oval(60, 62, 11, 11, INK) + '<circle cx="69" cy="53" r="6" fill="#fff"/>',
    "alert": shape("M46 12 H74 L69 74 H51 Z", "red") + f'<circle cx="60" cy="95" r="13" fill="url(#red)" {LINE}/>'
    + shine("M55 22 L57 54"),
    "worm": worm, "rainbow_worm": rainbow_worm,
    "nothing": f'<g opacity=".7">{worm}</g>' + f'<path d="M22 22 L98 98 M98 22 L22 98" stroke="{INK}" stroke-width="19" stroke-linecap="round"/>'
    '<path d="M22 22 L98 98 M98 22 L22 98" stroke="#ea4b45" stroke-width="10" stroke-linecap="round"/>',
    # Ztracené srdíčko: stejný obrys, uvnitř je jen prohlubeň. Světlý lem je vidět i na tmavém pozadí.
    "heart_empty": f'<path d="{HEART}" fill="none" stroke="#fff1d2" stroke-width="13" stroke-linejoin="round"/>'
    f'<path d="{HEART}" fill="{INK}" fill-opacity=".45" {LINE}/>',
    "joy": joy, "fish": fish, "rod": rod, "bite": bite, "mouse": mouse, "beetle": beetle, "whistle": whistle, "feather": feather,
    "white_feather": white_feather,
    "feather_green": feather_green, "mailbox": mailbox, "photo": framed(mother), "photo_father": framed(father), "hive": hive, "leaf": leaf,
    "wolf": wolf, "bear": bear, "pencil": pencil, "peep": peep, "tune": tune,
    "easy": easy, "hard": hard, "again": again, "erase": erase,
    "yes": shape("M12 62 L30 44 L50 64 L90 20 L108 38 L50 100 Z", "leaf") + shine("M30 54 L50 74 L88 32", 5, 0.5),
    "no": shape("M20 38 L38 20 L60 42 L82 20 L100 38 L78 60 L100 82 L82 100 L60 78 L38 100 L20 82 L42 60 Z", "red")
    + shine("M30 38 L38 30 M82 30 L90 38", 5, 0.6),
    "arrow": shape("M24 12 L108 60 L24 108 L42 60 Z", "gold") + shine("M42 34 L78 55", 7, 0.6),
    # Podklad tlačítka a bublina nad hlavou.
    "button": f'<circle cx="60" cy="63" r="54" fill="{INK}" fill-opacity=".28"/>'
    f'<circle cx="60" cy="58" r="53" fill="url(#wood)" {LINE.replace(chr(34) + "5" + chr(34), chr(34) + "3" + chr(34))}/>'
    '<circle cx="60" cy="58" r="43" fill="url(#cream)" stroke="#7d4a22" stroke-width="2.5"/>'
    + shine("M17 44 A46 46 0 0 1 48 13", 3, 0.5),
    "bubble": f'<path d="M60 116 L47 97 A48 48 0 1 1 73 97 Z" fill="#fff1d2" fill-opacity=".78" stroke="#7d4a22" '
    'stroke-opacity=".8" stroke-width="3" stroke-linejoin="round"/>',
}
NAMES = {
    "push": "odvalit kámen", "sickle": "srp", "cut": "sekat", "key": "klíč od vlkovy pasti", "note": "písnička", "stick": "dřívko", "give": "položit dřívko", "knock": "zaťukat na pařez",
    "energy": "energie", "heart": "život", "heart_rainbow": "život duhového kuřátka", "pet": "pohlazení", "tap": "ťuknutí na vajíčko", "drag": "prst, který táhne po obrazovce",
    "press_down": "klávesa se šipkou dolů", "press_left": "klávesa se šipkou doleva", "press_up": "klávesa se šipkou nahoru", "press_right": "klávesa se šipkou doprava",
    "sleep": "spánek a noc", "sun": "den", "dig": "hrabání",
    "jump": "skok", "fly": "let", "drink": "nabrat vodu", "pour": "nalít vodu do korýtka", "water": "voda v zobáčku",
    "thirsty": "žízeň", "sad": "smutek, smutný smajlík se slzou", "skip": "přeskočit úvod", "play": "hrát dál", "leave": "odejít na úvodní obrazovku", "alert": "pozor, něco se děje", "eye": "medvěd má otevřené oko", "worm": "žížalka", "rainbow_worm": "duhová žížalka",
    "heart_empty": "ztracené srdíčko", "joy": "radost, usměvavé kuřátko", "fish": "ryba", "rod": "prut",
    "bite": "splávek se potápí, teď klepnout", "mouse": "myška", "beetle": "brouček", "whistle": "píšťalka", "feather": "rezavohnědé pírko po mamince",
    "white_feather": "bílé pírko, jedno mávnutí za letu",
    "feather_green": "zelené pírko z ocasu kohouta", "mailbox": "otevřít schránku", "photo": "fotografie s mámou", "photo_father": "fotografie s tátou",
    "hive": "úl s včelou", "leaf": "listí", "wolf": "vlk", "bear": "medvěd",
    "arrow": "šipka k tomu, kdo je mimo obrazovku",
    "peep": "zapípat", "tune": "nota nad tím, kdo pípl", "pencil": "přejmenovat", "yes": "potvrdit jméno", "no": "nechat staré jméno",
    "easy": "lehčí hra, nízký kopeček", "hard": "těžší hra, vysoká hora", "again": "začít znovu od vajíčka", "erase": "smazat uloženou hru, koš s nalezenými věcmi",
    "nothing": "nic tu není", "button": "podklad tlačítka", "bubble": "bublina nad hlavou",
}


def gradients(colors: dict[str, tuple[str, str]]) -> str:
    return "".join(
        f'<linearGradient id="{name}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{light}"/>'
        f'<stop offset="1" stop-color="{dark}"/></linearGradient>' for name, (light, dark) in colors.items())


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    catalog_file = ROOT / "assets/catalog.json"
    catalog = json.loads(catalog_file.read_text())
    for name, content in ICONS.items():
        more = {color: tones for color, tones in MORE_COLORS.items() if f"url(#{color})" in content}
        made = catalog.get(f"ui/{name}.svg", {}).get("date", date.today().isoformat())
        (OUT / f"{name}.svg").write_text(
            f'<svg xmlns="http://www.w3.org/2000/svg" width="192" height="192" viewBox="0 0 120 120">'
            f"<defs>{gradients(COLORS)}{gradients(more)}</defs>{content}</svg>\n")
        catalog[f"ui/{name}.svg"] = {
            "description": f"ikona: {NAMES[name]}", "origin": "vyrobeno pro hru", "tool": "tools/make_icons.py",
            "license": "vlastní", "date": made, "size": [192, 192]}
    catalog_file.write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + "\n")
    print(f"Hotovo, {len(ICONS)} ikon.")


main()
