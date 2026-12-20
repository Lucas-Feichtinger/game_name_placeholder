#include "sdf.h"
int main(){
  // bronze muscle cuirass with leather strips
  render("armour",GEO{
    V o=p-v(0,3,0);
    auto shellf=[&](V q,F g){F d=smin(ell(q-v(0,9,0),v(20+g,15+g,12.5f+g)),ell(q-v(0,-9,0),v(15.5f+g,16+g,10.6f+g)),6);d=smin(d,mx(ell(q-v(0,-19,0),v(19.5f+g,6+g,13.5f+g)),-(q.y+19)),3);return d;};
    F d=shellf(o,0);
    for(int k=-1;k<2;k+=2){d=smin(d,ell(rz(o-v(k*7.6f,8.6f,9.6f),k*.2f),v(8.2f,6,4.2f)),2.2f);}
    for(int k=-1;k<2;k+=2)for(int j=0;j<3;j++)d=smin(d,ell(o-v(k*3.4f,.2f-j*5.2f,10.2f-j*.2f),v(3.2f,2.4f,1.8f)),1.2f);
    d=mx(d,-shellf(o,-2)); d=mx(d,-(o.y+19.4f)); d=smax(d,-ell(o-v(0,25.5f,4),v(10,9.5f,16)),1);
    for(int k=-1;k<2;k+=2){V q=o-v(k*23,9.5f,0);d=smax(d,-ell(q,v(8.6f,11,20)),1);}
    s(d*.75f,BZ,1);
    // rims
    for(int k=-1;k<2;k+=2){V q=o-v(k*11.4f,21,-1);s(box(rz(rx(q,-.15f),k*.34f),v(3.7f,3,9.5f),1.6f),BZ,2+(k>0));s(sph(o-v(k*10.8f,19.4f,9.6f),1.7f),GD,30);}
    for(int i=0;i<11;i++){F a=(i-5)*.27f;V c=v(sinf(a)*20,-25.5f,cosf(a)*14);V q=ry(o-c,-a*.8f);F hl=i%2?6.4f:7.2f;s(box(rx(q,-.12f),v(2.35f,hl,.9f),.6f),i%2?LR:LN,10+i);s(box(rx(q,-.12f)-v(0,-hl+.6f,.3f),v(2.35f,1.1f,1),.5f),GD,40+i);}
  },PNT{
    V o=c.p-v(0,3,0);if(c.part==1){if(fabsf(o.x)<.6f&&o.y<9&&o.y>-13)c.dt-=1.2f;F ar=o.y-(3.4f-fabsf(o.x)*fabsf(o.x)*.028f);if(fabsf(ar)<.6f&&fabsf(o.x)>3&&fabsf(o.x)<13)c.dt-=1.1f;if(len2(o.x,o.y+14.5f)<1.2f)c.dt-=2;if(o.y<-17.6f)c.dt-=.6f;c.dt-=.15f;if(c.n.z<-.2f)c.dt-=1.5f;}
    if(c.mat==LR)c.dt-=.2f;if(c.mat==LN)c.dt-=.4f;
  },{.e=8,.oy=.2f,.k=1.0f});
  // a marble Victory holding out a gilded wreath
  render("statues",GEO{
    V o=p-v(1,0,0); F a=atan2f(o.x,o.z+.01f),y=o.y; F R=mix(9.4f,4.9f,ss(-24,3,y)); F fold=(sinf(a*8+y*.09f)*.95f+sinf(a*13-y*.05f)*.35f)*ss(2,-16,y);
    F sk=(len2(o.x,o.z*1.25f)-R-fold); sk=mx(sk*.7f,mx(y-4,-(y+24.5f))); sk=smin(sk,ell(o-v(-2.2f,-8,4.4f),v(3.6f,9,3.6f)),2.5f);
    F t=smin(sk,ell(o-v(0,6.4f,0),v(5.6f,7.4f,4.3f)),2); for(int k=-1;k<2;k+=2)t=smin(t,sph(o-v(k*2.5f,8.6f,3.2f),2.3f),.9f); t=smin(t,cap(o,v(-4.8f,11.6f,0),v(4.8f,11.6f,0),2.5f),1.5f); t=smin(t,cap(o,v(0,12,0),v(0,16.4f,.4f),2,1.8f),1);
    s(t*.8f,MB,1); s(ell(o-v(-.4f,19.4f,.8f),v(3.6f,4.4f,3.9f)),MB,2); s(smin(ell(o-v(0,20.8f,-.8f),v(4.3f,4.1f,4.3f)),sph(o-v(.8f,20.5f,-5),2.4f),1)+.25f*sinf(o.y*3),MB,3);
    s(smin(cap(o,v(-5.4f,11.6f,0),v(-11.6f,12.4f,3),2,1.6f),cap(o,v(-11.6f,12.4f,3),v(-15,20.5f,5),1.6f,1.3f),.8f),MB,4); V w=rx(o-v(-15.6f,25,5),PI/2-.15f);s(tor(w,4.6f,1.35f)+.3f*sinf(atan2f(w.z,w.x)*9),GD,5);
    s(smin(cap(o,v(5.4f,11.4f,0),v(8.8f,4,1.5f),2,1.6f),cap(o,v(8.8f,4,1.5f),v(6,-2.5f,5),1.6f,1.4f),.8f),MB,6);
    for(int k=-1;k<2;k+=2){V q=rz(o-v(k*9.5f,16.5f,-5.5f),k*.5f);q.x*=k;F bl=ell(q-v(0,0,0),v(5.4f,14.5f,1.8f));F b2=ell(rz(q-v(3.4f,-7,0),.35f),v(3.8f,10,1.5f));s(mn(bl,b2)*.8f,MB,7+k);}
    s(box(ry(o-v(0,-27.4f,0),.4f),v(12.5f,3.2f,12.5f),.6f),MB,10); s(box(ry(o-v(0,-23.6f,0),.4f),v(10.4f,1,10.4f),.4f),MB,11);
  },PNT{
    V o=c.p-v(1,0,0);F a=atan2f(o.x,o.z+.01f);if(c.mat==MB)c.dt+=.5f;
    if(c.part==1){if(o.y<3){F f=sinf(a*8+o.y*.09f);if(f>.72f)c.dt-=1.3f;else if(f<-.5f)c.dt+=.4f;}if(fabsf(o.y-3.2f)<.7f)c.dt-=1.4f;}
    if(c.part==3){c.dt-=.8f;if(fr(o.y*.55f+o.x*.12f)<.35f)c.dt-=.9f;}
    if(c.part==6||c.part==8){int k=c.part==8?1:-1;V q=rz(o-v(k*9.5f,16.5f,-5.5f),k*.5f);q.x*=k;F r=q.y*.12f;F f=fr((q.x*.9f-q.y*.22f)/2.1f);if(q.y<7&&f<.3f)c.dt-=1.4f;else if(q.y>=7&&fr((q.x+q.y)/2.4f)<.3f)c.dt-=.9f;c.dt-=.5f;}
    if(c.part==10||c.part==11){F w=c.p.x*.1f+c.p.y*.16f+(fbm(c.p*.14f)-.5f)*2.4f;if(fabsf(fr(w)-.5f)<.07f)c.dt-=1.2f;}
  },{.e=11,.oy=1.8f,.k=1.0f});
  // coins: stacks, and one standing that shows the owl
  static const V CN=norm(v(-.16f,.2f,.96f)),CC0=v(-10.5f,-9,20);
  render("gold",GEO{
    static const F T[4][3]={{-12,-10,6},{11.5f,-9,10},{13,11,4},{0,-19,8}};
    for(int i=0;i<4;i++)for(int k=0;k<(int)T[i][2];k++){V c=v(T[i][0]+(h3(i,k,1)-.5f)*1.6f,-24+k*3.1f,T[i][1]+(h3(i,k,2)-.5f)*1.6f);s(cyl(p-c,10.6f,1.45f,.5f),GD,10+i*12+k);}
    V q=p-CC0;F t=dot(q,CN);F r=len(q-CN*t);F d=len2(mx(r-14.6f,0),mx(fabsf(t)-1.5f,0))-.7f;d=mx(d,-mx(r-12.6f,-(t-1.5f)));s(d,GD,1);
    s(cyl(rx(p-v(14,-24.6f,24),.08f),7.8f,1.3f,.5f),GD,2);
  },PNT{
    if(c.part>=10){int i=(c.part-10)/12;static const F T[4][3]={{-12,-10,6},{11.5f,-9,10},{13,11,4},{0,-19,8}};F r=len2(c.p.x-T[i][0],c.p.z-T[i][1]);if(c.n.y>.8f){if(fabsf(r-8)<.6f)c.dt-=1.2f;else if(r<4&&ns(c.p*.5f)>.5f)c.dt-=1;}else c.dt-=.2f;}
    if(c.part==1){V q=c.p-CC0;F t=dot(q,CN);F r=len(q-CN*t);if(r<12.6f&&t>0)c.dt-=.9f;}
  },{.e=22,.oy=-1.5f,.k=1.03f});
  // hammer and saw
  render("tools",GEO{
    V a=v(-19,-25,4),b=v(13,17.5f,4);V u=norm(b-a),n=norm(v(-u.y,u.x,0)); // hammer
    s(cap(p,a,b+u*4,2.3f,2)+.0f,WD,1); {V q=p-(b+u*.5f);V l=v(dot(q,n),dot(q,u),q.z);F d=box(l-v(0,0,0),v(10.5f,4.6f,4.8f),1);d=mx(d,-(0));F pe=mx(fabsf(l.y)-mx(.4f,4.6f-mx(0,l.x-4)*.62f),0);F w=box(l,v(12,4.8f,4.8f),.8f);w=mx(w,(fabsf(l.y)-(4.9f-mx(0,l.x-3)*.48f))*.9f);s(w,BZ,2);s(cyl(rz(l-v(-10.6f,0,0),PI/2),5.6f,1.5f,.6f),BZ,3);}
    V c=v(21,-22,-3),e=v(-23,16,-3);V w=norm(e-c),m=norm(v(w.y,-w.x,0)); // saw
    {V q=p-c;V l=v(dot(q,w),dot(q,m),q.z);F L=len(e-c);F h=mix(6.6f,3.6f,cl((l.x-8)/(L-8)));F teeth=1.5f*fabsf(fr(l.x/3.4f)*2-1);F d=mx(mx(fabsf(l.z)-.9f,mx(l.x-L,-(l.x-7))),mx(-(l.y+h),l.y-(h-teeth)));s(d*.8f,IR,4);
      F g=mx(box(l-v(3.2f,0,0),v(7,7.6f,2.2f),2.4f),-ell(l-v(1.6f,0,0),v(3,4.2f,9)));s(g,WD,5);s(sph(l-v(8.4f,2,2.1f),.9f),BZ,6);s(sph(l-v(8.4f,-3,2.1f),.9f),BZ,6);}
  },PNT{
    if(c.part==1)wood(c,v(32,42.5f,0),1);if(c.part==5)wood(c,v(-44,38,0),.9f);if(c.part==4){V cc=v(21,-22,-3),e=v(-23,16,-3);V w=norm(e-cc),m=norm(v(w.y,-w.x,0));V q=c.p-cc;F y=dot(q,m);c.dt+=.2f;if(y<-3.4f)c.dt-=1.3f;if(y>2.4f)c.dt+=1;c.dt+=(ns(v(dot(q,w)*.2f,y,0))-.5f)*1.4f;}
    if(c.mat==BZ)c.dt+=.2f;
  },{.e=10,.oy=-.5f,.k=1.02f});
  puts("");
}
