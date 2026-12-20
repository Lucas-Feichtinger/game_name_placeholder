#include "sdf.h"
static F spiral(V q,F R,F pitch){return fr(len2(q.y,q.z)/pitch+atan2f(q.y,q.z)/(2*PI));}
int main(){
  // linen: a folded stack, tied with twine
  render("linen",GEO{
    V q=ry(p-v(0,-1,0),PI/4);for(int i=0;i<4;i++){V b=q-v((i%2)*.8f-.4f,-17+i*8.2f,(i/2)*.6f);F w=.6f*sinf(b.x*.3f+i*2)+.5f*sinf(b.z*.37f+i*1.3f);F x=mx(0,fabsf(b.x)-12);s((box(b,v(18.5f-i*.3f,4.2f,18.5f-i*.2f),3.6f)+w*.3f)*.85f,LN,1+i);}
    F bx=box(q-v(0,-4.6f,0),v(18.9f,17.2f,18.9f),3); s(mx(fabsf(bx)-.75f,fabsf(q.x+1)-1.2f)*.8f,RP,10); s(mx(fabsf(bx)-.7f,fabsf(q.z-1)-1.2f)*.8f,RP,11); V k=q-v(-1,13.6f,1); s(ell(k,v(2.6f,1.8f,2.6f)),RP,12); s(rx(rz(k-v(4,.6f,-1.5f),.2f),PI/2).y>1e8f?1e9f:tor(rx(rz(k-v(3.6f,.8f,1),.5f),.5f),2.9f,.85f),RP,13); s(tor(rx(rz(k-v(-3.4f,.8f,1.6f),-.5f),.6f),2.9f,.85f),RP,14);
  },PNT{
    V q=ry(c.p-v(0,-1,0),PI/4);if(c.part<5){c.dt-=.35f;V b=q-v(0,-17+(c.part-1)*8.2f,0);if(c.n.y<.6f&&fabsf(b.y)<.55f&&c.n.x<.5f)c.dt-=1.3f;if(c.n.y>.7f)c.dt+=(ns(v(q.x*.2f,0,q.z*.1f))-.5f)*1.2f;if(c.n.x>0&&c.n.y<.5f&&fabsf(fabsf(b.y)-2.1f)<.45f)c.dt-=.8f;if(fabsf(q.z+12.6f)<.8f||fabsf(q.z+15.4f)<.45f||fabsf(q.z-13)<.8f){c.mat=FB;c.dt+=.1f;}}
    else c.dt+=fr((c.p.x+c.p.y*1.3f+c.p.z)/2.4f)<.4f?-1.1f:.3f;
  },{.oy=-2.5f,.k=1.1f});
  // Tyrian purple: a bolt with gold borders, its end rolled out
  {static const V a=v(19,-7,10),b=v(-15,-7,-13);static const V u=norm(b-a);static const V sd=v(-u.z,0,u.x);
  render("purple",GEO{
    F t=dot(p-a,u);V q=p-a-u*t;F r=len(q),L=len(b-a);s(mx(r-13,fabsf(t-L/2)-L/2),PU,1);F w=dot(p-a,sd)*1.f;w=-w;
    F fz=sinf(t*.42f+w*.06f);F y0=-19.4f+1.7f*fz*ss(8,15,w);F sh=mx(mx(fabsf(p.y-y0)-1,fabsf(t-L/2)-L/2+.3f),mx(-(w+2),w-34+1.6f*sinf(t*.42f)));s(sh*.6f,PU,2);
    s(rod(p,a-u*3.4f,b+u*3.4f,2.3f),WD,3);
  },PNT{
    F t=dot(c.p-a,u);V q=c.p-a-u*t;F L=len(b-a);F w=-dot(c.p-a,sd);auto gold=[&](F k){c.mat=GD;c.dt+=k;};
    if(c.part==1){if(fabsf(dot(c.n,u))>.7f){F an=atan2f(q.y,dot(q,sd));if(fr(len(q)/3.1f+an/(2*PI))<.3f)c.dt-=1.8f;else c.dt+=.5f;}else{c.dt-=1.25f;if(t<3||t>L-3)gold(.5f);else if((t>5&&t<6.4f)||(t>L-6.4f&&t<L-5))gold(.6f);}}
    if(c.part==2){c.dt+=-.3f+sinf(t*.42f+w*.06f+.9f)*.9f*ss(8,15,w);if(t<3||t>L-3||w>29.5f)gold(-.5f);else if((t>5&&t<6.4f)||(t>L-6.4f&&t<L-5)||(w>26&&w<27.6f))gold(-.7f);}
    if(c.part==3)wood(c,u,.8f);
  },{.e=30,.oy=-5.5f,.k=1.06f});}
  // silk: three bolts in their colours
  {static const V U=norm(v(-.66f,0,.75f)),SD=v(.75f,0,.66f);static const V LA[3]={SD*-10.8f+v(0,-12,0),SD*10.8f+v(0,-12,0),SD*.2f+v(0,6.4f,0)};static const int C[3]={JD,LR,SL};
  render("silk",GEO{for(int i=0;i<3;i++)s(rod(p,LA[i]+U*18,LA[i]-U*20,10.7f)-.0f,C[i],1+i);
     V q=p-LA[2];F t=dot(q,U),w=dot(q,SD);(void)w;},
  PNT{int i=c.part-1;V q=c.p-LA[i];F t=dot(q,U);q=q-U*t;F an=atan2f(q.y,dot(q,SD)),r=len(q);
    if(fabsf(dot(c.n,U))>.7f){if(r<2.1f){c.mat=WD;c.dt-=1;}else if(fr(r/2.9f+an/(2*PI))<.3f)c.dt-=1.7f;else c.dt+=.6f;}
    else{F s1=dot(c.n,norm(v(-.2f,.95f,.1f)));c.dt-=.6f;if(s1>.9f)c.dt+=1.6f;else if(s1>.8f)c.dt+=.6f;if(dot(c.n,SD)>.86f)c.dt+=1.1f;
      F x=t*.24f,y=an*2.1f;F cx=fr(x+.5f*fr(floorf(y)*.5f)*1.f)-.5f,cy=fr(y)-.5f;F d=len2(cx*1.1f,cy);int gold=i==2?LR:GD;if(d<.14f||(d>.28f&&d<.38f&&fabsf(cx)>.05f)){c.mat=gold;c.dt-=i==2?.3f:.6f;}}
  },{.e=24,.oy=0,.k=1.04f});}
  // bamboo: cut culms with their joints
  static const F BM[4][5]={{-13,-4,20,5.4f,.07f},{1,-8,27,6.2f,-.02f},{13.5f,-3,17,5,-.09f},{-5,7,12,5.6f,.02f}};
  render("_bamboo",GEO{for(int i=0;i<4;i++){V q=rz(p-v(BM[i][0],-29,BM[i][1]+4),BM[i][4]);F H=BM[i][2]+29;F r=BM[i][3];F k=fabsf(md(q.y-4+i*5,15)-7.5f);F rr=r+.75f*expf(-k*k*.6f);F d=mx((len2(q.x,q.z)-rr),mx(-q.y,dot(q-v(0,H,0),norm(v(-.35f,1,.75f)))));d=mx(d,-mx(len2(q.x,q.z)-(r-1.7f),-(q.y-H+9)));s(d*.8f,BA,1+i);}},
   PNT{int i=c.part-1;V q=rz(c.p-v(BM[i][0],-29,BM[i][1]+4),BM[i][4]);F k=md(q.y-4+i*5,15)-7.5f;if(fabsf(k)<.55f)c.dt-=2.2f;else if(k>.5f&&k<1.9f)c.dt+=.9f;else if(k<-.5f&&k>-2.4f)c.dt-=.7f;c.dt-=.25f;if(len2(q.x,q.z)<BM[i][3]-1.2f)c.dt-=1.5f;c.dt+=(ns(v(atan2f(q.x,q.z)*3,q.y*.05f,i))-.5f)*1.1f;if(i==3)c.dt-=.5f;},{.e=16,.oy=3,.k=1.0f});
  // two rolled parchments, the front one tied with a red cord
  render("parchment",GEO{
    V a=v(-25,-9,11),b=v(22,-12,6);V u=norm(b-a);F t=dot(p-a,u);V q=p-a-u*t;F an=atan2f(q.y,q.z);F r=len(q)+.5f*(an/(2*PI));s(mx(mx(r-9.6f,-(r-2.6f)),fabsf(t-len(b-a)/2)-len(b-a)/2+.6f*sinf(an*2))*.9f,PM,1);
    V c=v(-19,-3,-15),d=v(20,16,-9);V w=norm(d-c);F T=dot(p-c,w);V k=p-c-w*T;F R=len(k);F a2=atan2f(k.y,k.z);R+=.5f*a2/(2*PI);s(mx(mx(R-9,-(R-2.4f)),fabsf(T-len(d-c)/2)-len(d-c)/2)*.9f,PM,2);
    for(int i=0;i<2;i++){F x=21.5f+i*4.2f;s(len2(len(q)-9.9f,t-x)-1.15f,LR,3+i);} s(sph(p-(a+u*23.6f+v(0,4.6f,9.4f)),2.5f),LR,5); s(cap(p,a+u*23+v(0,4,10),a+u*17+v(0,-6.5f,11.5f),1.15f,.9f),LR,6); s(cap(p,a+u*24+v(0,4,10),a+u*29+v(0,-7.5f,11),1.15f,.9f),LR,6);
  },PNT{
    V a=v(-25,-9,11),b=v(22,-12,6);V u=norm(b-a);V c0=v(-19,-3,-15),d=v(20,16,-9);V w=norm(d-c0);
    if(c.mat==PM){V ax=c.part==1?u:w,o=c.part==1?a:c0;F t=dot(c.p-o,ax);V q=c.p-o-ax*t;F an=atan2f(q.y,q.z);if(fabsf(dot(c.n,ax))>.6f){if(fr(len(q)/2.7f+an/(2*PI))<.32f)c.dt-=2;else c.dt+=.4f;}else{c.dt+=(fbm(v(t*.09f,q.y*.2f,q.z*.2f))-.5f)*2-.1f;if(fabsf(an-1.9f)<.05f)c.dt-=1.4f;}if(c.part==2)c.dt-=.35f;}
  },{.e=22,.oy=-1,.k=1.06f});
  puts("");
}
