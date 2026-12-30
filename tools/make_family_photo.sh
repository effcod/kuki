#!/usr/bin/env bash
# Vyfotí rodinu ve hře za Juli i za Maju a připraví obrázky a tóny závěru.
# Pustit znovu po každé změně modelů, postojů nebo záběru FinaleView.FAMILY. Potřebuje obrazovku.
set -eu
cd "$(dirname "$0")/.."
GODOT="${GODOT:-/home/ubuntu/godot/Godot_v4.8-stable_linux.x86_64}"
DATA=$(mktemp -d)
trap 'rm -rf "$DATA"' EXIT
# Hra načítá i fotku, která teprve vznikne. Poprvé ji zastoupí stará fotografie.
for hero in red rainbow; do
	[ -f "assets/scenery/photo_family_$hero.png" ] || cp "assets/scenery/photo_$hero.png" "assets/scenery/photo_family_$hero.png"
done
.venv/bin/python tools/make_finale.py
XDG_DATA_HOME="$DATA" timeout 240 "$GODOT" --headless --path . --import > /dev/null 2>&1
for hero in red rainbow; do
	XDG_DATA_HOME="$DATA" timeout 120 "$GODOT" --path . --windowed --resolution 1000x1000 \
		-s tools/shoot_family_photo.gd -- "$hero" "$DATA/$hero.png"
done
.venv/bin/python tools/make_finale.py "$DATA"
# Na zdi je fotka malá, bez zmenšených verzí by se její okraj třpytil.
sed -i "s/^mipmaps\/generate=false/mipmaps\/generate=true/" assets/scenery/photo_family_*.png.import
XDG_DATA_HOME="$DATA" timeout 240 "$GODOT" --headless --path . --import > /dev/null 2>&1
