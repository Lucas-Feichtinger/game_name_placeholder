#include "sdf.h"
int main(){
  // salt: white crystals heaped in a wooden bowl
  static const std::vector<V> CR_=[]{std::vector<V> o;for(int i=0;i<17;i++){F a=i*2.4f+.6f,r=sqrtf((i+.3f)/17.f)*20;o.push_back(v(cosf(a)*r,1.2f+14.6f*sqrtf(mx(0,1-r*r/576)),sinf(a)*r));}return o;}();
  render("salt",GEO{
    static Prof bw({{10,-24},{11,-22.6f},{19,-17},{26,-5},{27,-1},{24.6f,-1},{22,-9},{14,-18}}); s(bw(p),WD,1);
    F r=len2(p.x,p.z);F h=ell(p-v(0,-2,0),v(24,20,24));s((mx(h,-(p.y+3))+(ns(p*.42f)-.5f)*2.6f)*.8f,PC,2);
    for(size_t i=0;i<CR_.size();i++){V q=p-CR_[i];if(len(q)>8){s(len(q)-7,PC,2);continue;}q=rx(ry(q,h3(i,1,1)*6),h3(i,2,1)*1.2f);F k=2.3f+h3(i,3,1)*1.5f;s(box(q,v(k,k,k),.3f),PC,10+i);}
    s(box(rx(ry(p-v(-21.5f,-22,17),.6f),.3f),v(2.6f,2.6f,2.6f),.3f),PC,50);s(box(rx(ry(p-v(-15,-22.6f,21.5f),1.1f),.2f),v(1.8f,1.8f,1.8f),.3f),PC,51);s(box(rx(ry(p-v(21,-22,17.5f),.3f),.2f),v(2.1f,2.1f,2.1f),.3f),PC,52);
  },PNT{if(c.mat==WD)wood(c,v(1,.2f,0),1.2f);else{c.dt+=c.part==2?-.7f+(h3(floorf(c.p.x*.8f),floorf(c.p.y*.8f),floorf(c.p.z*.8f))-.5f)*1.5f:.3f;}},{.e=27,.oy=-.5f,.k=1.05f});
  // rice: a blue-and-white bowl heaped with rice, sticks across
  render("rice",GEO{
    static Prof bw=Prof({{10,-25},{11,-21.6f},{17,-18},{24,-8},{26.6f,0},{25,0},{20,-8}}).sm(4); s(bw(p),PC,1); s(mx(ell(p-v(0,-3,0),v(24.6f,18.5f,24.6f)),-(p.y+3))-.0f,LN,2);
    s(cap(p,v(-30,9,18),v(31,17.5f,4),1.5f,1.1f),LR,3); s(cap(p,v(-28,6,23),v(31.5f,12.5f,10),1.5f,1.1f),LR,4);
  },PNT{
    if(c.part==1){F a=atan2f(c.p.x,c.p.z),y=c.p.y;bool in=c.n.y>.3f&&y>-9;if(!in){if(y>-3.6f&&y<-1.6f){c.mat=PB;c.dt-=.2f;}else if(y<-22.4f){c.mat=PB;c.dt-=.2f;}else if(y<-5&&y>-17){F u=fr(a*2.7f+.5f)-.5f,w=(y+11)/6;F r=len2(u*2.6f,w);if(r<.95f&&r>.66f){c.mat=PB;}else if(r<.28f){c.mat=PB;c.dt+=.5f;}}}}
    if(c.part==2){c.dt+=.1f;Cell e=cells(v(c.p.x*.36f+c.p.z*.1f,c.p.y*.5f,c.p.z*.36f));if(e.b-e.a<.12f)c.dt-=1.5f;else c.dt+=(e.id-.5f)*.9f;}
    if(c.mat==LR)c.dt+=.4f;
  },{.e=27,.oy=-.5f,.k=1.04f});
  // incense: bronze tripod, three sticks glowing in the ash
  render("incense",GEO{
    static Prof pt=Prof({{4,-17},{13,-14.5f},{18.5f,-7},{18.6f,0},{16.6f,4},{19.4f,6.4f},{19.4f,8.4f},{16.4f,8.4f},{15,5}}).sm(5); s(pt(p),BZ,1); s(cyl(p-v(0,5.4f,0),15.8f,1.2f),SM,2);
    for(int i=0;i<3;i++){F a=PI*.5f+i*2*PI/3+.35f;V d=v(cosf(a),0,sinf(a));s(smin(cap(p,d*12.5f+v(0,-9,0),d*17+v(0,-18,0),4.2f,2.6f),cap(p,d*17+v(0,-18,0),d*18+v(0,-26.5f,0),2.6f,2.9f),2),BZ,3);}
    for(int k=-1;k<2;k+=2){V q=p-v(k*18.4f,12,0);F d=mx(box(q,v(2,7,4.6f),.8f),-box(q-v(0,.6f,0),v(5,3.8f,2.2f),.5f));s(d,BZ,4+k);}
    static const V S_[3][2]={{v(-5.5f,5,1),v(-8.5f,27,-2)},{v(.5f,5,2),v(1,30.5f,0)},{v(6,5,0),v(9.5f,25.5f,-3)}}; for(int i=0;i<3;i++){s(rod(p,S_[i][0],S_[i][1],1.15f),LR,10+i);s(sph(p-S_[i][1],1.5f),FI,20+i);}
  },PNT{
    if(c.part==1){F a=atan2f(c.p.x,c.p.z),y=c.p.y;if(y>-8&&y<1.5f){F u=fr(a*2.6f+.5f),w=(y+8)/9.5f;bool k=(u<.1f||u>.9f)||(w<.1f)||(w>.9f);bool g=fabsf(u-.5f)>.14f&&fabsf(u-.5f)<.28f&&w>.28f&&w<.74f;if(k)c.dt-=1.4f;else if(g)c.dt-=1.3f;else if(fabsf(u-.5f)<.06f&&w>.4f&&w<.66f){c.mat=GR;}}if(fbm(c.p*.2f+v(4,0,0))>.63f)c.mat=GR;}
    if(c.mat==SM)c.dt+=(ns(c.p*.8f)-.5f)*2-.6f;if(c.mat==FI)c.dt-=.6f;
  },{.e=20,.oy=4,.k=.94f});
  // silk cocoons on a mulberry leaf (the leaf is painted underneath), a silkworm creeping past
  static const F CC[4][5]={{-13,3,-1,.42f,0},{12,1,1,-.38f,0},{1,14,-10,.1f,0},{16,-14,14,.22f,0}};
  static const Tube WM({v(-27,-18,19),v(-20,-15.4f,21),v(-13,-18,22.5f),v(-6,-15,22),v(0,-17.5f,21)},3.4f,3.1f,6);
  render("_cocoons",GEO{for(int i=0;i<4;i++){V q=rz(p-v(CC[i][0],CC[i][1],CC[i][2]),CC[i][3]);F w=1-.2f*expf(-q.x*q.x*.06f);F d=ell(v(q.x,q.y/w,q.z/w),v(15,9.4f,9.4f));s(d*.82f,WO,1+i);}
     F at;F d=WM(p,&at);s((d-.5f*fabsf(sinf(at*PI*11)))*.8f,LN,10);s(sph(p-v(1.2f,-17.2f,21),3.3f),HD,11);},
   PNT{if(c.part<5){int i=c.part-1;V q=rz(c.p-v(CC[i][0],CC[i][1],CC[i][2]),CC[i][3]);F an=atan2f(q.y,q.z)*8;F k=fr((q.x*.62f+an*.36f+sinf(q.x*.5f+i)*.7f)/2.5f),k2=fr((q.x*.5f-an*.4f+sinf(q.x*.4f+i*2)*.8f)/3.3f);if(k<.24f)c.dt-=.95f;else if(k2<.2f)c.dt-=.75f;else if(k>.8f)c.dt+=.5f;c.dt-=.1f;}
     if(c.part==10){F at;WM(c.p,&at);if(fr(at*11)<.2f)c.dt-=1.4f;} if(c.part==11)c.dt+=.6f;},{.e=24,.oy=0});
  // grapes
  static const std::vector<V> GR_=[]{std::vector<V> o;int rows[6]={4,5,4,3,2,1};for(int r=0;r<6;r++)for(int i=0;i<rows[r];i++){F x=(i-(rows[r]-1)/2.f)*9.4f+hs(r*7+i)*1.6f-.8f;F z=6.5f*cosf(x*.07f)-fabsf(x)*.16f+(hs(i*5+r)-.5f)*3;o.push_back(v(x,13-r*8.1f+hs(i+r*3)*1.4f,z));}
    for(int r=0;r<4;r++)for(int i=0;i<4-r;i++)o.push_back(v((i-(3-r)/2.f)*9.4f,10-r*8.5f,-4));return o;}();
  render("_grapes",GEO{for(size_t i=0;i<GR_.size();i++)s(sph(p-GR_[i],5.6f),GP,1+i);},PNT{c.dt+=-.5f+(hs(c.part*3)-.5f)*.7f;if(c.n.x>.35f&&c.n.y<-.25f)c.dt+=.8f;},{.e=8,.oy=2,.k=1.02f});
  // olives on the twig
  static const F OV[6][5]={{-14.5f,-7,4,.25f,1},{6,-13,7,-.2f,0},{19,4,3,-.35f,1},{-3,4,6,.1f,0},{-19,11,0,.4f,0},{20,-15,0,.2f,0}};
  render("_olives",GEO{for(int i=0;i<5;i++){V q=rz(p-v(OV[i][0],OV[i][1],OV[i][2]),OV[i][3]);s(ell(q,v(8.2f,10,8.2f)),OV[i][4]>0?PO:GO,1+i);}},PNT{c.dt-=.35f;if(c.n.x>.45f&&c.n.y<-.2f)c.dt+=.8f;},{.e=10,.oy=0,.k=1.04f});
  // a fleece rolled and tied, a spindle with spun yarn leaning on it
  render("wool",GEO{
    V o=p-v(-4,-4,-3);F d=ell(o,v(25,19,18)); {V q=o;F b=fabsf(q.x+9),b2=fabsf(q.x-8);d+=2.6f*expf(-b*b*.16f)+2.6f*expf(-b2*b2*.16f);} if(d<6){Cell e=cells(p*.155f+v(.3f,.1f,.2f));d-=(1-ss(0,.8f,e.a))*4;} s(d*.7f,WO,1);
    for(int k=0;k<2;k++){F x=k?8:-9;V q=o-v(x,0,0);F e=len2(q.y/17.6f,q.z/16.6f);s(len2((e-1)*16,q.x)-1.5f,RP,2+k);}
    V a=v(13,-25,20),b=v(22.5f,23,9);V u=norm(b-a);s(cap(p,a,b,1.1f,1.1f),WD,4);F t=dot(p-a,u);V q=p-a-u*t;F r=len(q);s((mx(r-mx(.5f,7.4f*sinf(cl((t-13)/22)*PI)),fabsf(t-24)-11.4f)-.15f*sinf(t*3))*.8f,WO,5);s(mx(r-6.4f,fabsf(t-9.6f)-1.5f)-.4f,TC,6);
  },PNT{if(c.part==1)c.dt-=.1f;if(c.mat==RP)c.dt+=fr((c.p.y+c.p.z)*.4f)<.4f?-1:.4f;if(c.part==5){V a=v(13,-25,20),b=v(22.5f,23,9);V u=norm(b-a);F t=dot(c.p-a,u);c.dt+=fr(t/2.5f+dot(c.p,v(.1f,0,.1f)))<.36f?-1.5f:.2f;}if(c.part==6)c.dt+=.3f;},{.e=20,.oy=-.5f,.k=1.02f});
  // carved jade ring on a red cord
  render("_jade",GEO{
    V q=rx(p-v(0,-5,0),-PI/2+.12f); F r=len2(q.x,q.z),a=atan2f(q.z,q.x); F d=len2(mx(fabsf(r-15.2f)-7.4f,0),mx(fabsf(q.y)-2.2f,0))-1.4f; F kn=1e9;for(int j=0;j<2;j++){int n=j?14:9;F R=j?18.4f:12.2f;F k=(roundf(a/(2*PI)*n+(j?.5f:0))-(j?.5f:0))*2*PI/n;V c=v(cosf(k)*R,-3,sinf(k)*R);kn=mn(kn,mn(sph(q-c,1.9f),sph(q-c*v(1,-1,1),1.9f)));} s(smin(d,kn,.6f)*.9f,JD,1);
  },PNT{V q=rx(c.p-v(0,-5,0),-PI/2+.12f);F r=len2(q.x,q.z);c.dt+=(fbm(c.p*.1f+v(3,1,0))-.5f)*2.4f+.1f;if(fabsf(r-21.6f)<.5f||fabsf(r-9)<.45f)c.dt-=1.1f;},{.e=6,.oy=1.5f,.k=1.06f});
  puts("");
}
