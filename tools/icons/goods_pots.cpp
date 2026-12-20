#include "sdf.h"
int main(){
  // black-figure amphora, a small cup beside it
  static Prof AM=Prof({{6.5f,-27},{7.5f,-26},{7,-24.5f},{4.2f,-23},{8,-19},{14,-11},{18,-2},{18.3f,5},{15,12},{8.5f,16.5f},{6.6f,19},{6.2f,25},{8.8f,28.5f},{9.4f,30},{8.8f,31},{6,30.6f}}).sm(5);
  render("pottery",GEO{
    V o=p-v(-8,0,0);s(AM(o),TC,1);
    static Tube L({v(-6.5f,26,0),v(-12.5f,27.5f,0),v(-16,22,0),v(-15.5f,11,0)},2,1.8f),Rr({v(6.5f,26,0),v(12.5f,27.5f,0),v(16,22,0),v(15.5f,11,0)},2,1.8f);s(L(o),TC,2);s(Rr(o),TC,3);
    V c=p-v(18,-27,16);static Prof ky=Prof({{5,0},{5.4f,1.2f},{1.8f,2.6f},{1.7f,5.6f},{6,7.2f},{10.4f,11.4f},{11.2f,14},{10,14},{9,11.6f},{4,8.6f},{.1f,8.2f}}).sm(4);s(ky(c),TC,4);
    static Tube h1({v(-9.8f,10.6f,0),v(-14.5f,12.6f,0),v(-14,15.5f,0),v(-10.4f,13.4f,0)},1.2f,1.1f),h2({v(9.8f,10.6f,0),v(14.5f,12.6f,0),v(14,15.5f,0),v(10.4f,13.4f,0)},1.2f,1.1f);s(h1(c),TC,5);s(h2(c),TC,6);
  },PNT{
    if(c.part==1){V o=c.p-v(-8,0,0);F y=o.y,a=atan2f(o.x,o.z);
      bool k=y>27.6f||(y>12.4f&&y<14)||(y>17.6f&&y<18.8f)||(y<-13&&y>-15)||y<-23.5f||(y>-6.5f&&y<-5);
      if(y>14&&y<17.6f)k=fr(a*3.4f)<.45f;if(y>20&&y<26.5f)k=fabsf(fr(a*2.1f+.5f)-.5f)*1.6f+fabsf(y-23.2f)*.16f<.42f; if(y<-15&&y>-22)k=fr(a*18/PI/2+.25f)<.5f; if(y<-6.5f&&y>-13)k=fr(a*5.5f+(y+13)*.15f)<.36f;
      if(k)c.mat=BP,c.dt+=.3f;else c.dt-=.25f;}
    if(c.part==4){V o=c.p-v(18,-27,16);F y=o.y;if(y<2.4f||(y>6.4f&&y<7.6f)||(y>12.4f)||(len2(o.x,o.z)<9.6f&&y>8.4f&&c.n.y>.2f))c.mat=BP,c.dt+=.6f;}
  },{.e=13,.oy=.8f,.k=.98f});
  // wine jar with its ivy, a black cup filled to the brim
  static Prof WJ=Prof({{1.6f,-31},{3.2f,-29},{4,-25},{9,-16},{13.6f,-6},{14.8f,2},{13.4f,8.5f},{8,13.5f},{5.2f,17},{4.8f,24},{6.6f,26.4f},{7,28.4f},{5,29},{4.4f,27}}).sm(5);
  render("wine",GEO{
    V o=rz(p-v(-10,0,-6),.1f);s(WJ(o)+.12f*sinf(o.y*1.3f),SK,1); static Tube L({v(-4.8f,23,0),v(-11,24.5f,0),v(-13.4f,18,0),v(-12.2f,9,0)},2,1.8f),Rr({v(4.8f,23,0),v(11,24.5f,0),v(13.4f,18,0),v(12.2f,9,0)},2,1.8f);s(L(o),SK,2);s(Rr(o),SK,3);
    s(cyl(o-v(0,29,0),5,1.6f,.8f),WN,7);
    V c=p-v(11,-28,15);static Prof ky=Prof({{7,0},{7.6f,1.6f},{2.4f,3.4f},{2.3f,7},{8.5f,9.4f},{15.4f,14.6f},{16.8f,18.4f},{15.4f,18.6f},{14,16},{.1f,15.6f}}).sm(4);s(ky(c),TC,4); s(cyl(c-v(0,16.4f,0),14.6f,.7f),WN,5);
    static Tube h1({v(-14.8f,13.6f,0),v(-21,16,0),v(-20.5f,20,0),v(-15.6f,17.4f,0)},1.5f,1.4f),h2({v(14.8f,13.6f,0),v(21,16,0),v(20.5f,20,0),v(15.6f,17.4f,0)},1.5f,1.4f);s(h1(c),TC,6);s(h2(c),TC,8);
  },PNT{
    if(c.part==1){V o=rz(c.p-v(-10,0,-6),.1f);if(o.y>6&&o.y<8){c.mat=WN;c.dt-=.2f;}if(o.y>-12&&o.y<-10.4f){c.mat=WN;c.dt-=.2f;}c.dt+=(fbm(c.p*.2f)-.5f)*1.4f;}
    if(c.part==4){V o=c.p-v(11,-28,15);if(o.y<1.8f||(o.y>7.6f&&o.y<9.2f)||(o.y>15.6f&&o.y<17)||(o.y>11&&o.y<13.8f&&fr(atan2f(o.x,o.z)*4)<.5f)){c.mat=BP;c.dt+=.6f;}}
    if(c.part==5){V o=c.p-v(11,-28,15);c.dt-=1.7f;F r=len2(o.x-3,o.z+3);if(fabsf(r-7)<.8f)c.dt+=1;if(o.x<-6&&fabsf(o.z+o.x*.2f+2)<1.2f)c.dt+=1.6f;}
  },{.e=24,.oy=-1.2f,.k=1.0f});
  // oil: a white jug with an olive sprig, pouring gold into a dish
  static Prof JG=Prof({{6.4f,-20},{7.2f,-18.6f},{6.4f,-17},{11,-12},{13.6f,-5},{12.8f,2},{8,7.6f},{5,10.6f},{4.8f,15},{6.8f,18},{6.2f,18.8f},{4.4f,16}}).sm(5);
  render("oil",GEO{
    V o=rz(p-v(-9,9,-2),-.62f);F d=JG(o);{V l=o-v(6.6f,18.4f,0);d=smin(d,cap(l,v(-3,-1.4f,0),v(2,.8f,0),2.2f,1.2f),1.5f);}d=smax(d,-cap(o,v(0,14,0),v(7.5f,20,0),2.6f,1.6f),.6f);s(d,LN,1); static Tube h({v(-5,16,0),v(-11.5f,17,0),v(-15,10,0),v(-12.4f,1,0)},2,1.9f);s(h(o),LN,2);
    s(cap(p,v(10.8f,21.6f,-2),v(14,19,0),1.5f),OI,3);s(cap(p,v(14,19,0),v(15.2f,-14,3),1.7f,1.5f),OI,3);
    V c=p-v(14,-26,4);static Prof ds=Prof({{6,0},{7,1.6f},{13,5},{17.4f,10.4f},{16.4f,11.6f},{14.6f,9.4f},{.1f,8.4f}}).sm(4);s(ds(c),TC,4);s(cyl(c-v(0,9.4f,0),14.8f,.8f),OI,5); s(tor(c-v(1.2f,9.9f,0),3.6f,.8f),OI,5);
  },PNT{
    if(c.part==1){V o=rz(c.p-v(-9,9,-2),-.62f);F y=o.y;if((y>5.6f&&y<7)||(y>-13&&y<-11.6f)||(y>-16&&y<-15)){c.mat=BP;c.dt+=.3f;}}
    if(c.part==2)c.dt-=.4f;if(c.part==4){V o=c.p-v(14,-26,4);if(o.y>7.5f&&o.y<9.6f&&c.n.y<.5f){c.mat=BP;c.dt+=.5f;}}
    if(c.mat==OI)c.dt+=.2f;
  },{.e=22,.oy=.5f,.k=1.0f});
  // blue-and-white vase and a cup
  static Prof VS=Prof({{9.4f,-29},{10.2f,-27.6f},{9.4f,-24},{11.5f,-15},{17,-3},{18.6f,6},{16,13.5f},{9,18},{5.6f,21},{5.4f,25},{7.8f,28.4f},{7.4f,29.4f},{5,28.6f}}).sm(5);
  render("ceramics",GEO{
    V o=p-v(-7,0,-2);s(VS(o),PC,1); V c=p-v(17.5f,-29,17);static Prof cp=Prof({{4.4f,0},{4.6f,1.6f},{8,4.6f},{9.6f,10},{10,13},{8.8f,13},{7.6f,8},{.1f,6}}).sm(4);s(cp(c),PC,2);
  },PNT{
    auto blue=[&](F k=0){c.mat=PB;c.dt=c.dt-.3f+k;};
    if(c.part==1){V o=c.p-v(-7,0,-2);F y=o.y,a=atan2f(o.x,o.z);
      if((y>14&&y<15.2f)||(y>-19.4f&&y<-18.2f)||(y>22.6f&&y<23.8f)||y<-26.6f)blue();
      else if(y>15.2f&&y<19.6f){if(fr(a*2.6f)<.5f&&y<15.6f+3.6f*(1-fabsf(fr(a*2.6f)*4-1)))blue();}
      else if(y<-19.4f&&y>-25.4f){F u=fr(a*2.4f)-.5f;if(fabsf(fabsf(u)-.34f*(1-(y+25.4f)/7.5f)-.03f)<.06f)blue(.5f);}
      else if(y>-18&&y<14){F x=a*17.5f;for(int k=-1;k<2;k+=2){F y2=y+1-k*10.6f-sinf(x*.36f+k)*1.5f;if(fabsf(y2)<.7f)blue(.4f);else if(k*y2<0&&fabsf(y2)<3&&fabsf(fr(x*.17f+(k>0?.2f:.6f))-.5f)<.14f*(1-fabsf(y2)/3.4f)*2)blue(1);}}}
    if(c.part==2){V o=c.p-v(17.5f,-29,17);F y=o.y,a=atan2f(o.x,o.z);bool in=len2(o.x,o.z)<9&&y>6&&c.n.y>0&&y<12.6f&&(o.x*c.n.x+o.z*c.n.z)<0;if(!in&&((y>10.6f&&y<12)||y<2.4f))blue();else if(!in&&y>4&&y<9.6f&&fr(a*2.2f+.2f)<.45f&&fabsf(y-6.8f)<2.4f*(1-fabsf(fr(a*2.2f+.2f)*4.4f-1)))blue(.4f);}
  },{.e=13,.oy=.5f,.k=1.0f});
  // red lacquer in its tub, the brush laid across
  render("lacquer",GEO{
    static Prof tb({{19,-22},{22.6f,4},{20.2f,4},{17.5f,-18}});s(tb(p),WD,1);s(tor(p-v(0,-15,0),20.4f,1.3f),BA,2);s(tor(p-v(0,-4,0),21.8f,1.3f),BA,2);s(cyl(p-v(0,.2f,0),20.4f,1),LR,3);
    V a=v(3,3.4f,6),b=v(24,31,-12);V u=norm(b-a);s(cap(p,a+u*9,b,2.1f,1.5f),WD,4);s(cap(p,a+u*7.5f,a+u*13,3,2.6f),IR,5);s(smin(cap(p,a-u*1,a+u*8,1.6f,3),sph(p-a,2),1),LR,6); 
    s(smin(cap(p,v(-9,4,20.4f),v(-9,-9,22.2f),1.6f,1.5f),sph(p-v(-9,-10,22),2.2f),1),LR,7);s(cap(p,v(-4,4,21.6f),v(-4,-3,22.8f),1.4f,1.5f),LR,7);
    s(cap(p,v(-15,3.6f,13.5f),v(-3,4.4f,21.5f),1.5f),LR,7);
  },PNT{
    if(c.part==1){F a=atan2f(c.p.z,c.p.x);F k=fr(a/(2*PI)*20);if(k<.14f)c.dt-=1.8f;c.dt+=(hs(floorf(a/(2*PI)*20)+40)-.5f)*1.4f;wood(c,v(0,1,0),.5f);}
    if(c.mat==BA){c.dt+=-.5f+(fr(atan2f(c.p.z,c.p.x)*5)<.2f?-1.2f:0);}
    if(c.part==3){F r=len2(c.p.x-3,c.p.z-6);c.dt+=-1.1f+(fabsf(md(r,5)-2.5f)<.7f&&r<13?.9f:0);} if(c.part==4)wood(c,v(.6f,.8f,-.4f),.7f); if(c.part==6||c.part==7)c.dt-=.5f;
  },{.e=30,.oy=2.5f,.k=1.02f});
  // a red lacquer box with a gold flower on the lid, a black bowl of the same work
  render("lacquerware",GEO{
    s(cyl(p-v(0,-9.5f,0),24,9.5f,3),LR,1);s(cyl(p-v(0,-18.6f,0),21,2,.6f),LK,2); s(mx(ell(p-v(0,-.5f,0),v(25.2f,10.5f,25.2f)),-(p.y+.5f)),LR,3);s(cyl(p-v(0,-.6f,0),25.2f,2,.8f),LR,3);
  },PNT{
    F a=atan2f(c.p.z,c.p.x),r=len2(c.p.x,c.p.z);auto gold=[&](F k=0){c.mat=GD;c.dt+=k-.3f;};
    if(c.part==3){if(c.p.y<1.2f){if(fabsf(c.p.y+.6f)<.7f)gold(.3f);}else{F t=a-.3f;F pe=13.2f+3.6f*fabsf(cosf(t*4));if(r<pe&&r>pe-1.7f)gold(.6f);else if(r<pe-1.7f&&r>5.2f&&fabsf(sinf(t*4))<.13f+.02f*r*.2f)gold(0);else if(r<4.4f){gold(.6f);if(h3(c.p.x,0,c.p.z)<.3f)c.dt-=1;}else if(r>19.6f&&r<21)gold(0);}}
    if(c.mat==LR)c.dt-=.7f;
    if(c.part==1){F y=c.p.y;if(y<-16.2f)gold(0);else if(y<-5.2f){F u=fr(a*4.2f/PI*2+.1f);F w=-10.6f+2.6f*sinf(a*16);if(fabsf(y-w)<.85f)gold(.3f);}}
  },{.e=30,.oy=-4,.k=1.1f});
  puts("");
}
