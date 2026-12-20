// 2: the mud house under a flat thatch. A low store room leans on it at the west, an oven at the east.
#include "stuff.h"
static const F hx=43,hz=30,Hw=49,X0=8;                         // the main room, round the middle X0
static const F ax=17,az=24,Ha=35,X1=-49,Z1=-4;                 // the store room
static const Thatch TM={2*hz+17,13.0f,8.0f,3.7f,3.2f,21},TS={2*az+14,12.5f,6.5f,3.7f,3.0f,33};
static const F TILT=.07f,TILT1=.09f;
static const Face DOOR={{X0+9,0,hz},{0,0,1},{1,0,0}},WIN={{X0-21,27,hz},{0,0,1},{1,0,0}},BACK={{X0+10,28,-hz},{0,0,-1},{-1,0,0}},HATCH={{X1-1,19,Z1+az},{0,0,1},{1,0,0}},EAST={{X0+hx,30,-13},{1,0,0},{0,0,-1}};
static const V OV={X0+hx+12,0,4};                              // the oven
H V bent(V p0){return hand(p0,1.3f,.035f);}
H void flat(V p,V o,F tilt,F&s,F&h){V q=rx(p-o,tilt);s=q.z;h=q.y;}   // o: the middle of the back edge, on the underside
static const V OM={X0,Hw+3.0f,-hz-8.5f},OS={X1-2,Ha+2.6f,Z1-az-7};
H F slab(V p,V o,F tilt,F half,const Thatch&t){F s,h;flat(p,o,tilt,s,h);Lay l=lay(s,p.x-o.x,h,t);F j=(hs(floorf(s/3.0f)+(p.x>o.x?60:0))-.5f)*2.6f;F e=fabsf(p.x-o.x)-half-j;return mx(rnd3(l.d+1.6f,e+1.6f,-99)-1.6f,-s);}
// straw that hangs over the front edge
H F fringe(V p,F x0,F half,F z,F y,F len_,int seed){F u=(p.x-x0)/2.7f;F b=floorf(u);F L=len_*(.35f+.9f*hs(b*5.7f+seed));if(fabsf(p.x-x0)>half)return fabsf(p.x-x0)-half+.5f;return box(v((u-b-.5f)*2.7f,p.y-(y-L*.5f),p.z-z-(hs(b*3.3f+seed)-.5f)*1.6f),v(1.15f,L*.5f,1.2f),.5f);}
static void geo(V p0,Q&s){V p=bent(p0);
  if(near_(p,v(X0,24,0),v(hx+4,32,hz+4),s.d)){F lean=1+.0016f*(Hw*.5f-p.y);V q=v((p.x-X0)/lean,p.y-22,p.z/lean);F d=box(q,v(hx,30,hz),7.5f);
    d=smax(d,-carve(p,DOOR,9.8f,-9,38,6),1.2f);d=smax(d,-carve(p,WIN,7.6f,-7.6f,7.6f,6),1.2f);d=smax(d,-carve(p,BACK,5.2f,-5,5,5.5f),1.0f);d=smax(d,-carve(p,EAST,5.2f,-5,5,5.5f),1.0f);
    {V n=p-v(X0+29,28,hz);F a=mx(len2(n.x,mx(n.y,0))-4.2f,-n.y-4);d=smax(d,-mx(a,fabsf(n.z)-5),1.0f);}                    // a niche for the lamp
    s(plaster(p,d),M_PLASTER,p);}
  if(near_(p,v(X1,17,Z1),v(ax+4,26,az+4),s.d)){F lean=1+.0016f*(Ha*.5f-p.y);V q=v((p.x-X1-3)/lean,p.y-14,(p.z-Z1)/lean);F d=box(q,v(ax+3,24,az),6.5f);d=smax(d,-carve(p,HATCH,6.2f,-6,6,5.5f),1.0f);s(plaster(p+v(31,0,7),d),M_PLASTER,p+v(31,0,7),-.2f,1);}
  // roof beams: round poles, their ends out over the front and the back
  for(int i=0;i<7;i++){F x=X0-hx+7+i*12.1f;pole(s,p,v(x,Hw-1.2f,-hz-6),v(x,Hw-1.2f,hz+6.5f),2.5f,M_WOOD,(hs(i*3.f)-.5f)*.8f);}
  for(int i=0;i<3;i++){F x=X1-ax+5+i*12.f;pole(s,p,v(x,Ha-1.2f,Z1-az-4),v(x,Ha-1.2f,Z1+az+5.5f),2.1f,M_WOOD,(hs(i*7.f)-.5f)*.8f);}
  // the thatch
  s(slab(p,OM,TILT,hx+7.5f,TM),M_THATCH,v(0,0,0));s(slab(p,OS,TILT1,ax+6,TS),M_THATCH,v(1,0,0));
  if(p.z>hz-2&&p.y>Hw-14&&p.y<Hw+14)s(fringe(p,X0,hx+6.5f,hz+6.6f,Hw+2,9,3)*.8f,M_HERB,v(2,0,0));
  if(p.z>Z1+az-2&&p.y<Ha+12&&p.y>Ha-12)s(fringe(p,X1-2,ax+5,Z1+az+5.4f,Ha+1,7,9)*.8f,M_HERB,v(2,0,0));
  // poles laid over it, lashed down
  F sl,h;flat(p,OM,TILT,sl,h);
  if(box(p-v(X0,Hw+12,0),v(hx+12,9,hz+12))<s.d){V q=v(p.x-X0,h,sl);for(int i=0;i<3;i++){F z=12+i*25.f;V a=v(-hx-9.5f+i*3,TM.th+3.1f,z+(i-1)*1.5f),b=v(hx+10-i*2,TM.th+3.2f,z-(i-1)*1.5f);pole(s,q,a,b,1.7f,M_WOOD,.5f);
      for(int k=0;k<4;k++){F x=-36+k*24.f+(i&1)*6;s(box(q-v(x,TM.th+2.4f,z),v(1.2f,2.9f,3.0f),1.0f),M_ROPE,v(q.z*1.4f,0,0));}}
    // a mat with figs set out to dry, and the mouth of a broken jar for the smoke
    s(box(ry(q-v(-18,TM.th+2.6f,24.5f),.10f),v(13,1.0f,8.2f),.5f),M_MAT,ry(q-v(-18,0,24.5f),.10f));
    if(near_(q,v(-18,TM.th+4.5f,24.5f),v(13,3,9),s.d))for(int i=0;i<24;i++){V c=v(-28.5f+(i%8)*3.0f+hs(i*1.7f)*1.2f,TM.th+4.4f,19.5f+(i/8)*4.9f+hs(i*2.9f)*1.5f);c=ry(c-v(-18,0,24.5f),-.10f)+v(-18,0,24.5f);s(ell(q-c,v(1.65f,1.4f,1.65f)),M_FRUIT,v(i*1.f,0,0),-1.6f);}
    {V c=q-v(24,TM.th+7,27);F r=len2(c.x,c.z),prof=6.0f+1.4f*ss(4,7.5f,c.y)-1.0f*ss(-1,5,c.y);F d=mx(fabsf(r-prof+1.1f)-1.1f,fabsf(c.y)-7.5f);s(d,M_POT,c);s(mx(r-prof+1.4f,fabsf(c.y-1.5f)-.8f),M_DARK,c);}}
  // openings
  door(s,p,DOOR,8.8f,37,GR);s(box(p-v(X0+9,.6f,hz+5.5f),v(13,1.7f,6),1.3f),M_STONE,p,.4f,RH);
  window(s,p,WIN,6.6f,6.8f,GR,.45f,.08f);window(s,p,BACK,4.4f,4.4f,GR,-1,.1f);window(s,p,EAST,4.4f,4.4f,GR,-1,-1);
  {V q=HATCH.in(p);s(box(q-v(0,0,-4.2f),v(6.5f,6.5f,1),.2f),M_DARK,q);s(box(ry(q-v(0,0,-1.0f),.0f),v(5.6f,5.6f,.9f),.3f)+(FINE?.9f*(1-ss(0,.8f,fabsf(fr(q.x/3.8f+.5f)-.5f)*3.8f)):0),M_PAINT,v(q.y,floorf(q.x/3.8f+.5f)*3.8f+60,q.x),.2f,OW);s(box(q-v(0,7.0f,.2f),v(8.5f,1.7f,2.4f),.6f),M_WOOD,v(q.x,q.y,q.z),.2f);s(box(q-v(0,0,.1f),v(5.4f,1.1f,.7f),.3f),M_WOOD,v(q.x+30,q.y,q.z),-.5f);}
  if(near_(p,v(X0+29,26,hz-1),v(4,4,4),s.d)){s(ell(p-v(X0+29,25.2f,hz-1.4f),v(2.9f,1.3f,2.0f)),M_POT,p,.4f);s(ell(p-v(X0+30.2f,28.0f,hz-1.0f),v(.95f,1.9f,.95f)),M_GLOW,p);}
  // the oven: a clay dome on a ring of field stones, its mouth to the front
  if(near_(p,OV+v(0,14,0),v(19,17,20),s.d)){V q=p-OV;F ring=mx(len2(q.x,q.z)-16.5f,fabsf(q.y-4)-9);s(rubble(p,ring+1)-1,M_RUBBLE,p);
    F dome=ell(q-v(0,13,0),v(14.2f,15.5f,14.2f));dome=mx(dome,-(q.y-11));F m=mx(mx(len2(q.x,mx(q.y-16,0))-5.4f,-(q.y-12)),-(q.z-4));dome=smax(dome,-m,1.0f);s(plaster(p+v(60,9,0),dome),M_PLASTER,p+v(60,9,0),.1f,2);
    F lip=mx(fabsf(len2(q.x,mx(q.y-16,0))-6.6f)-1.5f,mx(-(q.y-12),fabsf(q.z-11.6f)-1.9f));s(lip,M_STONE,p,-.4f,RH);s(box(q-v(0,12,14.5f),v(8.5f,1.4f,4),1.0f),M_STONE,p,.3f,RS);s(sph(q-v(0,15,2),7),M_DARK,q);
    for(int i=0;i<5;i++)s(sph(q-v(-3+i*1.5f,13.6f+hs(i*2.f)*1.2f,8.0f+hs(i*5.f)*2),1.35f),M_GLOW,v(1,0,0),i&1?-2.2f:-.8f);
    s(mx(fabsf(len2(q.x,q.z)-2.6f)-1.0f,fabsf(q.y-29)-2.6f),M_POT,q,-.4f);}
  // the ladder up to the store room's roof, and from there to the big one
  if(near_(p,v(X1-9,24,Z1+az+10),v(9,27,14),s.d)){V a=v(X1-13.5f,-1,Z1+az+19),b=v(X1-13.5f,52,Z1+az+2.5f);for(F x:{0.f,11.f})pole(s,p,a+v(x,0,0),b+v(x,0,0),1.5f,M_WOOD,.5f);for(int i=0;i<6;i++){V c=mix(a,b,.13f+i*.15f);pole(s,p,c-v(1.5f,0,0),c+v(12.5f,0,0),1.15f,M_WOOD,.9f);}}
  // gourds drying on the low roof
  {F s1,h1;flat(p,OS,TILT1,s1,h1);V q=v(p.x-X1,h1,s1);if(near_(q,v(6,TS.th+5,26),v(10,6,12),s.d)){static const F G_[][4]={{4,20,4.2f,1},{11,24,3.5f,2},{3,29,3.6f,3},{10,32,4.0f,4}};for(auto&g:G_){V c=q-v(g[0],TS.th+1.6f+g[2]*.8f,g[1]);s(ell(c,v(g[2],g[2]*.88f,g[2])),M_HERB,v(3,g[3],atan2f(c.z,c.x)),.4f);s(cap(c,v(0,g[2]*.7f,0),v(.8f,g[2]*.7f+2.2f,.3f),.7f),M_HERB,v(4,0,0),-1);}}}
}
H bool rim(V p,const Face&f,F hw,F h0,F h1){V q=f.in(p);if(fabsf(q.z)>4)return false;F w=4.6f+(ns(p*.35f)-.5f)*2.4f;return fabsf(q.x)<hw+w&&q.y<h1+w&&q.y>h0-w;}
static void extra_paint(Hit&c){V p=bent(c.p);
  if(c.s.mat==M_THATCH){F s,h;bool low=c.s.q.x==1;flat(p,low?OS:OM,low?TILT1:TILT,s,h);paint_thatch(c,s,p.x-(low?OS.x:OM.x),h,low?TS:TM,low?.10f:.02f);}
  if(c.s.mat==M_HERB){int k=c.s.q.x;if(k==2){c.ramp=TH;c.dt+=(ns(v(p.x*.9f,p.y*.12f,3))-.5f)*2.6f-.3f;}else if(k==3){c.ramp=c.s.q.y==2||c.s.q.y==4?TC:HB;c.dt+=fabsf(sinf(c.s.q.z*4))*1.2f-.1f+(c.ramp==TC?.6f:.3f);}else if(k==4)c.ramp=HB;}
  if(c.s.mat==M_PLASTER){int k=c.s.ramp;
    if(k==0&&c.ramp!=MD&&(rim(p,DOOR,10,0,40)||rim(p,WIN,8,-9,10)||rim(p,BACK,6,-6,7)||rim(p,EAST,6,-6,7))){c.ramp=WW;c.dt+=.1f;}   // whitewash round the openings
    if(k==1&&c.ramp==PL){c.ramp=MD;c.dt+=.7f;F fl=ns(v(p.x*.55f+p.z*.55f,p.y*1.7f,p.x*.2f));if(fl>.78f){c.ramp=TH;c.dt+=.2f;}}         // the store room: bare clay with straw in it
    if(k==2){V q=p-OV;F so=ss(13,4,len(q-v(0,23,12)))+(ns(p*.3f)-.5f)*.5f;if(so>.45f){c.ramp=SO;c.dt-=.2f;}}}
  if(c.s.mat==M_POT&&fabsf(c.s.q.y)<8&&c.s.q.y>5.2f+(ns(p*.5f)-.5f)*2){c.ramp=SO;c.dt-=.1f;}
  if(c.s.mat==M_GLOW&&c.s.q.x==1){c.ramp=RD;c.dt+=.5f;}
}
struct Init{Init(){LO=v(-88,-9,-54);HI=v(88,84,56);BARE=.64f;}}init_;
