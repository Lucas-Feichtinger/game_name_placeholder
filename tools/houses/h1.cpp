// 1: the stone hut with the reed roof. The ridge runs along x, the door is in the east gable, toward the yard.
#include "stuff.h"
static const F hx=44,hz=32,Hw=53,A=41*D;
static const Gable R={{0,Hw+hz*tanf(A),0},A,hx+7.5f,{(hz+8.5f)/cosf(A),11.5f,7.0f,3.7f,3.0f,11}};
static const Face DOOR={{hx,0,5},{1,0,0},{0,0,-1}},WIN={{-13,28,hz},{0,0,1},{1,0,0}},LOFT={{hx,65,0},{1,0,0},{0,0,-1}},BACK={{12,29,-hz},{0,0,-1},{-1,0,0}},WEST={{-hx,31,4},{-1,0,0},{0,0,1}};
H V bent(V p0){V p=hand(p0,1.1f);p.y+=3.2f*(1-cl(p.x*p.x/2600.f))*ss(40,84,p.y);return p;}   // the ridge sags a little
static void geo(V p0,Q&s){V p=bent(p0);
  // walls
  if(near_(p,v(0,39,0),v(hx+3,47,hz+3),s.d)){static const P2 w[]={{-hz,-8},{hz,-8},{hz,Hw},{0,Hw+hz*.8693f},{-hz,Hw}};
    V q=p;F lean=1+.0011f*(Hw*.5f-p.y);q.z/=lean;q.x/=lean;F d=ext(poly({q.z,q.y},w,5)+2.0f,q.x,hx-2)-2.0f;
    d=mx(d,-carve(p,DOOR,9.6f,-9,37,6));d=mx(d,-carve(p,WIN,7.4f,-7.4f,7.4f,5.5f));d=mx(d,-carve(p,LOFT,4,-4,4,5.5f));d=mx(d,-carve(p,BACK,5,-5,5,5.5f));d=mx(d,-carve(p,WEST,5,-5,5,5.5f));
    s(rubble(p,d),M_RUBBLE,p);}
  // corner stones, laid long and short in turn
  for(int cx=-1;cx<2;cx+=2)for(int cz=-1;cz<2;cz+=2){if(!near_(p,v(cx*(hx-6),27,cz*(hz-6)),v(9,30,9),s.d))continue;
    for(int i=0;i<6;i++){F y=4.5f+i*9.2f;bool lg=(i+(cx>0)+(cz>0))&1;F a=h3(i,cx+5,cz+7);V h=v(lg?9.5f:6.0f,4.5f,lg?6.0f:9.5f)+v(a*1.5f,0,fr(a*7)*1.5f);V c=v(cx*(hx+1.4f-h.x),y,cz*(hz+1.4f-h.z));
      s(box(p-c,h,2.1f),M_STONE,p,(a-.45f)*1.3f,i%3==1?RH:i%3==2?RL:RS);}}
  // wall plates and ridge pole: their ends show past the gables
  for(F z:{-1.f,1.f})wood(s,p,v(-hx-5.5f,Hw-1.5f,z*(hz+.6f)),v(hx+5.5f,Hw-1.5f,z*(hz+.6f)),3.1f,3.1f);
  wood(s,p,v(-hx-10.5f,R.top.y-3.4f,0),v(hx+10.5f,R.top.y-3.4f,0),3.0f,3.4f,1.0f,M_WOOD,.2f);
  // thatch
  F dr=gable(p,R);s(dr,M_THATCH,p);
  F sl,h;slope(p,R,sl,h);
  {V q=p-v(0,R.top.y+10.2f,0);F w=md(q.x+6,17.5f)-8.75f;F tie=ss(2.6f,1.0f,fabsf(w));F r=6.0f-.8f*tie+(FINE?.5f*(ns(v(q.x*.06f,atan2f(q.y,q.z)*4,3))-.5f):0);F e=len2(q.y*1.12f,q.z)-r;e=mx(e,fabsf(q.x)-R.hx-2+(hs(floorf(atan2f(q.y,q.z)*3))*2));s(e*.9f,M_HERB,v(1,q.x,0),0);
    for(int i=-3;i<3;i++){V t=p-v(i*17.5f+2.75f,R.top.y+10.2f,0);s(tor(v(t.y*1.1f,t.x,t.z),5.8f,1.25f),M_ROPE,v(atan2f(t.y,t.z)*5,0,0));}}
  // ropes over the roof, held down by stones
  static const F RX[2][4]={{-38,-13,13,38},{-34,-12,10,36}};
  for(int f=0;f<2;f++)for(int i=0;i<4;i++){F x=RX[f][i],z=f?-1:1;if((p.z>0)==(f==0)&&fabsf(p.x-x)<6+s.d&&sl>5){F wob=(ns(v(sl*.05f,i*5.f,f))-.5f)*3;F top=R.o.th+2.0f+1.6f*(fr(sl/(R.o.L/5))-.5f);
      F e=len2(p.x-x-wob,h-top)-1.25f;e=mx(e,sl-R.o.L-1.5f);s(e*.8f,M_ROPE,v(sl,0,0),-.2f);}
    if(f==0&&i==1)continue;                                       // this one is tied to the wall plate, clear of the window
    V c=v(x+(ns(v(R.o.L*.05f,i*5.f,f))-.5f)*3,Hw-13.0f,z*(hz+10.2f));s(cap(p,c,c+v(0,11,-.6f),1.1f),M_ROPE,v(p.y,0,0));s(rock(p-c-v(0,-2.5f,0),v(4.1f,4.9f,3.8f),i+7+f*4,10),M_STONE,p,-.5f,i&1?RS:RL);}
  // poles along the gable edges, crossed over the ridge
  for(F x:{-1.f,1.f})for(F z:{-1.f,1.f}){F X=x*(R.hx-1.5f);V up=v(0,cosf(A),z*sinf(A)),dn=v(0,-sinf(A),z*cosf(A));V o=R.top+v(X-R.top.x,0,0)+up*(R.o.th+3.6f);pole(s,p,o-dn*19,o+dn*(R.o.L-3),2.0f,M_WOOD,.3f);}
  // openings
  door(s,p,DOOR,8.6f,36,WD);s(box(p-v(hx+6,1.0f,5),v(7,1.9f,12),1.3f),M_STONE,p,.5f,RS);
  window(s,p,WIN,6.4f,6.6f,BL,.10f,.5f);
  {V q=LOFT.in(p);s(box(q-v(0,0,-4),v(5,5,1),.2f),M_DARK,q);s(box(q-v(0,5.2f,.3f),v(6.6f,1.6f,2.2f),.5f),M_WOOD,v(q.x,q.y,q.z));s(box(q-v(0,0,-1.5f),v(.9f,4.6f,.9f),.3f),M_WOOD,v(q.y,q.x,q.z),-.4f);}
  window(s,p,BACK,4.2f,4.4f,BL,-1,.05f);window(s,p,WEST,4.2f,4.4f,BL,.08f,-1);
  // a bench of flat stones along the front, garlic by the door, herbs drying under the eave
  if(near_(p,v(25,5,hz+6),v(15,7,8),s.d)){s(box(p-v(16,3.5f,hz+5),v(3,4.5f,4.5f),1.2f),M_STONE,p,-.6f,RS);s(box(p-v(34,3.5f,hz+5),v(3,4.5f,4.5f),1.2f),M_STONE,p,-.3f,RL);s(box(p-v(25,8.8f,hz+5.6f),v(14.5f,1.9f,6.2f),1.1f),M_STONE,p,.7f,RS);}
  if(near_(p,v(hx+3,33,20),v(4,12,5),s.d)){V c=v(hx+2.4f,44,20);s(cap(p,c,c+v(0,-18,0),1.0f),M_ROPE,v(p.y,0,0));for(int i=0;i<7;i++){F a=i*2.2f;s(sph(p-c-v(.9f+.5f*cosf(a),-6-i*2.1f,2.0f*sinf(a)),2.0f),M_BONE,p,i%3==0?-.6f:.2f);}}
  if(near_(p,v(20,42,hz+4),v(14,9,5),s.d))for(int i=0;i<3;i++){V c=v(13+i*7.5f,49,hz+3.8f);s(cone(p-c-v(0,-6.5f,0),3.1f+(i&1)*.5f,.9f,5.5f-(i&1)),M_HERB,p,i==1?.6f:-.2f);s(cap(p,c+v(0,2,0),c+v(0,-2,0),1.2f),M_ROPE,v(p.y,0,0));}
  // ivy up the west corner
  if(near_(p,v(-hx-1,18,hz-4),v(9,28,14),s.d)){F d=1e9;static const F L[][4]={{-44,3,34,5},{-39,5,36,4.5f},{-46,9,29,4.6f},{-42,13,35.5f,4.2f},{-47,17,24,4.2f},{-45.5f,20,33,4},{-46.5f,27,30,3.6f},{-45,33,34,3.2f},{-34,3.5f,36,4},{-46.5f,4,20,4.4f},{-46,35,26,2.8f},{-40,21,35.6f,3}};
    for(auto&l:L)d=smin(d,ell(p-v(l[0],l[1],l[2]),v(l[3],l[3]*1.1f,l[3])),2);s(leaves(p,d),M_LEAF,p);}
}
static void extra_paint(Hit&c){if(c.s.mat==M_THATCH){V p=bent(c.p);F s,h;slope(p,R,s,h);paint_thatch(c,s,p.x-R.top.x+(p.z>0?0:400),h,R.o,0);}
  if(c.s.mat==M_HERB&&c.s.q.x==1){c.ramp=TH;c.dt+=(ns(v(c.s.q.y*.09f,atan2f(c.p.y-R.top.y-10.2f,c.p.z)*5,7))-.5f)*2-.2f;}}
struct Init{Init(){LO=v(-62,-3,-52);HI=v(64,112,52);}}init_;
