import sys; sys.path.insert(0,'/home/claude/sfm/research/renderer/dice'); from run import *
import os
if not os.path.exists(VPF): subprocess.check_call(['gcc','-O2','-o',VPF,D+'/vpf.c','-lm'])
n=78; cfg=dict(tiers=[1,3,5],vals=[5,6,6],times=[round(i*3.45/(n-1),4) for i in range(n)],seed=4)
G.SS=2; os.makedirs('/tmp/tt/dice',exist_ok=True)
bg=Image.open(sys.argv[1]).convert('RGB').resize((450,800),Image.LANCZOS)
F=frames(run_scene(cfg,450,800)); print(len(F))
for i,f in enumerate(F):
    if len(sys.argv)>2 and i%int(sys.argv[2]): continue
    draw(f,450,800,bg).resize((1080,1920),Image.LANCZOS).save('/tmp/tt/dice/%03d.jpg'%i,quality=95)
