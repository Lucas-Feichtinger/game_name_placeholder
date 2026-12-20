#include "sdf.h"
int main(){
  // armourer: a Corinthian helmet on the block, the hammer by it, a greave waiting
  render("_armr",GEO{
    s(rod(p,v(0,-30,0),v(0,-17,0),18)+.4f*sinf(atan2f(p.z,p.x)*9),BK,1);s(cyl(p-v(0,-15.5f,0),6,2.6f,.6f),WD,2);
    V q=ry(p-v(0,6,0),.42f);F sk=ell(q-v(0,5,-1.5f),v(13.5f,14.5f,15));F nk=ell(q-v(0,-6,-1.5f),v(12.6f,15,13.6f));F h=smin(sk,nk,3);F in=mn(ell(q-v(0,4,-1.5f),v(11.8f,12.6f,13)),ell(q-v(0,-8,-1.5f),v(10.8f,15,11.6f)));h=mx(h,-in);h=mx(h,-(q.y+15.5f-.09f*q.z*q.z*.12f));
    // eyes and the slit down the face
    F ex=fabsf(q.x);F eye=mx(ell(v(ex-5.4f,q.y-.5f+(ex-5)*.12f,0),v(4,2.6f,9)),-q.z);F slit=mx(ex-1.15f-mx(0,-q.y-8)*.12f,mx(q.y+1.5f,-q.z));h=smax(h,-eye,.4f);h=mx(h,-slit);
    F nose=mx(box(q-v(0,-1.8f,13.4f),v(1.25f,4.6f,2),.7f),-1e9f);h=mn(h,nose);F ck=smin(h,ell(v(ex-5.8f,q.y+10,q.z-9.2f),v(4.6f,7,2.6f)),1.6f);ck=mx(ck,-slit);s(ck*.75f,BZ,3);
    s(mx(tor(rx(q-v(0,7.4f,-1.5f),.1f),14.2f,.9f),-1e9f),BZ,4);
    {F yy=q.y-4,zz=q.z+1.5f;F r=len2(yy,zz*.96f);F lo=zz>0?(yy-zz*.55f):(yy+12+zz*.2f);s(mx(mx(r-23.2f,15.6f-r),mx(fabsf(q.x)-2.2f,-lo))*.75f-.3f,LR,8);s(mx(fabsf(r-15.7f)-.9f,mx(fabsf(q.x)-2.8f,-lo-1.2f))*.75f,BZ,9);}
    V a=v(-27,-29.5f,17),e=v(-17,-6,12);V u=norm(e-a),n=norm(v(u.y,-u.x,0));s(cap(p,a,e,1.7f,1.5f),WD,6);V l=v(dot(p-e,n),dot(p-e,u),p.z-e.z);s(box(l-v(0,1,0),v(6.8f,3,3.2f),.7f),IR,7);
  },PNT{
    if(c.part==1)bark(c,v(0,-30,0),v(0,-17,0),18);
    if(c.part==3){V q=ry(c.p-v(0,6,0),.42f);c.dt+=(fbm(c.p*.14f)-.5f)*1.2f;if(dot(c.n,norm(q*v(1,1,1)))<-.2f&&false)c.dt-=2;F ex=fabsf(q.x);F r=len2((ex-5.4f)/5.4f,(q.y-.5f)/4.1f);if(q.z>6&&r>.98f&&r<1.18f)c.dt-=1;V nn=ry(c.n,.42f);if(nn.z<-.2f&&q.y<2)c.dt-=2.6f;}
    if(c.part==8){V q=ry(c.p-v(0,6,0),.42f);F a=atan2f(q.y-4,q.z+1.5f);c.dt+=fr(a*5.4f)<.34f?-1.2f:.3f;} if(c.mat==WD)wood(c,v(.4f,1,-.2f),.8f);
  },{.e=14,.ox=4,.oy=2.6f,.k=.95f});
  // bowyer: a quiver of red-feathered arrows, a bow stave and shavings on the bench
  render("_bowy",GEO{
    s(box(p-v(0,-25.5f,2),v(29,2.6f,12),.8f),WD,1);for(int k=-1;k<2;k+=2)s(box(p-v(k*22,-30,2),v(2.6f,3,9),.5f),WD,2);
    V a=v(-9,-22.6f,2),b=v(-13.5f,8,0);V u=norm(b-a);F t=dot(p-a,u);V q=p-a-u*t;F L=len(b-a);F r=len2(q.x,q.z*1.25f);F R=mix(6,8.4f,cl(t/L));F d=mx(r-R,fabsf(t-L/2)-L/2);d=mx(d,-mx(r-R+1.1f,-(t-L+4)));s(d*.8f-.2f,HD,3);s(mx(fabsf(r-R-.1f)-.9f,fabsf(t-L+2.2f)-1.6f),LR,4);s(mx(fabsf(r-R-.1f)-.9f,fabsf(t-3.4f)-1.5f),LR,5);s(mx(fabsf(r-R-.1f)-.7f,fabsf(t-L*.55f)-.8f),GD,6);
    static const F A_[6][3]={{-4.6f,-1,0},{0,2.5f,2.2f},{4.6f,-.5f,.6f},{-2.2f,-2.4f,-3},{2.6f,3,-2.6f},{.4f,-3,3.4f}};
    for(int i=0;i<6;i++){V s0=b+v(A_[i][0]*.8f,-6,A_[i][2]),s1=s0+u*(24+A_[i][1]*1.3f)+v(A_[i][0]*.34f,0,0);V w=norm(s1-s0);s(rod(p,s0,s1,.75f),WD,10+i);V o=p-s1;F tt=dot(o,w);V e=o-w*tt;F k=fabsf(tt+4.6f)-4.4f;F fx=mn(mx(fabsf(e.z)-.35f,fabsf(e.x)-2.6f-mn(0,tt+6)*.3f),mx(fabsf(e.x)-.35f,fabsf(e.z)-2.6f));s(mx(fx,k)*.8f,i%3==1?LN:LR,20+i);}
    s(rod(p,v(6,-21.6f,12),v(16,-21.6f,9),1),WD,40);
  },PNT{
    if(c.part==3){c.dt+=(fbm(c.p*.3f)-.5f)*1.8f;V a=v(-9,-22.6f,2),b=v(-13.5f,8,0);V u=norm(b-a);F t=dot(c.p-a,u);V q=c.p-a-u*t;if(fabsf(q.x-3.2f)<.5f&&fr(t/2.2f)<.55f)c.dt+=1.6f;}
    if(c.mat==WD&&c.part<3)wood(c,v(1,0,0),1.2f);if(c.part>=20&&c.part<30)c.dt+=.3f;
  },{.e=14,.oy=1.6f,.k=1.0f});
  // rice paddies: three terraces of water with young rice
  render("_paddy",GEO{
    V q=ry(p-v(0,-18,0),PI/4);static const F L[3][4]={{21.5f,0,0,-2},{21.5f,9,0,5},{21.5f,17,0,12}};
    for(int i=0;i<3;i++){F zc=i==0?0:i==1?7:14.2f;F hz=21.5f-zc;F top=-3+i*7.4f;V o=q-v(zc,0,0);F b=box(v(o.x,q.y-(top-11)*.5f-0,q.z),v(hz,(top+11)*.5f,21.5f),1)+(fbm(p*.25f)-.5f)*1.2f*ss(top-2,top-7,q.y);
      F in=box(v(o.x,q.y-top,q.z),v(hz-2.4f,1.5f,19),.6f);if(i==2)in=mx(in,-box(q-v(14.4f,top,-14),v(6,9,6.4f)));s(mx(b,-in)*.9f,EA,1+i);s(box(v(o.x,q.y-(top-1.7f),q.z),v(hz-2.2f,.6f,19.2f)),BL,11+i);}
    {V o=q-v(14,11.8f,-13.6f);s(box(o-v(0,5,0),v(4.8f,5.4f,5.2f)),BA,20);s(box(o-v(-4.9f,4,0),v(.7f,4,1.9f)),BP,21);F h=o.y-9.4f;F rr=mx(fabsf(o.x),fabsf(o.z)*.94f);s(mx((rr-(8.6f*(1-h/10.5f)+.2f))*.62f,-h)+(ns(v(o.x*1.2f,h*.2f,o.z*1.2f))-.5f)*.8f,SW,22);s(cap(o,v(0,18.4f,-2.4f),v(0,18.4f,2.4f),1.1f),RP,23);}
  },PNT{
    V q=ry(c.p-v(0,-18,0),PI/4);if(c.part==20){V o=q-v(14,11.8f,-13.6f);c.dt+=fr((fabsf(c.n.x-c.n.z)>0?(o.x+o.z):0)/2.1f)<.28f?-1.5f:.2f;}else if(c.part==22){V o=q-v(14,11.8f,-13.6f);F h=o.y-9.4f;c.dt+=(ns(v(o.x*1.1f,h*.25f,o.z*1.1f))-.5f)*2.4f;if(fabsf(h-3.4f)<.4f||fabsf(h-6.8f)<.4f)c.dt-=1;}
    else if(c.part<4){F top=-3+(c.part-1)*7.4f;if(c.n.y>.5f||q.y>top-1.6f-ns(c.p*.7f)*1.6f){c.mat=DG;c.dt+=(ns(c.p*.6f)-.5f)*2.2f;}else{stone(c,1.1f,.12f);if(fabsf(q.y-top+5)<.6f)c.dt-=.6f;}}
    else if(c.mat==BL){c.dt+=(ns(v(q.x*.5f,0,q.z*.14f))-.5f)*2.2f+.2f;}
  },{.oy=-.5f,.k=1.02f});
  // salt works: shallow pans, white cones raked together
  render("_salt",GEO{
    V q=ry(p-v(0,-19,0),PI/4);F b=box(q,v(21.5f,5.5f,21.5f),1)+(fbm(p*.25f)-.5f)*1.2f*ss(3,-2,q.y);F pans=1e9;for(int i=0;i<4;i++)pans=mn(pans,box(q-v(i&1?10:-10,5.6f,i&2?10:-10),v(8.4f,2,8.4f),.6f));s(mx(b,-pans)*.9f,EA,1);
    for(int i=0;i<4;i++)s(box(q-v(i&1?10:-10,3.9f,i&2?10:-10),v(8.6f,.5f,8.6f)),i==2?FL:BL,2+i);
    static const F C[4][5]={{-10,-10,8.8f,17.5f,0},{10,-10,9,22,0},{10,10,8.4f,16,0},{-11.5f,12,6.4f,9.5f,0}};for(int i=0;i<4;i++){V o=q-v(C[i][0],4.2f,C[i][1]);F r=len2(o.x,o.z);F d=(r-(C[i][2]*(1-cl(o.y/C[i][3]))))*.7f;d=mx(d,mx(-o.y,o.y-C[i][3]));s(d+(ns(p*.6f)-.5f)*.9f,PC,10+i);}
    V a=v(22,-17,16),e=v(13.5f,25,6);V u=norm(e-a);s(cap(p,a,e,1.3f),WD,20);V sd=norm(v(.8f,.1f,-.6f));s(cap(p,a-sd*6,a+sd*6,1.5f),WD,21);for(int i=0;i<5;i++){V k=a-sd*5+sd*(i*2.5f);s(cap(p,k,k-u*4.4f,.8f,.6f),WD,22);}
  },PNT{
    V q=ry(c.p-v(0,-19,0),PI/4);if(c.part==1){if(c.n.y>.5f||q.y>4.4f){c.mat=SK;c.dt+=-.6f+(fbm(c.p*.5f)-.5f)*2.4f;}else stone(c,1.1f,.12f);}if(c.mat==BL)c.dt+=.8f+(ns(v(q.x*.2f,0,q.z*.5f))-.5f)*2.2f;if(c.mat==FL)grit(c,.8f,1.2f);
    if(c.mat==PC)c.dt+=(h3(floorf(c.p.x),floorf(c.p.y),floorf(c.p.z))-.5f)*1.3f;if(c.mat==WD)wood(c,v(-.4f,1,0),.8f);
  },{.oy=-.5f,.k=1.03f});
  // mulberry farm: a pruned tree, a basket of its leaves
  render("_mulb",GEO{
    s(cyl(p-v(0,-27,0),29.5f,2.4f,1.6f)+(fbm(p*.3f)-.5f)*1.8f,DG,1);
    static Tube t({v(-5,-26,0),v(-6.5f,-17,1),v(-4,-9,0),v(-6,-2,0)},5,3.6f);F tr=t(p);for(int k=0;k<4;k++){F a=k*1.6f+.4f;tr=smin(tr,cap(p,v(-6,-5,0),v(-6+cosf(a)*10,5,sinf(a)*8),2.8f,1.4f),1.6f);}s(tr+(ns(v(p.x*.8f,p.y*.22f,p.z*.8f))-.5f)*1.3f,BK,2);
    static const F L[7][4]={{-16,8,3,10.5f},{-4,15,-2,12},{8,9,2,10.5f},{-6,7,8,10},{-12,17,-4,9},{4,19,-4,9},{12,15,-4,7.5f}};F d=1e9;for(int i=0;i<7;i++)d=smin(d,sph(p-v(L[i][0],L[i][1],L[i][2]),L[i][3]),3);if(d<4){Cell e=cells(p*.24f);d-=(1-ss(0,.8f,e.a))*2.6f;}s(d*.7f,LG,3);
    static Prof bk({{6.4f,-25},{9.6f,-13.6f},{8.4f,-13.6f},{5.6f,-22}});V o=p-v(16.5f,0,14);F a=atan2f(o.z,o.x);s((bk(o)-sinf(a*9+(fr(p.y/3.6f)<.5f?PI:0))*.4f)*.8f,RP,4);s(tor(o-v(0,-13.6f,0),9.3f,1.2f),RP,5);for(int i=0;i<9;i++){F b=i*2.4f,r=sqrtf(i/9.f)*7;V l=o-v(cosf(b)*r,-12+3*(1-r/8),sinf(b)*r);l=rx(ry(l,b),.5f);s(ell(l,v(3.4f,1,4.4f))*.85f,LG,20+i);}
  },PNT{
    if(c.part==1)c.dt+=(fbm(c.p*.45f)-.5f)*4;if(c.part==3){Cell e=cells(c.p*.24f);c.dt+=(e.id-.5f)*1.5f-.2f;Cell b=cells(c.p*.16f+v(5,5,5));if(b.a<.16f&&c.n.z>.1f){c.mat=PU;c.dt=-.2f;}}
    if(c.part==4){F a=atan2f(c.p.z-14,c.p.x-16.5f);c.dt+=fr(a*9/(2*PI)+(fr(c.p.y/3.6f)<.5f?0:.5f))<.5f?.5f:-.8f;}if(c.part>=20)c.dt+=(hs(c.part*3)-.5f)*1.4f;
  },{.e=20,.oy=1.5f,.k=1.0f});
  // bamboo cutter: a tied bundle of poles, the billhook in one of them
  static const V BU=norm(v(.86f,.0f,-.5f));static const F BP_[7][2]={{-6,-19},{4.4f,-19.4f},{14,-19},{-1,-10.6f},{9.4f,-10.6f},{4,-2.4f},{-15,-19.6f}};
  render("_bamc",GEO{
    V sd=v(.5f,0,.86f);for(int i=0;i<7;i++){V c0=sd*(BP_[i][0]*.98f)+v(0,BP_[i][1],0)-BU*(26+(i*5%4));V b=c0+BU*(52+(i*3%5)*1.4f);F t=dot(p-c0,BU);V q=p-c0-BU*t;F r=len(q);F L=len(b-c0);F kn=fabsf(md(t+i*4,14)-7);F R=4.9f+.6f*expf(-kn*kn*.7f);F d=mx(r-R,fabsf(t-L/2)-L/2);d=mx(d,-mx(r-3.1f,mx(-(t+1),t-9)));s(d*.9f,BA,1+i);}
    for(int k=0;k<2;k++){F T=k?11:-11;F t=dot(p-v(2,-12,3),BU);V q=p-v(2,-12,3)-BU*t;F x=dot(q,sd),y=q.y;F dd=len2(mx(fabsf(x)-9+mx(0,y)*.62f,0),mx(fabsf(y+.5f)-6.4f,0))-6.6f;s(len2(dd,t-T)-1.3f,RP,20+k);}
    V a=v(9,4,6),e=v(27,23,3);V u=norm(e-a),n=norm(v(-u.y,u.x,0));s(cap(p,a+u*10,e,1.9f,2.3f),WD,30);V q=p-a;F X_=dot(q,u),Y_=dot(q,n);F bl=mx(mx(fabsf(X_+1)-12,-(Y_+1.6f)),Y_-(5.4f+.6f*sinf(X_*.3f)));s(mx(bl,fabsf(q.z)-1)*.9f,IR,31);
  },PNT{
    if(c.mat==BA){int i=c.part-1;V sd=v(.5f,0,.86f);V c0=sd*(BP_[i][0]*.98f)+v(0,BP_[i][1],0)-BU*(26+(i*5%4));F t=dot(c.p-c0,BU);V q=c.p-c0-BU*t;F kn=md(t+i*4,14)-7;if(fabsf(dot(c.n,BU))>.7f){if(t<2&&len(q)>3)c.mat=EN,c.dt+=.4f;}else{if(fabsf(kn)<.6f)c.dt-=2;else if(kn>.5f&&kn<1.9f)c.dt+=.8f;c.dt+=(ns(v(q.x*.8f,t*.06f,q.y))-.5f)*1.2f-.1f;}if(t<9&&len(q)<3.3f&&t>.3f)c.dt-=2;}
    if(c.mat==RP)c.dt+=fr((c.p.x+c.p.y*1.5f)/2.6f)<.4f?-1:.3f;if(c.part==31){V a=v(9,4,6),e=v(27,23,3);V u=norm(e-a),n=norm(v(-u.y,u.x,0));if(dot(c.p-a,n)<.2f)c.dt+=1.5f;else c.dt-=.4f;}
  },{.e=27,.ox=-1,.oy=-5,.k=1.04f});
  // incense garden: raised beds of herbs within a low bamboo fence
  render("_herb",GEO{
    V q=ry(p-v(0,-20,0),PI/4);s(box(q,v(21,4.5f,21),1)+(fbm(p*.25f)-.5f)*1.2f*ss(2,-2,q.y),EA,1);for(int i=0;i<3;i++)s(box(q-v(-12.6f+i*12.6f,5,0),v(4.2f,1.7f,18),1.2f)+(ns(p*.5f)-.5f)*.8f,EA,2+i);
    for(int k=0;k<2;k++)for(int i=0;i<6;i++){F x=-20+i*8;V a=k?v(x,3,20.4f):v(-20.4f,3,x);s(cap(q,a,a+v(0,9,0),1),BA,10+k);}
    for(int k=0;k<2;k++)for(int j=0;j<2;j++){F y=6.4f+j*3.6f;s(k?cap(q,v(-21,y,21),v(21,y,21),.75f):cap(q,v(-21,y,-21),v(-21,y,21),.75f),BA,12+k);}
    {V o=q-v(15.4f,4.6f,-15.4f);s(box(o-v(0,1.2f,0),v(5,1.6f,5),.5f),ST,30);s(rod(o,v(0,2,0),v(0,15,0),2.3f),ST,31);s(box(o-v(0,15.6f,0),v(4.8f,1.3f,4.8f),.5f),ST,32);s(box(o-v(0,19.6f,0),v(3.4f,3.2f,3.4f)),ST,33);s(mn(box(o-v(-3.3f,19.6f,0),v(.6f,2,1.7f)),box(o-v(0,19.6f,3.3f),v(1.7f,2,.6f))),FI,34);F h=o.y-22.6f;F r=mx(fabsf(o.x),fabsf(o.z));s(mx((r-(7.4f*(1-h/7.6f)+.2f*h))*.7f,-h),ST,35);s(sph(o-v(0,30.6f,0),1.9f),ST,36);}
  },PNT{
    V q=ry(c.p-v(0,-20,0),PI/4);if(c.part>=30&&c.mat==ST){stone(c,.8f,.06f);if(ns(c.p*.35f)>.62f&&c.n.y>.2f){c.mat=DG;}}else if(c.part==1){if(c.n.y>.5f){c.mat=SK;c.dt-=1.6f;c.dt+=(fbm(c.p*.5f)-.5f)*2;}else if(q.y>3-ns(c.p*.7f)*2){c.mat=DG;}else stone(c,1.1f,.12f);}else if(c.mat==EA)c.dt+=(ns(c.p*.6f)-.5f)*2-.4f;
  },{.oy=0,.k=1.03f});
  // jade mine: a seam of jade in the rock face, blocks on a barrow
  render("jade_mine",GEO{
    F h=rock(p-v(-3,-6,-9),v(28,33,18),17,36,.8f);h=mn(h,rock(p-v(19,-16,-4),v(13,17,12),5,22,.82f));h=mx(h,-(p.y+27));s(h*.9f,ST,1);
    V o=ry(p-v(6,-17,14),-.35f);s(box(o,v(12,1.4f,7.4f),.5f),WD,2);for(int k=-1;k<2;k+=2)s(box(rx(o-v(0,3.4f,k*7.8f),k*-.25f),v(12.6f,3.6f,.9f),.3f),WD,3+k);s(box(rz(o-v(-12.4f,3,0),.25f),v(.9f,3.4f,7),.3f),WD,5);
    s(cyl(rx(o-v(-9,-7,8.4f),PI/2),5.6f,1,.4f)>0?mx(cyl(rx(o-v(-8,-5.6f,9.6f),PI/2),5.8f,1.1f,.4f),-1e9f):cyl(rx(o-v(-8,-5.6f,9.6f),PI/2),5.8f,1.1f,.4f),WD,6);for(int k=-1;k<2;k+=2)s(cap(o,v(11,.6f,k*5.4f),v(24,3.4f,k*6),1.2f),WD,7);s(cap(o,v(9,0,7),v(10,-8.4f,8),1.2f),WD,8);
    static const F K[6][5]={{-6,5.4f,-1,5.4f,3},{3,5,1.6f,5.6f,5},{9,4,-2,4,7},{-1,10.6f,0,4.6f,9},{-9.5f,4,3.6f,3.6f,11},{6,9.6f,1,3.4f,13}};for(int i=0;i<6;i++)s(rock(o-v(K[i][0],K[i][1],K[i][2]),v(K[i][3],K[i][3]*.85f,K[i][3]),K[i][4]*11,13,.84f),JD,20+i);
  },PNT{
    if(c.part==1){stone(c,1.2f,.05f);F w=c.p.y*.11f+c.p.x*.075f+(fbm(c.p*.09f)-.5f)*1.5f;F e=fabsf(w-.55f);if(e<.2f){c.mat=JD;c.dt+=.3f+(ns(c.p*.5f)-.5f)*1.4f;}else if(e<.27f)c.dt-=1.4f;F e2=fabsf(w+.72f);if(e2<.09f){c.mat=JD;c.dt-=.2f;}if(c.n.y>.7f&&c.mat==ST&&fbm(c.p*.3f)>.5f)c.mat=DG;}
    if(c.mat==WD)wood(c,v(1,0,.35f),1);if(c.part>=20){c.dt+=(ns(c.p*.35f)-.5f)*1.6f+.1f;}
  },{.e=22,.oy=-3.5f,.k=.98f});
  puts("");
}
