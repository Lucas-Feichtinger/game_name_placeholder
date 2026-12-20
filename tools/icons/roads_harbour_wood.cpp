#include "sdf.h"
static const F RE=38;
static const Tube&way(){static Tube c({v(-15,0,46),v(-14.4f,0,30),v(-8,0,13),v(3,0,1),v(12,0,-12),v(14.6f,0,-29),v(14,0,-46)},14.6f,14.6f,7);return c;}
static F edge(V p){return way()(v(p.x,0,p.z));}
// along and across the road: u runs with it, w from its middle
static void uw(V p,F&u,F&w){const Tube&c=way();static std::vector<F> L=[&]{std::vector<F> r;F l=0;r.push_back(0);for(size_t i=0;i+1<c.q.size();i++){l+=len(c.q[i+1]-c.q[i]);r.push_back(l);}return r;}();F d=1e9;for(size_t i=0;i+1<c.q.size();i++){V a=c.q[i],ba=c.q[i+1]-a,pa=v(p.x,0,p.z)-a;F h=dot(pa,ba)/dot(ba,ba);F k=cl(h);F e=len(pa-ba*k);if(e<d){d=e;F l=len(ba);u=L[i]+k*l;w=(pa.x*ba.z-pa.z*ba.x)/l;}}}
// paving: rows across the road, each row cut into stones of its own widths; gives the distance to the joint and the stone's id
static F pave(V p,F&id){F u=0,w=0;uw(p,u,w);const F H=7.4f;F r=floorf(u/H);F fu=u-r*H;F best=mn(fu,H-fu);F cuts[4]={-12.6f,-4.2f+(hs(r*3+1)-.5f)*5.6f,4.2f+(hs(r*3+2)-.5f)*5.6f,12.6f};int k=w<cuts[1]?0:w<cuts[2]?1:2;best=mn(best,mn(w-cuts[k],cuts[k+1]-w));id=hs(r*7+k*13+5);return best;}
static F slice(V p){F d=mx(edge(p)+(fbm(v(p.x*.3f,0,p.z*.3f))-.5f)*1.2f,fabsf(p.z)-43.5f);d=smax(d,fabsf(p.y+4)-4.6f,1.2f);return d+(fbm(p*.25f)-.5f)*1.4f*ss(-1,-4,p.y);}
int main(){
  const Opt R{.e=RE,.oy=-1.2f,.k=.95f};
  // a worn dirt path
  render("_path",GEO{F e=edge(p);F d=slice(p);F rut=expf(-(e+8.6f)*(e+8.6f)*.35f)*.8f;s((d+(p.y>-1?rut:0))*.8f,EA,1);},
    PNT{F e=edge(c.p);if(c.part==1){if(c.n.y>.45f&&c.p.y>-1.6f){if(e>-3.6f+(ns(v(c.p.x*.35f,0,c.p.z*.35f))-.5f)*2.6f){c.mat=DG;c.dt+=(ns(v(c.p.x*.7f,0,c.p.z*.7f))-.5f)*3;}else{c.mat=HD;c.dt+=.5f+(fbm(v(c.p.x*.22f,0,c.p.z*.3f))-.5f)*3.2f;if(fabsf(e+8.6f)<1.2f)c.dt-=.9f;if(e>-5)c.dt-=.5f;}}else if(c.p.y>-2.4f-ns(c.p*.6f)*1.6f&&e>-6)c.mat=DG;else stone(c,1.2f,.14f);}},R);
  // a paved road
  render("_road",GEO{F d=slice(p);F e=edge(p);if(p.y>-2&&e<-1.6f){F id;F j=pave(p,id);d+=(1-ss(.1f,1.5f,j))*1.2f-(.3f+.5f*id);}s(d*.7f,EA,1);},
    PNT{F e=edge(c.p);if(c.n.y>.3f&&c.p.y>-2){if(e>-2.4f+(ns(v(c.p.x*.35f,0,c.p.z*.35f))-.5f)*1.2f){c.mat=DG;c.dt+=(ns(v(c.p.x*.7f,0,c.p.z*.7f))-.5f)*3;}else{F id;F j=pave(c.p,id);if(j<.62f){c.mat=HD;c.dt=-1.1f;}else{c.mat=id>.82f?PS:LS;c.dt+=(id>.82f?.4f:(id-.45f)*1.7f)-.1f+(ns(c.p*.45f)-.5f)*1.1f;}}}else if(c.p.y>-2.4f-ns(c.p*.6f)*1.6f&&e>-6)c.mat=DG;else stone(c,1.2f,.14f);},R);
  // harbour: the anchor
  render("_anch",GEO{
    V q=ry(p-v(0,0,0),.16f);F x=fabsf(q.x);s(tor(rx(q-v(0,26.4f,0),PI/2),4.8f,1.45f),IR,1);s(sph(v(x,q.y-20.2f,q.z),2.6f),IR,2);F w=mix(3.6f,2.4f,cl((q.y+20)/42));s(box(q-v(0,-1.5f,0),v(w,22,2.5f),1),IR,3);
    s(cap(q,v(-19,15,0),v(19,15,0),2.9f,2.9f),WD,4);s(box(q-v(0,15,0),v(3.9f,3.9f,3.6f),.6f),IR,5);s(cyl(rz(v(x-12.4f,q.y-15,q.z),PI/2),3.3f,1,.3f),IR,6);s(sph(v(x-19.4f,q.y-15,q.z),2.6f),WD,4);
    static Tube arm({v(0,-25.4f,0),v(8,-23.4f,0),v(16,-17.4f,0),v(21.4f,-9,0),v(23.4f,-1.4f,0)},3.8f,2.2f,7);s(arm(v(x,q.y,q.z)),IR,7);s(cap(q,v(0,-25,0),v(0,-29.4f,0),3.6f,.8f),IR,7);
    static const P2 A[4]={{-7.6f,-5.4f},{1.4f,9.4f},{6.6f,-5.4f},{.4f,-2.2f}};V l=rz(v(x-22.8f,q.y-.4f,q.z),.2f);F dd=poly({l.x,l.y},A,4);s(mx(dd,fabsf(l.z)-1.2f-mx(0,-dd)*.5f)*.7f,IR,8);
  },PNT{if(c.mat==IR){F r=fbm(c.p*.17f+v(3,1,5));c.dt+=.6f+(ns(c.p*.4f)-.5f)*.9f;if(r>.585f&&c.part!=8){c.mat=CL;c.dt+=.9f;}else if(r>.63f){c.mat=CL;c.dt+=.9f;}}else wood(c,v(1,0,0),1);},{.e=8,.oy=.4f,.k=.99f});
  // warehouse: three crates of different sizes
  auto crate=[](V p,S&s,V c0,F h,F yaw,int part){V q=ry(p-c0,PI/4+yaw);V a=vabs(q);F wd=h*.2f+.5f;F mid=mx(mn(a.x,a.y),mn(mx(a.x,a.y),a.z));s(mx(box(q,v(h,h,h),.3f),h-wd-mid),WD,part);s(box(q,v(h-.9f,h-.9f,h-.9f)),WD,part+1);
    F dg=mx(box(q,v(h-.25f,h-wd*.6f,h-.25f)),fabsf(a.x>a.z?q.y-q.z:q.y+q.x)*.7071f-wd*.46f);s(dg,WD,part+2);};
  auto cpaint=[](Smp&c,V c0,F h,F yaw,int part){V q=ry(c.p-c0,PI/4+yaw);V n=ry(c.n,PI/4+yaw);int k=c.part-part;if(k==1){F y=fabsf(n.y)>.7f?q.x:q.y;F pl=h*.4f;F f=fr((y+h)/pl);F id=floorf((y+h)/pl);if(f<.2f)c.dt-=1.7f;else c.dt+=(h3(id,fabsf(n.x)>.5f?3:fabsf(n.y)>.5f?7:5,part)-.4f)*1.4f+.1f;wood(c,fabsf(n.y)>.7f?ry(v(0,0,1),-PI/4-yaw):fabsf(n.x)>.5f?ry(v(0,0,1),-PI/4-yaw):ry(v(1,0,0),-PI/4-yaw),1.1f);}else{c.dt+=.25f;wood(c,v(.2f,1,.3f),.7f);}};
  render("_crat",GEO{crate(p,s,v(-7,-9,-6),14.2f,0,1);crate(p,s,v(-7.4f,14.6f,-6),8.4f,.2f,10);crate(p,s,v(18,-17.6f,17),9.6f,-.12f,20);},PNT{if(c.part<10)cpaint(c,v(-7,-9,-6),14.2f,0,1);else if(c.part<20)cpaint(c,v(-7.4f,14.6f,-6),8.4f,.2f,10);else cpaint(c,v(18,-17.6f,17),9.6f,-.12f,20);},{.e=30,.ox=-1.2f,.oy=-2.2f,.k=.95f});
  // woodcutter: an axe in the block, a stack of logs beside it
  render("_wood",GEO{
    s(rod(p,v(-10.6f,-27,0),v(-10.6f,-8.5f,0),15)+.5f*sinf(atan2f(p.z,p.x+10.6f)*11)*ss(-8,-10,p.y),BK,1);for(int i=0;i<4;i++){F a=.5f+i*1.5f;s(cap(p,v(-10.6f+cosf(a)*12.6f,-24,sinf(a)*12.6f),v(-10.6f+cosf(a)*18.4f,-28.4f,sinf(a)*18.4f),3.2f,1.8f),BK,2);}
    static const V LU=norm(v(-.62f,0,.78f));static const F LB[3][2]={{-6.6f,-21.4f},{6.6f,-21.4f},{0,-10}};for(int i=0;i<3;i++){V sd=v(.78f,0,.62f);V c0=v(20,0,5)+sd*LB[i][0]+v(0,LB[i][1],0);s(rod(p,c0+LU*11,c0-LU*13,6.4f),BK,10+i);}
  },PNT{if(c.part==1)bark(c,v(-10.6f,-27,0),v(-10.6f,-8.5f,0),15);if(c.part==2)c.dt+=(ns(c.p*.5f)-.5f)*2;if(c.part>=10){static const V LU=norm(v(-.62f,0,.78f));static const F LB[3][2]={{-6.6f,-21.4f},{6.6f,-21.4f},{0,-10}};int i=c.part-10;V sd=v(.78f,0,.62f);V c0=v(20,0,5)+sd*LB[i][0]+v(0,LB[i][1],0);F t=dot(c.p-c0,LU);if(fabsf(dot(c.n,LU))>.7f){V k=c.p-c0-LU*t;F R=len(k)/6.4f;c.mat=EN;c.dt+=R>.84f?-2.2f:R<.17f?-1.8f:(R>.4f&&R<.6f)?-1.2f:.5f;}else bark(c,c0-LU*13,c0+LU*11,6.4f);}
    if(c.part==3)wood(c,v(1,.85f,0),.9f);if(c.part==4){V a=v(-15.6f,-3.4f,2),e=v(16,23.6f,-2);V u=norm(e-a),n=norm(v(-u.y,u.x,0));F X_=dot(c.p-a,n);if(X_<-7.4f)c.dt+=1.6f;else c.dt+=(ns(c.p*.4f)-.5f)*.8f-.2f;}},{.e=24,.oy=-2.2f,.k=.97f});
  puts("");
}
