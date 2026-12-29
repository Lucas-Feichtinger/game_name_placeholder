#include "body.h"
static const F K_=.9f;
static F beard(V q,F lo=7.5f,F wide=8.4f){F ax=fabsf(q.x);F b=smin(ell(q-v(0,-8.6f-(lo-7.5f)*.6f,5),v(wide,lo,6.4f)),ell(v(ax-7.4f,q.y+3,q.z-2.6f),v(2.5f,6.4f,4.2f)),2.5f);b=smax(b,-ell(q-v(0,-5.7f,12.8f),v(3.1f,1.5f,3.6f)),.6f);b=smax(b,-ell(v(ax-4.4f,q.y+1.2f,q.z-11),v(4,3.4f,4)),.8f);return b+strands(q)*1.1f;}
static F mous(V q){F ax=fabsf(q.x);return cap(v(ax,q.y,q.z),v(.7f,-4.5f,11.9f),v(5.4f,-6.6f,9.4f),1.35f,.7f);}
static void skin(Smp&c,F up=.5f){if(c.mat==SN||c.mat==SA)c.dt+=up;}
static void folds(Smp&c,V o,F n=9,F amt=1.1f){V q=c.p-o;F a=atan2f(q.x,-q.y);c.dt+=sinf(a*n+len2(q.x,q.y)*.12f+ns(c.p*.12f)*3)*amt;}
static F spearhead(V p,V b,V u,F w0=3,F L=15){V q=p-b;F t=dot(q,u);V e=q-u*t;F w=t<4?mix(.9f,w0,cl(t/4)):mix(w0,0,cl((t-4)/(L-4)));return mx(len2(e.x,e.z*2.4f)-w,mx(-t,t-L))*.6f;}
static F disc(V p,V c,V dn,F R,F bow,F*rr){V q=p-c;F t=dot(q,dn);V e=q-dn*t;F r=len(e);*rr=r;F sag=t-bow*(1-(r/R)*(r/R));return mx(mx(r-R,sag-1.2f),-(t+1.8f))*.75f;}
static F scarf(V q){F d=ell(q-v(0,4.2f,-1.4f),v(11.8f,11.8f,12.8f));F cut=-(q.y-5.6f-q.z*.12f+mx(0,-q.z-2)*.9f);return smax(d,cut,.8f);}
int main(){
  const Opt O{.e=8,.ox=1.5f,.oy=1.5f,.sh=.5f,.k=K_};
  // hoplite: Corinthian helmet with a red crest, round shield, spear
  render("_hop",GEO{HEAD
    H(face(q),SN,1);H(beard(q,9,6.6f),HB,2);s(neck(p)*.9f,SN,3);s(chest(p,1)*.85f,BZ,4);F cw=chest(p,2.6f);cw=mx(cw,-(fabsf(p.x+1)-12.5f+(p.y+20)*-.25f));s(cw*.85f,LR,5);
    {V h=q-v(0,.4f,-.6f);F sk=ell(h-v(0,4.4f,.5f),v(12.5f,13.2f,15)),nk=ell(h-v(0,-5.4f,.9f),v(11.7f,13.8f,14.4f));F d=smin(sk,nk,3);F in=mn(ell(h-v(0,3.6f,.3f),v(11.2f,11.6f,13.3f)),ell(h-v(0,-7,.6f),v(10.2f,13.8f,12.6f)));d=mx(d,-in);F x=fabsf(h.x);d=mx(d,h.z>-1?-(h.y+13.6f-x*.25f):-(h.y+11));
      F eye=mx(ell(v(x-4.5f,h.y-.8f+(x-4.4f)*.14f,0),v(3.6f,2.3f,20)),-h.z);F slit=mx(x-1.15f-mx(0,-h.y-7)*.1f,mx(h.y+1.2f,-h.z));d=smax(d,-eye,.35f);d=mx(d,-slit);d=mn(d,box(rx(h-v(0,-1.8f,14.7f),-.1f),v(1.25f,4.2f,1.3f),.6f));H(d,BZ,6);
      F yy=h.y-3.6f,zz=h.z+1.2f;F r=len2(yy,zz*.96f);F lo=zz>0?(yy-zz*.5f):(yy+13+zz*.2f);H(mx(mx(r-20.4f,14.1f-r),mx(fabsf(h.x)-2.1f,-lo))*.8f-.3f,LR,7);H(mx(fabsf(r-14.1f)-.9f,mx(fabsf(h.x)-2.6f,-lo-1.1f))*.8f,GD,8);}
    V b=v(-29,9,9);V u=norm(v(.02f,1,-.05f));s(rod(p,b-u*60,b,1.35f),WD,9);s(spearhead(p,b,u,3.4f,17),IR,10);
    F r;V dn=norm(v(-.16f,.1f,.98f));s(disc(p,v(15,-27,13),dn,16.4f,5,&r),LR,11);s(len2(r-15.7f,dot(p-v(15,-27,13),dn)-.6f)-1.7f,GD,12);
  },PNT{skin(c,1);V q=hl(c.p);if(c.mat==HB)c.dt+=strands(q)*2;if(c.part==5)folds(c,v(c.p.x>0?10:-10,-9,0),9,.9f);if(c.part==4&&fabsf(c.p.y+26)<.6f)c.dt-=1;
    if(c.part==6){V h=q-v(0,.4f,-.6f);F x=fabsf(h.x);F r=len2((x-4.6f)/5,(h.y-.8f)/3.6f);if(h.z>5&&r>.92f&&r<1.2f)c.dt-=.9f;c.dt+=.9f+(fbm(c.p*.16f)-.5f);}if(c.part==7){V h=q-v(0,.4f,-.6f);F a=atan2f(h.y-3.6f,h.z+1.2f);c.dt+=fr(a*5.2f)<.34f?-1.2f:.35f;}
    if(c.part==11){V dn=norm(v(-.16f,.1f,.98f));V w=c.p-v(15,-27,13);V e=w-dn*dot(w,dn);F x=e.x,y=e.y-1.5f;F l=fabsf(fabsf(x)*.9f+(y-9)*.44f);if(y<9.4f&&y>-9&&l<1.8f){c.mat=SL;c.dt+=.2f;}}if(c.mat==WD)wood(c,v(0,1,0),.8f);},O);
  // archer: pointed felt cap with side flaps, ochre coat, quiver on the back
  render("_arch",GEO{HEAD
    H(face(q),SN,1);H(beard(q,6.2f,7.8f),HB,2);H(mous(q),HB,3);s(neck(p)*.9f,SN,4);s(chest(p)*.9f,SN,5);F t=chest(p,1.2f);t=smax(t,-ell(p-v(-1,-14,8),v(10,8,13)),1);s(t*.85f,GN,6);
    {V a=v(10,-20,11),b=v(-16,-40,15);s(mx(cap(p,v(13,-17,3),v(-15,-40,13),2.5f),-chest(p,1.6f)-3.4f)*.8f,HD,7);}
    {F d=ell(q-v(0,4.2f,-1.4f),v(11.7f,11.6f,12.6f));F tip=cap(q,v(0,11,-1),v(3.2f,21.5f,-.4f),7.6f,2.3f);tip=smin(tip,cap(q,v(3.2f,21.5f,-.4f),v(6.6f,22.6f,1),2.3f,1.5f),1);d=smin(d,tip,3);F ax=fabsf(q.x);F cut=-(q.y-6.4f);F fl=ell(v(ax-10.4f,q.y+2.6f,q.z+.8f),v(1.7f,11,5.4f));d=smax(d,cut,.8f);H(smin(d,fl,1),WH,8);}
    {V b=v(21,-8,-9),u=norm(v(.34f,1,-.05f));V w=p-b;F tt=dot(w,u);V e=w-u*tt;F r=len(e);s(mx(r-6,mx(-tt-34,tt-4))*.9f,HD,9);s(mx(fabsf(r-6)-.9f,fabsf(tt-2.6f)-1.5f),LR,10);for(int i=0;i<4;i++){V a=b+v((i-1.5f)*2.7f,2,(i%2)*2.4f);V s1=a+u*(13+(i%3)*1.6f);s(rod(p,a-u*4,s1,.7f),WD,11);V o=p-s1;F k=dot(o,u);V g=o-u*k;F kk=fabsf(k+4)-4.2f;s(mx(mn(mx(fabsf(g.z)-.4f,fabsf(g.x)-2.1f),mx(fabsf(g.x)-.4f,fabsf(g.z)-2.1f)),kk)*.8f,i%2?LN:LR,12+i);}}
  },PNT{skin(c,c.part==1?.9f:.6f);V q=hl(c.p);if(c.mat==HB)c.dt+=strands(q)*2+.4f;if(c.part==6)folds(c,v(-2,-6,0),9,.8f);
    if(c.part==8){c.dt+=(ns(c.p*.4f)-.5f)-.5f;if(fabsf(q.y-8)<1.5f&&fabsf(q.x)<11.4f&&q.z>-2){c.mat=LR;F z=fr(atan2f(q.x,q.z+1)*3.2f);if(fabsf(q.y-8-(fabsf(z-.5f)*4-1)*.9f)<.6f){c.mat=SL;}}if(q.y<4&&fabsf(q.y+8)<1){c.mat=LR;}}},O);
  // the Telchines: hounds of the sea with wet blue skin. The guard: pricked ears, green bronze, a mane of weed, a trident
  static auto hq=[](V p){return ry((p-v(3,1.5f,0))*(1/HS),-.86f);};
  static auto dog=[](V q,F lg){F ax=fabsf(q.x);F d=smin(ell(q-v(0,4,-1.5f),v(9.4f,9.2f,9.8f)),cap(q,v(0,1,6),v(0,-1.6f,8+lg),5.4f,3.6f),3);d=smin(d,ell(v(ax-3.6f,q.y+1.6f,q.z-9-lg*.5f),v(2.6f,2.8f,5)),1.5f);d=smin(d,cap(v(ax,q.y,q.z),v(1.4f,7.6f,7.2f),v(6.2f,8,4.6f),1.7f),1.2f);return smax(d,-ell(v(ax-4.6f,q.y-4.8f,q.z-9.6f),v(2.4f,1.8f,2.4f)),.8f);};
  render("_guard",GEO{V q=hq(p);auto H=[&](F d,int m,int k){s(d*HS*.8f,m,k);};F ax=fabsf(q.x);H(dog(q,8),WB,1);H(cap(q,v(0,-5,6),v(0,-6.6f,13.4f),3.4f,1.9f),WB,2);H(ell(q-v(0,.8f,18.8f),v(2.5f,2,2)),BA2,3);
    {V o=rz(v(ax,q.y,q.z)-v(6.6f,10,-3),-.3f);F h=cl(o.y/17);F w=mix(4.6f,.5f,h*h*.7f+h*.3f);F d=mx(len2(o.x,o.z*1.4f)-w,mx(-o.y-3,o.y-17));d=mx(d,-(len2(o.x,(o.z-3.6f)*1.2f)-w*.86f));H(d*.7f,WB,4);}
    s(neck(p)*.9f,WB,5);s(chest(p)*.9f,WB,6);F t=chest(p,1.4f);t=mx(t,fabsf(p.x)-18.5f);t=smax(t,-ell(p-v(0,-14,8),v(9.5f,8.5f,13)),1);s(t*.85f,IV,7);for(int k=-1;k<2;k+=2)s(ell(p-v(k*22,-24.5f,-2),v(8,6.4f,8.4f)),k<0?GR:SH,8+(k>0));
    for(int i=0;i<9;i++){F a=-1.5f+i*.36f;V b=v(3+sinf(a)*13,-9-3*cosf(a),1+cosf(a)*7);s(cap(p,b+v(0,5,-3),b+v(sinf(a)*3,-5-2.6f*(i%3),1),2.5f,1.1f),KP,20+i);}
    V b=v(-27,8,9);V u=v(0,1,0);s(rod(p,b-u*60,b,1.4f),OW,11);s(cap(p,b+v(-7,0,0),b+v(7,0,0),1.6f),GR,12);for(int k=-1;k<2;k++){V o=p-(b+v(k*7,0,0));F L=k?14:19;s(cap(o,v(0,0,0),v(0,L-5,0),1.4f),k?GR:BZ,13);F tt=o.y-(L-7);F w=tt<2?2.6f*cl(tt/2+.4f):2.6f*(1-(tt-2)/7);s(mx(len2(o.x,o.z*1.8f)-w,mx(-tt,tt-9))*.6f,BZ,14);}
    s(ell(p-v(-25.6f,-21,10),v(4.2f,3.6f,4)),WB,15);s(smin(cap(p,v(-22,-27,0),v(-31,-34,6),4.6f,3.8f),cap(p,v(-31,-34,6),v(-26.5f,-23,9),3.8f,2.8f),2),WB,16);s(cap(p,v(-30.4f,-31,8.5f),v(-28,-25.4f,10),4.4f,3.6f),IV,17);
  },PNT{V q=hq(c.p);if(c.mat==WB){c.dt+=.25f+(ns(c.p*.3f)-.5f)*1.1f;if(c.part==1&&(q.z>12||q.y<-2))c.dt+=.6f;if(c.part==4&&c.n.z>.1f&&fabsf(c.n.x)<.75f)c.dt-=.9f;}if(c.part==7){F y=c.p.y;c.dt+=.2f;if(fr(y/4.4f)<.24f){c.dt-=1.2f;}else if(h3(floorf(c.p.x/3),floorf(y/3),4)<.3f){c.mat=BZ;c.dt-=.1f;}}if(c.part==9){V o=c.p-v(22,-31,-2);if(fr(atan2f(o.x,o.y+7)*2.6f)<.36f)c.dt-=1.8f;c.dt+=.4f;}},O);
  // the raider: a bull of a seal, no ears to speak of but a crest of fins, a smith's hammer on his shoulder, a scallop as shield
  render("_raid",GEO{V q=hq(p);auto H=[&](F d,int m,int k){s(d*HS*.8f,m,k);};F ax=fabsf(q.x);F d=smin(dog(q,3),ell(q-v(0,-4,0),v(10.4f,8,9.6f)),3);H(d,WB,1);H(cap(q,v(0,-5,5),v(0,-6.4f,9.4f),4.4f,2.8f),WB,2);H(ell(q-v(0,1.4f,13.8f),v(3,2.2f,2)),BA2,3);
    for(int k=0;k<2;k++)H(cap(v(ax,q.y,q.z),v(3.6f,-4.6f,11.2f),v(3.4f,-8.4f,12.2f),1,.4f),LN,16);
    {F a=atan2f(q.y-3,q.z+1.5f),r=len2(q.y-3,q.z+1.5f);F g=(a-.9f)/2.1f;F R=11+7*powf(cl(sinf(cl(g)*PI)),.7f)*(.35f+.65f*fabsf(cosf(g*PI*3.f)));H(mx(mx(fabsf(q.x)-.8f,r-R),mx(-g,g-1)*8)*.6f,GR,4);}
    {V o=rz(v(ax,q.y,q.z)-v(8.4f,6.4f,-2.4f),-1.5f);F h=cl(o.y/9);F w=mix(3.4f,.5f,h);H(mx(len2(o.x,o.z*1.5f)-w,mx(-o.y-2,o.y-9))*.7f,GR,17);}
    s(neck(p)-1.6f,WB,5);s(chest(p,1)*.9f,WB,6);F t=chest(p,2);t=mx(t,fabsf(p.x+1)-11.5f+(p.y+20)*.15f);t=mx(t,p.y+20.5f);s(t*.85f,IV,7);for(int k=-1;k<2;k+=2)s(cap(p,v(k*8.f,-21,7),v(k*10.f,-15.6f,-6),1.7f),HD,8);
    V b=v(-25,17,9);V u=norm(v(-.16f,1,-.05f));s(rod(p,b-u*56,b+u*3,1.8f),LN,11);{V o=p-b;V x=norm(v(1,.16f,.25f)),z=cross(x,u);V l=v(dot(o,x),dot(o,u),dot(o,z));s(box(l,v(8.6f,5.4f,5.4f),1.2f),IR,12);s(box(v(fabsf(l.x)-9.4f,l.y,l.z),v(1.9f,6.4f,6.4f),.9f),BZ,13);}
    s(ell(p-v(-20.6f,-14,10),v(4.4f,3.8f,4.2f)),WB,15);s(smin(cap(p,v(-21,-26,0),v(-29,-32,5),5,4.4f),cap(p,v(-29,-32,5),v(-21.6f,-17,8.6f),4.4f,3),2),WB,18);s(cap(p,v(-26.6f,-26,7.4f),v(-23.4f,-19.6f,9),4.5f,3.8f),IV,19);
    {V o=rx(ry(p-v(16.5f,-33,14),.1f),-.12f);F a=atan2f(o.x,o.y),r=len2(o.x,o.y);F R=20*(1-.12f*powf(fabsf(a)/1.5f,3))+.9f*fabsf(cosf(a*5.5f));F z=4.5f*(1-powf(cl(r/20),2))+.7f*fabsf(cosf(a*5.5f))*cl(r/14);F dd=mx(mx(r-R,(fabsf(a)-1.55f)*r),fabsf(o.z-z)-1.1f);s(dd*.55f,SH,14);}
  },PNT{V q=hq(c.p);if(c.mat==WB){c.dt+=.1f+(ns(c.p*.3f)-.5f)*1.2f;if(c.part==1&&q.y>4&&h3(floorf(q.x/2.4f),floorf(q.y/2.4f),floorf(q.z/2.4f))<.2f)c.dt-=1;if(c.part<3&&(q.z>9&&q.y<2))c.dt+=.6f;}if(c.part==4){F a=atan2f(q.y-3,q.z+1.5f);if(len2(q.y-3,q.z+1.5f)<14.6f){c.mat=WB;c.dt-=1;}if(fr((a-.9f)/2.1f*7)<.3f)c.dt+=1.2f;}if(c.part==7){c.dt-=.3f;grit(c,.4f,2);}
    if(c.part==14){V o=rx(ry(c.p-v(16.5f,-33,14),.1f),-.12f);F a=atan2f(o.x,o.y),r=len2(o.x,o.y);c.dt+=.3f;if(fabsf(cosf(a*5.5f))<.36f)c.dt-=1.4f;if(fr(r/6.5f)<.16f)c.dt-=.5f;}if(c.part==12)c.dt-=.9f;},O);
  puts("");
}
