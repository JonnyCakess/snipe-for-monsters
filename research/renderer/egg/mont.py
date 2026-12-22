from PIL import Image, ImageDraw
import sys
names=sys.argv[1].split(',')
out=sys.argv[2] if len(sys.argv)>2 else '/tmp/v9egg/montage.png'
ims=[Image.open('/home/claude/sfm/research/renders/v9_egg_%s.png'%n).resize((400,225)) for n in names]
cols=3; rows=(len(ims)+2)//3
M=Image.new('RGB',(400*cols,225*rows),'black')
for i,im in enumerate(ims):
    d=ImageDraw.Draw(im); d.text((6,6),names[i],fill='white')
    M.paste(im,((i%cols)*400,(i//cols)*225))
M.save(out)
