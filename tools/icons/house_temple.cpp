#include "sdf.h"
// a gable roof with its ridge along x: half length, half depth, eaves at y0, h high; courses of round tiles
static F gable(V q,F wx,F wz,F y0,F h,F th=2){F y=y0+h*(1-fabsf(q.z)/wz);return mx(mx((q.y-y)*.72f,-(q.y-y+th)*.72f),mx(fabsf(q.x)-wx,fabsf(q.z)-wz));}
static F prism(V q,F wx,F wz,F y0,F h){F y=y0+h*(1-fabsf(q.z)/wz);return mx(mx((q.y-y)*.72f,y0-q.y),mx(fabsf(q.x)-wx,fabsf(q.z)-wz));}
static void tiles(Smp&c,V q,F row=3.1f,F col=3){if(c.n.y<.25f){c.dt+=.4f;return;}F k=q.y/row;F u=fr(q.x/col+.5f*(((int)floorf(k))&1)*0);c.dt+=(u<.34f?-1.3f:u>.72f?.7f:.1f);if(fr(k)<.2f)c.dt-=1;c.dt+=(h3(floorf(q.x/col),floorf(k),q.z>0)-.5f)*1.1f;}
static F jar(V p,F s){static const Prof P=Prof({{2.4f,-7},{4.6f,-4},{6,0},{5.2f,4},{2.6f,6.4f},{3.4f,8.2f},{2.4f,8.2f}}).sm();return P(p*(1/s))*s*.9f;}
int main(){
  // house: whitewashed under brown tiles, as tier I has them in the game, a blue door, a porch on posts with its table, a clay oven and a big jar in the yard
  render("_house",GEO{V q=ry(p-v(0,0,-3),-.5f);V m=q-v(-5,0,-3);
    s(box(m-v(0,-9,0),v(20,13,11),.3f),LN,1);s(box(m-v(0,-20,0),v(20.6f,3.6f,11.6f),.5f)+(fbm(p*.5f)-.5f)*.8f,ST,2);
    s(prism(m,19.6f,11,3.8f,9.5f),LN,1);s(gable(m,23,15,3,12.6f,2.4f),RB,3);s(cap(m,v(-23,15.8f,0),v(23,15.8f,0),1.5f),RB,4);
    s(box(m-v(-12,14,-4),v(2.8f,7,2.8f),.4f),LN,5);s(box(m-v(-12,21,-4),v(3.6f,1.2f,3.6f),.3f),RB,6);
    s(box(m-v(1,-13,11),v(4.4f,9,.8f),.2f),BL,7);s(box(m-v(1,-13,10.8f),v(5.6f,10.2f,.7f),.2f),WD,8);
    s(box(m-v(-11.4f,-8,11),v(3.6f,4,.8f),.2f),BP,9);for(int k=0;k<2;k++)s(box(m-v(-11.4f+(k?5.6f:-5.6f),-8,11.4f),v(1.9f,4.4f,.7f),.2f),BL,10);
    V w=q-v(21,0,1);{F y=1.6f-(w.z-0)*.34f;s(mx(mx((w.y-y)*.9f,-(w.y-y+2.2f)*.9f),mx(fabsf(w.x)-8.6f,fabsf(w.z)-13)),RB,12);}
    for(int k=0;k<2;k++)s(rod(w,v(k?6.6f:-3,-22,10.4f),v(k?6.6f:-3,-3,10.4f),1.35f),WD,14);s(box(w-v(6.4f,-14,-1),v(1,8,9)),LN,15);s(box(w-v(1.4f,-15,3),v(5,1,4),.3f),WD,16);s(cap(w,v(1.4f,-15,3),v(1.4f,-22,3),1.2f),WD,16);
    s(box(q-v(4,-24.4f,2),v(29,1.6f,21),1.4f)+(fbm(p*.3f)-.5f)*1.2f,PS,17);
    {V o=q-v(-13,-23,17);s(mx(ell(o,v(8,9.4f,7.4f)),-o.y),TC,18);s(mx(ell(o-v(1.4f,1.6f,6),v(3.4f,4,3)),-9e9f),FI,19);}
    s(jar(q-v(14,-15.6f,18),1.0f),TC,20);
    s(ell(q-v(26,-18.6f,16),v(5,5.6f,5))+(ns(p*.8f)-.5f)*2.4f,LF,21);
  },PNT{V q=ry(c.p-v(0,0,-3),-.5f);V m=q-v(-5,0,-3);if(c.part==3)tiles(c,m);if(c.part==12)tiles(c,v(q.x,q.z*.9f,1));if(c.mat==LN)c.dt+=(fbm(c.p*.25f)-.5f)*1.2f;if(c.part==2)laid(c,m,5);if(c.mat==WD)wood(c,v(0,1,0),.7f);if(c.part==7&&fabsf(m.x-1)<.45f)c.dt-=1.4f;if(c.part==17)grit(c,.6f,1.4f);if(c.part==21)c.dt+=(ns(c.p*1.1f)-.5f)*2.4f;if(c.part==18)c.dt+=(fbm(c.p*.4f)-.5f)*1.4f+.3f;if(c.part==20&&fabsf(fr(q.y/4)-.5f)<.14f)c.mat=BP;},{.e=27,.oy=-.5f,.k=.96f});
  // temple: its painted front, four columns on three steps, a stair up the middle, the god's fire before it
  render("_templ",GEO{V q=ry(p-v(-1,0,-6),-.44f);
    for(int k=0;k<3;k++)s(box(q-v(0,-24.6f+k*2.6f,0),v(23.5f-k*1.7f,1.4f,19-k*1.5f),.25f),TM,1+k);
    s(box(q-v(0,-24,17.4f),v(6,2.6f,5),.2f),TM,5);s(box(q-v(0,-25.4f,20.6f),v(6,1.2f,4.4f),.2f),TM,6);
    for(int k=0;k<4;k++){V c0=q-v(-16.2f+k*10.8f,-7.6f,13);F r=2.75f-.05f*c0.y*.5f;F a=atan2f(c0.z,c0.x);s((mx(len2(c0.x,c0.z)-r+.22f*cosf(a*12),fabsf(c0.y)-9.6f))*.85f,TM,10+k);s(box(c0-v(0,10.3f,0),v(3.9f,1,3.9f),.2f),TM,14+k);s(cone(c0-v(0,8.6f,0),2.3f,3.7f,.9f),TM,14+k);}
    for(int k=1;k<4;k++){V c0=q-v(19,-7.6f,13-k*8.6f);s(mx(len2(c0.x,c0.z)-2.4f,fabsf(c0.y)-9.8f)*.9f,TM,20+k);}
    s(box(q-v(0,-7.6f,-2),v(14,10,10),.2f),LS,25);s(box(q-v(0,-10,8.2f),v(3.8f,7.6f,.6f)),BP,26);
    s(box(q-v(0,5.2f,0),v(20.6f,1.4f,16.4f),.2f),TM,27);s(box(q-v(0,8,0),v(20,1.9f,16),.1f),BL,28);s(box(q-v(0,10.3f,0),v(21.8f,.9f,17.6f),.2f),TM,29);
    V g=v(q.z,q.y,q.x);{F y=11+11.5f*(1-fabsf(q.x)/20.6f);s(mx(mx((q.y-y)*.8f,11-q.y),mx(fabsf(q.x)-20.6f,fabsf(q.z)-15.4f)),BL,30);s(mx(mx((q.y-y-2.4f)*.8f,-(q.y-y-.1f)*.8f),mx(fabsf(q.x)-22.6f,fabsf(q.z)-15.2f)),RF,31);s(mx(mx((q.y-y-2.6f)*.8f,-(q.y-y+.2f)*.8f),mx(fabsf(q.x)-22.8f,fabsf(fabsf(q.z)-16.4f)-1.3f)),TM,32);}
    s(sph(q-v(0,25.6f,17),2.4f),GD,33);s(cap(q,v(0,26,17),v(0,29.6f,17),1.5f,.4f),GD,33);for(int k=0;k<2;k++)s(ell(q-v(k?22:-22,13.4f,17),v(1.7f,2.4f,1.5f)),GD,34);
    s(ell(q-v(0,15.2f,15.8f),v(2.2f,3.6f,1)),SL,36);for(int k=0;k<2;k++)s(ell(q-v(k?6:-6,13.4f,15.8f),v(2.6f,1.8f,1)),SL,36);
    {V o=q-v(17,-23.6f,24);s(box(o,v(4,3.6f,3.4f),.3f),MB,40);s(box(o-v(0,3.8f,0),v(4.8f,.8f,4.2f),.2f),MB,41);s(ell(o-v(0,6.4f,0),v(2.8f,3.4f,2.6f)),FI,42);s(cap(o,v(0,7,0),v(.6f,12,0),1.7f,.3f),FI,42);}
  },PNT{V q=ry(c.p-v(-1,0,-6),-.44f);if(c.part==31){if(c.n.y>.2f){F u=fr(q.z/3);c.dt+=(u<.34f?-1.2f:u>.72f?.7f:.1f)+(h3(floorf(q.z/3),floorf(q.y/2.6f),q.x>0)-.5f);if(fr(q.y/2.6f)<.2f)c.dt-=.9f;}}
    if(c.part==28){F u=fabsf(c.n.z)>fabsf(c.n.x)*1.0f?q.x:q.z;F k=fr(u/5.4f);if(k<.4f){c.mat=BL;c.dt+=fr(u/1.1f)<.3f?-.9f:0;}else{c.mat=TM;c.dt+=.1f;if(k>.62f&&k<.78f)c.mat=LR;}}
    if(c.mat==TM||c.mat==LS)c.dt+=(fbm(c.p*.3f)-.5f)*.9f;if(c.part>=10&&c.part<14)c.dt+=.4f;if(c.mat==FI)c.dt+=.6f;},{.e=22,.ox=0,.oy=1,.k=.92f});
  puts("");
}
