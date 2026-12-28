cd /tmp/film7
C="-c:v libx264 -crf 14 -preset veryfast -pix_fmt yuv420p -color_primaries bt709 -color_trc bt709 -colorspace bt709 -an"
ffmpeg -y -loglevel error -i p0.mp4 -frames:v 122 $C qa.mp4; ffmpeg -y -loglevel error -i p610.mp4 -frames:v 152 $C qc.mp4
python3 film7.py render 122 183 && python3 film7.py render 762 885 || { echo FAIL; exit 1; }
printf "file qa.mp4\nfile p122.mp4\nfile p183.mp4\nfile p428.mp4\nfile qc.mp4\nfile p762.mp4\n" > cc.txt
ffmpeg -y -loglevel error -f concat -i cc.txt -i a7.wav -map 0:v -map 1:a -c:v copy -c:a aac -b:a 224k -shortest -movflags +faststart /tmp/ship/Snipe_for_Monsters_Trailer.mp4 || { echo FAIL; exit 1; }
cd /tmp/film; ffmpeg -y -loglevel error -i v6.mp4 -frames:v 95 $C ra.mp4; cp v5.mp4 v5_old.mp4
python3 cut5.py render 638 || { echo FAIL; exit 1; }
printf "file va.mp4\nfile ra.mp4\nfile v5.mp4\n" > cc.txt
ffmpeg -y -loglevel error -f concat -i cc.txt -i a5.wav -map 0:v -map 1:a -c:v copy -c:a aac -b:a 192k -shortest -movflags +faststart /tmp/ship/Snipe_for_Monsters_TikTok.mp4 && echo MUXED || echo FAIL
