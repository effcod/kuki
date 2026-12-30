#!/usr/bin/env bash
# Vyrobí model mámy slepičky pro hru: tvar, barvy, zavřené oči a kostru. Míry a místa jsou v tools/mother/plan.py.
# Použití: tools/build_mother_model.sh
set -eu
cd "$(dirname "$0")/.."
# Víc vláken by pokaždé vyrobilo trochu jinou síť.
WORK="$PWD/build/mother" OUTPUT="$PWD/assets/animals"
mkdir -p "$WORK" "$OUTPUT"
.venv/bin/python tools/mother/parts.py "$WORK" > "$WORK/parts.log"
blender -b -t 1 --python-exit-code 1 -P tools/mother/model.py -- "$WORK" "$OUTPUT" > "$WORK/model.log"
.venv/bin/python tools/mother/paint.py "$WORK" "$OUTPUT"
grep -h -E "^(TROJ|ROZM|KOST)" "$WORK/model.log"
