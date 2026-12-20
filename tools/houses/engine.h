// Houses as solid shapes (signed distances), in texels: 64 to a world unit, y up, the front faces +z.
// One program per house: `preview` paints it as the game will show it, `grid` and `bake` feed tools/houses/bake.py.
#include "sdf.h"
#include "ramps.h"

#include <cstring>
#include <string>
#define H static inline
enum{M_THATCH=100,M_RUBBLE,M_STONE,M_PLASTER,M_WASH,M_WOOD,M_OLD,M_PAINT,M_ROPE,M_DARK,M_LEAF,M_POT,M_BONE,M_HERB,M_IRON,M_MAT,M_SOOT,M_FRUIT,M_GLOW};
struct Q{F d=1e9;int mat=0;V q{0,0,0};F a=0;int ramp=0;          // nearest surface: its stuff, where on it, tone, ramp
  inline void operator()(F e,int m,V c,F t=0,int r=0){if(e<d){d=e;mat=m;q=c;a=t;ramp=r;}}};
static bool FINE=true;                                          // joints and other shallow relief: baked, not modelled
static void geo(V p,Q&s);
struct Hit{V p,n;Q s;int ramp;F dt;};
static void paint(Hit&c);
H F M(V p){Q s;geo(p,s);return s.d;}
H V grad(V p,F E){V n=v(1,-1,-1)*M(p+v(E,-E,-E))+v(-1,-1,1)*M(p+v(-E,-E,E))+v(-1,1,-1)*M(p+v(-E,E,-E))+v(1,1,1)*M(p+v(E,E,E));return norm(n);}
// --- a coarse copy of the distances, for long steps and for the light of the open sky
struct Grid{V lo;F c;int nx,ny,nz;std::vector<float> d;
  void make(V a,V b,F cell){lo=a;c=cell;nx=(b.x-a.x)/c+2;ny=(b.y-a.y)/c+2;nz=(b.z-a.z)/c+2;d.resize((size_t)nx*ny*nz);
    #pragma omp parallel for schedule(dynamic,1)
    for(int k=0;k<nz;k++)for(int j=0;j<ny;j++)for(int i=0;i<nx;i++)d[((size_t)k*ny+j)*nx+i]=M(v(lo.x+i*c,lo.y+j*c,lo.z+k*c));}
  F at(V p)const{F x=(p.x-lo.x)/c,y=(p.y-lo.y)/c,z=(p.z-lo.z)/c;F ox=mx(mx(-x,x-(nx-1.01f)),0),oy=mx(mx(-y,y-(ny-1.01f)),0),oz=mx(mx(-z,z-(nz-1.01f)),0);
    x=cl(x,0,nx-1.01f);y=cl(y,0,ny-1.01f);z=cl(z,0,nz-1.01f);int i=x,j=y,k=z;F a=x-i,b=y-j,e=z-k;const float*q=&d[((size_t)k*ny+j)*nx+i];size_t Y=nx,Z=(size_t)nx*ny;
    F r=mix(mix(mix(q[0],q[1],a),mix(q[Y],q[Y+1],a),b),mix(mix(q[Z],q[Z+1],a),mix(q[Z+Y],q[Z+Y+1],a),b),e);
    F out=sqrtf(ox*ox+oy*oy+oz*oz)*c;return out>0?mx(out,r-out):r;}
}G;
static V LO,HI;
static const V SUN=norm(v(-.498f,.588f,.637f));                 // the game's sun, for a house that isn't turned
// how much open sky a spot sees (1 all, 0 none), the ground counted in
static F sky(V p,V n){
  V t=norm(fabsf(n.y)<.9f?cross(n,v(0,1,0)):v(1,0,0)),b=cross(n,t);F sum=0,w=0;const int R=28;
  for(int i=0;i<R;i++){F u=(i+.5f)/R,a=i*2.39996f+h3(p.x*7,p.y*7,p.z*7)*6.28f,r=sqrtf(u);V d=norm(t*(r*cosf(a))+b*(r*sinf(a))+n*sqrtf(1-u));
    F wt=.55f+.45f*d.y;F open=1,x=1.6f;for(int k=0;k<14&&x<46;k++){V q=p+n*.8f+d*x;F e=mn(G.at(q),q.y+.5f);if(e<.35f){open=ss(8,46,x);break;}x+=mx(e,.9f);}
    sum+=open*wt;w+=wt;}
  return cl(sum/w);}
H F bend(V p){const F e=1.7f;F s=M(p+v(e,0,0))+M(p+v(-e,0,0))+M(p+v(0,e,0))+M(p+v(0,-e,0))+M(p+v(0,0,e))+M(p+v(0,0,-e));return s/(6*e);} // edges +, corners -
// everything the light doesn't change: ramp, tone, sky, normal
static void look(V p,Hit&c,F&ao){c.p=p;c.s=Q();geo(p,c.s);c.n=grad(p,.45f);c.dt=0;c.ramp=c.s.ramp;ao=sky(p,grad(p,1.6f));
  F b=bend(p);c.dt+=cl(b*9,-1.15f,.95f);paint(c);}
// the light: shade from the open sky, then the sun; what comes out are steps on a ramp of seven
H F tone(V n,V L,F sh,F ao,F dt){F df=dot(n,L);return (1.45f+.9f*(.5f+.5f*n.y)+.25f*df)*(.45f+.65f*ao)+2.3f*sqrtf(mx(df,0))*sh*(.6f+.4f*ao)+dt;}
H F lin(F c){c/=255;return c<=.04045f?c/12.92f:powf((c+.055f)/1.055f,2.4f);}
H int srgb(F c){c=cl(c);c=c<=.0031308f?c*12.92f:1.055f*powf(c,1/2.4f)-.055f;return c*255+.5f;}
// paints the house as the game's camera sees it: out.ppm, turned yaw quarter turns, so many texels to a pixel
static void preview(const char*fn,int yaw,F tpp,int SS,F wide,F high,F cy){
  int W=wide/tpp,Hh=high/tpp;const F el=40*D;F ce=cosf(el),se=sinf(el);F a=yaw*PI/2;
  auto turn=[&](V q){F c=cosf(a),s=sinf(a);return v(c*q.x+s*q.z,q.y,-s*q.x+c*q.z);};  // view -> house
  V d=turn(v(0,-se,-ce)),u=turn(v(0,ce,-se)),r=turn(v(1,0,0));V L=turn(SUN);                                               // the house is turned, not the sun
  std::vector<F> rgb(W*Hh*3),dep(W*Hh,1e6f);
  #pragma omp parallel for schedule(dynamic,2)
  for(int j=0;j<Hh;j++)for(int i=0;i<W;i++){
    int cnt[NRAMP]={0};F sum[NRAMP]={0};int gnd=0;F gl=0;F z0=1e6f;
    for(int sy=0;sy<SS;sy++)for(int sx=0;sx<SS;sx++){
      F x=((i+(sx+.5f)/SS)-W*.5f)*tpp,y=(Hh*.5f-(j+(sy+.5f)/SS))*tpp;V o=v(0,cy,0)+r*x+u*y-d*220.f;F t=0;bool hit=false,floor_=false;V q;
      for(int k=0;k<400;k++){q=o+d*t;if(q.y<=0){t=(o.y)/-d.y;q=o+d*t;floor_=true;break;}F e=G.at(q);if(e>5)t+=e-3.2f;else{e=M(q);if(e<.06f){hit=true;break;}t+=mx(e*.62f,.04f);}if(t>600)break;}
      if(sx==SS/2&&sy==SS/2)z0=t;
      V n=v(0,1,0);Hit c;F ao=1;if(hit)look(q,c,ao),n=c.n;else if(!floor_)continue;
      F sh=1;if(dot(n,L)>0||floor_){V b=q+(floor_?v(0,1,0):n)*1.3f;F tt=.5f;for(int k=0;k<90&&tt<190;k++){V w=b+L*tt;F e=G.at(w);if(e>5)tt+=e-3.2f;else{e=M(w);if(e<.12f){sh=0;break;}tt+=mx(e*.7f,.25f);}}}
      if(floor_){gnd++;gl+=sh;continue;}
      F tn=tone(c.n,L,sh,ao,c.dt);cnt[c.ramp]++;sum[c.ramp]+=tn;}
    int best=-1,m=gnd;for(int k=0;k<NRAMP;k++)if(cnt[k]>m||(cnt[k]&&cnt[k]==m)){m=cnt[k];best=k;}
    F*f=&rgb[(j*W+i)*3];dep[j*W+i]=z0;
    if(best<0){F s=gnd?gl/gnd:1;s=s>.5f?1:.36f;f[0]=lin(176)*s;f[1]=lin(158)*s*1.02f;f[2]=lin(98)*s*1.25f;}
    else{int k=cl(roundf(sum[best]/cnt[best]),0,6);for(int x=0;x<3;x++)f[x]=lin(RGB[best][k][x]);}}
  std::vector<F> o2=rgb;F need=6.0f+tpp*1.6f;                   // the outline pass of the game
  for(int j=0;j<Hh;j++)for(int i=0;i<W;i++){F z=dep[j*W+i],g=0;auto P=[&](int x,int y){if(x>=0&&y>=0&&x<W&&y<Hh)g=mx(g,dep[y*W+x]-z);};P(i+1,j);P(i-1,j);P(i,j+1);P(i,j-1);
    if(g>need){F*f=&o2[(j*W+i)*3];f[0]*=.20f;f[1]*=.16f;f[2]*=.18f;}}
  FILE*fp=fopen(fn,"wb");fprintf(fp,"P6\n%d %d\n255\n",W,Hh);for(F c:o2)fputc(srgb(c),fp);fclose(fp);}
// --- for bake.py: distances of the plain shape, and the look of given spots
static void dump(const char*fn,F cell){FINE=false;int nx=(HI.x-LO.x)/cell+1,ny=(HI.y-LO.y)/cell+1,nz=(HI.z-LO.z)/cell+1;std::vector<float> o((size_t)nx*ny*nz);
  #pragma omp parallel for schedule(dynamic,1)
  for(int k=0;k<nz;k++)for(int j=0;j<ny;j++)for(int i=0;i<nx;i++)o[((size_t)k*ny+j)*nx+i]=M(v(LO.x+i*cell,LO.y+j*cell,LO.z+k*cell));
  FILE*f=fopen(fn,"wb");int n[3]={nx,ny,nz};fwrite(n,4,3,f);float l[4]={LO.x,LO.y,LO.z,cell};fwrite(l,4,4,f);fwrite(o.data(),4,o.size(),f);fclose(f);}
static void bake(const char*in,const char*out){FILE*f=fopen(in,"rb");int n;if(fread(&n,4,1,f)!=1)exit(1);std::vector<float> a((size_t)n*6);if(fread(a.data(),4,a.size(),f)!=a.size())exit(1);fclose(f);
  std::vector<float> o((size_t)n*7);
  #pragma omp parallel for schedule(dynamic,256)
  for(int i=0;i<n;i++){V p=v(a[i*6],a[i*6+1],a[i*6+2]),n0=v(a[i*6+3],a[i*6+4],a[i*6+5]);
    // find the real surface: straight in from just above the model's face, else the nearest
    V q=p+n0*3.5f;F t=0;bool hit=false;for(int k=0;k<60&&t<9;k++){F e=M(q-n0*t);if(e<.06f){hit=true;break;}t+=mx(e*.6f,.05f);}
    V s=hit&&t>.05f?q-n0*t:p;if(!hit||t<=.05f)for(int k=0;k<10;k++){F e=M(s);if(fabsf(e)<.05f)break;s=s-grad(s,.5f)*(e*.7f);}
    Hit c;F ao;look(s,c,ao);float*r=&o[(size_t)i*7];r[0]=c.ramp;r[1]=c.dt;r[2]=ao;r[3]=c.n.x;r[4]=c.n.y;r[5]=c.n.z;r[6]=len(s-p);}
  f=fopen(out,"wb");fwrite(o.data(),4,o.size(),f);fclose(f);}
int main(int c,char**a){
  std::string m=c>1?a[1]:"preview";
  if(m=="grid"){dump(a[2],atof(a[3]));return 0;}
  G.make(LO-v(12,0,12),HI+v(12,12,12),2.0f);
  if(m=="bake"){bake(a[2],a[3]);return 0;}
  // preview prefix texels_per_pixel supersampling yaws
  F tpp=c>3?atof(a[3]):1.1f;int SS=c>4?atoi(a[4]):3;const char*ys=c>5?a[5]:"0123";
  for(const char*y=ys;*y;y++){char fn[300];snprintf(fn,300,"%s_%c.ppm",a[2],*y);preview(fn,*y-'0',tpp,SS,200,176,42);}
}
