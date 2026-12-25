import sys,time
sys.argv=['film.py','shot','b_shot','--src','before']
src=open('/tmp/team/guns/film/film.py').read().split("for n,f in enumerate(fr):")
exec(src[0])
import time
for k in (5,70,100):
    f=fr[k]; cam=(np.array(f['cf'][:3]),np.array(f['cf'][3:6]),np.array(f['cf'][6:9]),-np.array(f['cf'][9:12]))
    h=head(cam,f['fov'],'day',70,40); t=time.time(); shoot(h,[inst(W)]); print(k,'world',time.time()-t); t=time.time(); shoot(h,[inst(W)]); print(k,'again',time.time()-t); t=time.time(); shoot(h,[inst(monster(14))]); print('mon',time.time()-t)
    a_=WT[:,12]; print('transp',(a_<.999).sum())
