#!/usr/bin/env bash
# Z tvaru (TripoSG) a obrázku veverky vyrobí model pro hru: barvy, zavřené oči a kostru.
# Použití: tools/build_squirrel_model.sh ../kuratka
set -eu
SOURCE="$(realpath "${1:-../kuratka}")/uploaded"
cd "$(dirname "$0")/.."
WORK="$PWD/build/squirrel" OUTPUT="$PWD/assets/animals"
mkdir -p "$WORK"
blender -b --python-exit-code 1 -P tools/squirrel/mesh.py -- "$SOURCE/squirrel_shape.glb" "$WORK" > "$WORK/mesh.log"
.venv/bin/python tools/squirrel/paint.py "$SOURCE/squirrel_clean.png" "$WORK" "$OUTPUT" &
paint=$!
blender -b --python-exit-code 1 -P tools/squirrel/rig.py -- "$WORK" "$OUTPUT" > "$WORK/rig.log"
wait $paint
grep -h -E "TROJ|OCAS|HLAVA" "$WORK"/*.log
