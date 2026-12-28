// deferred software renderer for the trailer. gcc -O3 -march=native -ffast-math -fopenmp -shared -fPIC
#include <stdlib.h>
#include <math.h>
#include <string.h>
#include <omp.h>
typedef struct{float x,y,z;}v3;
typedef struct{v3 p[3];float r,g,b,a;int fl;float uv[6];}T; // 20 words
typedef struct{int n;T*t;int tex;}Mesh; typedef struct{int w,h;unsigned char*d;}Tex;
typedef struct{float sx[3],sy[3],iw[3],u[3],v[3];v3 n;int tri;short inst;}S;
static Mesh M[400];static int nM;static Tex X[400];static int nX;
static int W,H;static float*Z;static int*ID;static float*C;static float*SMAP;
#define SM 2048
#define V(a,b,c)((v3){a,b,c})
static inline v3 sub(v3 a,v3 b){return V(a.x-b.x,a.y-b.y,a.z-b.z);}static inline float dot(v3 a,v3 b){return a.x*b.x+a.y*b.y+a.z*b.z;}
static inline v3 cr(v3 a,v3 b){return V(a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x);}static inline v3 nrm(v3 a){float m=sqrtf(dot(a,a));return m>1e-12f?V(a.x/m,a.y/m,a.z/m):a;}
void init(int w,int h){W=w;H=h;free(Z);free(ID);free(C);Z=malloc(4L*w*h);ID=malloc(4L*w*h);C=malloc(12L*w*h);if(!SMAP)SMAP=malloc(4L*SM*SM);}
int add_mesh(float*d,int n,int tex){T*t=malloc(sizeof(T)*(n+1));for(int i=0;i<n;i++){float*b=d+i*20;for(int k=0;k<3;k++)t[i].p[k]=V(b[k*3],b[k*3+1],b[k*3+2]);t[i].r=b[9];t[i].g=b[10];t[i].b=b[11];t[i].a=b[12];t[i].fl=(int)b[13];memcpy(t[i].uv,b+14,24);}M[nM]=(Mesh){n,t,tex};return nM++;}
void set_mesh(int id,float*d,int n){int k=add_mesh(d,n,M[id].tex);free(M[id].t);M[id]=M[k];nM--;}
int add_tex(unsigned char*d,int w,int h){unsigned char*c=malloc(w*h*3);memcpy(c,d,w*h*3);X[nX]=(Tex){w,h,c};return nX++;}
static float lut[1024];static int lutok;
static inline float lin(float c){if(c<0)c=0;if(c>1)c=1;return lut[(int)(c*1023)];}
static float s2[4097];
static inline float srgb(float c){if(c>1)c=1;if(c<0)c=0;return s2[(int)(c*4096)];}
typedef struct{int mesh;float m[12];float tint[4];float emis;}I; // m: rows of 3x4
static T*wt;static int*wi;static int wcap;static S*st;static int scap,ns;
// cam: pos right up fwd tanH ; sun3 ; top3 hor3 ; sunE3 ambE3 fogStart fogK fog3 fogMax ; tint3 bright contrast sat ; shHalf shDist
void render(float*h,I*in,int ni,float*sp,int nsp,unsigned char*out){
 if(!lutok){for(int i=0;i<1024;i++){float c=i/1023.f;lut[i]=c<=.04045f?c/12.92f:powf((c+.055f)/1.055f,2.4f);}for(int i=0;i<=4096;i++){float c=i/4096.f;s2[i]=c<=.0031308f?c*12.92f:1.055f*powf(c,1/2.4f)-.055f;}lutok=1;}
 v3 P=V(h[0],h[1],h[2]),R=V(h[3],h[4],h[5]),U=V(h[6],h[7],h[8]),F=V(h[9],h[10],h[11]);float th=h[12],as=(float)W/H;v3 sun=nrm(V(h[13],h[14],h[15]));
 float*top=h+16,*hor=h+19,*sE=h+22,*aE=h+25;float fs=h[28],fk=h[29],*fc=h+30,fm=h[33];float*tint=h+34;float br=h[37],con=h[38],sat=h[39],shH=h[40],shD=h[41];
 int tot=0;for(int i=0;i<ni;i++)tot+=M[in[i].mesh].n;if(tot>wcap){wcap=tot+1000;wt=realloc(wt,sizeof(T)*wcap);wi=realloc(wi,4L*wcap);}
 if(!st||scap<tot*2){scap=tot*2+1000;st=realloc(st,sizeof(S)*scap);}
 int o=0;for(int i=0;i<ni;i++){Mesh*m=&M[in[i].mesh];float*q=in[i].m;for(int k=0;k<m->n;k++){T t=m->t[k];for(int j=0;j<3;j++){v3 a=t.p[j];t.p[j]=V(q[0]*a.x+q[1]*a.y+q[2]*a.z+q[3],q[4]*a.x+q[5]*a.y+q[6]*a.z+q[7],q[8]*a.x+q[9]*a.y+q[10]*a.z+q[11]);}wt[o]=t;wi[o++]=i;}}
 // shadow map
 v3 sF=V(-sun.x,-sun.y,-sun.z),sR=nrm(cr(sF,V(0,1,0))),sU=cr(sR,sF);v3 c0=V(P.x+F.x*shD-sF.x*400,P.y+F.y*shD-sF.y*400,P.z+F.z*shD-sF.z*400);
 float tx=shH*2/SM;{float a=dot(c0,sR),b=dot(c0,sU);float da=a-floorf(a/tx)*tx,db=b-floorf(b/tx)*tx;c0=V(c0.x-sR.x*da-sU.x*db,c0.y-sR.y*da-sU.y*db,c0.z-sR.z*da-sU.z*db);}
 #pragma omp parallel for
 for(int i=0;i<SM*SM;i++)SMAP[i]=1e30f;
 #pragma omp parallel num_threads(2)
 {int id=omp_get_thread_num(),nt=omp_get_num_threads();int ya=SM*id/nt,yb=SM*(id+1)/nt-1;
 for(int i=0;i<tot;i++){T*t=&wt[i];if(t->a<.6f||(t->fl&14))continue;float x[3],y[3],z[3];for(int k=0;k<3;k++){v3 d=sub(t->p[k],c0);x[k]=(dot(d,sR)/shH*.5f+.5f)*SM;y[k]=(dot(d,sU)/shH*.5f+.5f)*SM;z[k]=dot(d,sF);}
  float lx=fminf(x[0],fminf(x[1],x[2])),hx=fmaxf(x[0],fmaxf(x[1],x[2])),ly=fminf(y[0],fminf(y[1],y[2])),hy=fmaxf(y[0],fmaxf(y[1],y[2]));if(hx<0||lx>=SM||hy<ya||ly>yb)continue;
  float ar=(x[1]-x[0])*(y[2]-y[0])-(x[2]-x[0])*(y[1]-y[0]);if(fabsf(ar)<1e-7f)continue;int x0=lx<0?0:lx,x1=hx>SM-1?SM-1:hx,y0=ly<ya?ya:ly,y1=hy>yb?yb:hy;
  for(int yy=y0;yy<=y1;yy++)for(int xx=x0;xx<=x1;xx++){float px=xx+.5f,py=yy+.5f,w0=((x[1]-px)*(y[2]-py)-(x[2]-px)*(y[1]-py))/ar,w1=((x[2]-px)*(y[0]-py)-(x[0]-px)*(y[2]-py))/ar,w2=1-w0-w1;if(w0<0||w1<0||w2<0)continue;float zz=w0*z[0]+w1*z[1]+w2*z[2];if(zz<SMAP[yy*SM+xx])SMAP[yy*SM+xx]=zz;}}}
 // project
 ns=0;static int*tr;static int trc;if(trc<tot){trc=tot;tr=realloc(tr,4L*trc);}int ntr=0;int first=0;
 for(int i=0;i<tot;i++){T*t=&wt[i];if(t->a<.02f)continue;
  v3 n=nrm(cr(sub(t->p[1],t->p[0]),sub(t->p[2],t->p[0])));int back=dot(n,sub(t->p[0],P))>0;if(back){if(t->a>=.999f&&!(t->fl&8)&&!(t->fl&64))continue;if(t->fl&16)continue;n=V(-n.x,-n.y,-n.z);}
  float cx[4],cy[4],cz[4],cu[4],cv[4];int np=0;float a[3][5];int al=1,ar=1,au=1,ad=1,an=1;
  for(int k=0;k<3;k++){v3 d=sub(t->p[k],P);a[k][0]=dot(d,R);a[k][1]=dot(d,U);a[k][2]=dot(d,F);a[k][3]=t->uv[k*2];a[k][4]=t->uv[k*2+1];float z=a[k][2],l=z*th*as,m=z*th;if(z>.3f)an=0;if(a[k][0]>-l)al=0;if(a[k][0]<l)ar=0;if(a[k][1]>-m)ad=0;if(a[k][1]<m)au=0;}
  if(an||al||ar||au||ad)continue;
  for(int k=0;k<3;k++){float*p=a[k],*q=a[(k+1)%3];int ip=p[2]>.3f,iq=q[2]>.3f;if(ip){cx[np]=p[0];cy[np]=p[1];cz[np]=p[2];cu[np]=p[3];cv[np++]=p[4];}if(ip!=iq){float f=(.3f-p[2])/(q[2]-p[2]);cx[np]=p[0]+(q[0]-p[0])*f;cy[np]=p[1]+(q[1]-p[1])*f;cz[np]=.3f;cu[np]=p[3]+(q[3]-p[3])*f;cv[np++]=p[4]+(q[4]-p[4])*f;}}
  for(int k=2;k<np;k++){S*s=&st[ns];int ix[3]={0,k-1,k};for(int j=0;j<3;j++){int e=ix[j];float w=1/cz[e];s->iw[j]=w;s->sx[j]=(cx[e]*w/(th*as)*.5f+.5f)*W;s->sy[j]=(.5f-cy[e]*w/th*.5f)*H;s->u[j]=cu[e]*w;s->v[j]=cv[e]*w;}s->n=n;s->tri=i;s->inst=wi[i];if(t->a<.999f)tr[ntr++]=ns;ns++;if(ns>=scap-4)goto done;}}
 done:;
 #pragma omp parallel num_threads(2)
 {int id=omp_get_thread_num(),nt=omp_get_num_threads();int ya=H*id/nt,yb=H*(id+1)/nt-1;for(long i=(long)ya*W;i<(long)(yb+1)*W;i++){Z[i]=0;ID[i]=-1;}
 for(int i=0;i<ns;i++){S*s=&st[i];T*t=&wt[s->tri];if(t->a<.999f)continue;float*x=s->sx,*y=s->sy;float ly=fminf(y[0],fminf(y[1],y[2])),hy=fmaxf(y[0],fmaxf(y[1],y[2]));if(hy<ya||ly>yb+1)continue;float lx=fminf(x[0],fminf(x[1],x[2])),hx=fmaxf(x[0],fmaxf(x[1],x[2]));
  float ar=(x[1]-x[0])*(y[2]-y[0])-(x[2]-x[0])*(y[1]-y[0]);if(fabsf(ar)<1e-6f)continue;float ia=1/ar;int x0=lx<0?0:lx,x1=hx>W-1?W-1:hx,y0=ly<ya?ya:ly,y1=hy>yb?yb:hy;float bias=(t->fl&8)?1.004f:1;
  float d0=-(y[2]-y[1])*ia,d1=-(y[0]-y[2])*ia;
  for(int yy=y0;yy<=y1;yy++){float py=yy+.5f,px=x0+.5f;float w0=((x[1]-px)*(y[2]-py)-(x[2]-px)*(y[1]-py))*ia,w1=((x[2]-px)*(y[0]-py)-(x[0]-px)*(y[2]-py))*ia;long k=(long)yy*W+x0;
   for(int xx=x0;xx<=x1;xx++,k++,w0+=d0,w1+=d1){float w2=1-w0-w1;if(w0<-1e-5f||w1<-1e-5f||w2<-1e-5f)continue;float iz=(w0*s->iw[0]+w1*s->iw[1]+w2*s->iw[2])*bias;if(iz>Z[k]){Z[k]=iz;ID[k]=i;}}}}}
 #define SHADE(s,xx,yy,co,al) {T*t=&wt[s->tri];float*x=s->sx,*y=s->sy;float ar=(x[1]-x[0])*(y[2]-y[0])-(x[2]-x[0])*(y[1]-y[0]);float px=xx+.5f,py=yy+.5f;float w0=((x[1]-px)*(y[2]-py)-(x[2]-px)*(y[1]-py))/ar,w1=((x[2]-px)*(y[0]-py)-(x[0]-px)*(y[2]-py))/ar,w2=1-w0-w1;float z=1/(w0*s->iw[0]+w1*s->iw[1]+w2*s->iw[2]);float u=(w0*s->u[0]+w1*s->u[1]+w2*s->u[2])*z,v=(w0*s->v[0]+w1*s->v[1]+w2*s->v[2])*z;\
  float r=t->r,g=t->g,b=t->b;I*q=&in[s->inst];int tx_=M[q->mesh].tex;if(tx_>=0){Tex*e=&X[tx_];float fu=u-floorf(u),fv=v-floorf(v);fu=fu*e->w-.5f;fv=(1-fv)*e->h-.5f;int iu=floorf(fu),iv=floorf(fv);float au=fu-iu,av=fv-iv;int i1=iu+1,j1=iv+1;if(iu<0)iu=0;if(iv<0)iv=0;if(i1>e->w-1)i1=e->w-1;if(j1>e->h-1)j1=e->h-1;if(iu>i1)iu=i1;if(iv>j1)iv=j1;unsigned char*A=e->d+(iv*e->w+iu)*3,*B=e->d+(iv*e->w+i1)*3,*D=e->d+(j1*e->w+iu)*3,*E_=e->d+(j1*e->w+i1)*3;float k1=(1-au)*(1-av)/255,k2=au*(1-av)/255,k3=(1-au)*av/255,k4=au*av/255;r=A[0]*k1+B[0]*k2+D[0]*k3+E_[0]*k4;g=A[1]*k1+B[1]*k2+D[1]*k3+E_[1]*k4;b=A[2]*k1+B[2]*k2+D[2]*k3+E_[2]*k4;}\
  else if(t->fl&1){float fu=u-floorf(u)-.5f,fv=v-floorf(v)-.5f;float ps=H/(2*th*z);if(ps>4){float m=fmaxf(fabsf(fu),fabsf(fv));if(m>.2f&&m<.27f){float k=(fu+fv<0)?1.09f:.84f;float f=fminf(1,(ps-4)/8);k=1+(k-1)*f;r*=k;g*=k;b*=k;}}}\
  float tm=q->tint[3];if(tm>0){float l=.35f+.9f*(.3f*r+.55f*g+.15f*b);r+=(q->tint[0]*l-r)*tm;g+=(q->tint[1]*l-g)*tm;b+=(q->tint[2]*l-b)*tm;}\
  float cx=((px/W)-.5f)*2*th*as*z,cy=(.5f-py/H)*2*th*z;v3 wp=V(P.x+R.x*cx+U.x*cy+F.x*z,P.y+R.y*cx+U.y*cy+F.y*z,P.z+R.z*cx+U.z*cy+F.z*z);v3 n=s->n;\
  if(t->fl&2){co[0]=r;co[1]=g;co[2]=b;}else{float nl=dot(n,sun),sh=0;if(nl>0){v3 d=sub(V(wp.x+n.x*.12f,wp.y+n.y*.12f,wp.z+n.z*.12f),c0);float sx=(dot(d,sR)/shH*.5f+.5f)*SM-.5f,sy=(dot(d,sU)/shH*.5f+.5f)*SM-.5f,sz=dot(d,sF)-.25f;int ax=floorf(sx),ay=floorf(sy);if(ax<1||ay<1||ax>=SM-2||ay>=SM-2)sh=1;else{float fx=sx-ax,fy=sy-ay;float*mm=SMAP+ay*SM+ax;sh=(1-fy)*((1-fx)*(sz<=mm[0])+fx*(sz<=mm[1]))+fy*((1-fx)*(sz<=mm[SM])+fx*(sz<=mm[SM+1]));}}\
   float d=nl>0?nl*sh:0,a=.80f+.20f*n.y;float rim=0;{v3 vv=nrm(sub(P,wp));float f=1-fabsf(dot(vv,n));rim=tx_>=0?f*f*f*.18f:0;}co[0]=srgb(lin(r)*(a*aE[0]+d*sE[0])+rim*aE[0]);co[1]=srgb(lin(g)*(a*aE[1]+d*sE[1])+rim*aE[1]);co[2]=srgb(lin(b)*(a*aE[2]+d*sE[2])+rim*aE[2]);}\
  if(q->emis>0)for(int c=0;c<3;c++)co[c]+=(1-co[c])*q->emis;\
  float dz=z-fs,f=dz>0?fm*(1-expf(-dz*fk)):0;for(int c=0;c<3;c++)co[c]+=(fc[c]-co[c])*f;al=t->a;}
 #pragma omp parallel for schedule(dynamic,16) num_threads(2)
 for(int yy=0;yy<H;yy++){float dy=(.5f-(yy+.5f)/H)*2*th,e=(F.y+U.y*dy)/sqrtf(1+dy*dy)*2.5f;e=e<0?0:e>1?1:e;e=powf(e,.6f);float sk[3];for(int c=0;c<3;c++)sk[c]=hor[c]+(top[c]-hor[c])*e;
  for(int xx=0;xx<W;xx++){long k=(long)yy*W+xx;float*co=C+k*3;if(ID[k]<0){co[0]=sk[0];co[1]=sk[1];co[2]=sk[2];continue;}S*s=&st[ID[k]];float al;SHADE(s,xx,yy,co,al);(void)al;}}
 // transparent: far to near by first vertex
 {static float*key;static int kc;if(kc<ntr){kc=ntr+100;key=realloc(key,4L*kc);}for(int i=0;i<ntr;i++)key[i]=st[tr[i]].iw[0]+st[tr[i]].iw[1]+st[tr[i]].iw[2];for(int i=1;i<ntr;i++){int a=tr[i];float ka=key[i];int j=i-1;while(j>=0&&key[j]>ka){key[j+1]=key[j];tr[j+1]=tr[j];j--;}key[j+1]=ka;tr[j+1]=a;}
 for(int i=0;i<ntr;i++){S*s=&st[tr[i]];float*x=s->sx,*y=s->sy;int x0=fmaxf(0,fminf(x[0],fminf(x[1],x[2]))),x1=fminf(W-1,fmaxf(x[0],fmaxf(x[1],x[2]))),y0=fmaxf(0,fminf(y[0],fminf(y[1],y[2]))),y1=fminf(H-1,fmaxf(y[0],fmaxf(y[1],y[2])));float A=(x[1]-x[0])*(y[2]-y[0])-(x[2]-x[0])*(y[1]-y[0]);if(fabsf(A)<1e-6f)continue;
  #pragma omp parallel for num_threads(2)
  for(int yy=y0;yy<=y1;yy++)for(int xx=x0;xx<=x1;xx++){float qx=xx+.5f,qy=yy+.5f,a0=((x[1]-qx)*(y[2]-qy)-(x[2]-qx)*(y[1]-qy))/A,a1=((x[2]-qx)*(y[0]-qy)-(x[0]-qx)*(y[2]-qy))/A;if(a0<0||a1<0||a0+a1>1)continue;float iz=a0*s->iw[0]+a1*s->iw[1]+(1-a0-a1)*s->iw[2];long k=(long)yy*W+xx;if(iz*1.002f<Z[k])continue;float co[3],al;SHADE(s,xx,yy,co,al);float*o_=C+k*3;for(int c=0;c<3;c++)o_[c]+=(co[c]-o_[c])*al;}}}
 // sprites: x y z radius r g b a mode(0 blend 1 add 2 square blend)
 for(int i=0;i<nsp;i++){float*s=sp+i*9;v3 d=sub(V(s[0],s[1],s[2]),P);float z=dot(d,F);if(z<.4f)continue;float iw=1/z,cx=(dot(d,R)*iw/(th*as)*.5f+.5f)*W,cy=(.5f-dot(d,U)*iw/th*.5f)*H,r=s[3]*iw/th*.5f*H;if(r<.6f)r=.6f;if(r>H)r=H;int x0=fmaxf(0,cx-r),x1=fminf(W-1,cx+r),y0=fmaxf(0,cy-r),y1=fminf(H-1,cy+r);int md=s[8];
  for(int yy=y0;yy<=y1;yy++)for(int xx=x0;xx<=x1;xx++){float dx=(xx+.5f-cx)/r,dy=(yy+.5f-cy)/r;float a;if(md==2){a=(fabsf(dx)<.8f&&fabsf(dy)<.8f)?1:0;}else{float q=dx*dx+dy*dy;if(q>=1)continue;a=md==1?(1-q)*(1-q):(q<.6f?1:(1-q)/.4f);}long k=(long)yy*W+xx;if(iw<Z[k])continue;a*=s[7];float*o_=C+k*3;if(md==1)for(int c=0;c<3;c++)o_[c]+=s[4+c]*a;else for(int c=0;c<3;c++)o_[c]+=(s[4+c]-o_[c])*a;}}
 #pragma omp parallel for num_threads(2)
 for(long i=0;i<(long)W*H;i++){float*c=C+i*3;float r=c[0]*tint[0]+br,g=c[1]*tint[1]+br,b=c[2]*tint[2]+br;r=(r-.5f)*(1+con)+.5f;g=(g-.5f)*(1+con)+.5f;b=(b-.5f)*(1+con)+.5f;float l=.299f*r+.587f*g+.114f*b;r=l+(r-l)*(1+sat);g=l+(g-l)*(1+sat);b=l+(b-l)*(1+sat);
  out[i*3]=r<0?0:r>1?255:(int)(r*255+.5f);out[i*3+1]=g<0?0:g>1?255:(int)(g*255+.5f);out[i*3+2]=b<0?0:b>1?255:(int)(b*255+.5f);}
}
void project(float*h,float*p,int n,float*o){v3 P=V(h[0],h[1],h[2]),R=V(h[3],h[4],h[5]),U=V(h[6],h[7],h[8]),F=V(h[9],h[10],h[11]);float th=h[12],as=(float)W/H;for(int i=0;i<n;i++){v3 d=sub(V(p[i*3],p[i*3+1],p[i*3+2]),P);float z=dot(d,F);o[i*3]=.5f+dot(d,R)/z/(th*as)*.5f;o[i*3+1]=.5f-dot(d,U)/z/th*.5f;o[i*3+2]=z;}}
void mask(unsigned char*o){for(long i=0;i<(long)W*H;i++)o[i]=ID[i]>=0?255:0;}
// camera look: soft contact shadows from the depth, then blur away from the focus. a: strength of the shadows, zf: focus distance, ap: blur in px at infinity for H=804
void post(unsigned char*im,float th,float a,float zf,float ap,float mx){
 int hw=W/2,hh=H/2;static float*A;static long ac;if(ac<(long)hw*hh){ac=(long)hw*hh;A=realloc(A,4*ac);}
 static const float dx[12]={1,-.5f,-.5f,.26f,.26f,-.7f,.0f,.87f,-.87f,.1f,-.35f,.6f},dy[12]={0,.87f,-.87f,.97f,-.97f,.1f,.45f,.5f,.5f,-.5f,-.2f,-.75f};
 if(a>0){
 #pragma omp parallel for num_threads(2)
 for(int y=0;y<hh;y++)for(int x=0;x<hw;x++){float iz=Z[(long)y*2*W+x*2];float o=0;if(iz>0){float z=1/iz,R=1.5f*iz/th*.5f*H;if(R>70)R=70;if(R>1.5f){int seed=(x*7+y*13)&15;float an=seed*.3927f,c=cosf(an),s=sinf(an);for(int k=0;k<12;k++){float rr=R*(.25f+.75f*((k*5+seed)%12)/12.f);float ux=(dx[k]*c-dy[k]*s)*rr,uy=(dx[k]*s+dy[k]*c)*rr;int X1=x*2+ux,Y1=y*2+uy,X2=x*2-ux,Y2=y*2-uy;if(X1<0||Y1<0||X2<0||Y2<0||X1>=W||X2>=W||Y1>=H||Y2>=H)continue;float i1=Z[(long)Y1*W+X1],i2=Z[(long)Y2*W+X2];if(i1<=0||i2<=0)continue;float m=(i1+i2)*.5f-iz;float dz=m*z*z;if(dz>.04f&&dz<2.5f)o+=fminf(1,(dz-.04f)*3)*(1-dz/2.5f);}}o/=12;}A[(long)y*hw+x]=o;}
 static float*B2;static long bc;if(bc<(long)hw*hh){bc=(long)hw*hh;B2=realloc(B2,4*bc);}
 #pragma omp parallel for num_threads(2)
 for(int y=0;y<hh;y++)for(int x=0;x<hw;x++){float iz=Z[(long)y*2*W+x*2],s=0,w=0;for(int j=-2;j<=2;j++)for(int i=-2;i<=2;i++){int X1=x+i,Y1=y+j;if(X1<0||Y1<0||X1>=hw||Y1>=hh)continue;float q=Z[(long)Y1*2*W+X1*2];if(fabsf(q-iz)>.06f*iz)continue;s+=A[(long)Y1*hw+X1];w++;}B2[(long)y*hw+x]=w?s/w:0;}
 #pragma omp parallel for num_threads(2)
 for(int y=0;y<H;y++)for(int x=0;x<W;x++){int X1=x/2,Y1=y/2;if(X1>=hw)X1=hw-1;if(Y1>=hh)Y1=hh-1;float k=1-a*B2[(long)Y1*hw+X1];if(k<.35f)k=.35f;unsigned char*c=im+((long)y*W+x)*3;c[0]*=k;c[1]*=k;c[2]*=k;}}
 if(ap>0){static unsigned char*S_;static long sc;if(sc<(long)W*H*3){sc=(long)W*H*3;S_=realloc(S_,sc);}memcpy(S_,im,(long)W*H*3);float sk=H/804.f;static float sx_[40],sy_[40];for(int k=0;k<40;k++){float r=sqrtf((k+.5f)/40),t=k*2.39996f;sx_[k]=r*cosf(t);sy_[k]=r*sinf(t);}
 #define COC(q) fminf(mx*sk,ap*sk*fabsf(1-zf*(q)))
 #pragma omp parallel for schedule(dynamic,8) num_threads(2)
 for(int y=0;y<H;y++)for(int x=0;x<W;x++){float iz=Z[(long)y*W+x],c0=COC(iz);float R=mx*sk;float mc=c0;for(int k=30;k<40;k+=3){int X1=x+sx_[k]*R,Y1=y+sy_[k]*R;if(X1<0||Y1<0||X1>=W||Y1>=H)continue;float q=Z[(long)Y1*W+X1];if(q>iz*1.1f){float c=COC(q);if(c>mc)mc=c;}}
  if(mc<.7f)continue;float s[3]={0,0,0},w=0;for(int k=0;k<40;k++){float rx=sx_[k]*mc,ry=sy_[k]*mc;int X1=x+rx+.5f,Y1=y+ry+.5f;if(X1<0)X1=0;if(Y1<0)Y1=0;if(X1>=W)X1=W-1;if(Y1>=H)Y1=H-1;float q=Z[(long)Y1*W+X1],c=COC(q);float d=sqrtf(rx*rx+ry*ry);if(q<iz*.95f)c=fminf(c,c0);if(c+.8f<d)continue;unsigned char*p=S_+((long)Y1*W+X1)*3;float l=1+2.5f*(p[0]+p[1]+p[2]>600);s[0]+=p[0]*l;s[1]+=p[1]*l;s[2]+=p[2]*l;w+=l;}
  if(w>0){unsigned char*o=im+((long)y*W+x)*3;for(int c=0;c<3;c++)o[c]=s[c]/w;}}}
}
