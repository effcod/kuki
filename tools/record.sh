#!/usr/bin/env bash
# Chová se hra pořád stejně? Porovná ji se záznamy v tests/records a řekne první odlišný krok.
# Když se chování změnilo schválně, záznamy vyrobí znovu: tools/record.sh --save
set -eu
cd "$(dirname "$0")/.."
GODOT="${GODOT:-/home/ubuntu/godot/Godot_v4.8-stable_linux.x86_64}"
XDG_DATA_HOME=$(mktemp -d)
export XDG_DATA_HOME
trap 'rm -rf "$XDG_DATA_HOME"' EXIT
# Nové soubory a třídy Godot bez importu nezná.
"$GODOT" --headless --path . --import -d < /dev/null > /dev/null 2>&1
# V klidu to trvá asi 20 s, na vytíženém počítači i přes minutu.
LIMIT="${LIMIT:-600}"
code=0
timeout "$LIMIT" "$GODOT" --headless --path . -s res://tests/record.gd -- "$@" || code=$?
if [ $code -eq 124 ]; then
	echo "Nestihlo se to za $LIMIT s, příkaz jsem ukončil. Buď se hra zasekla (chyba je ve výpisu výš)," >&2
	echo "nebo je počítač hodně vytížený: zkus LIMIT=1800 tools/record.sh. Záznamy zůstaly, jak byly." >&2
fi
exit $code
