cd /tmp/film7
for s in "0 183" "183 428" "428 610" "610 885"; do set -- $s; [ -f p$1.mp4 ] || python3 film7.py render $1 $2 || python3 film7.py render $1 $2 || { echo FAIL; exit 1; }; done
printf "file p0.mp4\nfile p183.mp4\nfile p428.mp4\nfile p610.mp4\n" > cc.txt
ffmpeg -y -loglevel error -f concat -i cc.txt -i a7.wav -map 0:v -map 1:a -c:v copy -c:a aac -b:a 224k -shortest -movflags +faststart /tmp/ship/Shoot_A_Monster_Trailer.mp4 && echo MUXED || echo FAIL
