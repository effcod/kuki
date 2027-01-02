#!/usr/bin/env bash
# Vyrobí uložené hry starší verze tak, že ji doopravdy zahraje: tools/make_old_saves.sh [VERZE]
# Výsledek je v tests/saves/VERZE. Hráč, který s ní umí zacházet, je v tools/old_saves/VERZE.
# Je schválně z té doby, ten v tests/ se mění s hrou a starší verzi by nerozuměl. Verze 0.1.2 svého
# bota v repu ještě neměla, proto je tam celý. Od 0.2.0 se vezme z commitu verze a tady je jen to,
# co neumí.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-/home/ubuntu/godot/Godot_v4.8-stable_linux.x86_64}"
VERSION="${1:-0.1.2}"
# Commit, ze kterého verze vyšla. Další verzi připiš sem.
case "$VERSION" in
	0.1.2) COMMIT=3fe3090 ;;
	0.2.0) COMMIT=fbb5145 ;;
	0.3.0) COMMIT=11390bb ;;
	0.3.1) COMMIT=bf855a3 ;;
	*) echo "Verzi $VERSION neznám, připiš její commit do $0."; exit 1 ;;
esac
OUT="$PWD/tests/saves/$VERSION"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
export XDG_DATA_HOME="$WORK/data"
mkdir -p "$WORK/game" "$XDG_DATA_HOME" "$OUT"
git archive "$COMMIT" | tar -x -C "$WORK/game"
cp "tools/old_saves/$VERSION"/*.gd "$WORK/game/tests/"
"$GODOT" --headless --path "$WORK/game" --import -d < /dev/null > "$WORK/import.log" 2>&1
timeout 600 "$GODOT" --headless --path "$WORK/game" -s res://tests/make.gd -- "$OUT" 2>&1 | tee "$WORK/make.log"
! grep -qE 'ERROR' "$WORK/make.log"
