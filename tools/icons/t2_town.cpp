#include "sdf.h"
// hull: lines of a small Greek ship, length along x, bow at +x
static F beam(F s){s=cl(fabsf(s));return 12.5f*powf(mx(0,1-powf(s,2.8f)),.8f);}
static F sheer(F s){return 6*s*s+(s>0?4*s*s*s*s:2*s*s*s*s);}
static F hull(V q,F g=0){F s=cl(q.x/26,-1,1);F B=mx(beam(s)+g,.3f),yd=sheer(s),Dp=16+yd-9*s*s*s*s+g;F dy=fabsf(mn(0,q.y-yd))/Dp,dz=fabsf(q.z)/B;F d=(powf(powf(dz,2.7f)+powf(dy,2.7f),1/2.7f)-1)*mn(B,Dp)*.75f;return mx(d,fabsf(q.x)-26);}
int main(){
  // hull on the slip: the planking grows from bow to stern, ribs standing open behind it
  static const F YAW=-.6f;
  render("shipwright",GEO{
    V q=ry(p-v(-1,0,0),YAW); F s_=cl(q.x/26,-1,1); F yd=sheer(s_);
    F top=yd-1-floorf(cl((4-q.x)/7,0,3))*3.6f; 
    F shell=mx(mx(hull(q),-hull(q,-1.5f)),q.y-top); s(shell*.8f,WD,1);
    F ph=fabsf(md(q.x+1,6)-3)-1.0f; F rib=mx(mx(mx(hull(q,0),-hull(q,-2.2f)),ph),q.y-yd-1.4f); s(mx(rib,fabsf(q.x)-23)*.8f,WD,2);
    static Tube keel({v(-24,25,0),v(-28,22,0),v(-29.5f,14,0),v(-27.5f,4,0),v(-22,-6,0),v(-10,-13.6f,0),v(6,-15,0),v(18,-11,0),v(25,-2,0),v(28.5f,8,0),v(29.5f,19,0)},2,1.8f); s(keel(q),WD,4);
    for(int i=0;i<2;i++){F x=-10+i*19;F b=beam(x/26);s(cap(q,v(x-2.5f,-19,b+9),v(x,-7,b-1.2f),1.25f),OW,6+i);}
    for(int i=0;i<3;i++)s(box(q-v(-16+i*16,-18.5f+(i!=1)*2,0),v(2.4f,1.7f+(i!=1)*2,9),.5f),OW,10);
    s(box(q-v(0,-21.4f,1),v(27,1.8f,15),1.4f)+(fbm(p*.3f)-.5f)*1.4f,EA,11);
  },PNT{
    V q=ry(c.p-v(-1,0,0),YAW);F yd=sheer(cl(q.x/26,-1,1));
    if(c.part==1){F y=(yd-1-q.y)/3.6f;if(fr(y)<.2f&&y>.1f)c.dt-=1.4f;else c.dt+=1.2f;
      V e=q-v(19.5f,yd-5.2f,0);F r=len2(e.x,e.y*1.25f);if(q.z>0){if(r<1.1f){c.mat=BP;c.dt=-9;}else if(r<2.5f){c.mat=LN;c.dt+=1;}else if(r<3.3f){c.mat=BP;c.dt=-9;}}}
    if(c.part==2)c.dt+=.7f;if(c.part==4)c.dt+=.5f;
    if(c.part==11){c.dt+=(fbm(c.p*.4f)-.5f)*3;if(fbm(c.p*.25f+v(3,0,0))>.52f){c.mat=DG;}}
    if(c.mat==OW)wood(c,v(.3f,1,.4f),.8f);
  },{.e=22,.oy=1.5f});
  // market stall
  render("agora",GEO{
    V q=ry(p,PI/4); const F w=16.5f;
    for(int i=0;i<4;i++){F x=i&1?w-1.5f:-w+1.5f,z=i&2?w-1.5f:-w+1.5f;s(rod(q,v(x,-24,z),v(x,12+(x<0?0:0),z),1.45f),WD,1+i);}
    s(box(q-v(0,-15.5f,0),v(w-2.4f,6.6f,w-2.4f),.4f),WD,6); s(box(q-v(0,-8.4f,0),v(w-.6f,1.1f,w-.6f),.4f),WD,7);
    // awning: hipped cloth roof with a scalloped hem
    F a=mx(fabsf(q.x),fabsf(q.z)); F top=(q.y-(26-a*.72f))*.8f; F aw=mx(mx(top,-(top+1.3f)),a-w-2.2f); s(aw,LN,8);
    F al=fabsf(q.x)>fabsf(q.z)?q.z:q.x; F hem=mx(fabsf(a-w-1.5f)-.6f,mx(q.y-13.4f,-(q.y-(9.4f-1.5f*fabsf(sinf((al/ (2*w+4))*PI*6)))))); s(hem*.8f,LN,9);
    s(sph(p-v(0,26.5f,0),1.8f),GD,10);
    // wares on the counter: left side fruit baskets, right side pots and cheese
    V b1=ry(v(0,0,0),0); auto at=[&](F x,F z){return v(x,-7.3f,z);};
    {V o=q-at(-w+4.8f,-5.6f);s(cone(o-v(0,1.2f,0),3,4,1.4f),RP,11);for(int i=0;i<6;i++){F a=i*1.05f;s(sph(o-v(i?cosf(a)*2.5f:0,3+(i?0:1.5f),i?sinf(a)*2.5f:0),1.75f),GO,12);}}
    {V o=q-at(-w+4.8f,4.4f);s(cone(o-v(0,1.2f,0),3,4,1.4f),RP,13);for(int i=0;i<6;i++){F a=i*1.05f;s(sph(o-v(i?cosf(a)*2.5f:0,3+(i?0:1.5f),i?sinf(a)*2.5f:0),1.75f),RF,14);}}
    {V o=q-at(-3.5f,w-4.4f);static Prof j=Prof({{1.8f,0},{3.6f,3.4f},{3.8f,5.4f},{1.6f,8},{2.3f,9.4f}}).sm(4);s(j(o),TC,15);}
    {V o=q-at(4.4f,w-4.4f);static Prof j=Prof({{1.8f,0},{3.6f,3},{3.4f,4.8f},{1.6f,6.8f},{2.4f,8}}).sm(4);s(j(o),BP,16);}
    s(ell(q-at(10.6f,w-4.4f)-v(0,1.6f,0),v(3,2.2f,2.8f)),CR,17);
    // sacks on the ground
    s(smin(ell(q-v(-w-4.5f,-21,-3),v(4.4f,4.6f,4.6f)),ell(q-v(-w-4.5f,-16,-3),v(1.8f,2,1.8f)),1.5f),SK,18);
    static Prof am=Prof({{1.6f,-25.5f},{4.6f,-20},{4.8f,-16.5f},{2,-13.4f},{2.8f,-11.8f}}).sm(4); s(am(q-v(-1.5f,0,w+5)),TC,19);
  },PNT{
    V q=ry(c.p,PI/4);const F w=16.5f;
    if(c.part==8||c.part==9){F al=fabsf(q.x)>fabsf(q.z)?q.z:q.x;F a=mx(fabsf(q.x),fabsf(q.z));F u=(al/(2*w+4.4f)+.5f)*7;if(c.part==8){u=(al/(2*w+4.4f)+.5f)*7;}bool r=((int)floorf(u))&1;if(!r)c.mat=RF,c.dt-=1.1f;else c.dt-=.2f;if(c.part==9)c.dt-=.5f;}
    if(c.part==6){if(fr((c.n.x<0?q.z:q.x)/3.6f+.2f)<.2f)c.dt-=1.6f;c.dt-=.3f;} if(c.part==7)wood(c,v(1,0,1),.6f);
  },{.oy=2.8f,.k=1.0f});
  // vines trained along a trellis: posts, trunks, ground (leaves and grapes are painted on top)
  render("vineyard",GEO{
    s(cyl(p-v(0,-25,0),29,2.6f,1.6f)+(fbm(p*.3f)-.5f)*2,EA,1);
    s(rod(p,v(-24,-24,0),v(-24,21,0),1.9f),WD,2); s(rod(p,v(24,-24,0),v(24,21,0),1.9f),WD,3); s(cap(p,v(-28,16,1.5f),v(28,17.5f,1.5f),1.6f),WD,4); s(cap(p,v(-27,3.5f,1.5f),v(27,4,1.5f),1.2f),WD,5);
    static Tube t({v(3,-24,5),v(-1,-17,5.5f),v(3.5f,-10,5),v(0,-2,5.5f),v(1,6,5),v(-5,12,5),v(-18,14,4)},2.9f,1.2f),t2({v(.5f,-4,5),v(6,3,5),v(15,8,4),v(22,15,4)},2,1); s(smin(t(p),t2(p),1)+(ns(v(p.x*.9f,p.y*.25f,p.z*.9f))-.5f)*1.1f,BK,6);
  },PNT{
    if(c.part==1){if(fbm(c.p*.28f)>.53f&&c.n.y>.6f){c.mat=DG;}stone(c,1,.06f);}
    if(c.mat==WD)wood(c,c.part<4?v(0,1,0):v(1,0,0),1);if(c.mat==BK)c.dt+=sinf(c.p.x*2+c.p.y*.9f)*.9f;
  },{.e=14,.oy=1.5f});
  // a head coming out of the raw marble, mallet and chisel below
  render("sculptor",GEO{
    V o=v(-1,9,0); V q=ry(p-o,.5f);
    F f=ell(q-v(0,3,-1.5f),v(11.2f,13,12.6f)); f=smin(f,ell(q-v(0,-3,3.4f),v(8.8f,12,8.8f)),3); f=smin(f,sph(q-v(0,-11.6f,7.4f),4.6f),3.5f);
    f=smin(f,cap(q,v(-5.6f,2.6f,10.4f),v(5.6f,2.6f,10.4f),1.7f),2); f=smin(f,cap(q,v(0,3,12),v(0,-4,15),1.5f,2.3f),1.2f);
    f=smax(f,-sph(q-v(-4.8f,-.4f,14.2f),2.9f),1.2f); f=smax(f,-sph(q-v(4.8f,-.4f,14.2f),2.9f),1.2f); f=mn(f,mn(ell(q-v(-4.6f,-.5f,10.2f),v(2.7f,1.9f,2.2f)),ell(q-v(4.6f,-.5f,10.2f),v(2.7f,1.9f,2.2f))));
    f=smin(f,cap(q,v(-2.5f,-7,11.8f),v(2.5f,-7,11.8f),1.25f),.6f); f=smin(f,cap(q,v(-2,-9,11.5f),v(2,-9,11.5f),1.2f),.6f);
    F nk=cap(q,v(0,-8,-1.5f),v(0,-19,-2.5f),6.6f,7.6f); f=smin(f,nk,1.5f);
    // curls, cut back from the brow
    F hr=ell(q-v(0,4.6f,-2.4f),v(13,13.6f,14)); F brow=mx(-(q.z-5.5f+mx(0,q.y-8)*-1.5f),0); hr=smax(hr,(q.z*.9f-q.y*.95f-.6f),1.5f); hr=mx(hr,-(q.y+9)); if(hr<3){Cell e=cells(q*.22f+v(.4f,.2f,.1f));hr-=(1-ss(0,.72f,e.a))*2.2f;} 
    s(f*.8f,MB,1); s(hr*.7f,MB,2); s(mx(tor(rx(q-v(0,8.4f,-1),-.28f),13,1.2f),0)+0.f,MB,3);
    // the raw block it rises from
    V b=ry(p-v(-1,-20,-2),.35f); F bl=box(b,v(18,12,14),1)+(ns(p*.2f)-.5f)*5+(ns(p*.5f)-.5f)*1.6f; bl=mx(bl,-(dot(b,norm(v(-.25f,-1,-.15f)))+10.5f)); s(bl*.7f,MB,4);
    V t=norm(v(-.62f,.78f,.1f)); V c0=v(12,-26,19); s(cap(p,c0,c0+t*17,1.1f,1.6f),IR,5);
    V m=v(23,-25.5f,15); V h=norm(v(.5f,1,-.1f)); s(rod(p,m-norm(v(1,-.5f,.1f))*5.6f,m+norm(v(1,-.5f,.1f))*5.6f,4.6f)-.4f,WD,6); s(cap(p,m,m+h*17,1.4f,1.7f),WD,7);
    s(rock(p-v(-20,-30,18),v(3.4f,2.2f,3),3,9),MB,8); s(rock(p-v(-13,-30.5f,22),v(2.4f,1.8f,2),5,9),MB,9);
  },PNT{
    if(c.part==1){V q=ry(c.p-v(-1,9,0),.5f);c.dt+=.2f;if(fabsf(q.y+8)<.45f&&fabsf(q.x)<3&&q.z>9)c.dt-=1.6f;}
    if(c.part==2)c.dt-=.5f;
    if(c.part==4){c.dt+=(fbm(c.p*.3f)-.5f)*2.4f-.4f;F w=fr((c.p.x*.5f+c.p.y+c.p.z*.2f)/3.4f);if(w<.2f&&ns(c.p*.3f+v(5,0,0))>.5f)c.dt-=1;}
    if(c.mat==WD)wood(c,v(.5f,1,0),.8f);
  },{.e=12,.oy=1.5f});
  // a bolt of sailcloth with red stripes, its loose end in front, and a coil of rope
  render("sailmaker",GEO{
    V a=v(-17,-9,10),b=v(19,-9,-14); V u=norm(b-a); F t=dot(p-a,u); V q=p-a-u*t; F r=len(q); F L=len(b-a);
    s(mx(r-12,fabsf(t-L/2)-L/2)+.0f,SK,1);
    V n=norm(cross(v(0,1,0),u)); F w=-dot(p-a,n); w=dot(p-a,v(-u.z,0,u.x)); F y0=-20.2f+mx(0,1.6f*sinf(t*.5f+w*.1f))*ss(8,14,w)+.0f;
    F sh=mx(mx(fabsf(p.y-y0)-.9f,fabsf(t-L/2)-L/2+.5f),mx(-(w+2),w-31+1.5f*sinf(t*.5f))); s(sh*.6f,SK,2);
    for(int k=0;k<3;k++)s(tor(p-v(21,-17.5f+k*3.2f,13),8.2f-k*.3f,2),RP,3+k);
  },PNT{
    V a=v(-17,-9,10),b=v(19,-9,-14);V u=norm(b-a);F t=dot(c.p-a,u);V q=c.p-a-u*t;F L=len(b-a);
    bool red=(t>6&&t<10.5f)||(t>L-13&&t<L-8.5f);
    if(c.part==1){if(fabsf(dot(c.n,u))>.7f){F an=atan2f(q.y,q.x-q.z),r=len(q);if(fr(r/3.2f+an/(2*PI))<.3f)c.dt-=2;else c.dt+=.4f;}else{c.dt+=.7f;if(red){c.mat=RF;c.dt-=1.4f;}}}
    if(c.part==2){F w=dot(c.p-a,v(-u.z,0,u.x));c.dt+=.6f;if(red){c.mat=RF;c.dt-=1.4f;}c.dt+=sinf(t*.5f+w*.1f)*.6f*ss(10,16,w);if(w>28)c.dt-=1.2f;}
    if(c.mat==RP){F an=atan2f(c.p.z-13,c.p.x-21);c.dt+=fr(an*4.5f+c.p.y*.35f)<.35f?-1.1f:.3f;}
  },{.e=30,.oy=-5});
  puts("");
}
