import cut5; from cut5 import *
sim([102,24,71,150],'idle'); setss(1.25); o=[]
for s in (102,24,71,150):
    new_frame(); z=ZC(0); h=H(s); fr=shoot(head(look((h*.55,h*.55,z+h*1.9),(0,h*.5,z)),50,'hdr',60,40),[world('green'),mon(s,(0,0,z),PI,.5,1,'idle')])
    o.append(cv2.resize(hdr(fr)[360:1560],(720,800),interpolation=cv2.INTER_AREA))
cv2.imwrite('/tmp/ship/my_monsters.png',np.hstack(o)[:,:,::-1]); cv2.imwrite('/tmp/titan/m.jpg',cv2.resize(np.hstack(o),(1152,320))[:,:,::-1])
