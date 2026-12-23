#!/bin/bash
# v20 holding a monster: ./run.sh   server rules (ownership, spam, every way to put it away) and the client (joints, death, two players)
set -e
D=$(cd "$(dirname "$0")" && pwd)
LUAU=${LUAU:-/tmp/luau/luau}
python3 "$D/bundle.py" server /tmp/sfm_hold_server.luau "$D/test_server.luau"
"$LUAU" /tmp/sfm_hold_server.luau | grep -v "BuildBlaster failed"
python3 "$D/bundle.py" client /tmp/sfm_hold_client.luau "$D/test_client.luau"
"$LUAU" /tmp/sfm_hold_client.luau
python3 "$D/bundle.py" panel /tmp/sfm_hold_panel.luau "$D/test_panel.luau"
"$LUAU" /tmp/sfm_hold_panel.luau
