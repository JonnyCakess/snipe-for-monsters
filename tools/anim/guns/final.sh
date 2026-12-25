#!/bin/bash
export OMP_WAIT_POLICY=passive SIZE=1280x720; cd /tmp/team/guns/film
for j in "$@"; do set -- $j; flock /tmp/sfm_render.lock python3 film.py $1 $2 --src $3 --sheet "$4" --every $5 > ../$2.log 2>&1; done
