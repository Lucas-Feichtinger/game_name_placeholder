// Small ray-marched shapes for the icons: one unit is one pixel of the 64x64 icon, seen from 30 degrees above (2:1, like the crates).
#pragma once
#include <cmath>
#include <cstdio>
#include <cstring>
#include <vector>
#include <algorithm>
#include "ramps.h"
typedef float F;
static const F PI=3.14159265f;
struct V{F x,y,z;};
static inline V v(F x,F y,F z){return {x,y,z};}
static inline V operator+(V a,V b){return {a.x+b.x,a.y+b.y,a.z+b.z};}
static inline V operator-(V a,V b){return {a.x-b.x,a.y-b.y,a.z-b.z};}
static inline V operator*(V a,F k){return {a.x*k,a.y*k,a.z*k};}
static inline V operator*(V a,V b){return {a.x*b.x,a.y*b.y,a.z*b.z};}
static inline V operator/(V a,V b){return {a.x/b.x,a.y/b.y,a.z/b.z};}
static inline V operator-(V a){return {-a.x,-a.y,-a.z};}
static inline F dot(V a,V b){return a.x*b.x+a.y*b.y+a.z*b.z;}
static inline F len(V a){return sqrtf(dot(a,a));}
static inline V norm(V a){F l=len(a);return l>0?a*(1/l):a;}
static inline V cross(V a,V b){return {a.y*b.z-a.z*b.y,a.z*b.x-a.x*b.z,a.x*b.y-a.y*b.x};}
static inline V vabs(V a){return {fabsf(a.x),fabsf(a.y),fabsf(a.z)};}
static inline F mn(F a,F b){return a<b?a:b;}
static inline F mx(F a,F b){return a>b?a:b;}
static inline F cl(F a,F lo=0,F hi=1){return a<lo?lo:a>hi?hi:a;}
static inline F mix(F a,F b,F t){return a+(b-a)*t;}
static inline V mix(V a,V b,F t){return a+(b-a)*t;}
static inline F ss(F a,F b,F x){x=cl((x-a)/(b-a));return x*x*(3-2*x);}
static inline F fr(F x){return x-floorf(x);}
static inline F md(F x,F m){return x-m*floorf(x/m);}
struct P2{F x,y;};
static inline F len2(F a,F b){return sqrtf(a*a+b*b);}
// --- placing: world point -> local point of something at c, turned
static inline V ry(V p,F a){F c=cosf(a),s=sinf(a);return {c*p.x-s*p.z,p.y,s*p.x+c*p.z};}
static inline V rx(V p,F a){F c=cosf(a),s=sinf(a);return {p.x,c*p.y+s*p.z,-s*p.y+c*p.z};}
static inline V rz(V p,F a){F c=cosf(a),s=sinf(a);return {c*p.x+s*p.y,-s*p.x+c*p.y,p.z};}
static const F D=PI/180;
// --- shapes
static inline F sph(V p,F r){return len(p)-r;}
static inline F ell(V p,V r){V a=p/r; F k0=len(a),k1=len(a/r);return k1>1e-6f?k0*(k0-1)/k1:-mn(r.x,mn(r.y,r.z));}
static inline F box(V p,V b,F r=0){V q=vabs(p)-b+v(r,r,r);return len(v(mx(q.x,0),mx(q.y,0),mx(q.z,0)))+mn(mx(q.x,mx(q.y,q.z)),0)-r;}
static inline F cyl(V p,F r,F hh,F rd=0){F a=len2(p.x,p.z)-r+rd,b=fabsf(p.y)-hh+rd;return mn(mx(a,b),0)+len2(mx(a,0),mx(b,0))-rd;}
static inline F tor(V p,F R,F r){return len2(len2(p.x,p.z)-R,p.y)-r;}
static inline F cap(V p,V a,V b,F r1,F r2=-1){if(r2<0)r2=r1;V pa=p-a,ba=b-a;F h=cl(dot(pa,ba)/dot(ba,ba));return len(pa-ba*h)-mix(r1,r2,h);}
static inline F rod(V p,V a,V b,F r){V ba=b-a;F L=len(ba);V u=ba*(1/L);V pa=p-a;F t=dot(pa,u);F q=len(pa-u*t)-r;F e=fabsf(t-L/2)-L/2;return mn(mx(q,e),0)+len2(mx(q,0),mx(e,0));}
static inline F cone(V p,F r1,F r2,F hh){ // r1 at the bottom, r2 at the top
  F qx=len2(p.x,p.z),qy=p.y; F k1x=r2,k1y=hh,k2x=r2-r1,k2y=2*hh; F cax=qx-mn(qx,qy<0?r1:r2),cay=fabsf(qy)-hh;
  F t=cl(((k1x-qx)*k2x+(k1y-qy)*k2y)/(k2x*k2x+k2y*k2y)); F cbx=qx-k1x+k2x*t,cby=qy-k1y+k2y*t; F s=(cbx<0&&cay<0)?-1:1;
  return s*sqrtf(mn(cax*cax+cay*cay,cbx*cbx+cby*cby));}
static inline F poly(P2 p,const P2*q,int n){F d=1e9,s=1;for(int i=0,j=n-1;i<n;j=i++){F ex=q[j].x-q[i].x,ey=q[j].y-q[i].y,wx=p.x-q[i].x,wy=p.y-q[i].y;
  F t=cl((wx*ex+wy*ey)/(ex*ex+ey*ey+1e-9f));F bx=wx-ex*t,by=wy-ey*t;d=mn(d,bx*bx+by*by);
  bool c1=p.y>=q[i].y,c2=p.y<q[j].y,c3=ex*wy>ey*wx;if((c1&&c2&&c3)||(!c1&&!c2&&!c3))s=-s;}return s*sqrtf(d);}
static inline F ext(F d,F z,F hh){F w=fabsf(z)-hh;return mn(mx(d,w),0)+len2(mx(d,0),mx(w,0));}
struct Prof{std::vector<P2> q;Prof(std::initializer_list<P2> l){q.push_back({-.01f,l.begin()->y});for(auto a:l)q.push_back(a);q.push_back({-.01f,(l.end()-1)->y});}
  // smooth the given points into a curve
  Prof&sm(int k=6){std::vector<P2> o;int n=q.size();o.push_back(q[0]);for(int i=1;i<n-2;i++){P2 a=q[i==1?1:i-1],b=q[i],c=q[i+1],d=q[i+2>=n-1?n-2:i+2];for(int j=0;j<k;j++){F t=j/(F)k,t2=t*t,t3=t2*t;
     auto f=[&](F a,F b,F c,F d){return .5f*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t2+(-a+3*b-3*c+d)*t3);};o.push_back({mx(0,f(a.x,b.x,c.x,d.x)),f(a.y,b.y,c.y,d.y)});}}o.push_back(q[n-2]);o.push_back(q[n-1]);q=o;return *this;}
  F r(F y)const{F best=0;for(size_t i=1;i+2<q.size();i++){F a=q[i].y,b=q[i+1].y;if((y>=a&&y<=b)||(y<=a&&y>=b)){F t=fabsf(b-a)<1e-5f?0:(y-a)/(b-a);best=mx(best,mix(q[i].x,q[i+1].x,t));}}return best;}
  F operator()(V p)const{return poly({len2(p.x,p.z),p.y},q.data(),q.size());}};
static inline F smin(F a,F b,F k){F h=cl(.5f+.5f*(b-a)/k);return mix(b,a,h)-k*h*(1-h);}
static inline F smax(F a,F b,F k){return -smin(-a,-b,k);}
struct Tube{std::vector<V> q;std::vector<F> r;Tube(std::initializer_list<V> l,F r0,F r1,int k=5){std::vector<V> c(l);int n=c.size();
  for(int i=0;i+1<n;i++){V a=c[i?i-1:0],b=c[i],d=c[i+1],e=c[i+2<n?i+2:n-1];for(int j=0;j<k;j++){F t=j/(F)k,t2=t*t,t3=t2*t;q.push_back((b*2+(d-a)*t+(a*2-b*5+d*4-e)*t2+(-a+b*3-d*3+e)*t3)*.5f);}}q.push_back(c[n-1]);
  for(size_t i=0;i<q.size();i++)r.push_back(mix(r0,r1,i/(F)(q.size()-1)));}
  F operator()(V p,F*at=0)const{F d=1e9;for(size_t i=0;i+1<q.size();i++){V pa=p-q[i],ba=q[i+1]-q[i];F h=cl(dot(pa,ba)/dot(ba,ba));F e=len(pa-ba*h)-mix(r[i],r[i+1],h);if(e<d){d=e;if(at)*at=(i+h)/(q.size()-1);}}return d;}};
// --- noise
static inline F hs(F n){n=fr(n*.1031f);n*=n+33.33f;n*=n+n;return fr(n);}
static inline F h3(int x,int y,int z){unsigned n=(unsigned)x*374761393u+(unsigned)y*668265263u+(unsigned)z*2147483647u*3u+(unsigned)z*1274126177u;n=(n^(n>>13))*1274126177u;return ((n^(n>>16))&0xffffff)/16777215.f;}
static inline F ns(V p){int x=floorf(p.x),y=floorf(p.y),z=floorf(p.z);F a=p.x-x,b=p.y-y,c=p.z-z;a=a*a*(3-2*a);b=b*b*(3-2*b);c=c*c*(3-2*c);
  return mix(mix(mix(h3(x,y,z),h3(x+1,y,z),a),mix(h3(x,y+1,z),h3(x+1,y+1,z),a),b),mix(mix(h3(x,y,z+1),h3(x+1,y,z+1),a),mix(h3(x,y+1,z+1),h3(x+1,y+1,z+1),a),b),c);}
static inline F fbm(V p){return ns(p)*.55f+ns(p*2.03f+v(7,3,1))*.28f+ns(p*4.1f+v(1,9,4))*.17f;}
// nearest cell centre: distance, second distance, random id
struct Cell{F a,b,id;V c;};
static inline Cell cells(V p){int x=floorf(p.x),y=floorf(p.y),z=floorf(p.z);Cell r{9,9,0,{0,0,0}};for(int i=-1;i<2;i++)for(int j=-1;j<2;j++)for(int k=-1;k<2;k++){int a=x+i,b=y+j,c=z+k;
  V q=v(a+h3(a,b,c)*.8f+.1f,b+h3(b+31,c,a)*.8f+.1f,c+h3(c+77,a,b)*.8f+.1f);F d=len(p-q);if(d<r.a){r.b=r.a;r.a=d;r.id=h3(a+5,b+9,c+3);r.c=q;}else if(d<r.b)r.b=d;}return r;}
// a rough stone: a box or ball cut by random planes
static inline F rock(V p,V r,int seed,int cuts=14,F deep=.82f){F d=ell(p,r);for(int i=0;i<cuts;i++){F a=h3(seed,i,1)*2*PI,b=acosf(1-2*h3(seed,i,2));V n=v(sinf(b)*cosf(a),cosf(b),sinf(b)*sinf(a));F R=len(n*r);d=mx(d,dot(p,n)-R*(deep+.14f*(h3(seed,i,3)-.5f)));}return d;}
// --- scene
struct S{F d=1e9;int mat=0,part=0;inline void operator()(F e,int m,int k){if(e<d){d=e;mat=m;part=k;}}};
struct Smp{V p,n;int mat,part;F dt;};
struct Opt{F e=30;V light{-.55f,.8f,.45f};F ox=0,oy=0;F sh=.62f;F k=1;};
static const int N=72,SS=5; // 64 and 4 more on every side, so that nothing is cut off
template<class G,class P> void render(const char*name,G geo,P paint,Opt o=Opt()){
  const int W=N*SS;F ce=cosf(o.e*D),se=sinf(o.e*D);V d=v(0,-se,-ce),u=v(0,ce,-se);V L=norm(o.light);V Hf=norm(L-d);
  std::vector<float> out(W*W*8,0.f);
  const F ik=1/o.k;auto M=[&](V p){S s;geo(p*ik,s);return s.d*o.k;};
  #pragma omp parallel for schedule(dynamic,4)
  for(int j=0;j<W;j++)for(int i=0;i<W;i++){
    F sx=(i+.5f)/SS-.5f-35.5f-o.ox,sy=35.5f+o.oy-((j+.5f)/SS-.5f);
    V q=v(sx,0,0)+u*sy-d*110.f;F t=0;bool hit=false;
    for(int k=0;k<260;k++){F e=M(q+d*t);if(e<.02f){hit=true;break;}t+=mx(e*.8f,.02f);if(t>220)break;}
    if(!hit)continue;
    V p=q+d*t;const F E=.12f;S s;geo(p*ik,s);
    V n=norm(v(1,-1,-1)*M(p+v(E,-E,-E))+v(-1,-1,1)*M(p+v(-E,-E,E))+v(-1,1,-1)*M(p+v(-E,E,-E))+v(1,1,1)*M(p+v(E,E,E)));
    F sh=1;{F tt=.6f;V a=p+n*.35f;for(int k=0;k<60&&tt<70;k++){F e=M(a+L*tt);if(e<.03f){sh=0;break;}sh=mn(sh,9*e/tt);tt+=cl(e*.9f,.25f,4);}sh=cl(sh);}
    F oc=0;F w=1;for(int k=1;k<5;k++){F a=.5f+k*k*.45f;oc+=(a-M(p+n*a))*w;w*=.62f;}F ao=cl(1-oc*.16f,.25f,1);
    Smp c{p*ik,n,s.mat,s.part,0};paint(c);
    F df=dot(c.n,L),wr=.5f+.5f*df;F lit=.1f+.32f*wr*ao+o.sh*mx(df,0)*sh*(.6f+.4f*ao);
    F sp=mx(0,dot(c.n,Hf));
    float*f=&out[(j*W+i)*8];f[0]=1+c.part;f[1]=c.mat;f[2]=lit;f[3]=c.dt;f[4]=t;f[5]=dot(c.n,v(1,0,0));f[6]=dot(c.n,u);f[7]=sp*(sh>.5f?1:.4f);
  }
  char fn[200];snprintf(fn,200,"buf/%s.bin",name);FILE*fp=fopen(fn,"wb");fwrite(out.data(),4,out.size(),fp);fclose(fp);printf("%s ",name);fflush(stdout);
}
#define GEO [=](V p,S&s)
#define PNT [=](Smp&c)
// --- surfaces (tones are steps on the colour ramp)
static inline void wood(Smp&c,V u,F amt=1.3f,F fine=.85f){u=norm(u);F s=dot(c.p,u);V q=c.p-u*s;c.dt+=(ns(q*fine+u*(s*.07f)+v(9,4,2))-.5f)*2*amt;}
static inline void stone(Smp&c,F amt=1,F pits=.05f){c.dt+=(fbm(c.p*.35f)-.5f)*2.6f*amt; if(h3(floorf(c.p.x*.9f),floorf(c.p.y*.9f),floorf(c.p.z*.9f))<pits)c.dt-=1.2f;}
static inline void grit(Smp&c,F amt=1,F size=1){c.dt+=(h3(floorf(c.p.x/size),floorf(c.p.y/size),floorf(c.p.z/size))-.5f)*2*amt;}
// field stones laid in clay: dark joints, each stone its own tone
static inline void laid(Smp&c,V q,F size,F joint=.1f){Cell e=cells(q*(1/size));if(e.b-e.a<joint)c.dt-=1.7f;else c.dt+=(e.id-.5f)*1.6f;}
static inline F logs(V p,V a,V b,F r){return rod(p,a,b,r);}
// rings on the cut end of a log lying from a to b, bark along it
static inline void bark(Smp&c,V a,V b,F r,int end=EN){V u=norm(b-a);F t=dot(c.p-a,u);V q=c.p-a-u*t;F R=len(q)/r;if(fabsf(dot(c.n,u))>.7f){c.mat=end;c.dt+=R>.87f?-1.8f:(fabsf(R-.36f)<.065f||fabsf(R-.66f)<.06f)?-1.1f:.35f;if(R<.1f)c.dt-=1.6f;}
  else{V w=fabsf(u.y)<.9f?norm(cross(u,v(0,1,0))):v(1,0,0);F a1=atan2f(dot(q,w),dot(q,cross(u,w)));c.dt+=(ns(v(a1*3.1f,t*.12f,a.x+a.z))-.5f)*3;}}
