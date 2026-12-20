#include "sdf.h"
static inline void marble(Smp&c,V q,F f=1){F w=q.x*.13f+q.y*.2f-q.z*.1f+(fbm(q*.15f)-.5f)*3*f;F e=fabsf(fr(w*.5f)-.5f);if(e<.05f)c.dt-=1.5f;else if(e<.1f)c.dt-=.6f;}
static F column(V p,F r,F h){F a=atan2f(p.z,p.x),R=len2(p.x,p.z);F sh=mx(R-(r-.05f*(p.y+h))+.35f*fabsf(sinf(a*5)),fabsf(p.y)-h);F cap_=mx(R-r*1.15f-mx(0,p.y-h-.2f)*.9f,fabsf(p.y-h-1)-1.1f);F ab=box(p-v(0,h+3,0),v(r*1.45f,1,r*1.45f),.3f);F bs=cyl(p-v(0,-h-.6f,0),r*1.35f,1,.5f);return mn(mn(sh,cap_),mn(ab,bs));}
int main(){
  // bathhouse: round marble pool, steam, columns behind, a jug and a towel
  render("_bath",GEO{
    V o=p-v(0,-8,4);F r=len2(o.x,o.z);F ring=mx(mx(r-25,fabsf(o.y+9)-5.5f),-mx(r-20.5f,-(o.y+9)));s(ring-.5f,TM,1);s(cyl(o-v(0,-15.5f,0),28.5f,1.8f,.6f),TM,2);
    s(cyl(o-v(0,-6.4f,0),20.7f,1.2f),BL,3);
    for(int i=0;i<4;i++){V c=v(-20.4f+i*13.6f,6.5f,-19);s(column(p-c,3.3f,15.5f),TM,10+i);}
    s(box(p-v(0,27.6f,-19),v(26,2.2f,4.6f),.4f),TM,20);s(box(p-v(0,30.8f,-19),v(27.6f,1.2f,5.4f),.4f),TM,21);
    {V q=p-v(19,-15.5f,24);static Prof j=Prof({{2.6f,-4.5f},{5.2f,0},{5.4f,2.6f},{2.4f,6},{2.2f,8.6f},{3.4f,10}}).sm(4);s(j(q),TC,30);}
    {V q=ry(p-v(-21.5f,-12.6f,20.5f),.35f);s(box(q,v(6.5f,2.4f,4.4f),2)+.25f*sinf(q.x*1.2f),LN,31);s(box(q-v(0,3.4f,0),v(6,1.6f,4),1.4f),LN,32);}
  },PNT{
    if(c.mat==TM&&c.part<10){V o=c.p-v(0,-8,4);F a=atan2f(o.z,o.x);if(c.n.y<.5f&&fr(a*4.2f)<.07f)c.dt-=1.3f;if(c.part==1&&c.n.y>.6f&&fr(a*4.2f)<.06f)c.dt-=1.1f;}
    if(c.part==3){F r=len2(c.p.x,c.p.z-4);F w=sinf(r*1.05f+sinf(atan2f(c.p.z-4,c.p.x)*3)*.8f);c.dt+=.3f+(w>.75f?1.2f:0)-(w<-.8f?.6f:0);}
    if(c.part==20&&c.n.z>.5f&&fr(c.p.x/5.4f+.25f)<.5f&&fabsf(c.p.y-27.6f)<1.3f){c.mat=FB;c.dt-=.3f;}
    if(c.part==30){F y=c.p.y+15.5f;if(y>.6f&&y<2.4f)c.mat=BP,c.dt+=.6f;}
    if(c.part==32&&fabsf(c.p.x+22)<1.2f){c.mat=FB;}
  },{.e=24,.oy=-.6f,.k=.93f});
  // gymnasium: bronze discus against a column stump, jumping weights, an olive wreath
  render("_gym",GEO{
    s(box(ry(p-v(0,-25.5f,2),.35f),v(27,2.4f,17),.6f),TM,1); s(box(ry(p-v(-2,-21,-3),.35f),v(20,2.2f,11),.5f),TM,2);
    s(column(p-v(-15,-4,-7),6.2f,14.5f),TM,3);
    V dn=norm(v(-.18f,.28f,.94f));V q=p-v(7,-1.5f,-1);F t=dot(q,dn);F r=len(q-dn*t);s(mx(r-17.6f,fabsf(t)-mix(2.8f,1.1f,cl(r/17.6f)))-.5f,BZ,4);
    for(int k=0;k<2;k++){V o=ry(p-(k?v(16,-20.5f,20):v(1,-20.5f,23)),k?.5f:-.25f);F d=smin(ell(o-v(-5,0,0),v(4.6f,3.8f,3.6f)),ell(o-v(5,0,0),v(4.6f,3.8f,3.6f)),1);d=smin(d,cap(o,v(-4,1.4f,0),v(4,1.4f,0),2.3f),1.5f);d=smax(d,-cap(o,v(-2.4f,-1.8f,0),v(2.4f,-1.8f,0),1.9f),.8f);s(d,ST,5+k);}
  },PNT{
    if(c.part==4){V dn=norm(v(-.18f,.28f,.94f));V q=c.p-v(7,-1.5f,-1);F t=dot(q,dn);V e=q-dn*t;F r=len(e);if(fabsf(r-14.8f)<.55f||fabsf(r-6.2f)<.5f)c.dt-=1.5f;F a=atan2f(e.y,e.x);if(r>7.5f&&r<13.4f){F u=fr(a*8/(2*PI)*1.f);F w=fabsf(u-.5f);if(w<.1f+.05f*(13-r)*.4f)c.dt-=.9f;}c.dt+=(fbm(c.p*.2f)-.5f)*1.2f;}
    if(c.mat==TM){marble(c,c.p);} if(c.mat==ST)stone(c,.8f,.05f);
  },{.e=20,.oy=.5f,.k=1.0f});
  // dye works: stone vat of purple, cloth hung over a pole above it, shells at its foot
  render("dye_works",GEO{
    F r=len2(p.x,p.z+0);static Prof vt({{20,-28},{23,-14},{23.6f,-10},{20.6f,-10},{19.6f,-15}});s(vt(p),ST,1);s(cyl(p-v(0,-12.6f,0),20.8f,1.2f),PU,2);
    s(rod(p,v(-24,-28,-6),v(-24,25,-6),2.1f),WD,3);s(rod(p,v(24,-28,-6),v(24,25,-6),2.1f),WD,4);s(cap(p,v(-29,22.5f,-4),v(29,23.5f,-4),1.9f),WD,5);
    F w=p.x+2;F zf=-4+1.5f*sinf(w*.62f)*ss(22,4,p.y)+1.4f*ss(12,-12,p.y);F cl_=mx(mx(fabsf(p.z-zf)-.8f,fabsf(w)-14.5f),mx(p.y-25,-(p.y+13)));s(cl_*.55f,LN,6);
    F fo=mx(fabsf(len2(p.y-23.3f,p.z+4)-2.6f)-.7f,mx(fabsf(w)-14.5f,-(p.y-23)));s(fo*.8f,LN,6);
    s(tor(p-v(0,-17.5f,0),22.6f,1),BZ,7);
    for(int i=0;i<3;i++){V o=p-(i==0?v(-21,-26,19):i==1?v(-13,-27,24.5f):v(21,-26.5f,20));o=rz(ry(o,i*1.1f),-.9f+i*.5f);F d=smin(ell(o,v(4.4f,4.8f,4)),cap(o,v(0,-3,0),v(.8f,-10,0),1.7f,.5f),1.2f);d=smin(d,ell(o-v(0,4,0),v(2.6f,3,2.6f)),.6f);s(d*.9f,HD,20+i);for(int j=0;j<3;j++)s(cap(o,v(0,3-j*2.6f,0),v(-6.4f+j*.6f,4.6f-j*2.6f,1),1,.3f),LN,30+i);}
  },PNT{
    if(c.part==1)laid(c,v(atan2f(c.p.x,c.p.z)*21,c.p.y*1.1f,0),6.2f,.13f);
    if(c.part==2){F r=len2(c.p.x-3,c.p.z-5);c.dt+=-.6f+(fabsf(md(r,4.6f)-2.3f)<.55f?1.3f:0);}
    if(c.part==6){F w=c.p.x+2;F h=c.p.y+1.5f*sinf(w*.5f)+1.6f*ns(v(w*.3f,0,3));c.dt+=sinf(w*.62f+1.2f)*.8f;if(h<4){c.mat=PU;c.dt+=-.2f;}else if(h<9&&ns(v(w*.7f,c.p.y*.4f,2))<(9-h)/5){c.mat=PU;c.dt+=.9f;}}
    if(c.mat==WD)wood(c,c.part==5?v(1,0,0):v(0,1,0),1);if(c.mat==HD)c.dt+=.7f;
  },{.e=24,.oy=-2.6f,.k=.93f});
  // copper smelter: clay shaft furnace, copper running out into the mould
  render("_smelt",GEO{
    V o=p-v(-5,0,-6);static Prof K=Prof({{20,-27},{19.6f,-18},{16,-4},{12,8},{10.4f,17},{11.4f,20},{9,20},{8,14}}).sm(5);F d=K(o)+(fbm(p*.16f)-.5f)*1.8f;
    V m=ry(o,.28f);F in=mn(len2(m.x,m.y+16)-6.4f,mx(fabsf(m.x)-6.4f,m.y+16));d=mx(d,-mx(in,-(m.z-6)));s(d*.8f,CL,1);F ar=mn(len2(m.x,m.y+16)-9,mx(fabsf(m.x)-9,m.y+16));s(mx(mx(ar,-in),mx(mx(m.z-22,-(m.z-13)),-(m.y+27))),ST,2);
    s(mx(mx(in-.4f,-(m.y+26.5f)),fabsf(m.z-7)-1),FI,3);for(int i=0;i<4;i++)s(ell(m-v(-3.6f+i*2.4f,-22+(i%2)*2.4f,11+(i*5%3)),v(2.4f,5+(i*3%3)*1.2f,2.2f)),FI,3);
    s(cyl(o-v(0,17,0),8.4f,1),FI,4);
    s(box(ry(p-v(14,-26.5f,17),.28f),v(14,3,8.6f),.7f),ST,5); {V q=ry(p-v(14,-26.5f,17),.28f);s(box(q-v(0,2.6f,0),v(10.5f,1.2f,5.4f),.8f),CU,6);}
    s(cap(p,v(-1.5f,-23.6f,12),v(5.5f,-23,15.5f),2,1.8f),CU,7);
    for(int i=0;i<5;i++){static const F K[5][5]={{-21,-24,15,4.6f,3},{-27,-25,10,4,5},{-15,-25,21,3.6f,7},{-22.5f,-19.5f,12.5f,3.8f,9},{-27,-25.6f,18,2.8f,11}};s(rock(p-v(K[i][0],K[i][1],K[i][2]),v(K[i][3],K[i][3]*.85f,K[i][3]),K[i][4]*13,16,.8f),HD,20+i);}
  },PNT{
    if(c.part==1){V o=c.p-v(-5,0,-6);c.dt+=(fbm(c.p*.2f)-.5f)*2.2f+.2f;F k=ns(c.p*.24f+v(3,3,3));if(fabsf(k-.5f)<.028f)c.dt-=1.5f;if(o.y>13)c.dt-=1.6f*ss(13,19,o.y);F y=md(o.y+27,11);if(y<1.3f)c.dt-=.9f;}
    if(c.part==2)laid(c,c.p,4.6f,.12f);if(c.part==5)stone(c,1,.06f);if(c.part==6||c.part==7){c.dt+=1.5f+(ns(c.p*.5f)-.5f)*1.6f;if(ns(c.p*.35f+v(4,0,0))>.5f){c.mat=FI;c.dt=.9f;}}
    if(c.mat==FI&&c.part<6)c.dt+=c.part==4?.2f:1.4f-mx(0,c.p.y+20)*.2f;if(c.mat==HD){F k=ns(c.p*.27f+v(c.part*1.7f,0,0));if(k>.58f){c.mat=GR;c.dt+=.2f;}else if(k<.36f){c.mat=CU;c.dt+=.8f;}else{c.mat=ST;c.dt-=1.1f;}}
  },{.e=24,.ox=1,.oy=-2.8f,.k=.94f});
  // toolsmith: anvil on its stump, a glowing axe head under the hammer
  render("_toolsm",GEO{
    s(rod(p,v(0,-30,0),v(0,-15,0),18.5f)+.4f*sinf(atan2f(p.z,p.x)*9),BK,1);s(tor(p-v(0,-22.5f,0),18.8f,1.2f),IR,2);
    V q=ry(p-v(1,-4,0),-.32f);F b=box(q-v(1,-9,0),v(13,2.4f,8.4f),1);F wa=box(q-v(1,-2.5f,0),v(6.6f,6,5),1);F tp=box(q-v(3.5f,6.4f,0),v(15,4.4f,7.4f),1);F hn=cap(q,v(-10,7.4f,0),v(-27,9.6f,0),5,.8f);s(smin(smin(smin(b,wa,3),tp,2.6f),hn,1.5f)*.95f,IR,3);
    V w=q-v(4,12,0);F ax=mx(fabsf(w.y)-1.4f,mx(fabsf(w.z)-(3.2f+mx(0,-w.x+1)*.36f),fabsf(w.x+1)-8.6f));s(ax-.5f,FI,4);
    V a=v(15,18,2),e=v(29,37,4);V u=norm(e-a),n=norm(v(-u.y,u.x,0));s(cap(p,a+u*2,e,1.9f,2.2f),WD,5);V l=v(dot(p-a,n),dot(p-a,u),p.z-a.z);s(box(l-v(0,0,0),v(9.4f,4,4.2f),.8f),IR,6);
    s(cap(p,v(27,-29,17),v(16,-11,17),1.2f,1.1f),IR,7);s(cap(p,v(21.5f,-30,19),v(20.5f,-11,15.5f),1.2f,1.1f),IR,8);s(tor(rx(p-v(18,-8.5f,16.5f),PI/2),2.6f,1.1f),IR,8);
  },PNT{
    if(c.part==1){bark(c,v(0,-30,0),v(0,-15,0),18.5f);}
    if(c.part==3){c.dt+=(fbm(c.p*.3f)-.5f)*1.4f-.3f;if(c.n.y>.8f)c.dt+=.7f;} if(c.part==4)c.dt+=-.7f+mx(0,-(ry(c.p-v(1,-4,0),-.32f).x-2)*.2f);
    if(c.part==5)wood(c,v(14,19,2),.9f);if(c.part==6)c.dt-=.3f;
  },{.e=22,.ox=-.5f,.oy=.6f,.k=.92f});
  // tin mine: a windlass over the shaft, a bucket of bright ore
  render("tin_mine",GEO{
    F r=len2(p.x,p.z);F rim=mx(mx(r-21.5f,-(r-13.5f)),fabsf(p.y+22)-5);s(rim-.8f,ST,1);s(cyl(p-v(0,-25,0),14,1),CH,2);s(cyl(p-v(0,-28,0),29,2,1.2f)+(fbm(p*.3f)-.5f)*1.6f,DG,3);
    for(int k=-1;k<2;k+=2){s(cap(p,v(k*21.5f,-28,-7),v(k*18.5f,12,0),2,1.8f),WD,5+k);s(cap(p,v(k*21.5f,-28,9),v(k*18.5f,12,0),2,1.8f),WD,9+k);}
    s(rod(p,v(-25,11.5f,0),v(24,11.5f,0),1.7f),WD,11);s(rod(p,v(-13.5f,11.5f,0),v(13.5f,11.5f,0),5.2f),WD,12);for(int i=0;i<4;i++)s(tor(rz(p-v(-5+i*3.3f,11.5f,0),PI/2),5.6f,1.1f),RP,13);
    s(cap(p,v(24.5f,11.5f,0),v(27,20.5f,2),1.5f),IR,14);s(cap(p,v(27,20.5f,2),v(31,20.5f,2),1.6f),WD,15);
    s(rod(p,v(1,7,5),v(1,-3,5),.8f),RP,16);s(tor(rx(p-v(1,-7,5),PI/2),6,.8f),IR,17);
    static Prof bk({{6.2f,-21},{8.4f,-9},{7,-9},{5.6f,-18}});s(bk(p-v(1,0,5)),WD,18);s(tor(p-v(1,-17.5f,5),7,.8f),IR,19);s(tor(p-v(1,-11.5f,5),8.1f,.8f),IR,19);
    for(int i=0;i<6;i++){F a=i*1.05f;s(rock(p-v(1+(i?cosf(a)*4.2f:0),-8.2f+(i?0:2.4f),5+(i?sinf(a)*4.2f:0)),v(3.4f,2.8f,3.2f),i*5+2,12),TN,20+i);}
    for(int i=0;i<4;i++){static const F K[4][4]={{-21,-25,20,4.6f},{-13.5f,-26,24,3.4f},{20,-25.4f,20,4.2f},{-26,-26,13,3}};s(rock(p-v(K[i][0],K[i][1],K[i][2]),v(K[i][3],K[i][3]*.8f,K[i][3]),i*7+3,13),i%2?TN:ST,30+i);}
  },PNT{
    if(c.part==1)laid(c,v(atan2f(c.p.x,c.p.z)*19,c.p.y*1.1f,len2(c.p.x,c.p.z)*.8f),6,.13f);if(c.part==2)c.dt-=3;
    if(c.part==3)c.dt+=(fbm(c.p*.45f)-.5f)*4;if(c.mat==WD)wood(c,c.part==11||c.part==12?v(1,0,0):v(.1f,1,.1f),1);
    if(c.part==30||c.part==32){F k=ns(c.p*.45f);if(k>.55f){c.mat=TN;c.dt+=.6f;}}if(c.mat==TN)c.dt+=.1f;
  },{.e=22,.ox=-1,.oy=-3.5f,.k=1.02f});
  // bronze foundry: a crucible tipped over its mould
  render("_found",GEO{
    V o=rz(p-v(-9,10,0),-.95f);static Prof K=Prof({{6,-15},{12,-12},{15,-3},{14.4f,8},{12.6f,8},{12.6f,0}}).sm(4);F d=K(o);V l=o-v(13.5f,7.6f,0);d=smax(d,-sph(l-v(2,2.6f,0),4),1);s(d,CL,1);s(cyl(o-v(0,4.4f,0),12.8f,1),FI,2);
    s(tor(o-v(0,-1.5f,0),15.4f,1.5f),IR,3); V hb=v(-9,10,0);
    s(cap(p,v(-9,12,13.5f),v(-33,24,17),1.8f,2),WD,4);s(cap(p,v(-9,12,-13.5f),v(-30,30,-15),1.8f,2),WD,4);
    s(cap(p,v(3.4f,9.5f,0),v(8.5f,7,0),2,1.8f),FI,5);s(cap(p,v(8.5f,7,0),v(11,-12,1.5f),1.8f,1.5f),FI,5);
    V m=ry(p-v(10,-20,3),.5f);s(box(m,v(15.5f,8,11.5f),1),SK,6);s(cyl(m-v(0,8,0),5.4f,1.2f),CL,7);s(cyl(m-v(0,8.8f,0),3.7f,1),FI,8);
    for(int k=-1;k<2;k+=2)s(box(m-v(k*9.5f,0,0),v(1.2f,8.6f,12.1f),.4f),IR,9);
    s(box(ry(p-v(-19,-25.6f,14),.3f),v(8,2.6f,4.4f),1.2f),BZ,10);s(box(ry(p-v(-21,-20.8f,13),.1f),v(7.6f,2.4f,4.2f),1.2f),BZ,11);
  },PNT{
    if(c.part==1)c.dt+=(fbm(c.p*.2f)-.5f)*2-.2f+((rz(c.p-v(-9,10,0),-.95f).y>3)?.9f:0);if(c.part==6){c.dt+=(fbm(c.p*.25f)-.5f)*2.2f;V m=ry(c.p-v(10,-20,3),.5f);if(fabsf(m.x)<.5f&&c.n.y<.6f)c.dt-=1.7f;}
    if(c.mat==FI)c.dt+=.4f+(ns(c.p*.45f)-.5f)*1.6f;if(c.mat==WD)wood(c,v(-24,14,3),.8f);if(c.mat==BZ)c.dt+=(ns(c.p*.4f)-.5f)*1.2f;
  },{.e=22,.ox=1.5f,.oy=-2.5f,.k=.95f});
  // barracks: a round shield before a rack of spears, a red pennon
  render("barracks",GEO{
    s(box(p-v(0,-27.5f,2),v(27,2.6f,10),.8f),WD,1);s(rod(p,v(-24,-26,-3),v(-24,12,-3),1.9f),WD,2);s(rod(p,v(24,-26,-3),v(24,12,-3),1.9f),WD,3);s(rod(p,v(-27,10,-3),v(27,10,-3),1.8f),WD,4);
    static const F S_[4]={-18,-9,9,18};for(int i=0;i<4;i++){V a=v(S_[i],-25,0),b=v(S_[i]*1.06f,17+(i%2)*3,-5);s(cap(p,a,b,1.15f,1.1f),WD,10+i);V u=norm(b-a);V q=p-b;F t=dot(q,u);V e=q-u*t;F w=t<4?mix(.9f,2.9f,cl(t/4)):mix(2.9f,0,cl((t-4)/11));s(mx(len2(e.x/1.f,e.z*2.6f)-w,mx(-t,t-15))*.6f,IR,20+i);}
    V dn=norm(v(-.1f,.12f,.98f));V q=p-v(0,-7.5f,7);F t=dot(q,dn);V e=q-dn*t;F r=len(e);F bow=t-5.5f*(1-(r/17.5f)*(r/17.5f))*cl(1.2f-r/17.5f);s(mx(mx(r-19,bow-1.2f),-(t+1.6f))*.8f,LR,30);s(len2(r-18.2f,t-.6f)-1.7f,BZ,31);
  },PNT{
    if(c.part==30){V dn=norm(v(-.1f,.12f,.98f));V q=c.p-v(0,-7.5f,7);V e=q-dn*dot(q,dn);F x=e.x,y=e.y+1;F l=fabsf(fabsf(x)*.9f+(y-9)*.44f);c.dt-=.2f;if(y<10&&y>-9.5f&&l<1.9f){c.mat=GD;c.dt+=.3f;}F r=len(e);if(fabsf(r-14.8f)<.5f)c.dt-=1.2f;}
    if(c.mat==WD)wood(c,c.part==1||c.part==4?v(1,0,0):v(0,1,0),1);
  },{.e=12,.oy=2.4f,.k=.91f});
  // watchtower: stone tower, wooden gallery, a beacon burning on top
  render("_tower",GEO{
    V q=ry(p-v(0,-3,0),PI/4);F w=12.2f-.085f*(q.y+26);s(mx(mx(fabsf(q.x),fabsf(q.z))-w,fabsf(q.y+7)-19)-.2f,LS,1);s(box(q-v(0,-26.4f,0),v(15.5f,2,15.5f),.6f)+(ns(p*.3f)-.5f)*1,ST,2);
    s(box(q-v(-12.2f,-19,0),v(1.6f,6.4f,4)),WD,3);s(box(q-v(0,-5,11.6f),v(1.5f,3.2f,1)),BP,4);s(box(q-v(-11.4f,-4,0),v(1,3.2f,1.5f)),BP,4);
    s(box(q-v(0,12.6f,0),v(15.6f,1.3f,15.6f),.3f),WD,5);for(int k=0;k<4;k++){F a=k&1?1:-1,b=k&2?1:-1;s(cap(q,v(a*9.6f,5,b*9.6f),v(a*14.4f,12,b*14.4f),1.2f),WD,6);s(rod(q,v(a*14.4f,13,b*14.4f),v(a*14.4f,20.5f,b*14.4f),1.2f),WD,7+k);}
    for(int k=0;k<2;k++){F y=k?16.5f:20;s(rod(q,v(-14.4f,y,14.4f),v(14.4f,y,14.4f),.8f),WD,12);s(rod(q,v(-14.4f,y,-14.4f),v(-14.4f,y,14.4f),.8f),WD,13);s(rod(q,v(14.4f,y,-14.4f),v(14.4f,y,14.4f),.8f),WD,14);s(rod(q,v(-14.4f,y,-14.4f),v(14.4f,y,-14.4f),.8f),WD,15);}
    static Prof br({{2.6f,0},{3,5},{7.6f,9},{8,11.4f},{6,11.4f}});s(br(p-v(0,10.5f,0)),BZ,20);
  },PNT{
    V q=ry(c.p-v(0,-3,0),PI/4);if(c.part==1){F row=floorf(q.y/4.2f);F u=fr((c.n.x<0?q.z:q.x)/8.4f+row*.5f);if(fr(q.y/4.2f)<.16f||u<.09f)c.dt-=1.5f;else c.dt+=(h3(row,floorf((c.n.x<0?q.z:q.x)/8.4f+row*.5f),c.n.x<0?3:8)-.5f)*1.5f;}
    if(c.mat==ST)stone(c,1,.06f);if(c.part==3){if(fr(q.z/2.3f)<.25f)c.dt-=1.3f;}if(c.mat==WD&&c.part!=3)wood(c,v(1,.2f,1),.7f);
  },{.e=24,.oy=3.2f,.k=1.02f});
  puts("");
}
