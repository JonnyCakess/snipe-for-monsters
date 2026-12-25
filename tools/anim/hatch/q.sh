cd /tmp/team/hatch; rm -f a?_*.jpg
python3 film.py a3 --s 8 --z 6 --fast --t0 8.2 --t1 11.2 > a3.log 2>&1
python3 film.py a4 --s 32 --fast --t0 4.5 --t1 7.4 > a4.log 2>&1
python3 film.py a5 --s 2 --nest Scaled --fast --t0 0.2 --t1 4.2 > a5.log 2>&1
python3 film.py a6 --s 3 --fast --calm --t0 2.6 --t1 5 > a6.log 2>&1
