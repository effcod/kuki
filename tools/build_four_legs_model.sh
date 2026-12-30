#!/usr/bin/env bash
# Z tvaru (TripoSG) a obrázku čtyřnohého zvířete vyrobí model pro hru: barvy, zavřené oči a kostru.
# Použití: tools/build_four_legs_model.sh ../kuratka bear
set -eu
SOURCE="$(realpath "${1:-../kuratka}")/uploaded" NAME="$2"
cd "$(dirname "$0")/.."
WORK="$PWD/build/$NAME" OUTPUT="$PWD/assets/animals"
mkdir -p "$WORK" "$OUTPUT"
run() { blender -b -t "${THREADS:-4}" --python-exit-code 1 -P "tools/four_legs/$1.py" -- "$NAME" "${@:2}" > "$WORK/$1.log"; }
run mesh "$SOURCE/${NAME}_shape.glb" "$WORK"
run rig "$WORK" "$OUTPUT"
.venv/bin/python tools/four_legs/paint.py "$NAME" "$SOURCE/${NAME}_clean.png" "$WORK" "$OUTPUT"
grep -h -E "^(TROJ|BEZ VAH|NOHA|ROZM|KOST)" "$WORK"/*.log
