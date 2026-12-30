#!/usr/bin/env python3
"""Hranice mezi složkami, katalog souborů, licence, úplnost obsahu a nastavení vydání (viz docs/architecture.md)."""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ALLOWED_LICENSES = {"vlastní", "CC0-1.0", "OFL-1.1"}
CATALOG_KEYS = {"description", "origin", "tool", "license", "date", "size"}
# Co smí postava dělat, musí umět předvést její tělo.
BODIES = {"chicks": lambda name: "world/chick_body.gd", "animals": lambda name: f"world/{name}_body.gd"}
# Co smí logika použít z Godotu: hodnoty, náhodu, výpočty v rovině a soubory. Nic, co kreslí, hraje nebo čte vstup.
CORE_ENGINE = re.compile(
    r"RefCounted|Resource|Array|Dictionary|String|StringName|Variant|Callable|Signal|Error|Vector[234]i?|Rect2i?|Transform2D|"
    r"Packed\w+Array|JSON|RandomNumberGenerator|Geometry2D|AStar2D|AStarGrid2D|FileAccess|DirAccess|ResourceLoader"
)
# Jména tříd. Konstanty psané velkými písmeny třídy nejsou, jen OS.
CLASS_NAME = re.compile(r"(?<![.\w])(?:OS|[A-Z]\w*[a-z]\w*)\b")
problems: list[str] = []


def code(path: Path) -> str:
    return "\n".join(line.split("#")[0] for line in path.read_text().splitlines())


def report(file: Path, text: str) -> None:
    problems.append(f"{file.relative_to(ROOT)}: {text}")


def used_classes(path: Path) -> list[str]:
    text = re.sub(r'"(?:\\.|[^"\\\n])*"', '""', path.read_text())
    return sorted(set(CLASS_NAME.findall(re.sub(r"#.*", "", text))))


def scripts(folder: str) -> dict[Path, str]:
    return {file: code(file) for file in sorted((ROOT / folder).rglob("*.gd"))}


def classes(folder: str) -> set[str]:
    return set(re.findall(r"^class_name (\w+)", "\n".join(scripts(folder).values()), re.M))


core_classes, view_classes = classes("core"), classes("world") | classes("ui")
# I vnitřní třídy, výčty a pojmenované skripty logiky.
core_names = core_classes | set(re.findall(r"^\s*(?:class|enum|const) (\w+)", "\n".join(scripts("core").values()), re.M))
for file, text in scripts("core").items():
    for name in used_classes(file):
        if name in view_classes:
            report(file, f"logika nesmí znát obraz ani ovládání ({name}), ať vrátí událost a world/ ji ukáže")
        elif name not in core_names and not CORE_ENGINE.fullmatch(name):
            report(file, f"třída {name} není v seznamu pro logiku. Obraz, zvuk a vstup patří do world/ nebo ui/, "
                   "třídu na pouhé počítání přidej do CORE_ENGINE v tools/check_project.py")
    for path in re.findall(r"res://(?!core/|content/)[\w/.%]*", text):
        report(file, f"logika smí číst jen z content/, ne {path}")
for file in (ROOT / "core").rglob("*"):
    if file.is_file() and file.suffix not in {".gd", ".uid"}:
        report(file, "do core/ patří jen skripty, scény a shadery do world/")

for file, text in scripts("ui").items():
    for name in used_classes(file):
        if name in core_classes | classes("world"):
            report(file, f"ovládání nesmí znát {name}, ať vyšle signál a hodnoty dostane od world/main.gd")

# Pozná jen proměnné, které mají v celém souboru napsaný typ z core/. Typ odvozený přes := nesleduje.
for file, text in scripts("world").items():
    types = re.findall(r"\b(\w+): (\w+)", text) + re.findall(r"\b(?:var|for) (\w+) (:=|in) ", text)
    logic = {name for name, kind in types if kind in core_classes} - {name for name, kind in types if kind not in core_classes}
    for path, name in re.findall(r'^\s*((\w+)\.[\w.\[\]&"]+) [-+*/]?= ', text, re.M):
        if name in logic and file != ROOT / "world/main.gd":
            report(file, f"mění stav hry ({path}). Do logiky zapisuje jen world/main.gd, změnu přesuň do core/")

for file in (ROOT / "content").rglob("*"):
    if file.is_file() and file.suffix != ".tres":
        report(file, "content/ smí obsahovat jen data .tres, kód patří do core/ a obrázky do assets/")
    elif file.is_file():
        text = file.read_text()
        for kind in sorted(set(re.findall(r'^\[(?:gd|sub)_resource type="(\w+)"', text, re.M)) - {"Resource"}):
            report(file, f"v datech je vložený {kind}, kód patří do core/ nebo world/")
        for path in re.findall(r'^\[ext_resource .*?path="([^"]*)"', text, re.M):
            if not re.fullmatch(r"res://(core/\w+_data\.gd|content/.+\.tres)", path):
                report(file, f"data smí odkazovat jen na core/*_data.gd a jiná data, ne na {path}")

for file in sorted((ROOT / "content/animals").rglob("*.tres")):
    if not (ROOT / (body := BODIES["animals"](file.parent.name))).exists():
        report(file, f"zvíře nemá tělo, nedá se nakreslit. Přidej {body}, nebo jiné tělo zapiš do BODIES v tools/check_project.py")

# Ikony: z reakcí v datech, z přání a záměrů v logice a z funkcí, které vybírají přání nebo nabídku tlačítka.
CHOICE = r'&"(\w*)"(?:.* else &"(\w+)")?'
icons = [(file, re.findall(r'^icon = &"(\w+)"', file.read_text(), re.M)) for file in (ROOT / "content").rglob("*.tres")]
for file, text in scripts("core").items():
    found = re.findall(rf"\b(?:wish|icon) = {CHOICE}", text)
    for body in re.findall(r"^func (?:icon|_wish|context|_?offer\w*)\(.*\n((?:\t.*\n|\n)*)", text + "\n", re.M):
        found += re.findall(rf"return {CHOICE}", body)
    icons.append((file, [name for pair in found for name in pair if name]))
for file, names in icons:
    for name in sorted(set(names)):
        if not (ROOT / f"assets/ui/{name}.svg").exists():
            report(file, f"ikona „{name}“ neexistuje. Oprav jméno, nebo přidej assets/ui/{name}.svg")

for folder in ("core", "world", "ui", "content"):
    for file in (ROOT / folder).rglob("*"):
        if file.suffix in {".gd", ".tscn", ".tres"} and "res://temp" in file.read_text():
            problems.append(f"{file.relative_to(ROOT)}: hra nesmí používat temp/")

for group, body_of in BODIES.items():
    for file in (ROOT / "content" / group).rglob("*.tres"):
        body = body_of(file.parent.name)
        shown = set(re.findall(r'&"(\w+)"', (ROOT / body).read_text())) if (ROOT / body).exists() else set()
        for intent in sorted(set(re.findall(r'^intent = &"(\w+)"', file.read_text(), re.M))):
            if intent not in shown:
                problems.append(f"{file.relative_to(ROOT)}: chybí animace „{intent}“ v {body}")

catalog = json.loads((ROOT / "assets/catalog.json").read_text())
files = {
    str(f.relative_to(ROOT / "assets"))
    for f in (ROOT / "assets").rglob("*")
    if f.is_file() and f.suffix not in {".import", ".uid"} and f.name != "catalog.json"
}
problems += [f"assets/{f}: chybí v catalog.json" for f in sorted(files - set(catalog))]
problems += [f"assets/{f}: je v katalogu, ale soubor chybí" for f in sorted(set(catalog) - files)]
for name, entry in catalog.items():
    if missing := CATALOG_KEYS - set(entry):
        problems.append(f"assets/{name}: v katalogu chybí {sorted(missing)}")
    if entry.get("license") not in ALLOWED_LICENSES:
        problems.append(f"assets/{name}: nepovolená licence {entry.get('license')!r}")
    size = entry.get("size")
    if not isinstance(size, list) or not size or any(type(number) not in (int, float) for number in size):
        problems.append(f"assets/{name}: rozměry nejsou jen čísla: {size!r}")

# Verze a licence vydané hry. Klíč ani heslo do repa nepatří, export je dostane proměnnými prostředí.
presets = ROOT / "export_presets.cfg"
version = re.search(r'^config/version="(.+)"$', (ROOT / "project.godot").read_text(), re.M).group(1)
text = presets.read_text()
if f'version/name="{version}"' not in text:
    report(presets, f"verze pro Android není {version} jako v project.godot")
if len(set(re.findall(r"^exclude_filter=.*$", text, re.M))) != 1:
    report(presets, "každá platforma vynechává jiné soubory")
for name in re.findall(r'^(keystore/\w+)="?[^"\n]', text, re.M):
    report(presets, f"{name} do repa nepatří")

# Bez téhle řádky Godot na telefonech (PowerVR, Mali, Adreno, Apple) vynechá první kreslení hloubky
# a tráva překryje domeček, stromy i zvířata. Na počítači není nic vidět (T26).
project = (ROOT / "project.godot").read_text()
if not re.search(r'^driver/depth_prepass/disable_for_vendors=""$', project, re.M):
    problems.append('project.godot: v [rendering] chybí driver/depth_prepass/disable_for_vendors="", na telefonu by tráva překryla všechno')
if re.search(r"^driver/depth_prepass/enable\S*=false$", project, re.M):
    problems.append("project.godot: driver/depth_prepass/enable nesmí být vypnuté, tráva by překryla všechno")

print("\n".join(problems) or "Hranice, katalog i obsah v pořádku.")
sys.exit(bool(problems))
