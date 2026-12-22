#!/bin/sh
# finds the hand-picked throws again after a change to UI/DiceSim.luau (paste the lines into TAKES).  takes.sh [from] [to]
D=$(cd "$(dirname "$0")" && pwd)
F=/tmp/dice_takes_$$.luau
{ echo "N0, N1 = ${1:-1}, ${2:-8}"; echo "SIM=(function()"; cat "$D/../../../src/StarterPlayer/StarterPlayerScripts/Client/UI/DiceSim.luau"; echo "end)()"; cat "$D/takes.luau"; } > $F
/tmp/luau/luau $F
