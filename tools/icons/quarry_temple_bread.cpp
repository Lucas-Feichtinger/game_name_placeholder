#include "sdf.h"
int main(){
  // limestone quarry: cut benches with turf on top, a pick leaning on them
  render("_lime",GEO{
    V q=ry(p,PI/4);auto B=[&](F x,F y,F z,F a,F b,F c_,int k){V o=q-v(x,y,z);F d=box(o,v(a,b,c_),.8f)+(fbm(p*.2f+v(k,0,0))-.5f)*.9f;s(d*.8f,LS,k);};
    B(1,5,-9,15,16,12,1);B(11,-11,6,9,12.5f,11,2);B(13.5f,-19.5f,19,7.4f,7,7.4f,3);B(-9,-18,5,9.4f,8.6f,9,4);
    V a=v(-24.4f,-27,19),e=v(-12,8,10);V u=norm(e-a),n=norm(v(u.y,-u.x,.1f));s(cap(p,a,e+u*4,1.8f,2.1f),WD,10);V g=p-e;V l=v(dot(g,n),dot(g,u),dot(g,norm(cross(n,u))));F ax=fabsf(l.x);F y=l.y+ax*ax*.02f;F w=mix(2.9f,.6f,cl(ax/19));s(mx(mx(fabsf(y)-w,fabsf(l.z)-mix(2.6f,.8f,cl(ax/19))),ax-19)*.62f,IR,11);
    s(rock(p-v(-9,-28,22),v(3.4f,2.6f,3),3,10),LS,12);s(rock(p-v(-2,-29,24),v(2.6f,2,2.4f),5,10),LS,13);s(rock(p-v(-15,-28.4f,25),v(2.2f,1.8f,2),6,10),LS,14);
  },PNT{if(c.mat==LS){V q=ry(c.p,PI/4);V n=ry(c.n,PI/4);if(c.part==1&&c.n.y>.55f&&c.p.y>19){F e=mx(q.x-1-15,-(q.z+9)-12);if(e>-4.4f+(ns(c.p*.42f)-.5f)*6.5f){c.mat=DG;c.dt+=(ns(c.p*.6f)-.5f)*3;return;}}
      c.dt+=.75f+(fbm(c.p*.2f)-.5f)*1.1f;if(fabsf(n.y)<.5f&&c.part<5){F side=fabsf(n.x)>.5f?q.z:q.x;F f=fr(side/3.1f+floorf(q.y/7)*.37f);if(f<.2f&&fr(q.y/7)>.16f)c.dt-=.8f;}if(h3(floorf(c.p.x*.6f),floorf(c.p.y*.6f),floorf(c.p.z*.6f))<.03f)c.dt-=1.3f;}
    if(c.mat==WD)wood(c,v(.35f,1,-.2f),.9f);if(c.mat==IR)c.dt+=(ns(c.p*.4f)-.5f);},{.e=28,.ox=.6f,.oy=-1.6f,.k=.95f});
  // temple: Doric front, red tiles, painted gable
  render("_temp",GEO{
    V q=ry(p-v(1,0,0),.86f);static const F HX=20,HZ=12.4f;   // long side along x, the gable looks to -x ... turned to the left
    for(int i=0;i<3;i++)s(box(q-v(0,-25.4f+i*2.6f,0),v(HX+4.4f-i*1.5f,1.35f,HZ+4.4f-i*1.5f)),LS,1+i);
    s(box(q-v(1,-7,0),v(HX-5.4f,12.4f,HZ-5)),LS,5);s(box(q-v(-HX+4.2f,-9.4f,0),v(.6f,9.4f,3.2f)),BP,6);
    for(int i=0;i<6;i++)for(int k=-1;k<2;k+=2){V o=q-v(-HX+1.4f+i*(2*HX-2.8f)/5,-7.4f,k*(HZ-1.4f));F a=atan2f(o.z,o.x);F r=len2(o.x,o.z);F d=mx(r-(2.25f-.018f*(o.y+11))+.16f*(cosf(a*8)>0.2f?0:1),fabsf(o.y)-11.4f);s(d*.8f,TM,10+i+(k>0?6:0));s(box(o-v(0,11.4f,0),v(2.8f,.9f,2.8f),.3f),TM,30+i);}
    for(int k=-1;k<2;k++){if(k==0)continue;V o=q-v(-HX+1.4f,-7.4f,k*3.8f);F a=atan2f(o.z,o.x);s(mx(len2(o.x,o.z)-(2.25f-.018f*(o.y+11))+.16f*(cosf(a*8)>0.2f?0:1),fabsf(o.y)-11.4f)*.8f,TM,24+k);s(box(o-v(0,11.4f,0),v(2.8f,.9f,2.8f),.3f),TM,36);}
    s(box(q-v(0,6.8f,0),v(HX+.4f,2.2f,HZ+.4f)),TM,40);s(box(q-v(0,9.5f,0),v(HX+1.6f,.8f,HZ+1.6f)),TM,41);
    F h=q.y-10.2f;F sl=(fabsf(q.z)*.46f+h*.888f);s(mx(mx(sl-7.0f,fabsf(q.x)-HX-.2f),-h),TM,42);F rf=mx(mx(sl-8.6f,fabsf(q.x)-HX-2),mx(-(sl-6.8f),-h-.8f));s(rf*.9f,RF,43);
    s(sph(q-v(-HX-1.4f,19.6f+.4f,0),1.9f),GD,50);s(sph(q-v(-HX-1.4f,10.8f,HZ+2.4f),1.5f),GD,51);s(sph(q-v(-HX-1.4f,10.8f,-HZ-2.4f),1.5f),GD,52);s(sph(q-v(HX+1.4f,20,0),1.7f),GD,53);
  },PNT{V q=ry(c.p-v(1,0,0),.86f);V n=ry(c.n,.86f);
    if(c.part==5){c.mat=TM;c.dt-=1.9f;}if(c.part>=10&&c.part<30)c.dt+=.15f;if(c.part<4)stone(c,.35f,.02f);
    if(c.part==40){F u=fabsf(n.x)>.6f?q.z:q.x;if(q.y>6.4f&&fr(u/4.2f+.25f)<.42f){c.mat=FB;c.dt+=.4f;}else c.dt+=.1f;}
    if(c.part==42&&n.x<-.6f){F h=q.y-10.2f;F sl=(fabsf(q.z)*.46f+h*.888f);if(sl<5.6f&&h>.8f){c.mat=FB;c.dt-=.8f;F r=len2(q.z,h-2.9f);if(r<1.9f){c.mat=GD;c.dt+=1.2f;}}}
    if(c.part==43){if(n.x<-.7f){c.mat=TM;c.dt+=.3f;}else{F u=fr((q.x+20)/2.9f);c.dt+=u<.3f?-1.1f:u>.75f?.6f:0;F t=fr(fabsf(q.z)/3.6f);if(t<.16f)c.dt-=.7f;}}
  },{.e=26,.ox=.5f,.oy=-2,.k=.985f});
  // bread: the round loaf scored in eight, half a loaf in front
  render("_bred",GEO{
    V q=rx(p-v(-5,2,-6),.5f);F a=atan2f(q.z,q.x),r=len2(q.x,q.z);F d=smin(ell(q,v(26,11.5f,26)),ell(q-v(0,-2,0),v(25,11,25)),1);F g=fabsf(fr(a*8/(2*PI)+.5f)-.5f)*2*PI/8*r;d+=q.y>0?1.5f*expf(-g*g*.4f)*ss(1.5f,5,r)*ss(26,19,r):0;d=smax(d,-sph(q-v(0,12.5f,0),3.6f),1);s(d*.8f,CR,1);
    V o=ry(p-v(13,-17,16),.25f);F b=ell(o,v(16.4f,14,14));b=mx(b,o.z-1.2f);b=smax(b,-(o.y+9.4f),2);s(b*.85f,CR,2);
    s(sph(p-v(-12,-28,18),1.4f),CR,3);s(sph(p-v(-17,-27,20),1.1f),CR,3);s(sph(p-v(-8,-29.4f,20),.9f),CR,3);
  },PNT{if(c.part==1){V q=rx(c.p-v(-5,2,-6),.5f);F a=atan2f(q.z,q.x),r=len2(q.x,q.z);F g=fabsf(fr(a*8/(2*PI)+.5f)-.5f)*2*PI/8*r;c.dt+=(fbm(c.p*.2f)-.5f)*1.6f-.1f;if(q.y>0&&r>2.6f&&r<22.5f){if(g<.75f)c.dt-=2.1f;else if(g<2.1f)c.dt+=1.1f;}if(q.y>0&&r<2.8f)c.dt-=2.4f;if(h3(floorf(c.p.x*.8f),floorf(c.p.y*.8f),9)<.05f&&q.y>0)c.dt+=1.2f;}
    if(c.part==2){V o=ry(c.p-v(13,-17,16),.25f);if(o.z>.4f){F e=ell(v(o.x,o.y,0),v(16.4f,14,14));if(e<-1.6f&&o.y>-8){c.mat=PM;c.dt+=1.5f+(h3(floorf(o.x/2.1f),floorf(o.y/2.1f),4)<.15f?-1.5f:0)+(fbm(o*.2f)-.5f);}else c.dt-=.2f;}else c.dt+=(fbm(c.p*.2f)-.5f)*1.5f;}},{.e=26,.oy=-2.4f,.k=.97f});
  puts("");
}
