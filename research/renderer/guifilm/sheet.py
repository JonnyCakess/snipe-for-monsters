#!/usr/bin/env python3
"""sheet.py DIR OUT.png first step count cols [x0 y0 x1 y1] [w]"""
import sys
from PIL import Image, ImageDraw
d,o=sys.argv[1:3]; f,s,n,c=map(int,sys.argv[3:7]); box=tuple(map(int,sys.argv[7:11])) if len(sys.argv)>=11 else None; w=int(sys.argv[11]) if len(sys.argv)>11 else 480
ims=[]
for i in range(n):
    try: im=Image.open('%s/%04d.png'%(d,f+i*s))
    except FileNotFoundError: break
    if box: im=im.crop(box)
    im=im.resize((w,round(im.height*w/im.width)),Image.LANCZOS); ImageDraw.Draw(im).text((4,2),str(f+i*s),fill=(255,0,80)); ims.append(im)
W,H=ims[0].size; r=-(-len(ims)//c); S=Image.new('RGB',(W*c,H*r))
for i,im in enumerate(ims): S.paste(im,(i%c*W,i//c*H))
S.save(o); print(S.size)
