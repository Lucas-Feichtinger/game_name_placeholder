// What the houses are built of: shapes with their own relief, and how each stuff is painted.
#include "engine.h"
H V hand(V p,F amp=1.0f,F f=.04f){return p+v(ns(p*f+v(3,1,7))-.5f,(ns(p*f+v(13,5,2))-.5f)*.8f,ns(p*f+v(6,9,4))-.5f)*(2*amp);}  // nothing is quite straight
H F bx(V p,V c,V h,F r=.8f){return box(p-c,h,r);}
H bool near_(V p,V c,V h,F d){return box(p-c,h)<d;}
H F rnd3(F a,F b,F c){return len(v(mx(a,0),mx(b,0),mx(c,0)))+mn(mx(a,mx(b,c)),0);}
// --- field stones in clay. Corners take bigger, squarer ones
static V STONE={12.5f,8.2f,12.5f};
H Cell stones(V p){return cells(v(p.x/STONE.x,p.y/STONE.y,p.z/STONE.z));}
H F rubble(V p,F d){if(!FINE||d>5||d<-6)return d;Cell e=stones(p);F g=e.b-e.a;return d+2.0f*(1-ss(.04f,.26f,g))-1.1f*ss(.1f,.8f,g)-(e.id-.5f)*1.5f+.5f;}
// --- clay render, worn off in places
H F flake(V p){return fbm(p*.05f+v(3,8,1));}
static F BARE=.63f;
H F plaster(V p,F d){if(!FINE||d>5||d<-6)return d;F f=flake(p);return d-(ns(p*.08f+v(5,5,5))-.5f)*1.5f+1.5f*ss(BARE,BARE+.02f,f);}
// --- thatch: courses of bundles, each course lying on the one below it. s down the slope, t along it, h over the underside
struct Thatch{F L,c,th,w,jag;int seed;};
struct Lay{F d;int k;F f,b,e;};                                 // course, how far down it, bundle id, distance from its middle (-.5 .5)
H Lay lay(F s,F t,F h,const Thatch&o){Lay r{1e9f,0,0,0,0};{F E=rnd3(h-o.th-2.9f,s-o.L-o.jag,-99);if(E>4){r.d=mx(E,-h);return r;}}
  int n=roundf(o.L/o.c);F c=o.L/n;int k0=floorf(s/c);k0=k0<0?0:k0>n-1?n-1:k0;
  for(int k=mx(k0-1,0);k<=mn(k0+1,n-1);k++){F x=t/o.w+hs(k*7.1f+o.seed)*9+(ns(v(t*.045f,k*3.1f,o.seed))-.5f)*1.6f;F b0=floorf(x);F sg=x-b0>.5f?1:-1;
    for(int m=0;m<2;m++){F b=b0+m*sg,e=x-b-.5f;F id=hs(b*3.71f+k*17.3f+o.seed*1.7f);F j=(id-.5f)*2*o.jag;F s1=(k+1)*c+j,s0=k*c-c*.45f;F vv=cl((s-s0)/(s1-s0),-.2f,1.1f);
      F top=o.th-2.0f+4.4f*vv-(FINE?1.5f:.9f)*(e*e*4)*(.35f+.65f*vv)+(id-.5f)*.9f;
      F d=rnd3(h-top+1.1f,s-s1+1.1f,(fabsf(e)-.5f)*o.w)-1.1f;d=mx(d,s0-s);if(d<r.d){r.d=d;r.k=k;r.f=vv;r.b=id;r.e=e;}}}
  r.d=mx(r.d,-h);return r;}
// a gable roof over the x axis: apex line at `top`, pitch A, half length hx
struct Gable{V top;F A,hx;Thatch o;};
H void slope(V p,const Gable&g,F&s,F&h){V q=p-g.top;F az=fabsf(q.z);s=-q.y*sinf(g.A)+az*cosf(g.A);h=q.y*cosf(g.A)+az*sinf(g.A);}
H F gable(V p,const Gable&g){F s,h;slope(p,g,s,h);F t=p.x-g.top.x;Lay l=lay(s,t+(p.z>g.top.z?0:400),h,g.o);
  F j=(hs(floorf(s/3.1f)+(t>0?50:0)+(p.z>g.top.z?0:900))-.5f)*1.7f;F e=fabsf(t)-g.hx-j;return rnd3(l.d+1.2f,e+1.2f,-99)-1.2f;}
// --- wood
H F beam(V p,V a,V b,F hw,F hh,F r,V up,V&q){V x=norm(b-a),z=norm(cross(x,up)),y=cross(z,x);V c=p-(a+b)*.5f;q=v(dot(c,x),dot(c,y),dot(c,z));return box(q,v(len(b-a)*.5f,hh,hw),r);}
H void wood(Q&s,V p,V a,V b,F hw,F hh,F r=.9f,int m=M_WOOD,F t=0,V up=v(0,1,0)){V q;F d=beam(p,a,b,hw,hh,r,up,q);q.x+=a.x*7.7f+a.y*3.3f+a.z*5.1f;s(d,m,v(q.x,q.y+hh*9,q.z),t);}
H void pole(Q&s,V p,V a,V b,F r,int m=M_WOOD,F t=0){if(!near_(p,(a+b)*.5f,vabs(b-a)*.5f+v(r,r,r),s.d))return;V u=norm(b-a);V w=fabsf(u.y)<.9f?norm(cross(u,v(0,1,0))):v(1,0,0);V c=p-a;
  s(rod(p,a,b,r),m,v(dot(c,u)+a.x*3+a.z*5,dot(c,w),dot(c,cross(u,w))+20),t);}
H void rope(Q&s,V p,V a,V b,F r=1.2f,F sag=0){V c=p;if(sag){F h=cl(dot(p-a,b-a)/dot(b-a,b-a));c.y+=sag*4*h*(1-h);}s(cap(c,a,b,r),M_ROPE,v(dot(c-a,norm(b-a)),0,0));}
// --- openings. The frame: o the middle on the wall's face, n out of the wall, r to the right
struct Face{V o,n,r;inline V in(V p)const{V c=p-o;return v(dot(c,r),c.y,dot(c,n));}inline V at(F x,F y,F z)const{return o+r*x+v(0,y,0)+n*z;}};
// a plank door in a timber frame, foot at y=0 of the face: hw half wide, hh tall
H void door(Q&s,V p,const Face&f,F hw,F hh,int ramp,F ajar=0){V q=f.in(p);if(!near_(q,v(0,hh*.5f+2,1),v(hw+9,hh*.5f+9,9),s.d))return;
  s(box(q-v(0,hh*.5f,-5.2f),v(hw+1,hh*.5f,1),.2f),M_DARK,q);
  V d=q;if(ajar){d=q-v(-hw,0,-3.2f);d=ry(d,ajar)+v(-hw,0,-3.2f);}                            // turns on its left post
  F g=FINE?1.1f*(1-ss(.0f,.9f,fabsf(fr((d.x+hw)/4.4f)-.5f)*-4.4f+2.2f)):0;
  s(box(d-v(0,hh*.5f,-3.2f),v(hw-.2f,hh*.5f-.4f,1.0f),.3f)+g,M_PAINT,v(d.y,floorf((d.x+hw)/4.4f)*4.4f+2.2f,d.x),0,ramp);
  for(F y:{hh*.22f,hh*.78f})s(box(d-v(0,y,-2.0f),v(hw-1.2f,1.7f,.9f),.3f),M_WOOD,v(d.x+y*3,d.y,d.z),-.5f);
  s(tor(v(d.x-hw+4.5f,d.z+.6f,d.y-hh*.5f),1.9f,.75f),M_IRON,d);
  for(F sg:{-1.f,1.f})s(box(q-v(sg*(hw+1.6f),hh*.5f,-.2f),v(1.9f,hh*.5f,2.6f),.6f),M_WOOD,v(q.y+sg*40,q.x,q.z),.1f);  // posts
  s(box(q-v(0,hh+2.5f,.6f),v(hw+6.5f,2.8f,3.2f),.8f),M_WOOD,v(q.x+9,q.y,q.z),.35f);                                    // lintel
}
// a small window: timber frame, two bars, shutters open against the wall; loose: how far each stands off (radians)
H void window(Q&s,V p,const Face&f,F hw,F hh,int ramp,F looseL=0,F looseR=0,bool bars=true){V q=f.in(p);if(!near_(q,v(0,0,2),v(hw*3+5,hh+6,9),s.d))return;
  s(box(q-v(0,0,-4.5f),v(hw+.5f,hh+.5f,1),.2f),M_DARK,q);
  if(bars){s(box(q-v(0,0,-1.6f),v(.95f,hh,.9f),.3f),M_WOOD,v(q.y,q.x,q.z),-.3f);s(box(q-v(0,0,-1.9f),v(hw,.95f,.9f),.3f),M_WOOD,v(q.x,q.y,q.z),-.3f);}
  for(F sg:{-1.f,1.f})s(box(q-v(sg*(hw+1.1f),0,.1f),v(1.6f,hh+1,1.9f),.5f),M_WOOD,v(q.y+sg*31,q.x,q.z));
  s(box(q-v(0,hh+1.4f,.5f),v(hw+4.2f,1.9f,2.5f),.6f),M_WOOD,v(q.x+17,q.y,q.z),.3f);s(box(q-v(0,-hh-1.5f,1.0f),v(hw+3.8f,1.6f,3.0f),.6f),M_WOOD,v(q.x+27,q.y,q.z),.45f);
  for(F sg:{-1.f,1.f}){F a=sg<0?looseL:looseR;if(a<0)continue;V d=q-v(sg*(hw+3.0f),0,1.6f);d.x*=sg;d=ry(d,-a);                // hinge at the frame
    F x=d.x-hw*1.02f-.6f;F g=FINE?.9f*(1-ss(0,.8f,fabsf(fr((x+hw)/4.0f+.5f)-.5f)*4.0f)):0;
    s(box(v(x,d.y,d.z),v(hw*1.02f,hh+.6f,.9f),.3f)+g,M_PAINT,v(d.y+sg*55,floorf((x+hw)/4.0f)*4+2,d.x),0,ramp);
    for(F y:{-hh*.6f,hh*.6f})s(box(v(x,d.y-y,d.z-1.0f),v(hw*.95f,1.15f,.7f),.25f),M_PAINT,v(x*1.3f+y*9,d.y,d.z),-.75f,ramp);}}
H F carve(V p,const Face&f,F hw,F h0,F h1,F deep){V q=f.in(p);return box(q-v(0,(h0+h1)*.5f,0),v(hw,(h1-h0)*.5f,deep),.4f);}   // the hole for it
// --- greenery that clings to a wall: a lump of leaves
H F leaves(V p,F d){if(d>4||d<-5)return d;Cell e=cells(p*(1/3.8f));return d+(FINE?2.0f:1.3f)*(e.a-.5f)*1.5f;}
// --- the painter
static void extra_paint(Hit&c);
static int REED=TH;static F MOSSY=.615f;
H void woodgrain(Hit&c,V q,F amt){c.dt+=(ns(v(q.x*.065f,q.y*.75f,q.z*.75f))-.5f)*2.6f*amt+(ns(v(q.x*.2f,q.y*1.7f,q.z*1.7f))-.5f)*1.0f*amt;if(ns(v(q.x*.05f+3,q.y*1.1f,q.z*1.1f+7))>.77f)c.dt-=1.2f*amt;}
static void paint_thatch(Hit&c,F s,F t,F h,const Thatch&o,F age){Lay l=lay(s,t,h,o);
  F st=ns(v(t*.85f,s*.075f,l.k*9.7f+o.seed)),st2=ns(v(t*1.9f,s*.13f,l.k*5.3f+o.seed+40));
  c.ramp=REED;c.dt+=(st-.5f)*2.5f+(st2-.5f)*1.5f+(l.b-.5f)*.9f-.45f;
  c.dt+=.55f*ss(.55f,.95f,l.f)-1.0f*(1-ss(.30f,.50f,l.f));                       // sun-bleached tips, shade where a course slips under the next
  if(fabsf(l.e)>.40f)c.dt-=.5f*ss(.3f,.8f,l.f);                                  // between the bundles
  F ag=fbm(v(t*.028f,s*.035f,o.seed*3.1f))+(st-.5f)*.22f+age;if(ag>.53f)c.ramp=TG;
  F mo=fbm(v(t*.05f+9,s*.05f,o.seed*1.3f+5))+(l.f-.6f)*.10f+(st2-.5f)*.25f+.08f*ss(0,o.L,s);if(mo>MOSSY+.10f){c.ramp=MO;c.dt-=.5f;}}
static void paint(Hit&c){V p=c.p,q=c.s.q,n=c.n;F up=n.y;c.dt+=c.s.a;
  switch(c.s.mat){
  case M_RUBBLE:{Cell e=stones(p);F g=e.b-e.a;F foot=1-ss(0,13,p.y);
    if(g<.085f){c.ramp=MD;c.dt+=-.9f+(ns(p*.5f)-.5f)*1.2f;F mo=fbm(p*.045f+v(2,6,9))+foot*.16f;if(mo>.60f){c.ramp=MO;c.dt+=.6f;}}
    else{F k=fr(e.id*7.31f);c.ramp=k<.50f?RS:k<.78f?RL:RH;c.dt+=(fr(e.id*13.7f)-.5f)*1.7f+(fbm(p*.28f)-.5f)*2.2f-.15f;if(h3(floorf(p.x*.8f),floorf(p.y*.8f),floorf(p.z*.8f))<.035f)c.dt-=1.1f;
      F mo=fbm(p*.06f+v(2,6,9))+foot*.12f+up*.06f;if(mo>.70f){c.ramp=MO;c.dt+=.3f;}}
    c.dt-=foot*.7f;break;}
  case M_STONE:{int r=c.s.ramp?c.s.ramp:RS;c.ramp=r;c.dt+=(fbm(p*.22f)-.5f)*2.2f;if(h3(floorf(p.x*.8f),floorf(p.y*.8f),floorf(p.z*.8f))<.04f)c.dt-=1.0f;F mo=fbm(p*.07f+v(2,6,9))+(1-ss(0,12,p.y))*.14f;if(mo>.70f){c.ramp=MO;c.dt+=.2f;}c.dt-=(1-ss(0,11,p.y))*.5f;break;}
  case M_PLASTER:case M_WASH:{F f=flake(p);F foot=1-ss(3,17,p.y+(ns(p*.16f)-.5f)*9);bool w=c.s.mat==M_WASH;
    if(f>BARE){c.ramp=MD;c.dt+=.35f+(fbm(p*.2f)-.5f)*1.8f;F fl=ns(v(p.x*.55f+p.z*.55f,p.y*1.9f,p.x*.2f));if(fl>.80f){c.ramp=TH;c.dt+=.6f;}}
    else{c.ramp=w?WW:PL;c.dt+=(fbm(p*.045f+v(9,2,4))-.5f)*2.4f+(fbm(p*.3f)-.5f)*.9f;if(f>BARE-.025f)c.dt+=.5f;
      Cell e=cells(v(p.x+p.z*.3f,p.y*1.2f,p.z-p.x*.3f)*(1/30.f)+v(0,(ns(p*.2f)-.5f)*.12f,0));if(e.b-e.a<.045f&&fbm(p*.035f+v(7,1,3))>.50f)c.dt-=1.8f;
      if(foot>.02f){c.dt-=foot*1.5f;if(foot>.55f)c.ramp=w?PL:MD,c.dt+=w?-.3f:.9f;}}
    break;}
  case M_WOOD:case M_OLD:{c.ramp=c.s.mat==M_OLD?OW:WD;woodgrain(c,q,1);break;}
  case M_PAINT:{c.ramp=c.s.ramp;woodgrain(c,v(q.x,q.y,q.z*.6f),.6f);c.dt+=(hs(q.y*1.7f+3)-.5f)*1.1f+.1f;if(c.s.ramp!=WD&&c.s.ramp!=OW){F w=ns(v(q.x*.16f,q.y*.8f,q.z*.5f))*.6f+fbm(p*.16f)*.4f;if(w>.66f)c.ramp=OW;}break;}
  case M_ROPE:c.ramp=RP;c.dt+=fr(q.x*.36f)<.42f?-1.3f:.35f;break;
  case M_DARK:c.ramp=DK;c.dt-=1.6f;break;
  case M_LEAF:{Cell e=cells(p*(1/3.8f));c.ramp=LF;c.dt+=(e.id-.5f)*2.4f-(e.a-.4f)*2.6f-.45f;if(e.b-e.a<.12f)c.dt-=1.0f;break;}
  case M_POT:c.ramp=TC;c.dt+=(fbm(p*.2f)-.5f)*1.6f;break;
  case M_BONE:c.ramp=BN;c.dt+=(ns(p*.6f)-.5f)*1.2f;break;
  case M_HERB:c.ramp=HB;c.dt+=(ns(v(p.x*1.1f,p.y*.35f,p.z*1.1f))-.5f)*3;break;
  case M_IRON:c.ramp=IR;break;
  case M_MAT:{c.ramp=RP;F a=fr(q.x/3.2f),b=fr(q.y/3.2f);c.dt+=((a<.5f)==(b<.5f)?.35f:-.75f)+(fbm(p*.2f)-.5f)*1.2f;break;}
  case M_SOOT:c.ramp=SO;c.dt+=(fbm(p*.2f)-.5f)*1.5f;break;
  case M_FRUIT:c.ramp=FG;c.dt+=(hs(q.x)-.5f)*1.5f;break;
  case M_GLOW:c.ramp=TH;c.dt+=3;break;
  }
  extra_paint(c);
}
