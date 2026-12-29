#include "sdf.h"
static const F YAW=.36f,SY=-.26f; static const V SC={1,-14,0};
static inline V sl(V p){return ry(p-SC,YAW);}                        // world -> ship, bow at -x
struct Hull{F L,B,D,h,rb,rs;F top(F x)const{F t=x/L;return h+(t<0?rb*powf(mn(-t,1.1f),3.2f):rs*powf(mn(t,1.1f),3.f));}F W(F x)const{F t=mn(fabsf(x)/L,1);return B*powf(mx(1e-3f,1-powf(t,2.6f)),.6f);}F bot(F x)const{F t=fabsf(x)/L;return -D+(D+h*.5f)*powf(mn(t,1.1f),7);}
  F operator()(V q)const{F tp=top(q.x),bt=bot(q.x),w=W(q.x);F y=cl((q.y-bt)/mx(tp-bt,.1f));F pr=sqrtf(mx(.02f,1-(1-y)*(1-y)*.94f));F d=mx(mx(fabsf(q.z)-w*pr,q.y-tp),mx(bt-q.y,fabsf(q.x)-L))*.5f;F in=mx(mx(fabsf(q.z)-w*pr+1.5f,tp-2.6f-q.y),fabsf(q.x)-L*.93f)*.5f;return mx(d,-in);}};
static inline V wl(V p,F xc,F yc,F z){return ry(p-v(xc,yc,z),SY);}   // world -> sail, facing +z
static F sail(V w,F hw,F hh,F bulge,F rag=0){F u=w.x/hw,t=w.y/hh;F z=bulge*(1-t*t*.75f)*(1-u*u*.45f);F low=-hh+2.6f*(1-u*u)+rag*(fabsf(sinf(w.x*.9f))+.6f*sinf(w.x*2.1f));return mx(fabsf(w.z-z)-.75f,mx(fabsf(w.x)-hw*(.95f-.05f*t)-.5f*sinf(t*3),mx(w.y-hh,low-w.y)))*.55f;}
static void rig(V p,S&s,F xc,F yc,F hw,F hh,F bulge,int mat,F rag=0){s(rod(p,v(xc+.4f,-18,-1.2f),v(xc+.4f,yc+hh+6,-1.2f),1.35f),WD,30);V w=wl(p,xc,yc,0);s(sail(w,hw,hh,bulge,rag),mat,31);s(cap(w,v(-hw-2.4f,hh+.6f,0),v(hw+2.4f,hh+.6f,0),1.35f),WD,32);}
static void planks(Smp&c,V q,const Hull&H,int band,F y0=-4.6f){F tp=H.top(q.x);F y=q.y-tp;if(c.n.y>.75f){c.dt+=.5f;return;}F k=fr(q.y/2.3f+q.x*q.x*.0006f);if(k<.2f)c.dt-=.8f;c.dt+=(ns(v(q.x*.12f,q.y*1.1f,3))-.5f)*1.1f;if(y>-1.5f){c.mat=WD;c.dt=.2f;}else if(y>y0&&band>=0){c.mat=band;c.dt*=.4f;}}
static bool eye(Smp&c,V q,F x,F y,F k=1){F a=(q.x-x)/(3.6f*k),b=(q.y-y+ (q.x-x)*.1f)/(2.3f*k);F r=len2(a,b);if(q.z<0||r>1.3f)return false;if(r>1){c.mat=BP;c.dt=0;}else if(len2((q.x-x)/1.5f/k,(q.y-y)/1.8f/k)<1){c.mat=BP;c.dt=-1;}else{c.mat=LN;c.dt=1;}return true;}
static void fan(V q,S&s,F L,F h,int mat){for(int k=0;k<3;k++){static Tube f0({v(0,0,0),v(3.6f,5,0),v(2.6f,11,0),v(-3.4f,14.6f,0)},1.9f,.9f),f1({v(0,0,0),v(2.2f,5,0),v(.6f,9.4f,0),v(-4.4f,11.4f,0)},1.7f,.8f),f2({v(0,0,0),v(.6f,4.6f,0),v(-1.4f,7.4f,0),v(-5,8,0)},1.5f,.7f);V o=q-v(L-1.4f,h,0);s(mn(f0(o),mn(f1(o),f2(o))),mat,33);}}
int main(){
  const Opt O{.e=13,.oy=0,.k=1};
  static const Hull T{25,5.6f,7.5f,3.2f,5,7},G{23,9.6f,10.5f,5.2f,6,9},W{26.5f,5.4f,7.5f,3.4f,4.6f,7.4f},JK{26.5f,9.4f,10.5f,5.4f,5,8};
  // trireme: cream sail with an orange stripe
  render("_trade",GEO{V q=sl(p);s(T(q),WD,1);s(box(q-v(0,.6f,0),v(19,.5f,4)),WD,2);fan(q,s,25,10,WD);s(cap(q,v(-24,6,0),v(-27,14.6f,0),1.9f,1.5f),WD,3);s(sph(q-v(-27,15.4f,0),2.1f),GD,4);s(cap(q,v(-23,-3.4f,0),v(-30,-3.8f,0),2,1.1f),BZ,5);rig(p,s,1,7.5f,16.5f,12.5f,6,LN);},
    PNT{V q=sl(c.p);if(c.part==1){c.mat=BK;c.dt+=.4f;planks(c,q,T,RF,-4.2f);}if(c.part==31){V w=wl(c.p,1,7.5f,0);if(w.y>4.4f&&w.y<8.4f){c.mat=RF;c.dt+=.6f;}else if(fr((w.x+16.5f)/8.25f)<.07f)c.dt-=.7f;}if(c.mat==WD&&c.part!=1)wood(c,c.part==30?v(0,1,0):v(1,0,.1f),.7f);},O);
  // gaulos: round and deep, goose neck at the stern, jars on deck
  render("_gaul",GEO{V q=sl(p)-v(0,-1,0);s(G(q),WD,1);s(box(q-v(0,2.4f,0),v(17,.5f,7)),WD,2);static Tube g({v(21,12,0),v(26,17,0),v(26.4f,23.4f,0),v(21.6f,26.4f,0),v(17.6f,23.6f,0)},2.6f,1.4f);s(g(q),WD,3);s(cap(q,v(17.6f,23.6f,0),v(14.6f,22,0),1.6f,.8f),GD,4);
      for(int i=0;i<4;i++){V o=q-v(-13.6f+i*4.2f,4.4f,5.4f-(i%2)*1.2f);static Prof a({{1,-3},{2.6f,1.6f},{2.4f,3.6f},{1,4.6f},{1,6},{1.5f,6.4f}});s(a(o)*.9f,TC,10+i);}s(rock(q-v(8,6.4f,3),v(5,3.6f,3.4f),5,12,.85f),SK,15);
      V o=q-v(16,-1,9.4f);s(cap(o,v(-3,9,0),v(5,-9,2),1.2f),OW,5);rig(p,s,-1,10,17,12.5f,7.5f,LN);},
    PNT{V q=sl(c.p)-v(0,-1,0);if(c.part==1){planks(c,q,G,PM,-4.4f);}if(c.part==3){c.mat=BK;c.dt+=.8f;}if(c.part==31){V w=wl(c.p,-1,10,0);if(w.y>5&&w.y<8.6f){c.mat=LR;c.dt+=.4f;}else if(fr((w.x+17)/6.8f)<.12f)c.dt-=1.1f;}},O);
  // war trireme: red sail, shields, bronze ram
  render("_war",GEO{V q=sl(p);s(W(q),WD,1);s(box(q-v(0,.6f,0),v(20,.5f,4)),WD,2);fan(q,s,26.5f,10.4f,GD);s(cap(q,v(-25.4f,6,0),v(-27,15,0),1.9f,1.3f),GD,3);F rm=smin(cap(q,v(-23,-3.6f,0),v(-32,-4.2f,0),2.7f,1.5f),box(q-v(-29,-4,0),v(2.6f,.8f,2.4f),.3f),1);s(rm,BZ,5);
      for(int i=0;i<7;i++){F x=-15+i*5.4f;V o=q-v(x,4.4f,W.W(x)+.4f);F r=len2(o.x,o.y);s(mx(len(v(o.x,o.y,o.z*2.2f))-2.7f,-o.z-.8f)*.7f,i%2?GD:LN,10+i);}rig(p,s,1,8,17.5f,12.5f,6.5f,LR);},
    PNT{V q=sl(c.p);if(c.part==1){c.mat=BK;c.dt+=.1f;planks(c,q,W,LR,-4);}if(c.part>=10&&c.part<20){F x=-15+(c.part-10)*5.4f;V o=q-v(x,4.4f,0);if(len2(o.x,o.y)<1.1f){c.mat=LR;}}
      if(c.part==31){V w=wl(c.p,1,8,0);c.dt+=.35f;F x=w.x,y=w.y+.8f;F l=fabsf(fabsf(x)*.92f+(y-8)*.42f);if(y<8.4f&&y>-8&&l<1.7f){c.mat=SL;c.dt+=.1f;}else if(fr((w.x+17.5f)/8.75f)<.06f)c.dt-=.7f;}},O);
  // junk: square bow, high stern with a cabin, ribbed sails that open like fans
  render("_junk",GEO{V q=sl(p)-v(0,-1,0);s(JK(q),WD,1);s(box(q-v(0,2.6f,0),v(20,.5f,7)),WD,2);
      s(box(q-v(20.4f,11.4f,0),v(4.6f,3.6f,5.6f),.4f),LN,3);{V o=q-v(20.4f,15,0);F h=cl(o.y/5.2f);s(mx(mx(fabsf(o.x)-mix(7.4f,2.2f,powf(h,.6f)),fabsf(o.z)-mix(8.2f,.8f,powf(h,.6f))),mx(-o.y,o.y-5.2f))*.55f,JD,4);}
      s(cap(q,v(-3,3,0),v(-3,43,0),1.4f,.9f),WD,30);s(cap(q,v(-19,4,0),v(-21,30,0),1.2f,.8f),WD,30);
      auto fan=[&](V c,F hw,F hh,int part){V w=wl(p,c.x,c.y,c.z);F t=w.y/hh;F hx=hw*(1-.16f*(t+1)*(t+1)*.5f);F y=w.y-(w.x/hw)*mix(.5f,4.6f,(t+1)*.5f);F k=(y/hh+1)*.5f*6;F z=2.6f*(1-cl(fabsf(w.x)/hw)*cl(fabsf(w.x)/hw))+.9f*fabsf(sinf(k*PI));s(mx(fabsf(w.z-z)-.8f,mx(fabsf(w.x)-hx-.8f*fabsf(sinf(k*PI)),fabsf(y)-hh))*.5f,SW,part);
        for(int i=0;i<7;i++){F yy=-hh+hh*2*i/6;F tt=yy/hh;F sl_=mix(.5f,4.6f,(tt+1)*.5f);F hw2=hw*(1-.16f*(tt+1)*(tt+1)*.5f)+1.4f;s(cap(w,v(-hw2,yy-sl_*hw2/hw,3.2f),v(hw2,yy+sl_*hw2/hw,3.2f),.72f),i==0||i==6?LR:WD,33);}};
      fan(v(-1,13.5f,2),13.6f,14.5f,31);fan(v(-20.5f,9.6f,4),7.2f,9.4f,32);},
    PNT{V q=sl(c.p)-v(0,-1,0);if(c.part==1){planks(c,q,JK,LR,-4.6f);}if(c.part==31||c.part==32){c.dt+=.2f+(ns(v(c.p.x*.9f,c.p.y*.35f,5))-.5f)*1.6f;}if(c.part==4&&fr(q.x/2.2f)<.28f)c.dt-=1;if(c.part==3&&fabsf(q.x-20.4f)<1.6f&&q.y<13)c.mat=LR;},O);
  // the Telchines: a low black hull grown over, a hound's head of bronze at the bow, ribs of a whale over the stern, a green
  // lantern; a sail like the fin of a fish between spines of bone (0), or only more ribs (1)
  static const Hull TH{25,5.4f,6.5f,1.6f,5.5f,6};
  static const F SP[6][2]={{-70,25},{-43,32},{-16,40},{11,41},{38,34},{64,24}};
  static auto fin=[](V p){V w=ry(p-v(3.5f,-11.5f,0),-.2f);return w;};
  for(int bare=0;bare<2;bare++)render(bare?"_raidship":"_pirship",GEO{V q=sl(p);s(TH(q),BK,1);s(box(q-v(0,-.6f,0),v(19,.5f,4)),OW,2);
      static Tube nk({v(-20,-3,0),v(-24.6f,2.4f,0),v(-26,8.4f,0),v(-26.6f,11.4f,0)},3.5f,4.2f),tl({v(22,3,0),v(27,8,0),v(28.6f,15,0),v(25.4f,20.6f,0),v(21,21.4f,0)},2,.9f);s(nk(q),GR,3);s(tl(q),BK,4);
      {V h=q-v(-26.8f,13,0);h=v(-h.x,h.y,h.z);F az=fabsf(h.z);F d=smin(ell(h-v(-.6f,1.6f,0),v(4.8f,4.4f,4.3f)),cap(h,v(2,1,0),v(9.4f,-.4f,0),2.9f,1.8f),1.4f);d=mn(d,cap(h,v(1,-1.6f,0),v(7.4f,-4.2f,0),2,1.1f));s(d,BZ,5);s(sph(h-v(10.4f,.6f,0),1.4f),BA2,6);s(cap(v(h.x,h.y,az),v(-1.6f,4.6f,2.2f),v(-3.4f,11.6f,3.4f),1.9f,.4f),GR,7);s(tor(rz(h-v(-.4f,-4.6f,0),.2f),4.6f,1),GD,8);}
      F rm=mn(cap(q,v(-21,-4.4f,0),v(-31,-4.6f,0),2,1),cap(q,v(-21,-2,0),v(-29,-1.4f,0),1.1f,.6f));s(rm,BZ,9);
      for(int i=0;i<7;i++){F x=-15+i*5.2f;V o=q-v(x,.9f,TH.W(x)+.5f);F r=len2(o.x,o.y);s(mx(len(v(o.x,o.y,o.z*2.2f))-2.5f,-o.z-.8f)*.7f,SH,10+i);}
      for(int k=0;k<(bare?6:3);k++){F x=20-k*(bare?6.4f:4.6f),w=TH.W(x)+.7f,h=(bare?17:15)-k*(bare?1.1f:.4f);V o=q-v(x,2,0);F yy=o.y/h,zz=o.z/w;F r=len2(mx(yy,0),zz);F d=mx(fabsf(r-1)*mn(h,w)*.9f,fabsf(o.x+3.4f*yy*yy)-0.f);d=len2(mx(fabsf(r-1)*w,0),o.x+3*yy*yy)-1.05f;s(mx(d,-o.y-3)*.6f,LN,20+k);}
      {V o=q-v(29.6f,9.6f,0);s(cyl(o,2.6f,3.1f,.8f),GF,28);s(cyl(o-v(0,3.6f,0),2.9f,.9f,.3f),BZ,29);s(cyl(o+v(0,3.6f,0),2.9f,.8f,.3f),BZ,29);}
      if(!bare){V w=fin(p);F a=atan2f(w.x,w.y)/D,r=len2(w.x,w.y);int k=0;while(k<4&&a>SP[k+1][0])k++;F f=cl((a-SP[k][0])/(SP[k+1][0]-SP[k][0]));F R=mix(SP[k][1],SP[k+1][1],f)-mix(1.5f,8,sinf(f*PI)*.8f+.2f*(k%2)*sinf(f*PI));F out=mx(SP[0][0]-a,a-SP[5][0])*D*r-.5f;F hole=k==1?len2(w.x+11,w.y-17)-2.3f:k==3?len2(w.x-9.6f,w.y-15)-2:9;
        s(mx(mx(fabsf(w.z-1.6f*sinf(f*PI))-.6f,mx(r-R,out)),-hole)*.45f,GR,31);
        for(int i=0;i<6;i++){F b=SP[i][0]*D;s(cap(w,v(0,0,.8f),v(sinf(b)*SP[i][1],cosf(b)*SP[i][1],.8f),1.3f,.7f),LN,32);}s(sph(w,2.6f),BZ,33);}},
    PNT{V q=sl(c.p);if(c.part==1){c.dt-=.3f;planks(c,q,TH,-1);if(q.y<-3+2*sinf(q.x*.9f)&&c.n.y<.7f&&ns(v(q.x*.3f,1,2))>.42f){c.mat=KP;c.dt=.8f;}if(h3(floorf(q.x/1.6f),floorf(q.y/1.6f),3)<.09f&&q.y<-1){c.mat=LN;c.dt=-1;}}if(c.part==3&&h3(floorf(q.x/2),floorf(q.y/2),7)<.25f){c.mat=KP;c.dt=.8f;}if(c.part==4)c.dt-=.6f;
      if(c.part==5)c.dt+=.2f;if(c.part==31){V w=fin(c.p);F r=len2(w.x,w.y);c.dt+=.6f+(ns(v(atan2f(w.x,w.y)*9,r*.14f,2))-.5f)*1.7f;if(r<13)c.dt-=.7f;}if(c.part>=10&&c.part<17){F x=-15+(c.part-10)*5.2f;V o=q-v(x,-1.2f,0);if(fr(atan2f(o.x,o.y)*1.9f)<.4f)c.dt-=1.1f;c.dt+=.5f;}if(c.mat==LN)c.dt-=.7f;if(c.part==28)c.dt+=1.6f;},Opt{.e=13,.ox=-1.5f,.oy=0,.k=.95f});
  // a wreck: the bow stands out of the water, rolled over, ribs in the broken end; the mast snapped, its sail torn; its cargo drifts
  static auto wr=[](V p){return ry(rx(rz(p-v(-3,-16,-4),-.62f),.22f),.2f);};
  static const Hull WK{27,9.4f,11,5,7,7};
  render("_wreck",GEO{V q=wr(p);F d=WK(q);F jag=q.x-14-4*sinf(q.y*1.1f)-2.4f*sinf(q.y*2.7f+q.z);d=mx(d,jag*.6f);F hol=len2(q.x+4,q.y+3.4f)-2.7f;d=mx(d,q.z>0?-hol:-9.f);s(d,WD,1);
      {F t=box(q-v(-6,2.6f,0),v(13,.6f,WK.W(q.x)-.6f));t=mx(t,-box(q-v(-3,3,0),v(3.6f,3,3)));s(t,WD,2);}
      for(int k=0;k<3;k++){F x=9+k*4.6f;V o=q-v(x,0,0);F w=WK.W(x)*.95f;F r=len2(o.y-3,o.z*11/w);F a=mx(len2(r-10.6f,o.x)-1.15f,o.y-6-3*sinf(k*2.f+(o.z>0?1:0)));s(a*.6f,OW,3+k);}
      s(cap(q,v(-24.6f,-3,0),v(-28.6f,15,0),2,1.5f),WD,7);
      s(cap(p,v(2,-16,-4),v(7,17,-4),1.7f,1.4f),WD,8);s(cap(p,v(7,17,-4),v(20.5f,9.5f,-2),1.3f,1),WD,9);
      {V w=rz(p-v(7,12,-1),-.24f);s(cap(w,v(-16,0,0),v(15,0,0),1.35f,1.1f),WD,10);F low=-(14+3.4f*sinf(w.x*.5f+2)+2.6f*sinf(w.x*1.25f+1));F t=mx(fabsf(w.z-1.6f*sinf(w.x*.5f))-.6f,mx(fabsf(w.x+.4f)-13.4f,mx(w.y,low-w.y)));t=mx(t,-(len2(w.x+4,w.y+6.4f)-2.3f));t=mx(t,-(len2((w.x-7.6f)*1.5f,w.y+9)-2.6f));s(t*.5f,LN,11);}
      s(rock(q-v(-13,-8.6f,6),v(2.4f,2,2),3,8),LN,12);
    },
    PNT{V q=wr(c.p);if(c.part==1){F in=dot(c.n,v(0,0,1));c.mat=BK;c.dt+=.7f;planks(c,q,WK,LR,-4.6f);if(q.y<-7){c.mat=GR;c.dt-=1;}if(q.x>4)c.dt-=.6f;}if(c.part==2){c.mat=OW;if(fr(q.z/2.6f)<.2f)c.dt-=1.2f;}
      if(c.part==11){V w=rz(c.p-v(7,12,-1),-.24f);if(fr((w.x+13.8f)/9)<.4f){c.mat=LR;c.dt+=.3f;}}if(c.mat==WD||c.mat==OW)wood(c,v(1,.2f,0),.7f);},Opt{.e=16,.ox=0,.oy=0,.k=1});
  // its cargo: a crate and an amphora, bobbing
  render("_drift",GEO{V o=ry(rz(p-v(-20,-21.5f,10),.3f),.6f);s(box(o,v(5,5,5),.4f),WD,13);for(int k=-1;k<2;k+=2)s(box(o-v(0,k*4.2f,0),v(5.5f,1,5.5f),.2f),OW,17);
      {V a=rz(p-v(12,-21.5f,14),-1.2f);static Prof a1({{.8f,-7},{1.2f,-5.6f},{4,-1},{4.3f,2},{3,4.6f},{1.5f,6},{1.5f,8.4f},{2.3f,9}});s(a1(a)*.9f,TC,14);V h=v(fabsf(a.x)-2.6f,a.y-6.2f,a.z);s(tor(rx(h,PI/2),1.7f,.6f),TC,15);}},
    PNT{if(c.mat==WD||c.mat==OW)wood(c,v(1,.2f,0),.7f);},Opt{.e=16,.ox=0,.oy=0,.k=1});
  // the Kraken
  render("_krak",GEO{
    F b=smin(ell(p-v(0,8,-3),v(15.5f,19.5f,14)),ell(p-v(0,-12,0),v(13.4f,12,12.5f)),5);F x=fabsf(p.x);b=smin(b,ell(v(x-9.4f,p.y+6,p.z-7.4f),v(5.4f,4.6f,4.6f)),2);b+=(fbm(p*.2f)-.5f)*1.4f;s(b*.8f,GP,1);
    s(ell(v(x-9.2f,p.y+6,p.z-10.8f),v(3.9f,3.3f,2.6f)),SL,2);
    static Tube a1({v(-10,-24,4),v(-21,-22,6),v(-27.4f,-10,4),v(-24,4,2),v(-27.6f,14,2),v(-24,21,2),v(-19.4f,17,3)},4.8f,1.1f),a2({v(10,-24,4),v(21,-22,6),v(27,-9,4),v(22.6f,3,2),v(25.4f,15,2),v(29,22,2),v(23,25,3)},4.8f,1.1f),a3({v(-5,-22,9),v(-12,-19,14),v(-17,-25,17),v(-24,-24,18),v(-28,-16,18)},4.2f,1.2f),a4({v(5,-22,9),v(11,-18,14),v(15,-25,17),v(23,-25,18),v(29,-18,18)},4.2f,1.2f);
    s(a1(p),GP,10);s(a2(p),GP,11);s(a3(p),GP,12);s(a4(p),GP,13);
  },PNT{if(c.part==1){c.dt+=(ns(c.p*.35f)-.5f)*1.4f;if(h3(floorf(c.p.x/3),floorf(c.p.y/3),2)<.13f&&c.p.y>2)c.dt+=1;if(c.p.y<-12)c.dt-=.6f;}
    if(c.part>=10){F at;static Tube a1({v(-10,-24,4),v(-21,-22,6),v(-27.4f,-10,4),v(-24,4,2),v(-27.6f,14,2),v(-24,21,2),v(-19.4f,17,3)},4.8f,1.1f),a2({v(10,-24,4),v(21,-22,6),v(27,-9,4),v(22.6f,3,2),v(25.4f,15,2),v(29,22,2),v(23,25,3)},4.8f,1.1f);if(c.part<12){const Tube&T_=c.part==10?a1:a2;T_(c.p,&at);F side=(c.part==10?1:-1)*c.n.x;if(side>.15f&&c.n.z>-.2f){c.mat=PU;c.dt+=1.2f+(fr(at*15)<.4f?1.2f:-.4f);}}c.dt+=.1f;}
  },{.e=6,.oy=0,.k=.99f});
  puts("");
}
