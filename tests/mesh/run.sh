#!/bin/bash
# v12 mesh tests: ./run.sh  (needs /tmp/luau/luau; LUAU=/path/to/luau to override)
set -e
D=$(cd "$(dirname "$0")" && pwd)
LUAU=${LUAU:-/tmp/luau/luau}
python3 "$D/bundle.py" "$D/test_mesh.luau" /tmp/sfm_mesh_test.luau
"$LUAU" /tmp/sfm_mesh_test.luau
python3 "$D/bundle.py" "$D/test_gear.luau" /tmp/sfm_gear_test.luau
"$LUAU" /tmp/sfm_gear_test.luau
python3 "$D/bundle.py" "$D/test_import.luau" /tmp/sfm_import_test.luau
"$LUAU" /tmp/sfm_import_test.luau
