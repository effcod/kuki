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
# Vlastní proměnné, které skript zdědil, zná taky (Main a GameView mají `game` z WorldView).
world_by_class = {found.group(1): text for text in scripts("world").values() if (found := re.search(r"^class_name (\w+)", text, re.M))}


def inherited(text: str) -> list[tuple[str, str]]:
    parent = world_by_class.get(found.group(1)) if (found := re.search(r"^extends (\w+)", text, re.M)) else None
    return re.findall(r"^(?:@.* )?var (\w+): (\w+)", parent, re.M) + inherited(parent) if parent else []


for file, text in scripts("world").items():
    types = re.findall(r"\b(\w+): (\w+)", text) + re.findall(r"\b(?:var|for) (\w+) (:=|in) ", text)
    own = {name for name, _ in types}
    types += [pair for pair in inherited(text) if pair[0] not in own]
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

# Vlastní obrázky a zvuky musí jít vyrobit znovu. Závěr a zvuky lesa se pouštějí zvlášť, potřebují běžící hru a stažené nahrávky.
BUILT_APART = {"make_family_photo", "make_finale", "make_forest_sounds"}
built = set(re.findall(r"\w+", (ROOT / "tools/build_assets.sh").read_text())) | BUILT_APART
used = {name for entry in catalog.values() for name in re.findall(r"tools/(\w+)\.(?:py|sh)", str(entry.get("tool")))}
problems += [f"tools/build_assets.sh: chybí {name}" for name in sorted(used - built)]

# Texty (docs/architecture.md, oddíl Text). Co vypadá jako text pro hráče, musí mít anglický překlad v texts/en.po:
# má háčky nebo čárky, začíná velkým písmenem, nebo jsou to aspoň dvě slova.
TEXT = re.compile(r"[^\W\d_][^\W\d_]+ [^\W\d_]+|^[A-ZÁ-Ž][^\W\d_]|(?=[^\x00-\x7f])\w")
# Jména kuřátek a uzlů a slova Godotu. Text pro hráče sem nepatří, patří do texts/en.po.
NOT_TEXTS = {"Juli", "Maja", "Chick", "Sprite3D", "MeshInstance3D", "MultiMeshInstance3D", "Skeleton3D", "Voice%d"}
STRING = r'"(?:\\.|[^"\\])*"'
# Texty v kódu bez poznámek, jmen (&"…", ^"…", $"…") a výpisů pro toho, kdo hru vyvíjí. Ty hráč nevidí.
INSIDE = rf"(?:[^()\"]|{STRING})*"
LOG = rf"\b(?:push_error|push_warning|printerr|print|assert)\((?:{INSIDE}|\({INSIDE}(?:\({INSIDE}\){INSIDE})*\))*\)"
LITERAL = re.compile(rf"#[^\n]*|{LOG}|[&^$%]{STRING}|(\btr\()?({STRING})")
# Závěrečné titulky jsou v obou jazycích dvojjazyčné (H241).
CREDITS = ROOT / "ui/finale_screen.gd"
WRITERS = {ROOT / "ui/lettering.gd", CREDITS}
# Nápisy píše jen Lettering, ta nepřeložený text ohlásí. Políčko na jméno (LineEdit) sám nic nepíše.
OTHER_WRITING = re.compile(r"\b(?:draw_(?:string|multiline_string|char)\w*|(?:Rich)?Label(?:3D|Settings)?|TextEdit|CodeEdit|\w*Button|CheckBox|"
                           r"\w*Dialog|\w*Popup\w*|ItemList|Tree|TabBar|TextMesh|Text(?:Line|Paragraph)|tooltip_text|OS\.alert)\b")


def translations(path: Path) -> dict[str, str]:
    """Dvojice česky a anglicky ze souboru .po. Umí jen to, co hra používá: msgid a msgstr."""
    pairs: list[list[str]] = []
    for number, line in enumerate(path.read_text().splitlines(), 1):
        if not (line := line.strip()) or line.startswith("#"):
            continue
        if not (found := re.fullmatch(r'(msgid |msgstr |)("(?:\\.|[^"\\])*")', line)):
            report(path, f"řádku {number} nerozumím: {line}")
            continue
        if found[1] == "msgid ":
            pairs.append([])
        if found[1]:
            pairs[-1].append("")
        pairs[-1][-1] += json.loads(found[2])
    for text in sorted({pair[0] for pair in pairs if [other[0] for other in pairs].count(pair[0]) > 1}):
        report(path, f"text „{text}“ je tu dvakrát")
    return dict(pairs)


english_file = ROOT / "texts/en.po"
english = translations(english_file)
english.pop("", None)
used_texts: set[str] = set()


def check_text(file: Path, text: str) -> None:
    used_texts.add(text)
    if text not in english:
        report(file, f"text „{text}“ nemá anglický překlad, přidej ho do texts/en.po. Pokud ho hráč nikdy neuvidí, "
               "patří do NOT_TEXTS v tools/check_project.py")


for folder in ("core", "ui", "world"):
    for file, text in scripts(folder).items():
        if file == CREDITS:
            continue
        for translated, literal in LITERAL.findall(file.read_text()):
            if not literal:
                continue
            literal = re.sub(r"\\(.)", lambda found: {"n": "\n", "t": "\t"}.get(found[1], found[1]), literal[1:-1])
            if literal in english:
                used_texts.add(literal)
            elif translated or TEXT.search(literal) and literal not in NOT_TEXTS and "://" not in literal:
                check_text(file, literal)
for folder in ("ui", "world"):
    for file, text in scripts(folder).items():
        for name in sorted(set(OTHER_WRITING.findall(re.sub(r'"(?:\\.|[^"\\\n])*"', '""', text)))) if file not in WRITERS else []:
            report(file, f"nápis přes {name} by obešel kontrolu překladu, piš ho přes Lettering")
        if re.search(r"\bwrite_as_is\([^)]*\btr\(", text):
            report(file, "write_as_is() je pro jméno od hráče a to se nepřekládá")
for file in [found for folder in ("content", "ui", "world") for kind in ("*.tres", "*.tscn") for found in (ROOT / folder).rglob(kind)]:
    for name, value in re.findall(rf'^(\w+) = ((?:{STRING}|[^"\n])+)$', file.read_text(), re.M):
        for _, literal in LITERAL.findall(re.sub(r'NodePath\("[^"]*"\)', "", value)):
            if text := literal[1:-1]:
                if name in {"name", "kind", "text"} or TEXT.search(text):
                    check_text(file, text)
for text, translated in english.items():
    if not translated:
        report(english_file, f"text „{text}“ je bez překladu")
    if re.search(r"[áčďéěíňóřšťúůýž]", translated, re.I):
        report(english_file, f"překlad „{translated}“ je česky")
    if re.findall(r"%[\w.]+", text) != re.findall(r"%[\w.]+", translated):
        report(english_file, f"překlad „{translated}“ má jiná místa pro doplnění než „{text}“")
    if text not in used_texts:
        report(english_file, f"text „{text}“ už nikdo nepoužívá")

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
