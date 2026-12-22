#include "sdf.h"
static F plate(V p,const P2*a,int n,F hh,F bev=1.4f){F d=poly({p.x,p.y},a,n);F e=mx(d,fabsf(p.z)-hh);return smax(e,(d+fabsf(p.z)-hh+bev)*.7071f,.4f)*.8f;}
int main(){
  // select: a golden pointer
  render("_sel",GEO{static const P2 A[7]={{-13,27},{-13,-17},{-2.6f,-7.4f},{4,-23},{12,-19.6f},{5.4f,-4.2f},{18.6f,-3.4f}};V q=ry(rz(p-v(-1,-1.5f,0),.06f),.12f);s(plate(q,A,7,4,2.6f),GD,1);},PNT{c.dt+=-.2f;},{.e=0,.k=1.05f});
  // demolish: a pickaxe over broken masonry
  render("_dem2",GEO{
    V a=v(21,-20,6),e=v(-9,16,6);V u=norm(e-a),n=norm(v(-u.y,u.x,0));s(cap(p,a,e+u*5,2.1f,2.5f),WD,1);V q=p-e;V l=v(dot(q,n),dot(q,u),q.z);
    F ax=fabsf(l.x);F y=l.y+ax*ax*.0165f;F w=mix(3.6f,.7f,cl(ax/25));F hd=mx(mx(fabsf(y)-w,fabsf(l.z)-mix(3,1,cl(ax/25))),ax-25)*.62f;hd=mn(hd,box(l,v(4,4.6f,4.4f),1));s(hd,IR,2);
    s(box(rz(ry(p-v(-16,-22.5f,3),.5f),.16f),v(8.6f,5,5.4f),.8f),LS,3);s(box(rz(ry(p-v(3,-24.6f,7),-.4f),-.1f),v(7,3.8f,5),.8f),RF,4);s(rock(p-v(16,-25,-3),v(7,4.6f,5),7,14,.8f),LS,5);s(box(rz(ry(p-v(-5,-14.6f,-2),.2f),.5f),v(6.4f,3.6f,4.4f),.8f),RF,6);s(rock(p-v(-27,-27,8),v(2.8f,2.2f,2.4f),3,10),LS,7);s(rock(p-v(26,-27.4f,6),v(3,2.2f,2.4f),4,10),LS,8);
  },PNT{if(c.mat==WD)wood(c,v(-1,1.2f,0),.8f);if(c.mat==LS)stone(c,.8f,.05f);if(c.mat==RF)grit(c,.4f,1.6f);if(c.mat==IR&&fabsf(c.p.y)>0)c.dt+=(ns(c.p*.35f)-.5f);},{.e=12,.oy=0,.k=1});
  // move: four golden arrows
  render("_mov",GEO{V q=p;F ax=fabsf(q.x),ay=fabsf(q.y);F m=mx(ax,ay),n=mn(ax,ay);F d=mn(mx(n-3.3f,m-20),mx((n+m-29.5f)*.7071f,15.4f-m));d=mn(d,(ax+ay-8)*.7071f);F hh=4.2f,bev=2.4f;F e=mx(d,fabsf(q.z)-hh);s(smax(e,(d+fabsf(q.z)-hh+bev)*.7071f,.4f)*.8f,GD,1);},PNT{c.dt-=.2f;},{.e=0,.k=1});
  // upgrade: an arrow rising from marble steps
  render("_upg",GEO{
    s(box(p-v(0,-27,0),v(24,3.4f,13),.5f),MB,1);s(box(p-v(0,-20.6f,-1),v(16.5f,3.4f,9),.5f),MB,2);
    static const P2 A[7]={{0,29},{17.6f,9.6f},{7.4f,9.6f},{7.4f,-15.5f},{-7.4f,-15.5f},{-7.4f,9.6f},{-17.6f,9.6f}};s(plate(p-v(0,0,2),A,7,4.4f,2.5f),GD,3);
  },PNT{if(c.mat==MB){F w=fbm(c.p*.12f+v(fbm(c.p*.2f)*2,0,0));c.dt+=fabsf(w-.5f)<.02f?-1.2f:0;c.dt-=.3f;}else c.dt-=.2f;},{.e=14,.oy=.5f,.k=1});
  // copy: a house and its drawing
  auto house=[](V p,S&s,V c0,int part){V q=ry(p-c0,-.62f);s(box(q-v(0,0,0),v(10.5f,7.6f,8.4f)),LS,part);F h=q.y-7.6f;F rf=mx(fabsf(q.z)*.62f+h*.78f-6.6f,fabsf(q.x)-12.4f);rf=mx(rf,-(fabsf(q.z)*.62f+h*.78f-4.4f));rf=mx(rf,-h-1.6f);s(rf*.9f,RF,part+1);s(mx(mx(fabsf(q.z)*.62f+h*.78f-5,fabsf(q.x)-10.4f),-h),LS,part+2);s(box(q-v(-2,-2.4f,8.4f),v(2.3f,5.2f,.8f)),BP,part+3);s(box(q-v(5.4f,1.4f,8.4f),v(1.7f,1.9f,.7f)),BP,part+4);s(box(q-v(10.4f,1.2f,0),v(.7f,2,1.9f)),BP,part+4);s(box(q-v(0,-8.2f,0),v(12,1.2f,10)),ST,part+5);};
  render("_cpy",GEO{house(p,s,v(8,5.5f,-14),20);house(p,s,v(-7.4f,-10.5f,9),1);},PNT{if(c.part>=20){int o=c.mat;c.mat=FB;c.dt+=o==LS?.9f:o==RF?-.5f:o==BP?.2f:0;if(o==RF&&fr((ry(c.p-v(8,5.5f,-14),-.62f).x+12.4f)/3.1f)<.26f)c.dt-=.8f;}else{if(c.mat==RF){V q=ry(c.p-v(-7.4f,-10.5f,9),-.62f);if(fr((q.x+12.4f)/3.1f)<.28f)c.dt-=1.1f;}if(c.mat==LS)stone(c,.5f,.02f);}},{.e=24,.oy=.5f,.k=1.2f});
  // build: a mallet and a trowel crossed
  render("_bld",GEO{
    {V a=v(19,-26,-3),e=v(-11,14,-3);V u=norm(e-a),n=norm(v(-u.y,u.x,0));s(cap(p,a,e,2.3f,2.5f),WD,1);V q=p-e;V l=v(dot(q,n),dot(q,u),q.z);s(cyl(v(l.y,l.x,l.z),7.6f,11.6f,1.4f),WD,2);s(mx(fabsf(len2(l.y,l.z)-7.4f)-.8f,fabsf(fabsf(l.x)-8.2f)-1),BZ,3);}
    {V a=v(-20,-25,5),e=v(-3,-4,5);V u=norm(e-a),n=norm(v(-u.y,u.x,0));s(cap(p,a,a+u*13,3.2f,2.6f),LR,4);s(sph(p-a,3.4f),GD,5);s(cyl(v(dot(p-a-u*14,n),dot(p-a-u*14,u),p.z-5),2.9f,1.3f,.4f),GD,5);s(cap(p,a+u*14,a+u*23,1.4f,1.6f),IR,6);V q=p-(a+u*22);V l=v(dot(q,n),dot(q,u),q.z);static const P2 T[4]={{-11.6f,3},{0,-1},{11.6f,3},{0,31}};F d=poly({l.x,l.y},T,4);F ridge=1.2f+mx(0,-d)*.28f;s(mx(d,fabsf(l.z)-ridge)*.7f,IR,7);}
  },PNT{if(c.part==1)wood(c,v(-.6f,.8f,0),.8f);if(c.part==2){V u=norm(v(-30,40,0));V n=norm(v(-u.y,u.x,0));V q=c.p-v(-11,14,-3);F t=dot(q,n);if(fabsf(dot(c.n,n))>.8f){c.mat=EN;F r=len(q-n*t);c.dt+=fr(r/2.6f)<.3f?-1.1f:0;}else wood(c,n,1.2f);}if(c.part==7)c.dt+=.4f+(ns(c.p*.4f)-.5f)*.8f;},{.e=8,.ox=.6f,.oy=.4f,.k=1.08f});
  // soldiers: the Corinthian helmet
  render("_helm",GEO{
    V q=ry(p-v(0,-3,0),.5f)*(1/1.24f);auto A=[&](F d,int m,int k){s(d*1.24f,m,k);};F sk=ell(q-v(0,5,-1.5f),v(13.5f,14.5f,15.6f)),nk=ell(q-v(0,-6,-1.5f),v(12.6f,15.6f,14.6f));F h=smin(sk,nk,3);F in=mn(ell(q-v(0,4,-1.5f),v(11.8f,12.6f,13.4f)),ell(q-v(0,-8,-1.5f),v(10.8f,15.4f,12.4f)));h=mx(h,-in);F ex=fabsf(q.x);h=mx(h,q.z>-2?-(q.y+18-ex*.4f):-(q.y+14.5f-.03f*q.z*q.z));
    F eye=mx(ell(v(ex-5.2f,q.y-.2f+(ex-5)*.14f,0),v(4,2.7f,30)),-q.z);F slit=mx(ex-1.5f-mx(0,-q.y-8)*.1f,mx(q.y+1.5f,-q.z));h=smax(h,-eye,.4f);h=mx(h,-slit);h=mn(h,box(rx(q-v(0,-2.4f,14.2f),-.08f),v(1.4f,5,1.6f),.7f));A(h*.75f,BZ,3);A(ell(q-v(0,-1,-1.5f),v(10.6f,15,11.8f)),BP,4);
    F yy=q.y-4,zz=q.z+1.5f;F r=len2(yy,zz*.96f);F lo=zz>0?(yy-zz*.5f):(yy+15+zz*.2f);A(mx(mx(r-23,15.6f-r),mx(fabsf(q.x)-2.3f,-lo))*.75f-.3f,LR,8);A(mx(fabsf(r-15.9f)-1,mx(fabsf(q.x)-3,-lo-1.2f))*.75f,GD,9);
  },PNT{V q=ry(c.p-v(0,-3,0),.5f)*(1/1.24f);F ex=fabsf(q.x);if(c.part==3){F r=len2((ex-5.2f)/5.4f,(q.y-.2f)/4);if(q.z>5&&r>.95f&&r<1.2f)c.dt-=1;c.dt+=.4f+(fbm(c.p*.14f)-.5f);}if(c.part==4)c.dt-=2;if(c.part==8){F a=atan2f(q.y-4,q.z+1.5f);c.dt+=fr(a*5.4f)<.34f?-1.2f:.3f;}},{.e=10,.ox=0,.oy=2,.k=.98f});
  // production: a scroll with the island's figures
  render("_prod",GEO{
    s(box(p-v(0,0,0),v(21.5f,23,.9f)),PM,1);for(int k=-1;k<2;k+=2){s(rod(p,v(-23,k*23.5f,1.5f),v(23,k*23.5f,1.5f),3.4f),PM,2);s(rod(p,v(-28,k*23.5f,1.5f),v(28,k*23.5f,1.5f),1.9f),WD,3);for(int j=-1;j<2;j+=2)s(sph(p-v(j*28.6f,k*23.5f,1.5f),2.9f),GD,4);}
  },PNT{if(c.part==1){c.dt+=(fbm(c.p*.12f)-.5f)*1.2f;if(fabsf(c.p.x)>20.4f)c.dt-=.7f;if(c.p.y>17)c.dt-=1;}if(c.part==2)c.dt+=.2f;},{.e=4,.k=.98f});
  // storage: a shelf with jars, a crate and a sack
  render("_stor",GEO{
    for(int k=-1;k<2;k+=2){s(box(p-v(k*26.5f,0,0),v(2.8f,29.5f,8),.5f),WD,1);s(box(p-v(0,k*27,0),v(29,2.6f,9),.5f),WD,2);}s(box(p-v(0,-5,0),v(25,2,9),.4f),WD,2);s(box(p-v(0,0,-8),v(25,27,.8f)),OW,3);
    static Prof J=Prof({{4.6f,0},{6,3},{10,10},{10,14},{4,19},{3.6f,22},{7,24.6f},{7,26},{4,26}}).sm(5);s(J(p-v(-12,-3,1)),TC,4);s(J(p-v(12,-3,1)),LN,5);
    s(box(p-v(-12.4f,-16,1),v(10.4f,8.4f,8),.5f),WD,6);s(smin(ell(p-v(12,-18.4f,1),v(10.8f,6.8f,8)),cone(p-v(12,-10.6f,1),2.4f,4,2),2.5f),SK,7);
  },PNT{if(c.mat==WD)wood(c,c.part==1?v(0,1,0):v(1,0,0),.8f);if(c.part==3)c.dt-=.6f;if(c.part==6){V q=c.p-v(-12.4f,-16,1);F e=mx(fabsf(q.x)-7.8f,fabsf(q.y)-5.8f);if(e<0){c.dt+=fabsf(q.x*.74f-q.y)<1.9f?.9f:-1.1f;}else c.dt+=.7f;}
    if(c.part==4||c.part==5){F y=c.p.y+3;if(y>10.4f&&y<13.2f)c.mat=c.part==4?BP:FB;}if(c.part==7)c.dt+=(fbm(c.p*.25f)-.5f)*1.6f+.3f;},{.e=10,.k=.98f});
  // trade: a jar between two golden arrows, one out and one home
  render("_trade",GEO{
    static Prof J=Prof({{4,0},{6,3},{12.5f,14},{12.8f,22},{8,32},{4.6f,37},{4.6f,43},{7.6f,46},{7.6f,48},{4.6f,48}}).sm(6);s(J(p-v(0,-25,-5)),TC,1);
    static const P2 A[7]={{30,0},{15,-12.5f},{15,-5},{-27,-5},{-27,5},{15,5},{15,12.5f}};s(plate(p-v(0,14,9),A,7,3.4f,2.2f),GD,2);
    static const P2 B[7]={{-30,0},{-15,12.5f},{-15,5},{27,5},{27,-5},{-15,-5},{-15,-12.5f}};s(plate(p-v(0,-14,9),B,7,3.4f,2.2f),GD,3);
  },PNT{if(c.part==1){F y=c.p.y+25;if(y>19&&y<22.5f)c.mat=BP;c.dt+=(fbm(c.p*.2f)-.5f);}else c.dt-=.2f;},{.e=6,.k=1});
  // round markers: terracotta and green enamel in bronze
  for(int k=0;k<2;k++)render(k?"_up":"_warn",GEO{F r=len2(p.x,p.y);F dome=4.6f*(1-(r/27)*(r/27));s(mx(r-28,mx(p.z-dome,-(p.z+4)))*.8f,k?GN:RF,1);s(len2(r-28.4f,p.z-1.2f)-2.5f,GD,2);
      if(k){static const P2 A[7]={{0,21},{17.4f,3},{7,3},{7,-18},{-7,-18},{-7,3},{-17.4f,3}};V q=p-v(0,0,5);s(plate(q,A,7,3.4f,1.6f),LN,3);}
      else{V q=p-v(0,0,5);F w=mix(3.6f,6.2f,cl((q.y+4)/24));s(smax(mx(fabsf(q.x)-w,mx(q.y-20.4f,-(q.y+4.6f)))*.9f,(fabsf(q.x)-w+fabsf(q.z)-2.4f)*.7f,.4f),LN,3);s(ell(q-v(0,-13.6f,0),v(5.8f,5.8f,4)),LN,3);}
    },PNT{if(c.part==1)c.dt+=(k?.3f:.1f);if(c.part==3)c.dt+=.4f;},{.e=0,.k=1});
  // the badge behind a good's picture: parchment in a bronze ring
  render("_badge",GEO{F r=len2(p.x,p.y);s(mx(r-27,fabsf(p.z)-1)*.8f,PM,1);s(len2(r-28.4f,p.z-1)-2.7f,BZ,2);},PNT{if(c.part==1){F r=len2(c.p.x,c.p.y);c.dt+=.3f+(fbm(c.p*.14f)-.5f)*.9f-(r>23.5f?.8f:0)+(c.p.y-c.p.x)*.004f;}},{.e=0,.k=1});
  puts("");
}
