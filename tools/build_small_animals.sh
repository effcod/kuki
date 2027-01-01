#!/usr/bin/env bash
# Vyrobí 3D myšku, pavouka, žížalku a broučky: tvar a kostru v Blenderu, potom barvy. Předlohu nepotřebuje, vše je v tools/small_animals.
# Použití: tools/build_small_animals.sh [mouse] [spider] [worm] [beetle_stag] [beetle_chafer] [beetle_rose_chafer] [beetle_dark]
set -eu
cd "$(dirname "$0")/.."
OUTPUT="$PWD/assets/animals"
build() {
	local work="$PWD/build/$1"
	mkdir -p "$work"
	blender -b -t "${THREADS:-2}" --python-exit-code 1 -P tools/small_animals/model.py -- "$1" "$work" "$OUTPUT" > "$work/model.log"
	.venv/bin/python tools/small_animals/paint.py "$1" "$work" "$OUTPUT" >> "$work/model.log"
	grep -h -E "^TROJ|^Překryv" "$work/model.log"
}
[ $# -gt 0 ] || set -- mouse spider worm beetle_stag beetle_chafer beetle_rose_chafer beetle_dark
jobs=()
for name in "$@"; do
	build "$name" &
	jobs+=($!)
done
for job in "${jobs[@]}"; do
	wait "$job"
done
