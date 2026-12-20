// 4: the hut of the hen yard. An old kind: long, its west end round, the steep roof low all about on a ring of posts,
// a porch on two trunks before the door in the east.
#include "stuff.h"
static const F R0=29,Hw=43,A=51*D,XA=-14,XE=36,XP=58,OVH=9.5f;   // half width; the middle of the round end; the door wall; the porch's edge
static const F TOP=Hw+R0*1.2349f,SL=(R0+OVH)/cosf(A);
static const Thatch T={SL,11.5f,7.0f,3.7f,3.2f,91};
static const Face DOOR={{XE,0,0},{1,0,0},{0,0,-1}},WIN={{10,25,R0},{0,0,1},{1,0,0}},BACK={{6,25,-R0},{0,0,-1},{-1,0,0}};
H V bent(V p0){V p=hand(p0,1.3f);p.y+=2.6f*(1-cl((p.x-18)*(p.x-18)/1500.f))*ss(50,90,p.y);return p;}
H F plan(V p,F r){F ax=mx(XA-p.x,0);return len2(ax,p.z)-r;}                                   // from the long axis, round the west end
// down the slope, along it, over it
H void roof(V p,F&s,F&t,F&h){F ax=mx(XA-p.x,0),az=len2(ax,p.z),y=p.y-TOP;s=-y*sinf(A)+az*cosf(A);h=y*cosf(A)+az*sinf(A);
  if(p.x>XA)t=p.z>0?p.x-XA:-(p.x-XA)-PI*(R0+OVH);else t=-(atan2f(ax,p.z))*(R0+OVH);t+=p.z>0?300:300;}
static const F POST[][2]={{-2,36},{16,36.5f},{33,36},{-2,-36},{16,-36.5f},{33,-36}};
H F horn(V p,F sg){V q=v(p.x*sg,p.y,p.z);return q.x<-3?1e9f:mn(cap(q,v(1.5f,0,0),v(5.5f,4.2f,-.6f),2.1f,1.8f),mn(cap(q,v(5.5f,4.2f,-.6f),v(7.2f,9.2f,-.2f),1.8f,1.3f),cap(q,v(7.2f,9.2f,-.2f),v(5.6f,13.6f,.8f),1.3f,.6f)));}
static void geo(V p0,Q&s){V p=bent(p0);
  // walls: field stones to the knee, clay on wattle above; the door wall goes up into the gable
  if(near_(p,v(-4,36,0),v(44,46,R0+3),s.d)){F lean=.06f*(p.y-20)*.5f;F pl=plan(p,R0-2-lean*.5f);F d=mx(pl,p.x-XE+2)+0;d=mn(mx(pl,p.x-XE+2),0)+len2(mx(pl,0),mx(p.x-XE+2,0))-2;
    F lid=(p.y-TOP)*cosf(A)+len2(mx(XA-p.x,0),p.z)*sinf(A)-1.5f;d=mx(d,lid);                                 // under the thatch
    F cut=1e9;cut=mn(cut,carve(p,DOOR,9.8f,-9,36.5f,6));cut=mn(cut,carve(p,WIN,6.6f,-6,6,5.5f));cut=mn(cut,carve(p,BACK,5.2f,-5,5,5.5f));cut=mn(cut,box(p-v(XE,58,0),v(5.5f,4.6f,4.6f),.4f));
    F lo=mx(mx(d-1.2f,p.y-13.5f-(ns(v(p.x*.13f,0,p.z*.13f))-.5f)*6),-cut);s(rubble(p,lo),M_RUBBLE,p);
    F up=smax(mx(d,-p.y+8),-cut,.8f);s(plaster(p+v(0,20,50),up),M_PLASTER,p+v(0,20,50),0,0);}
  // the posts all round, a ring pole on them
  for(auto&g:POST)pole(s,p,v(g[0],-6,g[1]),v(g[0]+.5f,33,g[1]*.975f),2.2f,M_OLD,(hs(g[0])-.5f));
  for(int i=0;i<5;i++){F a=(100+i*40)*D;a=PI/2+(i+.5f)*PI/5;V o=v(XA+cosf(a)*36.5f,0,sinf(a)*36.5f);pole(s,p,o-v(0,6,0),v(o.x*.985f,33,o.z*.975f),2.2f,M_OLD,(hs(i*3.f)-.5f));}
  {F r=fabsf(plan(p,35.3f));F e=len2(r,p.y-32.8f)-1.7f;e=mx(e,p.x-XP+2);s(e,M_OLD,v(p.x+atan2f(p.z,XA-p.x)*20,p.y,p.z),.2f);}
  // the porch: two trunks with forked tops, a beam across, rafters of the gable, a floor of flat stones
  for(F z:{-1.f,1.f}){V a=v(XP-6,-6,z*21),b=v(XP-6.5f,42,z*20);pole(s,p,a,b,3.0f,M_WOOD,-.1f);s(cap(p,b-v(0,5,0),b+v(0,3,z*5.5f),1.7f,1.4f),M_WOOD,v(p.y*1.0f,p.x,p.z),-.1f);s(cap(p,b-v(0,5,0),b+v(0,3,-z*5.5f),1.7f,1.4f),M_WOOD,v(p.y,p.x,p.z),-.1f);s(rock(p-v(XP-6,0,z*21),v(6,3.4f,5.6f),z>0?4:5,9),M_STONE,p,0,z>0?RS:RL);}
  wood(s,p,v(XP-6.5f,46.5f,-34),v(XP-6.5f,46.5f,34),2.9f,2.9f,1.2f,M_WOOD,.25f);
  wood(s,p,v(XA-4,TOP-3.6f,0),v(XP+10,TOP-3.6f,0),2.8f,3.2f,1,M_WOOD,.2f);
  pole(s,p,v(XP-6.5f,48,0),v(XP-6.5f,TOP-4,0),2.2f,M_WOOD,0);
  for(int i=0;i<6;i++){F y=51+i*5.2f,w=mx((TOP-y)/1.2349f-2.5f,2);if(fabsf(p.y-y)<4+s.d){F wv=sinf(p.z*.55f+i*PI)*1.2f;s(mx(len2(p.x-(XP-7.5f)-wv,p.y-y)-1.5f,fabsf(p.z)-w)*.8f,M_OLD,v(p.z+i*13,p.y,p.x),.3f);}}      // wattle in the gable
  if(near_(p,v(XE+11,0,0),v(14,4,24),s.d)){for(int i=0;i<6;i++){F z=-17.5f+(i%3)*17+(i/3)*2,x=XE+6+(i/3)*12;V h=v(5.7f,1.9f,7.9f);s(box(ry(p-v(x,1.0f,z),(hs(i*2.f)-.5f)*.18f),h,1.2f),M_STONE,p,(hs(i*7.f)-.5f)*1.2f+.2f,i%3==0?RH:i%3==1?RS:RL);}}
  // thatch, cut square over the porch
  {F sl,t,h;roof(p,sl,t,h);if(h<60){Lay l=lay(sl,t,h,T);F j=(hs(floorf(sl/3.1f)+(p.z>0?0:60))-.5f)*1.7f;F e=p.x-XP-8-j;s(rnd3(l.d+1.2f,e+1.2f,-99)-1.2f,M_THATCH,v(0,0,0));}else s(h-14,M_THATCH,v(0,0,0));}
  // the ridge roll and its tail: a tied sheaf over the round end
  {V q=p-v(0,TOP+12.0f,0);F w=md(q.x+2,15.f)-7.5f;F r=5.6f-.8f*ss(2.6f,1.0f,fabsf(w));F e=mx(len2(q.y*1.1f,q.z)-r,mx(XA-4-q.x,q.x-XP-9));s(e*.9f,M_HERB,v(1,q.x,0));for(int i=-1;i<4;i++){V t=p-v(5.5f+i*15.f,TOP+12.0f,0);s(tor(v(t.y*1.08f,t.x,t.z),5.4f,1.2f),M_ROPE,v(atan2f(t.y,t.z)*5,0,0));}
   V c=p-v(XA-3,TOP+9,0);F a=atan2f(c.z,c.x);F tu=c.y>8?3.2f+(c.y-8)*.42f:c.y<8?3.2f+(8-c.y)*.75f:3;F jag=(hs(floorf(a*3.5f)+40)-.5f)*4;F d=mx(len2(c.x,c.z)-mn(tu,9),mx(c.y-17-jag,-c.y-6));s(d*.75f,M_HERB,v(2,0,0));s(tor(c-v(0,8,0),3.3f,1.35f),M_ROPE,v(a*4,0,0));}
  // poles along the front edge of the roof, horns where they cross
  for(F z:{-1.f,1.f}){V up=v(0,cosf(A),z*sinf(A)),dn=v(0,-sinf(A),z*cosf(A));V o=v(XP+6.5f,TOP,0)+up*(T.th+3.4f);pole(s,p,o-dn*12,o+dn*(SL-3),2.0f,M_WOOD,.2f);}
  {V q=ry(p-v(XP+10.5f,TOP-5.5f,0),-PI/2);if(near_(q,v(0,5,0),v(10,12,5),s.d)){s(ell(q-v(0,-2.2f,0),v(3.0f,5.2f,2.4f)),M_BONE,p,.1f);s(ell(q-v(0,-6.4f,.6f),v(1.9f,2.2f,1.9f)),M_BONE,p,-.5f);for(F g:{-1.f,1.f}){s(horn(q,g),M_BONE,v(1,q.y,0),-1.2f);s(sph(q-v(g*1.7f,-2.6f,2.0f),.95f),M_DARK,q);}}}
  // openings
  door(s,p,DOOR,8.8f,35.5f,OW,.38f);
  {V q=p-v(XE,58,0);s(box(q-v(-4,0,0),v(1,5,5),.2f),M_DARK,q);}
  window(s,p,WIN,5.6f,5.4f,WD,-1,.3f);window(s,p,BACK,4.4f,4.4f,WD,.1f,-1);
  // a sickle, a strainer and a bunch of onions hang under the porch
  if(near_(p,v(XE+2,27,17),v(5,14,10),s.d)){V q=p-v(XE+1.6f,26,18);s(mx(tor(v(q.z,q.x,q.y),5.0f,.95f),-(q.y+1.5f-q.z*.4f)),M_IRON,q,.6f);s(cap(q,v(0,-1.5f,4.9f),v(0,-8,4.4f),1.25f),M_WOOD,v(q.y,q.x,q.z),.4f);}
  if(near_(p,v(XE+2,30,-18),v(4,12,5),s.d)){V c=v(XE+2.2f,38,-18);s(cap(p,c,c+v(0,-16,0),.9f),M_ROPE,v(p.y,0,0));for(int i=0;i<7;i++){F a=i*2.1f;s(sph(p-c-v(.8f+.5f*cosf(a),-4-i*1.9f,1.9f*sinf(a)),2.05f),M_HERB,v(6,i,0),0);}}
}
static void extra_paint(Hit&c){V p=bent(c.p);
  if(c.s.mat==M_THATCH){F s,t,h;roof(p,s,t,h);paint_thatch(c,s,t,h,T,.07f);}
  if(c.s.mat==M_HERB){int k=c.s.q.x;if(k==1){c.ramp=TH;c.dt+=(ns(v(c.s.q.y*.09f,atan2f(p.y-TOP-12,p.z)*5,7))-.5f)*2-.2f;}else if(k==2){c.ramp=TH;c.dt+=(ns(v(atan2f(p.z,p.x-XA+3)*5,p.y*.12f,5))-.5f)*2.8f-.2f;}else if(k==6){c.ramp=TC;c.dt+=.4f;}}
  if(c.s.mat==M_BONE&&c.s.q.x==1&&c.s.q.z==0){c.dt+=fr(c.s.q.y*.42f)<.4f?-.8f:.2f;}
}
struct Init{Init(){LO=v(-66,-9,-52);HI=v(82,114,52);BARE=.56f;MOSSY=.585f;}}init_;
