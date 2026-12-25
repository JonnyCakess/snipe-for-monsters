import os; os.environ['SZ']='1500x1000'
from eng import *
import cv2,math
setss(1)
for pg in range(3):
    ins=[]
    for i in range(50):
        s=pg*50+i+1; m=monster(s); k=3.2/max(m[1][0],m[1][1],m[1][2]*.8); c,r=i%10,i//10
        ins.append(inst(m,((c-4.5)*4.0,(4-r)*4.0,0),rot(math.pi+.55),k))
    e=look((0,9.6,60),(0,9.6,0)); l=dict(LIGHTS['studio']); l['top']=l['hor']=(.45,.5,.6)
    fr=shoot(head(e,18.5,l),ins)
    for i in range(50): cv2.putText(fr,str(pg*50+i+1),(int(i%10*150+8),int(i//10*200+30)),0,.6,(255,255,0),2)
    cv2.imwrite('../line%d.png'%pg,fr[...,::-1])
