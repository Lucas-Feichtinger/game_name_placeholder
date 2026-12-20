#include "body.h"
static const Opt O{.e=8,.sh=.5f};
static F curls(V q,F d,F k=.34f,F a=1.6f){if(d<3){Cell e=cells(q*k);d-=(1-ss(0,.8f,e.a))*a;}return d*.8f;}
static F beard(V q,F lo=7.5f,F wide=8.4f){F ax=fabsf(q.x);F b=smin(ell(q-v(0,-8.6f-(lo-7.5f)*.6f,5),v(wide,lo,6.4f)),ell(v(ax-7.4f,q.y+3,q.z-2.6f),v(2.5f,6.4f,4.2f)),2.5f);b=smax(b,-ell(q-v(0,-5.7f,12.8f),v(3.1f,1.5f,3.6f)),.6f);b=smax(b,-ell(v(ax-4.4f,q.y+1.2f,q.z-11),v(4,3.4f,4)),.8f);return b+strands(q)*1.1f;}
static F mous(V q){F ax=fabsf(q.x);return cap(v(ax,q.y,q.z),v(.7f,-4.5f,11.9f),v(5.4f,-6.6f,9.4f),1.35f,.7f);}
static void skin(Smp&c,F up=.5f){if(c.mat==SN||c.mat==SA){c.dt+=up;V q=hl(c.p);F r=len(v(fabsf(q.x)-4.8f,q.y+2.9f,0));if(c.part==1&&r<2.1f&&q.z>0)c.dt-=.25f;}}
static void folds(Smp&c,V o,F n=9,F amt=1.1f){V q=c.p-o;F a=atan2f(q.x,-q.y);c.dt+=sinf(a*n+len2(q.x,q.y)*.12f+ns(c.p*.12f)*3)*amt;}
int main(){
  // 1 fishers and herders: straw petasos, brown beard, blue tunic off one shoulder
  render("_p1",GEO{HEAD
    H(face(q),SN,1);s(neck(p)*.9f,SN,2);s(chest(p)*.9f,SN,3);F t=chest(p,1.5f);t=smax(t,-ell(p-v(-1,-15,8),v(11,7,13)),1);t=mx(t,dot(p-v(-11,-21,0),norm(v(-1,.95f,0))));s(t*.85f,FB,4);
    H(beard(q),HB,5);H(mous(q),HB,6);H(hair(q,1.1f,8,-6,1)+strands(q)*.8f,HB,7);
    V h=rx(q-v(0,9.6f,-1.5f),-.1f);F w=.9f*sinf(atan2f(h.z,h.x)*3+1);H(smin(ell(h-v(0,w*ss(8,19,len2(h.x,h.z))-.9f*ss(9,20,len2(h.x,h.z)),0),v(19.4f,1.4f,19.4f)),ell(h-v(0,.6f,0),v(10,7.6f,10.4f)),1.6f),SW,8);H(mx(fabsf(len2(h.x,h.z*.96f)-10.2f)-.9f,fabsf(h.y-1.9f)-1.1f),HD,9);
  },PNT{skin(c,c.part==1?1.3f:.6f);if(c.part==4)folds(c,v(12,-9,0),8,.9f);V q=hl(c.p);if(c.mat==HB)c.dt+=strands(q)*2.4f+.5f;if(c.part==8){F r=len2(q.x,q.z+1.5f);c.dt+=(fr(r*.42f)<.5f?.35f:-.45f)+(ns(v(atan2f(q.z+1.5f,q.x)*7,r*.4f,0))-.5f)*1.6f;}},O);
  // 2 farmers and craftsmen: a woman, hair up in a bun under a band, locks at her temples, terracotta tunic, green wrap
  render("_p2",GEO{HEAD
    F ax=fabsf(q.x);F fc=smin(ell(q-v(0,3.4f,-1.2f),v(10,10.4f,11)),ell(q-v(0,-3.8f,2.2f),v(7.1f,8.6f,7.8f)),3.2f);fc=smax(fc,-ell(v(ax-4.2f,q.y-1.1f,q.z-11.5f),v(3.1f,2,2.2f)),1);fc=smin(fc,ell(v(ax-4.4f,q.y+2.7f,q.z-7),v(3,2.8f,2.4f)),1.8f);fc=smin(fc,cap(q,v(0,2,9.6f),v(0,-2.2f,11.4f),.9f,1.35f),.9f);fc=smin(fc,ell(q-v(0,-6.2f,9.1f),v(2.5f,1.4f,1.2f)),.6f);fc=smin(fc,ell(q-v(0,-10.6f,7),v(2.4f,1.9f,2)),1.4f);H(fc,SN,1);
    s(cap(p,v(.4f,-4,-2),v(0,-19,-4),5.2f,6.4f)*.9f,SN,2);V b_=v(p.x*1.1f,p.y,p.z);s(chest(b_)*.85f+.8f,SN,3);F t=chest(b_,.6f);t=smax(t,-ell(p-v(-1,-13,8),v(13,9,14)),1);s(t*.8f,TC,4);
    F cw=chest(b_,2.2f);cw=mx(cw,-dot(p-v(5,-21,0),norm(v(1,.62f,0))));s(cw*.8f,GN,5);
    F h=hair(q,2,6.4f,-5.5f,1.4f);H(h+strands(v(q.y,q.x,q.z))*1.1f+(ax<.5f&&q.z>0?.6f:0),HB,6);H(sph(q-v(1,13.4f,-9),6)+strands(q)*1.2f,HB,7);
    static Tube l1({v(9.4f,5,5.4f),v(10.4f,-1,6),v(9,-6,6.4f),v(10.6f,-11,5.6f),v(9,-14.5f,5)},2,.8f),l2({v(-9.4f,5,5.4f),v(-10.4f,-1,6),v(-9,-6,6.4f),v(-10.4f,-10,5.6f)},1.9f,.8f);H(l1(q),HB,10);H(l2(q),HB,11);
    V b=rx(q-v(0,9.4f,-1.4f),-.3f);F hb=ell(q-v(0,4,-1.6f),v(12.9f,13.1f,13.9f));H(mx(hb,fabsf(b.y)-1.2f),SL,8);H(sph(q-v(10.8f,-5.4f,1.6f),1.3f),GD,9);
  },PNT{skin(c,.9f);if(c.part==4)folds(c,v(0,-12,0),9,.8f);if(c.part==5){folds(c,v(11,-9,0),10,1.1f);}V q=hl(c.p);if(c.mat==HB)c.dt+=strands(v(q.y*1.1f,q.x,q.z))*2.4f+.6f;},O);
  // 3 citizens: black curls and beard, green tunic, white himation
  render("_p3",GEO{HEAD
    H(face(q),SN,1);s(neck(p)*.9f,SN,2);s(chest(p)*.9f,SN,3);F t=chest(p,1);t=smax(t,-ell(p-v(-1,-14,8),v(11,7.4f,13)),1);s(t*.85f,GN,4);
    F cw=chest(p,2.8f);cw=mx(cw,-dot(p-v(1,-21,0),norm(v(1,.8f,0))));s(cw*.85f,LN,5);
    H(curls(q,beard(q,6.2f,7.9f),.42f,1.2f),HK,6);H(mous(q)+.15f,HK,7);H(curls(q,hair(q,1.1f,8.2f,-5,.2f),.3f,2.1f),HK,8);
  },PNT{skin(c,.6f);if(c.part==4)folds(c,v(0,-10,0),9,.8f);if(c.part==5)folds(c,v(11,-8,0),10,1.1f);V q=hl(c.p);if(c.mat==HK){Cell e=cells(q*(c.part==8?.3f:.42f));c.dt+=.7f+(e.a<.35f?.8f:e.a>.62f?-.9f:0);}},O);
  // 4 merchants and philosophers: long grey beard, high forehead, purple cloak over white
  render("_p4",GEO{HEAD
    H(face(q),SN,1);s(neck(p)*.9f,SN,2);s(chest(p)*.9f,SN,3);F t=chest(p,1);t=smax(t,-ell(p-v(-1,-14,8),v(11,7.4f,13)),1);s(t*.85f,LN,4);
    F cw=chest(p,2.8f);cw=mn(mx(cw,-dot(p-v(5,-21,0),norm(v(1,.5f,0)))),mx(cw,dot(p-v(-13,-21,0),norm(v(1,-.22f,0)))));s(cw*.85f,PU,5);
    H(beard(q,11.5f,8.2f),HG,6);H(mous(q)-.3f,HG,7);F ax=fabsf(q.x);H(smin(ell(v(ax-9.4f,q.y-3,q.z+1.5f),v(3.2f,5.6f,5.6f)),ell(q-v(0,3,-8),v(10.6f,8.4f,6)),2)+strands(q)*1.4f,HG,8);H(cap(v(ax,q.y,q.z),v(2.2f,4.3f,11),v(6.4f,4.9f,8.8f),1.1f,.7f),HG,9);
  },PNT{skin(c,.6f);if(c.part==4)folds(c,v(0,-10,0),8,.8f);if(c.part==5)folds(c,v(c.p.x>0?11:-11,-8,0),9,1.f);V q=hl(c.p);if(c.mat==HG)c.dt+=strands(q)*2.6f+.3f;},O);
  // 5 aristocrats: clean shaven, golden laurel, gold tunic, purple cloak with a brooch
  render("_p5",GEO{HEAD
    H(face(q),SN,1);s(neck(p)*.9f,SN,2);s(chest(p)*.9f,SN,3);F t=chest(p,1);t=smax(t,-ell(p-v(-1,-14,8),v(11,7.4f,13)),1);s(t*.85f,SL,4);
    F cw=chest(p,2.8f);cw=mx(cw,-dot(p-v(-2,-21,0),norm(v(1,.95f,0))));s(cw*.85f,PU,5);s(sph(p-v(9.6f,-21.5f,7),3)*.9f,GD,6);
    H(curls(q,hair(q,1.3f,7.6f,-5,.4f),.27f,2),HB,7);
  },PNT{skin(c,.6f);if(c.part==4)folds(c,v(0,-10,0),9,.8f);if(c.part==5){F e=dot(c.p-v(-2,-21,0),norm(v(1,.95f,0)));if(e<1.7f){c.mat=GD;}else folds(c,v(9.6f,-14,0),8,1.1f);}V q=hl(c.p);if(c.mat==HB){Cell e=cells(q*.27f);c.dt+=.9f+(e.a<.35f?.7f:e.a>.62f?-.9f:0);}},O);
  // 11 rice farmers and fishers: the conical hat, crossed brown jacket
  render("_p11",GEO{HEAD
    H(face(q,.95f),SA,1);s(neck(p)*.9f+.4f,SA,2);s(chest(p)*.9f+.6f,SA,3);F l=chest(p,1),r=chest(p,2.2f);V o=v(0,-30,0);
    l=mx(l,dot(p-v(2,-19,0),norm(v(1,.62f,0))));r=mx(r,-dot(p-v(-3,-19,0),norm(v(1,-.62f,0)))-1e-3f);F nk=ell(p-v(-1,-13,8),v(10,9,14));s(smax(chest(p,1),-nk,1)*.85f,BK,4);
    {V a1=v(-10,-17,3),b1=v(6,-40,11);F c1=cap(p,a1,b1,2.5f);V a2=v(9,-17,3),b2=v(-7,-40,12.4f);F c2=cap(p,a2,b2,2.5f);F sh=chest(p,1.6f);s(mx(c1,-sh-3)*.8f,NV,5);s(mx(c2,-sh-3)*.8f,NV,6);}
    H(hair(q,1,8,-3,1.4f)+strands(q)*.6f,HK,7);
    V h=rx(q-v(0,6.6f,-1.2f),-.06f);F rr=len2(h.x,h.z);F cn=mx((rr-(21.5f-h.y*1.62f))*.5f,-(h.y+(rr-21.5f)*-.0f));cn=mx(cn,-((rr-(19.6f-h.y*1.62f))*.5f));H(mx(cn,h.y-12.6f),SW,8);H(sph(h-v(0,11.9f,0),1.7f),SW,9);
  },PNT{skin(c,c.part==1?1.3f:.6f);if(c.part==4)folds(c,v(0,-8,0),8,.8f);V q=hl(c.p);if(c.mat==HK)c.dt+=.6f;if(c.part==8){V h=q-v(0,6.6f,-1.2f);F rr=len2(h.x,h.z);F a=atan2f(h.z,h.x);c.dt+=(fr(rr*.3f)<.22f?-.9f:.2f)+(fr(a*7)<.2f?-.5f:.1f)+(rr>19.6f?-.6f:0);}},O);
  // 12 artisans and monks: shaven head, orange robe over one shoulder, a string of beads
  render("_p12",GEO{HEAD
    H(face(q,.97f),SA,1);s(neck(p)*.9f,SA,2);s(chest(p)*.9f,SA,3);F t=chest(p,2);t=smax(t,-ell(p-v(-3,-15,8),v(11,7,13)),1);t=mx(t,dot(p-v(-9,-20,0),norm(v(-1,.95f,0))));s(t*.85f,OG,4);
    F e2=mx(chest(p,3.4f),fabsf(dot(p-v(-9,-20,0),norm(v(-1,.95f,0)))+4)-3);s(e2*.85f,RF,5);
    for(int i=0;i<11;i++){F a=PI*(i/10.f);V c=v(cosf(a)*9.6f-1,-15.5f-sinf(a)*12,6.4f+sinf(a)*5.6f);c.z=4.f+sinf(a)*6.6f;s(sph(p-c,1.9f),BK,10+i);}
  },PNT{skin(c,.5f);if(c.part==4)folds(c,v(12,-9,0),9,1);if(c.part==5)c.dt+=.2f;V q=hl(c.p);if(c.part==1&&q.y>7.6f-fabsf(q.z-9)*.12f&&q.y+(-q.z)*.2f>6){c.dt-=.55f;}if(c.mat==BK)c.dt+=1.2f;},O);
  // 13 nobles and scholars: topknot with a gold pin, thin beard, red robe, dark cloak
  render("_p13",GEO{HEAD
    H(face(q,.96f),SA,1);s(neck(p)*.9f+.4f,SA,2);s(chest(p)*.9f+.6f,SA,3);F nk=ell(p-v(-1,-13,8),v(10,9,14));s(smax(chest(p,1),-nk,1)*.85f,LR,4);
    {F sh=chest(p,1.7f);s(mx(cap(p,v(-10,-17,3),v(6,-40,11),2.7f),-sh-3)*.8f,GD,5);s(mx(cap(p,v(9,-17,3),v(-7,-40,12.4f),2.7f),-sh-3)*.8f,GD,6);}
    F ck=chest(p,2.8f);ck=mx(ck,-(fabsf(p.x)-15.5f+(p.y+20)*-.12f));s(ck*.85f,NV,7);
    H(hair(q,1.2f,8.4f,-4,.8f)+strands(v(q.y,q.x*.8f,q.z))*.7f,HK,8);H(ell(q-v(.4f,16,-3.4f),v(4.6f,4.4f,4.6f)),HK,9);H(mx(fabsf(len2(q.x-.4f,q.z+3)-3.6f)-.9f,fabsf(q.y-12.8f)-1.5f),GD,10);H(cap(q,v(-9.4f,16.6f,-2.4f),v(9.4f,15.4f,-3.4f),.95f,.8f),GD,11);H(sph(q-v(-10,16.7f,-2.4f),1.7f),JD,12);
    F ax=fabsf(q.x);H(cap(v(ax,q.y,q.z),v(.9f,-4.7f,12),v(5,-7.6f,9.4f),.9f,.5f),HK,13);H(ell(q-v(0,-13.2f,7),v(2.4f,4.6f,2.2f)),HK,14);
  },PNT{skin(c,.6f);if(c.part==4)folds(c,v(0,-8,0),9,.8f);if(c.part==7)folds(c,v(c.p.x>0?12:-12,-14,0),7,.9f);V q=hl(c.p);if(c.mat==HK)c.dt+=.7f+strands(v(q.y*1.1f,q.x,q.z))*1.8f;},O);
  puts("");
}
