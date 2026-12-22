#!/bin/bash
# v16 gun drop tests: ./run.sh  (needs /tmp/luau/luau; LUAU=/path/to/luau to override)
set -e
D=$(cd "$(dirname "$0")" && pwd)
python3 "$D/bundle.py" /tmp/sfm_gundrop_test.luau "$D/test_gundrop.luau"
"${LUAU:-/tmp/luau/luau}" /tmp/sfm_gundrop_test.luau
