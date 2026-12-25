#!/bin/bash
# menu motion on the real UI with real tweens and springs: rests exactly where the still picture is, quick, one popup at a time, calm with reduced motion
set -e
D=$(cd "$(dirname "$0")" && pwd); R=$D/../..
LUAU=${LUAU:-/tmp/luau/luau}
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
python3 "$R/tests/tutorial/world.py" "$W/dump.txt" "$W/walls.luau" > /dev/null
python3 "$R/tests/tutorial/bundle.py" "$W/m.luau" "$W/walls.luau" "$R/research/renderer/guifilm/film.luau" "$R/research/renderer/guifilm/player.luau" "$D/test_motion.luau"
"$LUAU" "$W/m.luau" | grep -v "MonsterBuilder.Build failed\|unlock picture failed\|^# sound\|^#READY"
