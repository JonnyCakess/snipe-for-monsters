import cv2,numpy as np,subprocess,sys
from PIL import Image,ImageDraw
sys.path.insert(0,'/tmp/film'); from scenes import put,pop
im=Image.open(sys.argv[1]).convert('RGB').crop((2,2,898,898)); im.save('/home/claude/sfm/research/art/ICON_santa_sniper.png'); im=im.resize((600,600),Image.LANCZOS)
def rr(n,r): m=Image.new('L',(n*4,n*4)); ImageDraw.Draw(m).rounded_rectangle((0,0,n*4-1,n*4-1),r*4,fill=255); return m.resize((n,n),Image.LANCZOS)
o=Image.new('RGBA',(660,660)); o.paste((255,255,255,255),(0,0),rr(660,110)); o.paste(im,(30,30),rr(600,92)); IC=np.array(o); B=.3655
c=cv2.VideoCapture('/tmp/film/v5.mp4'); P=subprocess.Popen('ffmpeg -y -loglevel error -f rawvideo -pix_fmt rgb24 -s 1080x1920 -r 30 -i - -c:v libx264 -crf 16 -preset veryfast -pix_fmt yuv420p -vf scale=out_color_matrix=bt709 -color_primaries bt709 -color_trc bt709 -colorspace bt709 v6.mp4'.split(),stdin=subprocess.PIPE); i=543
while True:
    ok,f=c.read()
    if not ok: break
    f=cv2.cvtColor(f,cv2.COLOR_BGR2RGB); b=i/30/B+1e-6
    if b>=58.9: put(f,IC,540,1080,1.05*pop((b-58.9)*B))
    P.stdin.write(f.tobytes()); i+=1
P.stdin.close(); print(i,P.wait())
