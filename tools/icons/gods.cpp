#include "sdf.h"
int main(){
  // Demeter: the horn of plenty
  render("_dem",GEO{
    static Tube h({v(-21,13,-3),v(-26.5f,8,-3),v(-27,-2,-2),v(-20,-12,0),v(-8,-16.5f,2),v(3,-13.5f,5),v(11,-7.5f,8)},1.1f,12.2f,7);F at;F d=h(p,&at);V ax=norm(v(.72f,.5f,.36f));V o=p-v(11,-7.5f,8);F t=dot(o,ax);V e=o-ax*t;d=mx(d,t);d-=.5f*sinf(at*34);s(d*.75f,WH,1);
    s(len2(len(e)-11.8f,t)-1.9f,SL,2);s(mx(len(e)-11,fabsf(t+1.5f)-1),BP,3);
    V u1=norm(cross(ax,v(0,1,0))),u2=cross(u1,ax);auto P=[&](F a,F b,F c){return v(11,-7.5f,8)+u1*a+u2*b+ax*c;};
    s(sph(p-P(-4.4f,-4,3),5.4f),LR,10);s(sph(p-P(6,-5,2.6f),5),GO,11);s(sph(p-P(5.4f,4.6f,1.4f),4.8f),CU,12);
    s(ell(p-P(1.4f,-1.2f,5.6f),v(4.4f,4,4)),CR,13);
  },PNT{if(c.part==1){c.dt+=(ns(c.p*.3f)-.5f);}if(c.mat==GP)c.dt+=.4f;if(c.mat==LR||c.mat==CU)c.dt+=.2f;},{.e=14,.ox=-1,.oy=4,.k=.98f});
  // Poseidon: the trident
  render("_pos",GEO{
    s(rod(p,v(0,-34,0),v(0,6,0),1.9f),GD,1);s(cyl(p-v(0,-2,0),3.1f,1.1f,.5f),GD,2);s(cyl(p-v(0,2.4f,0),2.7f,.9f,.4f),GD,2);
    static Tube a({v(0,5,0),v(-8,5.6f,0),v(-13.4f,9.6f,0),v(-14.4f,17,0),v(-13.6f,24,0)},2,1.5f);V m=v(-fabsf(p.x),p.y,p.z);s(a(m),GD,3);s(cap(p,v(0,4,0),v(0,26,0),2,1.5f),GD,4);
    auto tip=[&](V b,F L,F w){V q=p-b;F t=q.y;F r=t<0?w+t*.9f:w*(1-t/L);return mx(mx(len2(q.x,q.z*1.8f)-r,-(t+3.4f+fabsf(q.x)*.7f*0)),t-L)*.6f;};s(tip(v(0,25,0),8,4),GD,5);s(tip(v(-13.4f,21.5f,0),7.4f,3.6f),GD,6);s(tip(v(13.4f,21.5f,0),7.4f,3.6f),GD,7);
  },PNT{c.dt+=.1f;},{.e=6,.oy=3.4f,.k=.98f});
  // Athena: the little owl
  render("_owl",GEO{
    F b=smin(ell(p-v(0,-7,0),v(13.4f,17.5f,11.5f)),ell(p-v(0,11.5f,1),v(14.2f,11.6f,11.6f)),3);F x=fabsf(p.x);b=smin(b,cap(v(x,p.y,p.z),v(8.8f,19,1),v(12.6f,25.5f,1.4f),3.6f,1),2);s(b-(ns(v(p.x*.7f,p.y*.35f,p.z*.7f))-.5f)*.6f,HD,1);
    V w=v(x,p.y,p.z)-v(12.4f,-7.6f,1);w=rz(w,.13f);s(ell(w,v(5.2f,15.6f,9.4f)),BK,2);
    V f=v(x,p.y,p.z);s(ell(f-v(6,11.6f,9.2f),v(6.7f,6.7f,4.2f)),LN,3);s(cap(p,v(0,10.4f,12.6f),v(0,5.4f,14.6f),2.3f,.8f),GD,4);
    for(int k=-1;k<2;k+=2)for(int j=-1;j<2;j++)s(cap(p,v(k*5.4f+j*1.9f,-23.5f,8),v(k*5.4f+j*2.5f,-27,10.6f),1.35f,1),GD,5);
    s(cap(p,v(-27,-25.6f,5),v(28,-28.6f,5),2.4f,1.8f),BK,6);s(cap(p,v(12,-27.6f,5),v(23,-21.6f,7),1.2f,.8f),BK,6);
  },PNT{F x=fabsf(c.p.x);if(c.part==1){if(c.p.y<5&&c.n.z>.2f&&len2(x/11,(c.p.y+7)/17)<.92f){c.mat=LN;F r=floorf(c.p.y/4.4f);F u=fr(c.p.x/4.6f+(fr(r*.5f)>.25f?.5f:0));if(fr(c.p.y/4.4f)<.5f&&u>.28f&&u<.72f){c.mat=HD;c.dt-=.2f;}else c.dt-=.2f;}else{if(h3(floorf(c.p.x/2.1f),floorf(c.p.y/2.1f),3)<.16f)c.dt+=1.9f;}}
    if(c.part==2){F r=fr(c.p.y/4.2f+x*.1f);c.dt+=r<.26f?-1.1f:.5f;if(r>.55f&&r<.8f&&fr(x/3.6f)<.5f)c.dt+=1.3f;}if(c.part==3){V f=v(x,c.p.y,c.p.z)-v(6,11.6f,9.2f);F r=len2(f.x,f.y);c.dt+=r>5.2f?-1.5f:-.1f;}if(c.part==6)wood(c,v(1,0,0),1.2f);},{.e=8,.oy=.8f,.k=.98f});
  // Hephaestus: hammer and tongs before the fire
  render("_hep",GEO{
    V a=v(-19,-27,8),e=v(15,17,8);V u=norm(e-a),n=norm(v(-u.y,u.x,0));s(cap(p,a,e+u*3,2.1f,2.4f),WD,1);V q=p-e;V l=v(dot(q,n),dot(q,u),q.z);F hd=box(l,v(11.4f,5,5),.9f);hd=mx(hd,-(box(v(fabsf(l.x)-6.6f,l.y,l.z),v(.5f,6,6))));s(hd,GD,2);s(cyl(rz(p-a,-atan2f(u.x,u.y)),2.9f,1.6f,.6f),GD,3);
    static Tube t1({v(21,-28.5f,3),v(10,-13,3),v(-3.4f,0,3),v(-12,7,3),v(-18.4f,15.4f,3),v(-15,21.4f,3)},1.9f,1.7f),t2({v(26,-23,3),v(13,-10.4f,3),v(-3.4f,0,3),v(-6.4f,9,3),v(-7.6f,18,3),v(-12.4f,22,3)},1.9f,1.7f);s(t1(p),IR,4);s(t2(p),IR,5);s(sph(p-v(-3.4f,0,5),2.7f),IR,6);
  },PNT{if(c.mat==WD)wood(c,v(1,1.3f,0),.8f);if(c.mat==IR)c.dt+=.3f;if(c.part==2)c.dt+=-.5f+(c.n.y>.5f?1:0);},{.e=6,.oy=2,.k=.97f});
  puts("");
}
