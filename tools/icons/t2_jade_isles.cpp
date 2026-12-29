#include "sdf.h"
static F hexagon(F x,F y,F r){x=fabsf(x);y=fabsf(y);return mx(x*.866f+y*.5f,y)-r;}
int main(){
  // shrine: red posts under two swept roofs on a stone step
  auto roof=[](V q,F w,F y0,F h){ // square roof, hollow slopes, corners turned up
    F a=mx(fabsf(q.x),fabsf(q.z)),b=mn(fabsf(q.x),fabsf(q.z));F c=b/mx(a,.01f);F up=3.2f*powf(c,6)*ss(w*.45f,w,a);F t=cl(a/w);F y=y0+h*powf(1-t,1.7f)+up;F d=(q.y-y)*.62f;return mx(mx(d,-(q.y-y+1.9f)*.62f),a-w);};
  render("shrine",GEO{
    V q=ry(p-v(0,-2,0),PI/4);
    s(box(q-v(0,-24.5f,0),v(19,2.2f,19),.5f),ST,1);s(box(q-v(0,-21,0),v(16.5f,1.8f,16.5f),.5f),ST,2);
    for(int i=0;i<4;i++)s(rod(q,v(i&1?13:-13,-20,i&2?13:-13),v(i&1?13:-13,-3,i&2?13:-13),1.75f),LR,3+i);
    s(box(q-v(0,-12,0),v(9.5f,8,9.5f),.3f),LN,8); s(box(q-v(0,-13.5f,9.6f),v(3.6f,6.4f,.5f)),BP,9);s(box(q-v(-9.6f,-13.5f,0),v(.5f,6.4f,3.6f)),BP,9);
    s(box(q-v(0,-3.6f,0),v(14.6f,1,14.6f),.2f),LR,10);
    s(roof(q,20.5f,-2.4f,10),JD,11); s(box(q-v(0,8,0),v(7.6f,3.4f,7.6f),.2f),LR,12); s(roof(q,13.6f,10.4f,10.5f),JD,13);
    s(cap(p,v(0,18,0),v(0,25,0),1.7f,.6f),GD,14);s(sph(p-v(0,19.6f,0),2.2f),GD,14);s(sph(p-v(0,23.2f,0),1.5f),GD,14);
    for(int i=0;i<2;i++){V c=i?v(-9.8f,-8.5f,14):v(14,-8.5f,9.8f);V k=q-(i?v(-15.8f,-8.5f,8.5f):v(8.5f,-8.5f,15.8f));s(ell(k,v(2.1f,2.7f,2.1f)),FI,15+i);s(rod(k,v(0,2,0),v(0,5,0),.5f),BK,17);}
  },PNT{
    V q=ry(c.p-v(0,-2,0),PI/4);
    if(c.mat==JD){bool zf=fabsf(q.z)>fabsf(q.x);F u=zf?q.x:q.z;F a=mx(fabsf(q.x),fabsf(q.z));F w=c.part==11?20.5f:13.6f;if(c.n.y>.2f){if(fr(u/2.6f+.5f)<.36f)c.dt-=1.2f;if(w-a<1.2f)c.dt+=1.3f;if(fabsf(fabsf(q.x)-fabsf(q.z))<.8f)c.dt+=1.6f;}else c.dt-=1;c.dt-=.3f;}
    if(c.part==12){if(fr((fabsf(q.x)>fabsf(q.z)?q.z:q.x)/3.2f)<.4f){c.mat=GD;c.dt-=.4f;}} if(c.mat==ST)stone(c,.8f,.05f); if(c.mat==FI)c.dt-=.9f;if(c.mat==LR)c.dt-=.3f;
  },{.e=22,.oy=.5f,.k=1.0f});
  // silkworm house: round trays stacked in a bamboo rack, worms feeding on leaves
  static std::vector<V> LV=[]{std::vector<V> o;for(int i=0;i<26;i++){F a=hs(i*3+1)*2*PI,r=sqrtf(hs(i*7+2))*17;o.push_back(v(cosf(a)*r,0,sinf(a)*r));}return o;}();
  static const F WR[7][4]={{-9,3,.4f,0},{4,9,-.5f,0},{8,-3,1.1f,0},{-3,-7,-.2f,0},{-12,-4,1.3f,0},{-2,13.5f,.1f,0},{13,5,.9f,0}};
  render("silkworm_house",GEO{
    static const F TY[3]={-22,-7.5f,8}; F r=len2(p.x,p.z);
    for(int i=0;i<3;i++){V q=p-v(0,TY[i],0);F rr=23.5f;F d=mx(fabsf(q.y-1.4f)-2.2f,r-rr);d=mx(d,-mx(r-rr+1.8f,-(q.y-.2f)));s(d*.9f,RP,1+i);if(i<2)s(cyl(q-v(0,.8f,0),21.5f,.9f),LG,4+i);}
    s(cyl(p-v(0,8.9f,0),21.5f,.7f),LG,6);
    for(size_t i=0;i<LV.size();i++){V q=p-LV[i]-v(0,10,0);F a=hs(i+50)*6;q=ry(q,a);q=rx(q,(hs(i+9)-.5f)*.7f);s(ell(q,v(2.6f,.7f,5))*.8f,LG,20+i);}
    for(int i=0;i<7;i++){V q=ry(p-v(WR[i][0],12,WR[i][1]),WR[i][2]);F x=cl(q.x,-4.6f,4.6f);V k=q-v(x,.6f*sinf(x*.8f),.7f*sinf(x*.6f));s((len(k)-1.75f-.2f*sinf(q.x*3))*.85f,WO,60+i);}
    for(int i=0;i<4;i++){F a=PI/4+i*PI/2+.28f;V b=v(cosf(a)*24.6f,0,sinf(a)*24.6f);s(rod(p,b+v(0,-30,0),b+v(0,19.5f,0),1.7f),BA,80+i);}
  },PNT{
    if(c.mat==RP){F a=atan2f(c.p.z,c.p.x);c.dt+=fr(a*13+floorf(c.p.y*.6f)*.5f)<.45f?-.8f:.4f;}
    if(c.part>=20&&c.part<60){c.dt+=(hs(c.part*3)-.5f)*1.6f;} if(c.part>=4&&c.part<=6){c.dt-=1.2f;grit(c,1,2);} if(c.mat==WO)c.dt+=.2f;
    if(c.mat==BA){F k=md(c.p.y+30,12)-6;if(fabsf(k)<.6f)c.dt-=2;else if(k>.5f&&k<1.8f)c.dt+=.8f;}
  },{.e=30,.oy=.5f,.k=.98f});
  // silk weaver: loom with a red and gold web on it
  render("_silkloom",GEO{
    V q=ry(p-v(0,-4,0),.62f);
    for(int k=-1;k<2;k+=2){s(box(q-v(0,-5,k*13.5f),v(25,1.5f,1.6f),.4f),WD,2+k);for(int j=-1;j<2;j+=2)s(box(q-v(j*21,-12.5f,k*13.5f),v(1.7f,9.5f,1.7f),.4f),WD,4+j+(k+1)*2);s(box(q-v(5,8,k*13.5f),v(1.6f,14.5f,1.6f),.4f),WD,12+k);}
    s(box(q-v(5,21,0),v(1.8f,1.8f,16.5f),.5f),WD,20);
    s(rod(q,v(-22,-1.4f,-15.5f),v(-22,-1.4f,15.5f),2.1f),WD,21);s(mx(len2(q.x+22,q.y+1.4f)-4.8f,fabsf(q.z)-11.2f),LR,22);
    s(rod(q,v(22,-1.4f,-15.5f),v(22,-1.4f,15.5f),2.1f),WD,23);s(mx(len2(q.x-22,q.y+1.4f)-4,fabsf(q.z)-11.2f),SL,24);
    s(box(q-v(-8.5f,2.6f,0),v(13.5f,.5f,11.2f)),LR,25); s(box(rz(q-v(13,2.4f,0),.0f),v(9,.35f,11.2f)),SL,26);
    for(int j=0;j<2;j++){s(box(q-v(3.5f+j*3.4f,8.4f+j*1.6f,0),v(.7f,7.6f,11.8f)),j?LN:LN,27+j);s(box(q-v(3.5f+j*3.4f,16+j*1.6f,0),v(1.1f,.9f,13),.3f),WD,29+j);s(rod(q,v(3.5f+j*3.4f,16+j*1.6f,0),v(3.5f+j*3.4f,21,0),.5f),RP,31);}
    V sh=q-v(-2.5f,4.6f,7.5f);s(ell(sh,v(1.8f,1.5f,5.6f)),BK,33);
  },PNT{
    V q=ry(c.p-v(0,-4,0),.62f);if(c.mat==WD)wood(c,v(1,.2f,.4f),.8f);
    if(c.part==22||c.part==25){F a=c.part==22?atan2f(q.y+1.4f,q.x+22)*5:q.x,z=q.z;if(fabsf(fabsf(z)-9.6f)<.8f){c.mat=GD;}else{F u=fr(a/7.2f)-.5f,w=fr(z/7.2f+.5f*fr(floorf(a/7.2f)*.5f)*2)-.5f;F d=fabsf(u)+fabsf(w);if(d<.17f||(d>.3f&&d<.4f)){c.mat=GD;c.dt-=.2f;}}c.dt-=.3f;}
    if(c.mat==SL){c.dt+=fr(q.z/1.9f)<.45f?-1.5f:.3f;} if(c.part==27||c.part==28){if(fr(q.z/2.1f)<.5f)c.dt-=2.2f;}
  },{.e=28,.oy=1,.k=1.05f});
  // porcelain kiln: brick bottle kiln, white-blue ware on a board in front
  render("porcelain_kiln",GEO{
    V o=p-v(3,0,-5);F r=len2(o.x,o.z);static Prof K=Prof({{21.5f,-22},{22,-14},{20.5f,-3},{15,8},{8,16.5f},{6,22},{6.6f,28},{5,28},{4.4f,24}}).sm(5);F d=K(o);
    V m=ry(o,-.25f);F in=mn(len2(m.x,m.y+12)-7,mx(fabsf(m.x)-7,m.y+12));F ar=mn(len2(m.x,m.y+12)-9.4f,mx(fabsf(m.x)-9.4f,m.y+12));d=mx(d,-mx(in,-(m.z-8)));s(d*.9f,TC,1);s(mx(mx(ar,-in),mx(mx(m.z-23.4f,-(m.z-14)),-(m.y+22)))*.9f,ST,2);
    s(mx(mx(in-.4f,-(m.y+22)),fabsf(m.z-8)-1),BP,3);for(int i=0;i<4;i++)s(ell(m-v(-3.6f+i*2.5f,-18+(i%2)*2,12+(i*5%3)),v(2.4f,5+(i*3%3)*1.4f,2.2f)),FI,4);s(rod(m,v(-6,-20.6f,17),v(6,-20.6f,13),1.6f),BK,5);
    s(cyl(p-v(3,-24,-5),25,2.2f,.8f),ST,6);
    s(box(ry(p-v(-11,-25.5f,19),.35f),v(14,1.1f,5.6f),.4f),WD,7);
    {V q=p-v(-19,-24.4f,17);static Prof j=Prof({{2.6f,0},{5,5},{5,8.4f},{2.6f,11.6f},{3.4f,13.6f},{2.4f,13.4f}}).sm(4);s(j(q),PC,8);}
    {V q=p-v(-8.6f,-24.4f,20.5f);static Prof j=Prof({{2.2f,0},{2.4f,1},{4.6f,3.4f},{5.6f,7},{4.8f,7},{3.6f,3.6f},{.1f,2.6f}}).sm(4);s(j(q),PC,9);}
  },PNT{
    if(c.part==1){V o=c.p-v(3,0,-5);F a=atan2f(o.x,o.z);F row=floorf(o.y/3);F u=fr(a*6.2f+row*.5f);if(fr(o.y/3)<.17f||u<.1f)c.dt-=1.5f;else c.dt+=(h3(row,floorf(a*6.2f+row*.5f),3)-.5f)*1.5f;if(o.y>19)c.dt-=1.4f*ss(19,27,o.y);c.dt-=.3f;}
    if(c.part==2)laid(c,c.p,4.4f,.12f);if(c.part==6)laid(c,v(atan2f(c.p.x,c.p.z)*26,c.p.y,0),6,.12f);if(c.mat==FI)c.dt+=1.2f-mx(0,c.p.y+18)*.3f;if(c.mat==WD)wood(c,v(1,0,-.35f),.8f);
    if(c.mat==PC){F y=c.p.y+24.4f;F a=c.part==8?atan2f(c.p.x+19,c.p.z-17):atan2f(c.p.x+8.6f,c.p.z-20.5f);if(c.part==8?(y>10&&y<11.2f)||y<1.4f||(y>3.4f&&y<8.4f&&fr(a*1.9f)<.45f&&fabsf(y-5.9f)<2.6f*(1-fabsf(fr(a*1.9f)*4.4f-1))):(y>5.4f&&y<6.4f)||y<1){c.mat=PB;}}
  },{.e=20,.oy=1.5f,.k=1.0f});
  // incense maker: bundles of red sticks spread out to dry
  render("_incmaker",GEO{
    static const F B[3][4]={{-13,0,-4,1.1f},{14,0,-5,1.05f},{0,-6,16,1.08f}};
    for(int b=0;b<3;b++){V o=p-v(B[b][0],-26,B[b][1]+B[b][2]);F k=B[b][3];for(int i=0;i<26;i++){F a=i*2.4f,r=sqrtf((i+.5f)/26.f)*.62f;V d=norm(v(cosf(a)*r,1,sinf(a)*r));F L=41*k;s(cap(o,d*2.f,d*(L*.62f),.85f,.8f),BA,10+b*40);s(cap(o,d*(L*.5f),d*L,1.25f,1.35f),LR,11+b*40+i);}
      s(tor(o-v(0,11*k,0),5.2f*k,1.4f),GD,9-b);}
  },PNT{if(c.mat==LR){c.dt+=.2f+(hs(c.part*7)-.5f)*1.2f;if(c.n.y>.7f)c.dt+=.6f;}if(c.mat==BA)c.mat=WH,c.dt-=.6f;},{.e=24,.oy=2.5f,.k=1.02f});
  // lacquer tree, cut in chevrons, the sap running into a bamboo cup
  render("_lactree",GEO{
    F tw=1.6f*sinf(p.y*.06f);V q=p-v(tw+1,0,0);F a=atan2f(q.x,q.z);F r=len2(q.x,q.z);F R=11.5f+3.4f*ss(-14,-30,p.y)-1.6f*ss(0,28,p.y);F d=r-R-.5f*sinf(a*9+p.y*.08f)-(ns(v(q.x*.5f,p.y*.12f,q.z*.5f))-.5f)*1.4f;
    for(int i=0;i<3;i++){F y=16-i*10.5f;F w=y-fabsf(a)*8;F cut=mx(fabsf(p.y-w-1.5f)-1.3f,fabsf(a)-1.05f);if(cut<0)d+=1.1f;} F gr=mx(fabsf(a)-.075f,mx(p.y-17,-(p.y+14)));if(gr<0)d+=.9f;
    s(mx(d*.7f,mx(p.y-33,-(p.y+28))),BK,1);
    for(int i=0;i<5;i++){F b=i*1.26f+.5f;s(cap(p,v(sinf(b)*10,-24,cosf(b)*10),v(sinf(b)*20,-28.5f,cosf(b)*17),4,1.8f),BK,1);}
    s(cyl(p-v(0,-29.5f,0),29,2,1.4f)+(fbm(p*.3f)-.5f)*1.6f,DG,2);
    s(mx(cyl(p-v(1.5f,-15.5f,13.8f),5.2f,5.2f,.4f),-cyl(p-v(1.5f,-12,13.8f),3.9f,4)),BA,3);s(cyl(p-v(1.5f,-12.4f,13.8f),4,.7f),LR,4); s(cap(p,v(1.6f,-9,12.8f),v(1.5f,-12.5f,13.6f),.95f),LR,5);
    s(cap(p,v(9,15,2),v(25,28,0),3,1.4f),BK,6); s(cap(p,v(-8,20,2),v(-22,31,0),2.8f,1.3f),BK,7);
  },PNT{
    if(c.part==1&&c.p.y>-15){F tw=1.6f*sinf(c.p.y*.06f);V q=c.p-v(tw+1,0,0);F a=atan2f(q.x,q.z);c.dt+=.5f;for(int i=0;i<3;i++){F y=16-i*10.5f;F w=y-fabsf(a)*8;if(fabsf(a)<1.05f){F k=c.p.y-w-1.5f;if(fabsf(k)<1.3f){c.mat=EN;c.dt-=.3f;if(k<-.1f){c.mat=LR;c.dt-=.4f;}}}}if(fabsf(a)<.075f&&c.p.y<17&&c.p.y>-14){c.mat=LR;c.dt-=.2f;}}
    if(c.part==2){c.dt+=(fbm(c.p*.45f)-.5f)*4;} if(c.part==3){F k=c.p.y+15.5f;if(fabsf(k)<.6f)c.dt-=1.8f;}
  },{.e=16,.oy=1,.k=1.0f});
  // lacquer workshop: a bowl half painted with gold on the bench, pots and a brush
  render("lacquer_workshop",GEO{
    V q=ry(p-v(0,-16,0),.5f);s(box(q,v(27.5f,1.9f,16),.6f),WD,1);for(int i=0;i<4;i++)s(box(q-v(i&1?23:-23,-7.5f,i&2?12.5f:-12.5f),v(1.9f,6,1.9f),.4f),WD,2+i);
    static Prof bw=Prof({{7,-14},{7.4f,-11.6f},{6,-11},{13,-7},{18.4f,1},{19.6f,9},{18.2f,9},{16.4f,1},{10,-6},{.1f,-8.6f}}).sm(5);V b=p-v(-6,0,-2);s(bw(b),LR,10);
    {V o=p-v(17.5f,-14,9);s(mx(cyl(o-v(0,4,0),5.4f,4.4f,.8f),-cyl(o-v(0,8,0),4.2f,2.6f)),LK,11);s(cyl(o-v(0,6.6f,0),4.3f,.6f),GD,12);}
    {V o=p-v(8,-14,16);s(mx(cyl(o-v(0,3,0),4.4f,3.4f,.7f),-cyl(o-v(0,6,0),3.3f,1.8f)),LN,13);s(cyl(o-v(0,5,0),3.4f,.5f),LR,14);}
    V a=v(17,-7,9),e=v(25,22,-2);V u=norm(e-a);s(cap(p,a+u*5,e,1.2f,.9f),BA,15);s(cap(p,a+u*3,a+u*7,1.7f,1.4f),GD,16);s(cap(p,a-u*1,a+u*3.5f,.8f,1.6f),BK,17);
  },PNT{
    if(c.mat==WD)wood(c,v(cosf(.5f),0,sinf(.5f)),1.1f);
    if(c.part==10){V b=c.p-v(-6,0,-2);F a=atan2f(b.x,b.z),y=b.y,r=len2(b.x,b.z);bool in=c.n.y>.15f&&y>-9&&(b.x*c.n.x+b.z*c.n.z)<.2f&&r<18.3f;if(in){c.mat=LK;c.dt-=1.7f;}else{c.dt-=.4f;auto gold=[&](F k){c.mat=GD;c.dt+=k;};if(y>6&&y<7.4f)gold(.3f);else if(y<-12)gold(-.3f);else if(a<.55f&&y>-7&&y<5.4f){F x=a*17+30;F w=2.4f*sinf(x*.55f);for(int k=0;k<3;k++){F yy=y+5-k*3.8f-w*.5f;if(fabsf(yy)<.62f)gold(.2f);}
       F cx=fr(x/11.4f)-.5f,cy=(y-3.2f)/11.4f;if(len2(cx,cy)<.13f)gold(.6f);}}}
  },{.e=27,.oy=1,.k=1.0f});
  // jade carver: a jade tortoise on its stand, chisel and mallet
  render("jade_carver",GEO{
    V q=ry(p-v(-2,-2,0),-.45f);F sh=ell(q-v(0,0,0),v(17.5f,13.5f,14.5f));sh=mx(sh,-(q.y+3));{F x=q.x,z=q.z;Cell e=cells(v(x*.13f+.5f,q.y*.1f,z*.13f+.5f));sh+=e.b-e.a<.13f?.9f:0;}
    s(sh*.75f,JD,1);s(tor(v(q.x*.84f,q.y+3,q.z),14.6f,2)*.85f,JD,2);
    s(smin(cap(q,v(-15,-3,0),v(-22.5f,3,0),4.2f,3.6f),ell(q-v(-24.5f,4.4f,0),v(5.4f,4.2f,4)),2),JD,3); s(cap(q,v(17,-4,0),v(22.5f,-3,0),2,.6f),JD,4);
    for(int i=0;i<4;i++){V o=v(i&1?10.5f:-10.5f,-5.5f,i&2?13.5f:-13.5f);s(ell(ry(q-o,(i&1?-.6f:.6f)*(i&2?1:-1)),v(6,3,4)),JD,5+i);}
    s(sph(q-v(-27,6.2f,2.8f),1),BP,10);s(sph(q-v(-27,6.2f,-2.8f),1),BP,10);
    s(cyl(p-v(-2,-13,0),26,2.2f,.9f),WD,11);s(cyl(p-v(-2,-17.4f,0),22,2.4f,.6f),LK,12);
    V a=v(13,-16,23),b=v(27,-2,10);V u=norm(b-a);s(cap(p,a,a+u*13,.9f,1.6f),IR,13);s(cap(p,a+u*12,a+u*23,2.1f,2.3f),WD,14);
    s(rock(p-v(-21,-21,21),v(4,2.8f,3.4f),5,9),JD,15);s(rock(p-v(-13,-22,25),v(2.6f,1.9f,2.2f),8,9),JD,16);
  },PNT{
    if(c.mat==JD){V q=ry(c.p-v(-2,-2,0),-.45f);c.dt+=(fbm(c.p*.1f)-.5f)*2-.1f;if(c.part==1){Cell e=cells(v(q.x*.13f+.5f,q.y*.1f,q.z*.13f+.5f));if(e.b-e.a<.13f)c.dt-=1.7f;}if(c.part==2&&fr(atan2f(q.z,q.x)*3.2f)<.18f)c.dt-=1.4f;}
    if(c.mat==WD)wood(c,v(1,0,0),.9f);if(c.mat==LK)c.dt+=.5f;
  },{.e=26,.oy=-1.5f,.k=1.06f});
  // house of the Jade isles: clay walls in a dark timber frame under a deep roof of thatch, as tier I has them in the game
  render("jadehouse",GEO{
    V q=ry(p-v(0,-3,0),PI/4);auto roof=[](V q,F wx,F wz,F y0,F h){F ax=fabsf(q.x)/wx,az=fabsf(q.z)/wz;F a=mx(ax,az),b=mn(ax,az);F c=b/mx(a,.01f);F up=3.4f*powf(c,6)*ss(.5f,1,a);F y=y0+h*powf(1-cl(a),1.6f)+up;return mx(mx((q.y-y)*.62f,-(q.y-y+2)*.62f),mx(fabsf(q.x)-wx,fabsf(q.z)-wz));};
    s(box(q-v(0,-23.5f,0),v(20.5f,1.8f,20.5f),.8f)+(ns(p*.3f)-.5f)*.8f,ST,1);
    s(box(q-v(-1,-12.5f,-1),v(14,9.5f,14),.2f),LN,2);
    for(int i=0;i<3;i++){F x=-14+i*13.2f;s(box(q-v(x-.3f,-12.5f,13.1f),v(1.2f,9.6f,.9f)),WD,3);s(box(q-v(-15.1f,-12.5f,x-.3f),v(.9f,9.6f,1.2f)),WD,3);}
    s(box(q-v(-1,-4.4f,13.2f),v(14.4f,1.1f,.9f)),WD,4);s(box(q-v(-15.2f,-4.4f,-1),v(.9f,1.1f,14.4f)),WD,4);
    s(box(q-v(-15.4f,-15.4f,5.6f),v(.7f,6.6f,4.2f)),WD,5); s(box(q-v(5.6f,-11.6f,13.5f),v(3.9f,3.6f,.6f)),WD,6); s(box(q-v(-15.4f,-11.6f,-7.4f),v(.6f,3.6f,3.6f)),WD,7);
    {V r=q-v(-1,0,-1);F az=fabsf(r.z)/18.f,ax=fabsf(r.x)/19.f;F y=1.f+18*(1-mx(az,ax*1.15f-.15f))-1.6f*ss(.8f,1,mx(az,ax));F d=mx((r.y-y)*.6f,mx(-(r.y-y+4.2f)*.6f,mx(fabsf(r.x)-19,fabsf(r.z)-18.f)));s(d+(fbm(p*.5f)-.5f)*1.3f,SW,8);s(cap(r,v(-6,18.8f,0),v(6,18.8f,0),2.3f)+(ns(p*.6f)-.5f)*.8f,SW,10);for(int k=-1;k<2;k++)s(cap(r,v(k*5.f,19.8f,-3),v(k*5.f,19.8f,3),.9f),BK,11);}
    {V k=q-v(-17.6f,-8.2f,13.4f);s(ell(k,v(2.3f,2.9f,2.3f)),LR,12);s(cyl(k-v(0,-3,0),1.1f,.5f),GD,13);s(cyl(k-v(0,3,0),1.1f,.5f),GD,13);}
  },PNT{
    V q=ry(c.p-v(0,-3,0),PI/4);
    if(c.mat==SW){V r=q-v(-1,0,-1);bool zf=fabsf(r.z)/20.5f>fabsf(r.x)/22.f;F uu=zf?r.x:r.z;c.dt+=(ns(v(uu*1.5f,r.y*.16f,zf?1:9))-.5f)*2.6f;if(fr(r.y/5.6f)<.16f)c.dt-=1;if(c.part==10)c.dt+=.5f;}
    if(c.mat==SR){V r=q-v(-1,0,-1);F ax=fabsf(r.x),az=fabsf(r.z);bool zf=az>ax;F u=zf?r.x:r.z;F w=c.part==8?21.5f:11;if(c.n.y>.2f){c.dt+=.3f;if(fr(u/2.7f+.5f)<.38f)c.dt-=1.1f;if(w-mx(ax,az)<1.3f)c.dt+=.9f;if(fabsf(ax-az)<.8f)c.dt+=1.2f;}else c.dt-=.8f;}
    if(c.mat==ST)laid(c,c.p,6.5f,.12f); if(c.mat==LR)c.dt-=.2f; if(c.part==2)c.dt+=(fbm(c.p*.2f)-.5f)*1.2f;
    if(c.part==5){if(fr(q.z/2.1f)<.25f)c.dt-=1.4f;} if(c.part==6||c.part==7){F u=c.part==6?q.x:q.z;F a=fr(u/2.5f+.3f),b=fr(q.y/2.5f+.1f);if(a>.36f&&b>.36f){c.mat=PM;c.dt+=.2f;}}
  },{.e=24,.oy=-.5f,.k=1.02f});
  puts("");
}
