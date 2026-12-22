#include "body.h"
static F mous(V q){F ax=fabsf(q.x);return cap(v(ax,q.y,q.z),v(.7f,-4.5f,11.9f),v(5.4f,-6.6f,9.4f),1.35f,.7f);}
static void skin(Smp&c,F up=.5f){if(c.mat==SN||c.mat==SA)c.dt+=up;}
static F spearhead(V p,V b,V u,F w0=3,F L=15){V q=p-b;F t=dot(q,u);V e=q-u*t;F w=t<4?mix(.9f,w0,cl(t/4)):mix(w0,0,cl((t-4)/(L-4)));return mx(len2(e.x,e.z*2.4f)-w,mx(-t,t-L))*.6f;}
// swept roof with hollow slopes, its corners turned up
static F roof(V q,F wx,F wz,F y0,F h){F ax=fabsf(q.x)/wx,az=fabsf(q.z)/wz;F a=mx(ax,az),b=mn(ax,az);F c=b/mx(a,.01f);F up=3.2f*powf(c,6)*ss(.5f,1,a);F y=y0+h*powf(1-cl(a),1.5f)+up;return mx(mx((q.y-y)*.6f,-(q.y-y+2.2f)*.6f),mx(fabsf(q.x)-wx,fabsf(q.z)-wz));}
static void tiles(Smp&c,V q,F wx,F wz){F k=fabsf(q.x)/wx>fabsf(q.z)/wz?q.z:q.x;c.dt-=1.25f;if(c.n.y>.2f)c.dt+=fr(k/3.4f)<.3f?-1.1f:.35f;}
// layers of rammed earth: every second one paler, a seam between
static void layers(Smp&c,F y0,F st){F t=(c.p.y-y0)/st;bool o=((int)floorf(t))&1;c.mat=o?PS:CL;c.dt+=(o?-.2f:.5f)+(fbm(c.p*.4f)-.5f)*1.6f;if(fr(t)<.16f)c.dt-=1.1f;}
static F basket(V p,F r,F h){F y=cl(p.y/h*.5f+.5f);return mx(len2(p.x,p.z)-mix(r*.78f,r,y),fabsf(p.y)-h)*.85f;}
static void weave(Smp&c,V q){F a=atan2f(q.z,q.x);bool o=((int)floorf(q.y/2.2f))&1;c.dt+=fr(a*2.6f+(o?.5f:0))<.5f?.6f:-.9f;}
static F wheel(V q,F R){ // standing in the xy plane
  F r=len2(q.x,q.y);F d=mx(fabsf(r-R+1.6f)-1.7f,fabsf(q.z)-1.9f);d=mn(d,mx(r-3.4f,fabsf(q.z)-3));for(int i=0;i<4;i++){F a=i*PI/4+.2f;V w=rz(q,a);d=mn(d,mx(mx(fabsf(w.y)-1.1f,fabsf(w.x)-R+1.5f),fabsf(w.z)-1.1f));}return d*.9f;}
int main(){
  // loam: a heap of yellow earth in thick clods, a wooden spade in it
  render("_loam",GEO{F d=ell(p-v(0,-20,0),v(30,30,25))+(fbm(p*.17f)-.5f)*7;d=mx(d,-(p.y+21));s(d*.7f,PS,1);
    for(int i=0;i<8;i++){F a=i*.78f+.4f;s(rock(p-v(cosf(a)*(23+i%2*4),-19+(i%3),sinf(a)*(17+i%2*3)),v(5.6f,4.6f,5),i+3,9),PS,2+i);}
    V b=v(12,4,4),u=norm(v(.52f,1,-.1f));s(rod(p,b,b+u*30,1.7f),WD,20);s(rod(p,b+u*30+v(-5,1.4f,0),b+u*30+v(5,-2.2f,0),1.7f),WD,21);V w=rz(p-b,-.48f);s(box(w-v(0,-5,0),v(6,8,1.3f),1),OW,22);
  },PNT{if(c.mat==PS){Cell e=cells(c.p*.16f);c.dt+=(e.id-.5f)*1.8f-.1f;if(e.b-e.a<.12f)c.dt-=1;}else wood(c,v(.5f,1,0),.8f);},{.e=26,.oy=-1});
  // rammed earth: two great striped blocks and a broken one leaning
  render("_rammed",GEO{V q=ry(p-v(-1,-12,0),.62f);s(box(q,v(21,11,14),.8f)+(fbm(p*.3f)-.5f)*1.2f,PS,1);V w=ry(p-v(1,8.6f,-1),.34f);F d=box(w,v(15,9.4f,11),.8f)+(fbm(p*.3f)-.5f)*1.2f;d=mx(d,dot(w-v(11,6,6),norm(v(1,.9f,.7f))));s(d,PS,2);
    s(rock(p-v(19,-20,17),v(6,4.4f,5),4,9),PS,3);s(rock(p-v(11,-22,22),v(3.6f,2.6f,3),7,9),PS,4);
  },PNT{if(c.n.y<.8f)layers(c,-23,4.6f);else c.dt+=(fbm(c.p*.4f)-.5f)*2-.1f;},{.e=28,.oy=-1});
  // bronze mirror: its face turned to us, a second one behind shows the back with boss and ring
  render("_mirror",GEO{V n=norm(v(-.22f,.3f,1));V a=p-v(-6,-3,8);F t=dot(a,n);F r=len(a-n*t);s(mx(r-22,fabsf(t)-1.4f),BZ,1);s(len2(r-22,t)-2.1f,BZ,2);
    V m=norm(v(.3f,.25f,1));V b=p-v(16,9,-10);F t2=dot(b,m);F r2=len(b-m*t2);s(mx(r2-19,fabsf(t2)-1.2f),GR,3);s(len2(r2-18.4f,t2)-1.9f,BZ,4);s(len2(r2-11,t2-1)-1.1f,BZ,5);s(sph(b-m*1.4f,3.6f),BZ,6);
    s(cap(p,v(-20,-28,16),v(-14,-20,6),1.9f),LR,7);s(cap(p,v(10,-28,16),v(4,-20,6),1.9f),LR,7);s(cap(p,v(-22,-28,17),v(12,-28,17),2.2f),LR,8);
  },PNT{if(c.part==1){V n=norm(v(-.22f,.3f,1));V a=c.p-v(-6,-3,8);F k=a.x*.72f+a.y*.7f;c.mat=GD;c.dt+=-.3f+(fabsf(k-4)<3.4f?1.7f:fabsf(k+4)<1.5f?1.3f:0);}if(c.part==3){V b=c.p-v(16,9,-10);F an=atan2f(b.y,b.x);c.dt+=fr(an*8/(2*PI))<.5f?.9f:-.6f;}},{.e=12});
  // pearls in the open oyster
  render("_pearls",GEO{auto sh=[](V q,F f){F a=atan2f(q.x,q.z+17);F r=1+.035f*sinf(a*22);F o=ell(q,v(26*r,9,20*r)),i=ell(q-v(0,3.4f*f,0),v(23,8.4f,17.4f));return mx(mx(o,-i),-f*(-q.y)*1.f-1.2f)*.75f;};
    V lo=p-v(0,-14,5);s(sh(lo,1),SR,1);{V i=lo;s(mx(ell(i-v(0,-.6f,0),v(23.4f,7.4f,17.8f)),i.y+3.2f),PC,2);}
    V hi=rx(p-v(0,3,-13),1.02f);F ar=len2(hi.x/25,hi.z/20);s(mx(ell(hi,v(26,8,20)),-ell(hi-v(0,3.4f,0),v(23,8,17.4f)))*.75f,SR,3);s(mx(ell(hi-v(0,1,0),v(23.2f,6.6f,17.6f)),hi.y+1.6f)*.8f,PC,4);
    s(sph(p-v(-7,-10,8),6.8f),PM,5);s(sph(p-v(7,-11.4f,5),5.4f),PM,6);s(sph(p-v(4,-12.4f,14.5f),4.2f),PM,7);s(sph(p-v(-15,-13.4f,1),3.4f),PM,8);
  },PNT{if(c.mat==SR){c.dt+=.6f+sinf(len2(c.p.x,c.p.z)*.9f)*.9f;}if(c.mat==PC){c.dt+=-.7f+(ns(c.p*.12f)-.5f)*2;}if(c.mat==PM)c.dt+=.3f;},{.e=24,.oy=0});
  // earth pit: steps cut into the hill like a small theatre, a ladder, full baskets on a carrying pole
  render("_pit",GEO{V q=p-v(0,0,18);F r=len2(q.x,q.z);F h=-24+11*ss(0,1.2f,r-15)+11*ss(0,1.2f,r-24)+11*ss(0,1.2f,r-33);F d=mx((p.y-h)*.5f,mx(ell(v(p.x,0,p.z-2),v(33,30,29)),-(p.y+27)));s(d,PS,1);
    for(int k=0;k<2;k++)s(cap(p,v(9+k*6.4f,-24,10),v(12+k*6.4f,4,-10),1.2f),WD,2);for(int k=1;k<6;k++){F t=k/6.f;s(cap(p,v(9+3*t,-24+28*t,10-20*t),v(15.4f+3*t,-24+28*t,10-20*t),.9f),WD,3);}
    for(int k=0;k<2;k++){V b=p-v(k?6:-20,-19,20);s(basket(b,7,4.8f),SW,5+k);s(mx(ell(b-v(0,4,0),v(6,4.4f,6)),-(b.y-3.4f)),EA,7+k);s(cap(b,v(0,6,0),v(k?-1:1,17,0),.8f),RP,9);}
    s(cap(p,v(-25,-1.6f,20),v(11,-1.6f,20),1.7f),BA,10);
  },PNT{if(c.part==1){if(c.n.y>.6f&&c.p.y>6){c.mat=GS;c.dt+=(ns(c.p*.7f)-.5f)*1.6f;}else if(c.n.y>.6f)c.dt+=.3f+(ns(c.p*.5f)-.5f);else c.dt+=(ns(v(c.p.x*.6f,c.p.y*.14f,c.p.z*.6f))-.5f)*2.4f;}if(c.part==5||c.part==6)weave(c,c.p-v(c.part==6?6:-20,-19,20));if(c.mat==WD)wood(c,v(0,1,0),.6f);},{.e=30,.oy=-2});
  // rammer's yard: striped wall rising between boards and bamboo posts, the rammer standing on it
  render("_yard",GEO{V q=ry(p-v(0,-6,0),.5f);s(box(q-v(0,-5,0),v(27,14,7),.5f),PS,1);
    for(int k=0;k<2;k++){F z=k?9.4f:-9.4f;for(int j=0;j<2;j++)s(box(q-v(4,4.6f+j*7,z),v(24,3.1f,1.4f),.4f),WD,2+j);for(int i=0;i<3;i++)s(rod(q,v(-14+i*17,-19,z*1.33f),v(-14+i*17,20,z*1.33f),1.9f),BA,5+i);}
    for(int i=0;i<3;i++)s(cap(q,v(-14+i*17,16,-12),v(-14+i*17,16,12),1),RP,9);
    s(rod(q,v(3,10,0),v(3,36,0),1.8f),WD,10);s(box(q-v(3,11.5f,0),v(5.4f,4.6f,5.4f),.6f),OW,11);s(rod(q,v(-3,29,0),v(9,29,0),1.4f),WD,12);
  },PNT{if(c.part==1){if(c.n.y<.8f)layers(c,-25,4.4f);else c.dt-=.3f;}if(c.mat==BA){F k=md(c.p.y,9);if(k<.9f)c.dt-=1.6f;}if(c.mat==WD||c.mat==OW)wood(c,c.part<5?v(1,0,-.5f):v(0,1,0),.8f);},{.e=28,.oy=-3,.k=.92f});
  // hall of Shennong: the rotary winnowing fan, grain on top, chaff flying out
  render("_shen",GEO{V q=p-v(7,-1,0);s(cyl(rx(q,PI/2),17,8,.6f),WD,1);s(mx(len2(q.x,q.y)-6,fabsf(q.z-7)-1.5f),CH,2);for(int i=0;i<4;i++){V w=rz(q,i*PI/4+.3f);s(box(w-v(0,0,9),v(14,1.5f,.7f),.2f),LR,3);}s(rod(q,v(0,0,8),v(0,0,14),1.6f),IR,4);s(rod(q,v(0,0,13.6f),v(7,7,13.6f),1.5f),IR,5);s(rod(q,v(7,7,13),v(7,7,18.5f),1.8f),WD,6);
    s(box(p-v(-16,-1,0),v(13,7.5f,7.4f),.5f),WD,7);V h=p-v(-14,13,0);F w=mix(5,12,cl((h.y+6)/12));s(mx(mx(fabsf(h.x)-w,fabsf(h.z)-w*.8f),fabsf(h.y)-6)*.7f,WD,8);s(ell(h-v(0,5,0),v(10.4f,5,8)),WH,9);
    for(int i=0;i<4;i++){F x=i&1?19:-25,z=i&2?6:-6;s(cap(p,v(x,-6,z),v(x*1.06f,-28,z*1.2f),1.8f),WD,10);}
    s(basket(p-v(-10,-24,13),8,4.6f),SW,11);s(ell(p-v(-10,-20,13),v(7,3.8f,7)),WH,12);s(cap(p,v(-12,-9,5),v(-10,-20,12),1.5f),WH,13);
  },PNT{if(c.mat==WD)wood(c,c.part==1?v(1,1,0):v(1,0,0),.9f);if(c.mat==WH)grit(c,.9f,1.6f);if(c.part==11)weave(c,c.p-v(-10,-24,13));},{.e=20,.ox=2,.oy=-1,.k=.94f});
  // jiaodi: a wrestler with a horned cap, bare shoulders, a red sash
  render("_jiao",GEO{HEAD H(face(q),SA,1);H(mous(q),HK,3);s(neck(p)*.9f,SA,4);s(chest(p,1.6f)*.9f,SA,5);
    {F d=ell(q-v(0,4.4f,-1.4f),v(12,12,12.8f));H(smax(d,-(q.y-6.6f),.8f),LK,8);H(mx(ell(q-v(0,4.4f,-1.4f),v(13,13,13.8f)),fabsf(q.y-7)-1.5f),GD,9);}
    static const Tube T1({v(10,10,-1),v(18,13,-1),v(21,21,0),v(17,28,1)},4.2f,.7f);V m=q;m.x=fabsf(q.x);H(T1(m),TM,10);
    s(mx(cap(p,v(16,-16,3),v(-18,-42,11),3.2f),-chest(p,2.8f)-3.6f)*.8f,LR,11);
  },PNT{skin(c,.4f);if(c.part==3)c.dt+=.4f;if(c.part==5){if(fabsf(c.p.x+1)<.8f&&c.p.y<-24)c.dt-=1.2f;}if(c.part==10){V q=hl(c.p);c.dt+=fr(fabsf(q.x)*.3f+q.y*.25f)<.3f?-1:.2f;}},{.e=8,.ox=0,.oy=-2.5f,.sh=.5f,.k=.84f});
  // mirror maker: a crucible pours into a round clay mould
  render("_mould",GEO{V a=p-v(-5,-16,6);s(mx(cyl(a,24,5.4f,1),-cyl(a-v(0,4.4f,0),19,3))*.9f,TC,1);s(cyl(a-v(0,.6f,0),18.6f,2),FI,2);s(tor(a-v(0,2.8f,0),11,1),SL,3);s(sph(a-v(0,2,0),3),SL,4);
    V b=rz(p-v(16,13,-2),.95f);static const Prof P=Prof({{6,-11},{10.6f,-7},{11.6f,2},{10,10},{11.2f,11.6f},{8.4f,11.6f},{8,2}}).sm();s(mx(P(b),-cyl(b-v(0,8,0),8.4f,7))*.8f,CH,5);s(cyl(b-v(0,7,0),8.4f,1.6f),FI,6);
    s(cap(p,v(3.4f,14,-1),v(-1.4f,-14,5),1.9f,1.5f),FI,7);s(cap(p,v(20,18,-2),v(33,30,-8),1.8f),IR,8);s(cap(p,v(24,8,-2),v(35,20,-8),1.8f),IR,8);
  },PNT{if(c.mat==FI)c.dt+=1.2f;if(c.part==1)c.dt+=(fbm(c.p*.4f)-.5f)*1.8f;if(c.part==5)c.dt+=.4f+(fbm(c.p*.4f)-.5f)*1.6f;},{.e=34,.ox=-3,.oy=1,.k=.94f});
  // pearl fishery: a green pavilion on tall legs over the water, a basket hanging from it
  render("_pearlf",GEO{for(int i=0;i<4;i++){F x=i&1?15:-15,z=i&2?11:-11;s(rod(p,v(x*1.1f,-28,z*1.1f),v(x,12,z),1.9f),i<4&&p.y>-9?LR:OW,1);}
    s(box(p-v(0,-9,0),v(20,1.7f,15),.4f),WD,2);s(box(p-v(0,0,-11),v(14,8,1),.2f),LN,3);s(cap(p,v(-15,-2,12),v(15,-2,12),1),LR,4);
    s(roof(p,25,20,9,13),JD,5);s(sph(p-v(0,23,0),2.4f),GD,6);
    F w=p.y+27+sinf(p.x*.35f+p.z*.2f)*.6f;s(mx(w,mx(ell(v(p.x,0,p.z),v(32,9,25)),-(p.y+31)))*.8f,BL,7);
    s(cap(p,v(4,-10,16),v(4,-20,18),.8f),RP,8);s(basket(p-v(4,-21,18),6.4f,4),SW,9);for(int i=0;i<3;i++)s(sph(p-v(1+i*3.2f,-16.4f,18+(i==1)*2),2.3f),PM,10+i);
  },PNT{if(c.mat==JD)tiles(c,c.p,25,20);if(c.mat==WD||c.mat==OW)wood(c,v(1,0,0),.7f);if(c.part==7)c.dt+=fr(c.p.z*.16f+sinf(c.p.x*.2f)*.25f)<.22f?1.3f:0;if(c.part==9)weave(c,c.p-v(4,-21,18));},{.e=24,.oy=-1,.k=.95f});
  // war workshop: a great wheel, an axle through it, mallet and chisel leaning on it
  render("_warw",GEO{V q=ry(p-v(-3,1,-2),-.42f);s(wheel(q*(1/1.3f),20)*1.3f,WD,1);s(mx(len2(q.x,q.y)-5,fabsf(q.z)-5.4f),GD,2);
    V m=rz(p-v(15,-12,15),-.5f);s(rod(m,v(0,-16,0),v(0,14,0),1.9f),WD,3);s(cyl(rz(m-v(0,15,0),PI/2),7,9.5f,.8f),OW,4);s(mx(fabsf(len2(m.y-15,m.z)-7)-.7f,fabsf(fabsf(m.x)-7)-1),IR,5);
    s(rod(p,v(-31,-25,18),v(6,-25,20),2.6f),JD,6);for(int i=0;i<2;i++)s(box(p-v(-10+i*3,-26+i*4,12-i*4),v(20-i*3,1.8f,4),.4f),PS,7+i);
  },PNT{if(c.mat==JD){c.mat=LR;}if(c.part==1)wood(c,v(1,1,0),1);if(c.mat==OW||c.part==3)wood(c,v(0,1,0),.8f);if(c.part>6)wood(c,v(1,0,0),1);},{.e=16,.oy=0,.k=.95f});
  // fort: the gate tower of rammed earth, a green roof, red banners
  render("_fort",GEO{F ax=fabsf(p.x);F w=box(p-v(0,-15,0),v(31,12,8),.3f);F cr=mx(box(p-v(0,-1,0),v(31,4,8),.2f),-(mn(1e9f,fabsf(md(p.x,9)-4.5f)-2.2f)));s(mn(w,mx(cr,-(ax-15))),PS,1);
    F t=box(p-v(0,-9,2),v(16-p.y*.06f,19,11),.4f);t=mx(t,-mn(box(p-v(0,-20,10),v(6.6f,9,8)),cyl(rx(p-v(0,-11,10),PI/2),6.6f,8)));s(t*.9f,PS,2);s(box(p-v(0,-18,5),v(7,12,1)),BP,3);
    s(box(p-v(0,14,2),v(12,5,8),.2f),LN,4);for(int i=0;i<4;i++)s(box(p-v(-11.4f+i*7.6f,14,10.4f),v(1.1f,5,.9f)),LR,5);s(roof(p-v(0,0,2),21,16,17,12),JD,6);s(box(p-v(0,29,2),v(8,1.4f,1.4f),.4f),GD,7);
    for(int k=0;k<2;k++){F x=k?25:-25;s(rod(p,v(x,-6,9),v(x,18,9),1.1f),BA,8);s(box(p-v(x+(k?-3.6f:3.6f),9,9),v(3.4f,8,.7f)),LR,9);}
  },PNT{if(c.mat==PS&&c.n.y<.8f)layers(c,-27,4.2f);if(c.mat==JD)tiles(c,c.p-v(0,0,2),21,16);if(c.part==9&&fabsf(c.p.y-9)<2.4f&&fabsf(fabsf(c.p.x)-21.4f)<1.6f)c.mat=GD;},{.e=18,.oy=-1,.k=.95f});
  // warrior: topknot, red headband, rows of hide plates, the ji beside him
  render("_warr",GEO{HEAD H(face(q),SN,1);H(hair(q,1.6f,8.4f,-3),HK,2);H(ell(q-v(0,17.4f,-3),v(4.6f,5,4.6f)),HK,3);H(mx(ell(q-v(0,4,-1.6f),v(12.8f,12.6f,13.6f)),fabsf(q.y-7.2f+q.z*-.02f)-1.9f),LR,4);H(mous(q),HK,5);H(cap(q,v(0,-11.6f,9),v(0,-17,9.4f),1.9f,.7f),HK,6);
    s(neck(p)*.9f,SN,7);s(chest(p)*.9f,GN,8);{F t=chest(p,1.6f);t=mx(t,fabsf(p.x)-17);s(t*.85f,HD,9);V m=v(fabsf(p.x),p.y,p.z);s(ell(m-v(21,-24,-3),v(8.4f,7.6f,8.6f))*.9f,HD,10);}
    V b=v(-28,9,9);V u=norm(v(.02f,1,-.05f));s(rod(p,b-u*60,b,1.35f),WD,11);s(spearhead(p,b,u,2.8f,16),IR,12);{V w=p-(b-u*2);F t=w.x;F bl=mx(mx(fabsf(w.y+t*.12f)-mix(3,1,cl(t/14)),fabsf(w.z)-1),mx(-t,t-14));s(bl*.8f,IR,13);}s(ell(p-(b-u*7),v(2.6f,4,2.6f)),LR,14);
  },PNT{skin(c,.8f);V q=hl(c.p);if(c.mat==HK)c.dt+=strands(q)*2+.5f;if(c.mat==HD){F y=c.p.y+60;if(fr(y/5)<.2f)c.dt-=1.5f;else if(fr(c.p.x/4.4f+(((int)floorf(y/5))&1)*.5f)<.16f)c.dt-=.9f;if(fr(y/5)>.45f&&fr(y/5)<.65f&&fabsf(fr(c.p.x/4.4f+(((int)floorf(y/5))&1)*.5f)-.5f)<.14f){c.mat=LR;}}if(c.mat==WD)wood(c,v(0,1,0),.8f);},{.e=8,.ox=1.5f,.oy=0,.sh=.5f,.k=.86f});
  // crossbow cart: the great bow seen from the front left, on two spoked wheels
  render("_xbow",GEO{V q=ry(p-v(0,-2,0),.5f);for(int k=0;k<2;k++)s(wheel(ry(q-v(k?15:-15,-14,-2),PI/2)*(1/.72f),17)*.72f,WD,1+k);s(rod(q,v(-15,-14,-2),v(15,-14,-2),1.6f),OW,3);
    s(box(rx(q-v(0,0,0),.06f),v(3.2f,2.8f,27),.6f),WD,4);s(box(q-v(0,-8,-2),v(8,6,9),.6f),WD,5);
    for(int j=0;j<2;j++){F z=22-j*12;V m=v(fabsf(q.x),q.y,q.z);static const Tube B0({v(0,4,22),v(13,5,21),v(24,6,14),v(30,7,8)},2.7f,1.4f),B1({v(0,4,10),v(12,5,9),v(20,6,3),v(25,7,-2)},2.5f,1.4f);s((j?B1:B0)(m),LR,6+j);V e=j?v(25,7,-2):v(30,7,8);s(cap(m,e,v(0,4.4f,-13),.7f),RP,8);}
    s(rod(q,v(0,5.4f,-12),v(0,6.2f,33),1.2f),BA,9);{V b=v(0,6.2f,32);V w=q-b;F t=w.z;s(mx(len2(w.x,w.y*1.6f)-mix(3,0,cl(t/8)),mx(-t,t-8))*.7f,IR,10);}
  },PNT{if(c.mat==WD||c.mat==OW)wood(c,c.part<3?v(0,1,1):v(0,0,1),.8f);if(c.mat==LR&&fr(fabsf(c.p.x)/5)<.24f){c.mat=GD;}},{.e=32,.oy=0,.k=.98f});
  // trebuchet: a tall frame, the long arm with the sling, ropes at its short end
  render("_treb",GEO{V q=ry(p-v(0,-2,0),-.95f);for(int k=0;k<2;k++){F x=k?9:-9;s(cap(q,v(x*1.2f,-24,-15),v(x*.8f,13,0),2),WD,1);s(cap(q,v(x*1.2f,-24,15),v(x*.8f,13,0),2),WD,1);s(cap(q,v(x*1.2f,-24,-19),v(x*1.2f,-24,19),2.2f),OW,2);s(cap(q,v(x*1.05f,-8,-9),v(x*1.05f,-8,9),1.5f),WD,3);}
    s(rod(q,v(-11,13,0),v(11,13,0),2.6f),LR,4);V a=v(0,6,17),b=v(0,32,-34);s(cap(q,a,b,2.6f,1.6f),SW,5);for(int i=0;i<3;i++){V m=a+(b-a)*(.24f+i*.24f);s(mx(len(q-m)-3.4f,fabsf(dot(q-m,norm(b-a)))-1.4f),LR,6);}
    for(int i=0;i<3;i++)s(cap(q,a+v((i-1)*4,0,0),v((i-1)*8,-24,24),.9f),RP,7);s(rod(q,a-v(6,0,0),a+v(6,0,0),1.6f),WD,8);
    s(cap(q,b,b+v(0,-17,-1),.8f),RP,9);s(rock(q-(b+v(0,-21,-1)),v(6.4f,6,6),5,12),ST,10);
    for(int i=0;i<2;i++)s(cap(q,v(-10,-25,i?13:-13),v(10,-25,i?13:-13),1.6f),OW,11);
  },PNT{if(c.mat==WD||c.mat==OW||c.mat==SW)wood(c,v(0,1,.3f),.8f);if(c.mat==ST)stone(c,.8f);},{.e=20,.ox=-6,.oy=1,.k=.93f});
  puts("");
}
