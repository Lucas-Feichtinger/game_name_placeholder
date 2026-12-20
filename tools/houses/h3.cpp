// 3: the big stone house, its right third a storey higher, with its gable to the front and a ladder up to the loft.
#include "stuff.h"
static const F hx=40,hz=31,Hw=51,X0=-24,A=38*D;                // the long part
static const F tx=24,tz=35,Hb=75,X1=38,Z1=1,B=43*D,FL=44;      // the higher part; FL: its upper floor
static const Gable R={{X0-2,Hw+hz*.7813f,0},A,hx+6.5f,{(hz+8.5f)/cosf(A),11.5f,7.0f,3.7f,3.0f,51}};
static const Gable RB={{Z1,Hb+tx*.9325f,0},B,tz+8.0f,{(tx+8.0f)/cosf(B),11.0f,7.0f,3.7f,3.0f,77}};   // lies along z: its x is our z
static const Face DOOR={{X0+11,0,hz},{0,0,1},{1,0,0}},WIN={{X0-20,28,hz},{0,0,1},{1,0,0}},LOFT={{X1,FL+3,Z1+tz},{0,0,1},{1,0,0}},LOW={{X1-14,21,Z1+tz},{0,0,1},{1,0,0}},
  BACK={{X0-6,29,-hz},{0,0,-1},{-1,0,0}},BACK2={{X1,62,Z1-tz},{0,0,-1},{-1,0,0}},WEST={{X0-hx,30,-6},{-1,0,0},{0,0,1}},EAST={{X1+tx,60,8},{1,0,0},{0,0,-1}},EAST2={{X1+tx,22,-10},{1,0,0},{0,0,-1}};
H V bent(V p0){V p=hand(p0,1.1f);if(p.x<14)p.y+=3.0f*(1-cl((p.x-X0)*(p.x-X0)/1900.f))*ss(40,80,p.y);return p;}
H V B_(V p){return v(p.z,p.y,-(p.x-X1));}                      // our space -> the cross gable's
// the vine: a trunk right of the door, then along under the eave
static const F VN[][4]={{X0+26.5f,35,hz+4,5.0f},{X0+23,41.5f,hz+5.5f,5.6f},{X0+16,45,hz+7,5.2f},{X0+9,44.5f,hz+7.5f,5.4f},{X0+1,45,hz+7.5f,5.2f},{X0-6.5f,45,hz+7,4.8f},{X0-13,46,hz+6,4.0f},{X0+31,45,hz+6.5f,5.4f},{X0+37,49,hz+7,4.8f},{X0+25,26.5f,hz+3.5f,3.8f},{X0+42,53,hz+9,4.0f},{X0+27,18,hz+3.5f,3.2f}};
static void geo(V p0,Q&s){V p=bent(p0);
  // the long part
  if(near_(p,v(X0,36,0),v(hx+3,46,hz+3),s.d)){static const P2 w[]={{-hz,-8},{hz,-8},{hz,Hw},{0,Hw+hz*.7813f},{-hz,Hw}};V q=p;F lean=1+.0011f*(Hw*.5f-p.y);q.z/=lean;q.x=(q.x-X0)/lean;
    F d=ext(poly({q.z,q.y},w,5)+2.0f,q.x,hx-2)-2.0f;d=mx(d,-carve(p,DOOR,9.8f,-9,37.5f,6));d=mx(d,-carve(p,WIN,7.6f,-7.6f,7.6f,5.5f));d=mx(d,-carve(p,BACK,5.4f,-5.4f,5.4f,5.5f));d=mx(d,-carve(p,WEST,5.2f,-5.2f,5.2f,5.5f));
    s(rubble(p,d),M_RUBBLE,p);}
  // the higher part: field stones below, whitewashed clay above a ring of beams
  if(near_(p,v(X1,48,Z1),v(tx+4,60,tz+4),s.d)){F lean=1+.0008f*(FL*.5f-p.y);V q=v((p.x-X1)/lean,p.y,(p.z-Z1)/lean);
    F lo=box(q-v(0,FL*.5f-4,0),v(tx,FL*.5f+4,tz),2.0f);lo=mx(lo,-carve(p,LOW,5.4f,-5.4f,5.4f,5.5f));lo=mx(lo,-carve(p,EAST2,5.2f,-5.2f,5.2f,5.5f));s(rubble(p,lo),M_RUBBLE,p);
    static const P2 w[]={{-tx+1.4f,FL-2},{tx-1.4f,FL-2},{tx-1.4f,Hb},{0,Hb+tx*.9325f},{-tx+1.4f,Hb}};F up=ext(poly({q.x,q.y},w,5)+2.5f,q.z,tz-1.4f-2.5f)-2.5f;
    up=smax(up,-carve(p,LOFT,8.6f,-1,24,6),.8f);up=smax(up,-carve(p,BACK2,5.4f,-5.4f,5.4f,5.5f),.8f);up=smax(up,-carve(p,EAST,5.4f,-5.4f,5.4f,5.5f),.8f);s(plaster(p,up),M_WASH,p);}
  // corner stones
  {static const F C[][5]={{X0-hx,hz,-1,1,5},{X0-hx,-hz,-1,-1,5},{X1-tx,Z1+tz,-1,1,4},{X1+tx,Z1+tz,1,1,4},{X1+tx,Z1-tz,1,-1,4},{X1-tx,Z1-tz,-1,-1,4}};
   for(auto&c:C){if(!near_(p,v(c[0]-c[2]*6,26,c[1]-c[3]*6),v(10,30,10),s.d))continue;int n=c[4];for(int i=0;i<n;i++){F y=4.6f+i*9.3f;if(n==4)y=5.0f+i*9.7f;bool lg=(i+(c[2]>0)+(c[3]>0))&1;F a=h3(i,c[0],c[1]);V h=v(lg?9.8f:6.2f,4.6f,lg?6.2f:9.8f)+v(a*1.5f,0,fr(a*7)*1.5f);
      s(box(p-v(c[0]+c[2]*(1.4f-h.x),y,c[1]+c[3]*(1.4f-h.z)),h,2.1f),M_STONE,p,(a-.45f)*1.3f,i%3==1?RH:i%3==2?RS:RL);}}}
  // the ring of beams, ends standing out at the corners
  for(F z:{-1.f,1.f})wood(s,p,v(X1-tx-6.5f,FL,Z1+z*(tz-.2f)),v(X1+tx+6.5f,FL,Z1+z*(tz-.2f)),2.9f,2.9f,.8f,M_WOOD,z*.1f);
  for(F x:{-1.f,1.f})wood(s,p,v(X1+x*(tx-.2f),FL+.6f,Z1-tz-6.0f),v(X1+x*(tx-.2f),FL+.6f,Z1+tz+6.0f),2.9f,2.7f,.8f,M_WOOD,.15f);
  // wall plates, ridge poles
  for(F z:{-1.f,1.f})wood(s,p,v(X0-hx-5.5f,Hw-1.5f,z*(hz+.6f)),v(X0+hx-2,Hw-1.5f,z*(hz+.6f)),3.0f,3.0f);
  wood(s,p,v(X0-hx-10,R.top.y-3.2f,0),v(X0+hx,R.top.y-3.2f,0),2.9f,3.2f,1,M_WOOD,.2f);
  wood(s,p,v(X1,RB.top.y-3.4f,Z1-tz-11),v(X1,RB.top.y-3.4f,Z1+tz+11.5f),3.0f,3.4f,1,M_WOOD,.2f);
  for(F x:{-1.f,1.f})wood(s,p,v(X1+x*(tx-1.5f),Hb-1.6f,Z1-tz-6),v(X1+x*(tx-1.5f),Hb-1.6f,Z1+tz+6),2.6f,2.6f);
  // thatch
  {F d=gable(p,R);d=mx(d,p.x-(X1-tx+3));s(d,M_THATCH,p);}
  {V q=B_(p);s(gable(q,RB),M_THATCH,v(1,0,0));}
  // ridges: a roll of reeds, tied
  {V q=p-v(0,R.top.y+9.6f,0);F w=md(q.x+3,16.f)-8;F r=5.6f-.8f*ss(2.6f,1.0f,fabsf(w));F e=mx(len2(q.y*1.12f,q.z)-r,mx(-(q.x-(X0-2-R.hx-2)),q.x-(X1-tx+4)));s(e*.9f,M_HERB,v(1,q.x,0));for(int i=-5;i<1;i++){V t=p-v(i*16.f+5,R.top.y+9.6f,0);if(t.x>-40)s(tor(v(t.y*1.1f,t.x,t.z),5.4f,1.2f),M_ROPE,v(atan2f(t.y,t.z)*5,0,0));}}
  {V b=B_(p);V q=b-v(Z1,RB.top.y+10.0f,0);F w=md(q.x+8,16.f)-8;F r=5.8f-.8f*ss(2.6f,1.0f,fabsf(w));F e=mx(len2(q.y*1.12f,q.z)-r,fabsf(q.x)-RB.hx-2);s(e*.9f,M_HERB,v(5,q.x,0));for(int i=-2;i<3;i++){V t=q-v(i*16.f,0,0);s(tor(v(t.y*1.1f,t.x,t.z),5.5f,1.2f),M_ROPE,v(atan2f(t.y,t.z)*5,0,0));}}
  // poles along the gable edges of the higher part
  for(F e:{-1.f,1.f})for(F z:{-1.f,1.f}){V q=B_(p);V up=v(0,cosf(B),z*sinf(B)),dn=v(0,-sinf(B),z*cosf(B));V o=v(Z1+e*(RB.hx-1.5f),RB.top.y,0)+up*(RB.o.th+3.4f);pole(s,q,o-dn*15,o+dn*(RB.o.L-3),1.9f,M_WOOD,.3f);}
  for(F z:{-1.f,1.f}){V up=v(0,cosf(A),z*sinf(A)),dn=v(0,-sinf(A),z*cosf(A));V o=v(X0-2-R.hx+1.5f,R.top.y,0)+up*(R.o.th+3.4f);pole(s,p,o-dn*13,o+dn*(R.o.L-3),1.8f,M_WOOD,.3f);}
  // openings
  door(s,p,DOOR,8.8f,36.5f,RD);s(box(p-v(DOOR.o.x,.8f,hz+6),v(13,1.8f,6.5f),1.3f),M_STONE,p,.4f,RS);
  window(s,p,WIN,6.6f,6.8f,RD,.08f,.4f);window(s,p,BACK,4.6f,4.6f,RD,.1f,-1);window(s,p,BACK2,4.6f,4.8f,RD,.06f,.35f);window(s,p,WEST,4.4f,4.4f,RD,-1,.3f);window(s,p,EAST,4.6f,4.8f,RD,.3f,.06f);window(s,p,LOW,4.6f,4.6f,RD,-1,-1);window(s,p,EAST2,4.4f,4.4f,RD,-1,-1);
  // the loft: an opening with a leaf standing open, a sill to step on
  {V q=LOFT.in(p);if(near_(q,v(4,11,3),v(24,18,12),s.d)){s(box(q-v(0,11,-5),v(9,13,1),.2f),M_DARK,q);for(F g:{-1.f,1.f})s(box(q-v(g*9.2f,11.5f,.2f),v(1.7f,12.5f,2.3f),.5f),M_WOOD,v(q.y+g*21,q.x,q.z));s(box(q-v(0,24.6f,.5f),v(12.5f,2.1f,2.8f),.6f),M_WOOD,v(q.x+5,q.y,q.z),.3f);s(box(q-v(0,-.6f,2.5f),v(13,1.3f,5),.5f),M_WOOD,v(q.x+25,q.y,q.z),.5f);
     V d=q-v(10.5f,11.5f,1.6f);d=ry(d,-.55f);F x=d.x-8;F g=FINE?.9f*(1-ss(0,.8f,fabsf(fr(x/4.0f+.5f)-.5f)*4.0f)):0;s(box(v(x,d.y,d.z),v(7.8f,11.6f,.9f),.3f)+g,M_PAINT,v(d.y+77,floorf(x/4.0f+.5f)*4+2,d.x),0,RD);for(F y:{-7.f,7.f})s(box(v(x,d.y-y,d.z-1),v(7.2f,1.2f,.7f),.25f),M_PAINT,v(x*1.3f+y*9,d.y,d.z),-.75f,RD);
     for(int i=0;i<3;i++)s(sph(q-v(-5+i*3.6f,2.6f+(i&1)*.5f,-2.6f),2.7f),M_MAT,v(q.x,q.y+q.z,0),-.2f);}}            // sacks in the loft
  if(near_(p,v(X1-1,24,Z1+tz+13),v(10,28,14),s.d)){V a=v(X1-5.5f,-1,Z1+tz+22),b=v(X1-5.5f,54,Z1+tz+5.0f);for(F x:{0.f,11.5f})pole(s,p,a+v(x,0,0),b+v(x,0,0),1.6f,M_WOOD,.5f);for(int i=0;i<6;i++){V c=mix(a,b,.12f+i*.142f);pole(s,p,c-v(1.5f,0,0),c+v(13,0,0),1.2f,M_WOOD,.9f);}}
  // the vine
  if(near_(p,v(X0+14,28,hz+5),v(36,34,14),s.d)){V a=v(X0+25,-2,hz+3.5f),b=v(X0+27.5f,14,hz+4),c=v(X0+24.5f,30,hz+3.2f),e=v(X0+22,44,hz+5);F d=mn(cap(p,a,b,1.9f,1.6f),mn(cap(p,b,c,1.6f,1.3f),cap(p,c,e,1.3f,1.0f)));s(d,M_OLD,v(p.y,p.x*2,p.z*2),-.8f);
    F l=1e9;for(auto&g:VN)l=smin(l,ell(p-v(g[0],g[1],g[2]),v(g[3]*1.2f,g[3],g[3]*.8f)),2.5f);s(leaves(p,l),M_LEAF,p);
    static const F GR_[][3]={{X0+19.5f,38.5f,hz+11},{X0-4,39.5f,hz+10.5f},{X0+33,38.5f,hz+10},{X0+5,39.5f,hz+11.5f}};for(auto&g:GR_)for(int i=0;i<9;i++){int r=i<4?0:i<7?1:2;F a=i*2.2f;s(sph(p-v(g[0]+cosf(a)*(1.9f-r*.7f),g[1]-r*2.1f,g[2]+sinf(a)*(1.5f-r*.6f)),1.45f),M_FRUIT,v(i,0,0),-.9f);}}
  // a clay pot over the smoke hole
  {V c=p-v(X0-18,R.top.y+9,-11);F r=len2(c.x,c.z),prof=5.0f+1.2f*ss(5,8,c.y)-.8f*ss(-2,4,c.y);s(mx(fabsf(r-prof+1.1f)-1.1f,fabsf(c.y)-9),M_POT,c);s(mx(r-prof+1.4f,fabsf(c.y-2)-1),M_DARK,c);}
}
static void extra_paint(Hit&c){V p=bent(c.p);
  if(c.s.mat==M_THATCH){F s,h;if(c.s.q.x==1&&c.s.q.y==0&&c.s.q.z==0){V q=B_(p);slope(q,RB,s,h);paint_thatch(c,s,q.x-RB.top.x+(q.z>0?0:400),h,RB.o,-.06f);}else{slope(p,R,s,h);paint_thatch(c,s,p.x-R.top.x+(p.z>0?0:400),h,R.o,.05f);}}
  if(c.s.mat==M_HERB&&(c.s.q.x==1||c.s.q.x==5)){c.ramp=TH;V q=c.s.q.x==5?B_(p):p;F y=c.s.q.x==5?RB.top.y+10:R.top.y+9.6f;c.dt+=(ns(v(c.s.q.y*.09f,atan2f(q.y-y,q.z)*5,c.s.q.x*7))-.5f)*2-.2f;}
  if(c.s.mat==M_POT&&c.s.q.y>6+(ns(p*.5f)-.5f)*2){c.ramp=SO;c.dt-=.1f;}
}
struct Init{Init(){LO=v(-86,-9,-54);HI=v(82,128,66);BARE=.60f;}}init_;
