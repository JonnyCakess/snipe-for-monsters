// v16: rasteriser for ViewportFrame scenes (blocks, cylinders along X, balls, wedges; ambient + one light, no shadows, like Roblox).
// stdin text: W H SS / cam pos right up back fov / ambient light dir / N / N * (shape pos xaxis yaxis zaxis size rgb transparency neon)
// stdout: W*H*4 floats (straight colour + alpha)
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <string.h>
typedef struct{double x,y,z;}V;
static V v(double x,double y,double z){V r={x,y,z};return r;}
static V add(V a,V b){return v(a.x+b.x,a.y+b.y,a.z+b.z);} static V sub(V a,V b){return v(a.x-b.x,a.y-b.y,a.z-b.z);}
static V mul(V a,double s){return v(a.x*s,a.y*s,a.z*s);} static double dot(V a,V b){return a.x*b.x+a.y*b.y+a.z*b.z;}
static V cross(V a,V b){return v(a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x);} static V unit(V a){double l=sqrt(dot(a,a));return l>1e-12?mul(a,1/l):a;}
static int W,H,SS,w,h; static float*col,*al,*zb; static V cp,cr,cu,cb,amb,lc,L; static double f;
static V pp,px,py,pz,ps,pc; static double tr; static int neon,blend;
static V wp(V a){return add(pp,add(mul(px,a.x),add(mul(py,a.y),mul(pz,a.z))));} static V wd(V a){return add(mul(px,a.x),add(mul(py,a.y),mul(pz,a.z)));}
static void tri(V a,V b,V c,V na,V nb,V nc){
 V P[3]={wp(a),wp(b),wp(c)},N[3]={wd(na),wd(nb),wd(nc)};
 V g=cross(sub(P[1],P[0]),sub(P[2],P[0])); V an=add(N[0],add(N[1],N[2]));
 if(dot(g,an)<0){g=mul(g,-1);} if(dot(g,sub(cp,P[0]))<=0)return;
 double X[3],Y[3],Z[3]; for(int i=0;i<3;i++){V d=sub(P[i],cp);Z[i]=-dot(d,cb);if(Z[i]<0.05)return;X[i]=w/2.0+f*dot(d,cr)/Z[i];Y[i]=h/2.0-f*dot(d,cu)/Z[i];}
 double ar=(X[1]-X[0])*(Y[2]-Y[0])-(X[2]-X[0])*(Y[1]-Y[0]); if(fabs(ar)<1e-9)return;
 int x0=fmax(0,floor(fmin(X[0],fmin(X[1],X[2])))),x1=fmin(w-1,ceil(fmax(X[0],fmax(X[1],X[2])))),y0=fmax(0,floor(fmin(Y[0],fmin(Y[1],Y[2])))),y1=fmin(h-1,ceil(fmax(Y[0],fmax(Y[1],Y[2]))));
 for(int y=y0;y<=y1;y++)for(int x=x0;x<=x1;x++){double qx=x+.5,qy=y+.5;
  double a0=((X[1]-qx)*(Y[2]-qy)-(X[2]-qx)*(Y[1]-qy))/ar,a1=((X[2]-qx)*(Y[0]-qy)-(X[0]-qx)*(Y[2]-qy))/ar,a2=1-a0-a1;
  if(a0<-1e-6||a1<-1e-6||a2<-1e-6)continue; double z=1/(a0/Z[0]+a1/Z[1]+a2/Z[2]); int k=y*w+x; if(z>=zb[k]-1e-5)continue;
  V n=unit(add(mul(N[0],a0/Z[0]*z),add(mul(N[1],a1/Z[1]*z),mul(N[2],a2/Z[2]*z)))); double d=dot(n,L); if(d<0)d=0;
  double c3[3]={pc.x*(amb.x+lc.x*d),pc.y*(amb.y+lc.y*d),pc.z*(amb.z+lc.z*d)}; if(neon){c3[0]=pc.x;c3[1]=pc.y;c3[2]=pc.z;}
  double A=1-tr; for(int q=0;q<3;q++){double c=c3[q]>1?1:c3[q]; col[k*3+q]=blend?c*A+col[k*3+q]*(1-A):c;} // premultiplied
  if(blend)al[k]=A+al[k]*(1-A);else{al[k]=1;zb[k]=z;}
 }}
static void quad(V a,V b,V c,V d,V n){tri(a,b,c,n,n,n);tri(a,c,d,n,n,n);}
typedef struct{int sh;V p,x,y,z,s,c;double t;int n;double d;}Part;
static int cmp(const void*a,const void*b){double d=((Part*)b)->d-((Part*)a)->d;return d>0?1:d<0?-1:0;}
static void draw(Part*q){pp=q->p;px=q->x;py=q->y;pz=q->z;ps=mul(q->s,.5);pc=q->c;tr=q->t;neon=q->n;double a=ps.x,b=ps.y,c=ps.z;
 if(q->sh==0){quad(v(a,-b,-c),v(a,b,-c),v(a,b,c),v(a,-b,c),v(1,0,0));quad(v(-a,-b,-c),v(-a,b,-c),v(-a,b,c),v(-a,-b,c),v(-1,0,0));
  quad(v(-a,b,-c),v(a,b,-c),v(a,b,c),v(-a,b,c),v(0,1,0));quad(v(-a,-b,-c),v(a,-b,-c),v(a,-b,c),v(-a,-b,c),v(0,-1,0));
  quad(v(-a,-b,c),v(a,-b,c),v(a,b,c),v(-a,b,c),v(0,0,1));quad(v(-a,-b,-c),v(a,-b,-c),v(a,b,-c),v(-a,b,-c),v(0,0,-1));}
 else if(q->sh==1){double r=fmin(b,c);int S=28;for(int i=0;i<S;i++){double t0=2*M_PI*i/S,t1=2*M_PI*(i+1)/S;V n0=v(0,cos(t0),sin(t0)),n1=v(0,cos(t1),sin(t1));
   V A=add(v(-a,0,0),mul(n0,r)),B=add(v(-a,0,0),mul(n1,r)),C=add(v(a,0,0),mul(n1,r)),D=add(v(a,0,0),mul(n0,r));tri(A,B,C,n0,n1,n1);tri(A,C,D,n0,n1,n0);
   tri(v(a,0,0),C,D,v(1,0,0),v(1,0,0),v(1,0,0));tri(v(-a,0,0),A,B,v(-1,0,0),v(-1,0,0),v(-1,0,0));}}
 else if(q->sh==2){double r=fmin(a,fmin(b,c));int U=18,K=10;for(int i=0;i<U;i++)for(int j=0;j<K;j++){V n[4];for(int k=0;k<4;k++){double t=M_PI*(j+(k>1))/K,p=2*M_PI*(i+(k==1||k==2))/U;n[k]=v(sin(t)*cos(p),cos(t),sin(t)*sin(p));}
   tri(mul(n[0],r),mul(n[1],r),mul(n[2],r),n[0],n[1],n[2]);tri(mul(n[0],r),mul(n[2],r),mul(n[3],r),n[0],n[2],n[3]);}}
 else{ /* wedge: slope from bottom front (-Z) to top back (+Z) */ V n=unit(v(0,c,-b));quad(v(-a,-b,-c),v(a,-b,-c),v(a,b,c),v(-a,b,c),n);quad(v(-a,-b,-c),v(a,-b,-c),v(a,-b,c),v(-a,-b,c),v(0,-1,0));
  quad(v(-a,-b,c),v(a,-b,c),v(a,b,c),v(-a,b,c),v(0,0,1));tri(v(a,-b,-c),v(a,-b,c),v(a,b,c),v(1,0,0),v(1,0,0),v(1,0,0));tri(v(-a,-b,-c),v(-a,-b,c),v(-a,b,c),v(-1,0,0),v(-1,0,0),v(-1,0,0));}}
static V rv(){V a;if(scanf("%lf %lf %lf",&a.x,&a.y,&a.z)!=3)exit(2);return a;}
int main(){double fov;int n;if(scanf("%d %d %d",&W,&H,&SS)!=3)return 1;w=W*SS;h=H*SS;cp=rv();cr=rv();cu=rv();cb=rv();if(scanf("%lf",&fov)!=1)return 1;amb=rv();lc=rv();L=unit(mul(rv(),-1));if(scanf("%d",&n)!=1)return 1;
 f=h/2.0/tan(fov*M_PI/360);col=calloc(w*h*3,4);al=calloc(w*h,4);zb=malloc(w*h*4);for(int i=0;i<w*h;i++)zb[i]=1e9;
 Part*P=calloc(n,sizeof(Part));int m=0;for(int i=0;i<n;i++){Part q;if(scanf("%d",&q.sh)!=1)return 3;q.p=rv();q.x=rv();q.y=rv();q.z=rv();q.s=rv();q.c=rv();if(scanf("%lf %d",&q.t,&q.n)!=2)return 3;q.d=-dot(sub(q.p,cp),cb);P[m++]=q;}
 blend=0;for(int i=0;i<m;i++)if(P[i].t<=.001)draw(&P[i]);qsort(P,m,sizeof(Part),cmp);blend=1;for(int i=0;i<m;i++)if(P[i].t>.001&&P[i].t<.999)draw(&P[i]);
 float*o=calloc(W*H*4,4);for(int y=0;y<H;y++)for(int x=0;x<W;x++){double c[4]={0};for(int j=0;j<SS;j++)for(int i=0;i<SS;i++){int k=(y*SS+j)*w+x*SS+i;for(int q=0;q<3;q++)c[q]+=col[k*3+q];c[3]+=al[k];}
  float*r=o+(y*W+x)*4;double A=c[3];for(int q=0;q<3;q++)r[q]=A>0?c[q]/A:0;r[3]=A/(SS*SS);}
 fwrite(o,4,W*H*4,stdout);return 0;}
