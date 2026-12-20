#include "sdf.h"
int main(){
  render("mill",GEO{
    s(cyl(p-v(0,-13,0),28.5f,2,1),OW,5);
    s(cyl(p-v(0,-5.5f,0),23,5.8f,1.2f),ST,1);
    {V q=p-v(0,9,0);F r=len2(q.x,q.z);F d=cone(q,21.5f,19,7.5f)-.6f;d=mx(d,-(r-6.5f-mx(0,q.y-5)*.9f));s(d,ST,2);}
    s(ell(p-v(0,14.5f,0),v(8,6,8)),WH,3);
    F a=atan2f(p.z,p.x);s(tor(p-v(0,.9f,0),21.6f,1.3f+.5f*sinf(a*5)*sinf(a*3+1)),FL,4);
    s(ell(p-v(-13,-10.3f,20.5f),v(9,3.4f,5.5f)),FL,4); s(ell(p-v(11,-10.6f,22),v(11,3,5)),FL,4);s(ell(p-v(0,-10.6f,24),v(8,1.8f,3)),FL,4);
    s(cyl(p-v(13,17,-1),3.2f,1.2f,.4f),IR,7);s(rod(p,v(13,15,-1),v(13.5f,35,-1),2.4f),WD,6);s(sph(p-v(13.5f,35.5f,-1),3.1f),WD,6);
  },PNT{
    if(c.mat==ST){F a=atan2f(c.p.z,c.p.x),r=len2(c.p.x,c.p.z);
      if(c.part==2&&c.n.y>.8f){F k=fr(a/(2*PI)*11+r*.014f);if(k<.17f&&r>9.5f&&r<18.5f)c.dt-=1.8f;else c.dt+=.3f;}
      stone(c,.8f,.05f);}
    if(c.mat==OW){if(fr(c.p.x/8+10.5f)<.14f)c.dt-=2;wood(c,v(0,0,1),1);}
    if(c.mat==WD)wood(c,v(0,1,0),.8f);
    if(c.part==3)grit(c,1.2f,1.4f);
  },{.oy=4});
  render("bakery",GEO{
    V c0=v(0,-9,0);
    F dome=ell(p-c0,v(25,27,24));dome=mx(dome,-(p.y+9));
    V m=ry(p-v(3,-9,0),-.12f); F ar=mx(mn(len2(m.x,m.y-4)-13,mx(fabsf(m.x)-13,m.y-4)),-m.z);F in=mn(len2(m.x,m.y-4)-10,mx(fabsf(m.x)-10,m.y-4));
    F front=mx(ar,mx(m.z-24.5f,-(m.y)));                                   // brick arch standing out of the dome
    F hole=mx(in,-(m.z-4));
    s(mx(dome,-hole),SK,1); s(mx(front,-hole),TC,2);
    s(mx(mx(in-.5f,-(m.y+1)),mx(m.z-5,-(m.z-2))),BP,3);                                  // dark back wall
    for(int i=0;i<6;i++)s(ell(p-v(-3.5f+i*2.6f,-4.5f+(i%2)*2.4f,13+(i*7%3)*1.5f),v(2.5f,5.4f+(i*5%3)*1.4f,2.2f)),FI,4);
    s(rod(p,v(-4,-7,19),v(10,-7,15),1.7f),BK,5); s(rod(p,v(-3,-7.4f,14),v(10,-7,20),1.6f),BK,5);
    F bs=cyl(p-v(0,-15,0),28,6,1.2f); s(bs,ST,6);
    s(cyl(p-v(9,17.5f,-4),4.6f,3.5f,1),SK,7); s(cyl(p-v(9,21,-4),3,1,0),BP,8);
    V q=p-v(-15,-19,27); s(box(ry(q,-.5f),v(9,1.1f,8),1),WD,9); s(rod(p,v(-15,-19,27)+v(6,0,3),v(10,-21,42),1.7f),WD,9);
    s(ell(p-v(-19,-14.5f,26.5f),v(6.5f,4.6f,5.6f)),CR,10); s(ell(p-v(-10.5f,-14.8f,29.5f),v(6,4.2f,5.2f)),CR,11);
  },PNT{
    if(c.part==1){c.dt+=(fbm(c.p*.16f)-.5f)*2.4f; F k=ns(c.p*.22f+v(3,3,3));if(fabsf(k-.5f)<.025f&&c.p.y<12)c.dt-=1.5f;}
    if(c.part==2){V m=ry(c.p-v(3,-9,0),-.12f);F a=atan2f(m.x,mx(m.y-4,0)+.01f);F k=m.y>4?fr(a*12.5f/4.4f+.5f):fr(m.y/4.2f);if(k<.2f)c.dt-=1.8f;}
    if(c.part==6)laid(c,v(atan2f(c.p.x,c.p.z)*28,c.p.y*1.2f,0),6.5f,.12f);
    if(c.mat==FI)c.dt+=3.4f-mx(0,c.p.y+3)*.3f;
    if(c.mat==CH)c.dt+=h3(c.p.x,c.p.y,c.p.z)>.7f?1:0;
    if(c.mat==CR){V q=c.p-(c.part==10?v(-19,-14.5f,26.5f):v(-10.5f,-14.8f,29.5f));if(c.n.y>.35f&&(fabsf(q.x+q.z*.5f)<.75f||fabsf(q.x*.5f-q.z)<.75f))c.dt-=1.6f;}
    if(c.mat==WD)wood(c,v(.45f,0,.9f),.8f);
  },{.e=24,.oy=-4,.k=.9f});
  render("winepress",GEO{
    F r=len2(p.x,p.z); static Prof tub({{20.5f,-22},{22.5f,-4},{20.3f,-4},{19,-18}});
    F a=atan2f(p.z,p.x); s(tub(p),WD,1); s(tor(p-v(0,-18,0),21,1.2f),IR,2); s(tor(p-v(0,-8,0),22.2f,1.2f),IR,2);
    s(cyl(p-v(0,-9,0),20,2),GP,3);
    static std::vector<V> g=[]{std::vector<V> o;for(int l=0;l<3;l++){int n=l==0?15:l==1?10:4;F R=l==0?15.8f:l==1?10:4;for(int i=0;i<n;i++){F a=i*2*PI/n+l*.4f+hs(i+l*9)*.2f;o.push_back(v(cosf(a)*R,-4.5f+l*3.1f+hs(i*3+l),sinf(a)*R));}}return o;}();
    for(size_t i=0;i<g.size();i++)s(sph(p-g[i],3.5f),i%9==4?WN:GP,20+i);
    // lever beam with its stone, and the board it presses on the grapes
    s(cyl(p-v(-2,6.6f,-2),9,1.4f,.5f),WD,4); s(box(p-v(-2,10,-2),v(4,2.6f,3.4f),.6f),WD,5);
    s(cap(p,v(-31,11.5f,-7),v(30,18,5),2.9f,2.3f),WD,6);
    s(rod(p,v(-27,-24,-9),v(-27,22,-9),2.6f),OW,7); s(rock(p-v(-27,-24,-8),v(7,5,6),9,12),ST,14);
    s(rod(p,v(27,17,5),v(27,2,5),.8f),RP,8); s(rock(p-v(27,-4.5f,5),v(6,6.5f,5.6f),5,12),ST,9);
    // spout and jar
    s(box(p-v(5,-15.5f,23),v(2.8f,1.4f,5),.5f),WD,10); s(cap(p,v(5,-14.4f,20),v(5,-14.6f,28),1.3f),WN,11); s(cap(p,v(5,-14.8f,28.4f),v(5,-24,29),1.5f),WN,11);
    static Prof jar({{4,-34},{8.6f,-28},{9,-25},{7.6f,-22.6f},{8.6f,-21.4f},{6.6f,-21.4f},{6,-23.5f}}); s(jar(p-v(5,0,29.5f)),TC,12); s(cyl(p-v(5,-23.4f,29.5f),6.6f,.6f),WN,13);
  },PNT{
    if(c.part==1){F a=atan2f(c.p.z,c.p.x);F k=fr(a/(2*PI)*22);if(k<.15f)c.dt-=2;c.dt+=(hs(floorf(a/(2*PI)*22)+40)-.5f)*1.4f;wood(c,v(0,1,0),.5f);}
    if(c.part==4)wood(c,v(1,0,0),1);if(c.part==5)wood(c,v(0,1,0),.6f);if(c.part==6)wood(c,v(1,.1f,.2f),1.1f);if(c.part==7)wood(c,v(0,1,0),1.1f);
    if(c.mat==ST)stone(c,1);
    if(c.mat==WN&&c.part>=11&&c.part<20)c.dt+=.6f; if(c.part>=20&&c.mat!=ST)c.dt-=.7f;
  },{.oy=-4.5f,.k=.86f});
  render("olive_press",GEO{
    static Prof bas({{27,-20},{28,-18},{28,-7},{26.5f,-6},{23.5f,-6.4f},{22,-11},{.1f,-12}}); s(bas(p),ST,1);
    s(cyl(p-v(0,-10,0),22.3f,1.4f),GO,2);
    for(int i=0;i<22;i++){F a=hs(i*7+3)*2*PI,r=sqrtf(hs(i*3+1))*15+5;s(ell(p-v(cosf(a)*r,-7.6f,sinf(a)*r),v(2.7f,2.2f,2.3f)),i%3==1?PO:GO,20+i);}
    s(rod(p,v(0,-12,0),v(0,31,0),3.2f),WD,3); s(sph(p-v(0,31,0),3.6f),WD,3);
    V ax=norm(v(-.86f,.02f,.5f)); V q=p-ax*14.5f-v(0,5.5f,0); F t=dot(q,ax); F r=len(q-ax*t); F d1=r-14.5f+mx(0,fabsf(t)-3.2f)*.6f,d2=fabsf(t)-5; s(mn(mx(d1,d2),0)+len2(mx(d1,0),mx(d2,0))-.6f,ST,4);
    s(rod(p,v(0,5.5f,0)-ax*31,v(0,5.5f,0)+ax*25.5f,2.2f),WD,5); s(cyl(p-v(0,5.5f,0),5,3.4f,1),IR,6);
    s(box(ry(p-v(15,-10,23),.55f),v(2.8f,1.4f,5),.5f),ST,7); s(cap(p,v(14,-8.6f,21),v(17,-8.8f,27),1.3f),OI,8); s(cap(p,v(17.2f,-9,27.4f),v(17.4f,-18,28),1.4f),OI,8);
    static Prof jar({{4,-29},{8,-23},{8.4f,-20},{7,-17.4f},{8,-16},{6,-16},{5.4f,-18}}); s(jar(p-v(17.4f,0,28.5f)),TC,9); s(cyl(p-v(17.4f,-17.6f,28.5f),6,.6f),OI,10);
  },PNT{
    if(c.part==1||c.part==4||c.part==7){stone(c,.8f,.04f);} 
    if(c.part==4){V ax=norm(v(-.86f,.02f,.5f));V q=c.p-ax*14.5f-v(0,5.5f,0);F t=dot(q,ax),r=len(q-ax*t);if(t>4&&r>11.2f&&r<12.4f)c.dt-=1.2f;if(t>4&&r<3.6f)c.dt-=2.5f;}
    if(c.part==2){grit(c,1.2f,1.6f);}
    if(c.mat==WD)wood(c,c.part==3?v(0,1,0):v(-.86f,.02f,.5f),1);
    if(c.mat==OI)c.dt+=.4f;
  },{.oy=-2.5f,.k=.88f});
  render("potter",GEO{
    s(cyl(p-v(0,-22,0),27,3.4f,1.2f),ST,1); s(rod(p,v(0,-20,0),v(0,-5,0),3.6f),WD,2); s(cyl(p-v(0,-18.3f,0),6,1.2f,.4f),IR,3);
    s(cyl(p-v(0,-4.5f,0),20.5f,2.3f,.8f),WD,4); s(cyl(p-v(0,-1.8f,0),12,.9f),CL,5);
    static Prof pot=Prof({{9.5f,-2},{10.5f,-1},{14.5f,6},{16.4f,13},{14,20},{9.5f,24.5f},{8.4f,27},{11,31.5f},{11.4f,32.6f},{10,32.6f},{7,28},{6.6f,24}}).sm(5); s(pot(p)-.22f*sinf(p.y*2.1f),CL,6);
  },PNT{
    if(c.part==1){stone(c,.9f,.05f);}
    if(c.part==4){if(c.n.y>.8f){F r=len2(c.p.x,c.p.z);if(fr(r/4.2f)<.2f)c.dt-=1.1f;}else wood(c,v(1,0,0),.8f);}
    if(c.part==2)wood(c,v(0,1,0),.8f);
    if(c.part==6){F a=atan2f(c.p.z,c.p.x);c.dt+=sinf(c.p.y*1.55f+a*.25f)*.75f;}
    if(c.part==5)grit(c,.8f,1.5f);
  },{.oy=1.5f,.k=.95f});
  puts("");
}
