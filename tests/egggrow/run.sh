#!/bin/bash
# v19 growing egg: ./run.sh   the acceptance list of research/EGG_GROWTH_DESIGN.md on the real client code (all 8 sizes, taps, tiers)
D=$(cd "$(dirname "$0")" && pwd)
LUAU=${LUAU:-/tmp/luau/luau}
SHOW=$(grep -o 'EGG_SHOW = {[^}]*}' "$D/../../src/ServerScriptService/Server/GameService.luau" | sed 's/EGG_SHOW/SERVER_SHOW/')
bad=0
V[0]='VW, VH = 1280, 720'; V[8]='VW, VH = 844, 390'; V[9]='VW, VH = 1024, 768' # PC, phone 19.5:9, tablet 4:3
for job in PLAN:0 FULL:0 SHAPE:8 SHAPE:9 MORE:0 REVEAL:0 TAPS:1 TAPS:2; do
  p=${job%:*}; s=${job#*:}
  python3 "$D/harness.py" "$D/test.luau" /tmp/sfm_egggrow_$p$s.luau "PART, SEED = '$p', $s; ${V[$s]:-${V[0]}}; $SHOW"
  "$LUAU" /tmp/sfm_egggrow_$p$s.luau > /tmp/sfm_egggrow_$p$s.txt 2>&1
  grep -v "broken on purpose" /tmp/sfm_egggrow_$p$s.txt | tail -25
  grep -q "^RESULT.* 0 failed" /tmp/sfm_egggrow_$p$s.txt || bad=1
done
exit $bad
