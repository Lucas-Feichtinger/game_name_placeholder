#include "sdf.h"
// a spiny murex shell: spire up, long canal down, the opening towards the viewer
static void shell(V q,S&s,F k,int part){ // q in shell space, k = size
  q=q*(1/k); auto A=[&](F d,int m,int pt){s(d*k*.8f,m,pt);};
  F r=len2(q.x,q.z),a=atan2f(q.x,q.z); F body=ell(q,v(6.2f,6.4f,5.6f)); 
  F sp=1e9;for(int i=0;i<4;i++)sp=mn(sp,ell(q-v(0,4.2f+i*2.3f,0),v(4.8f-i*1.25f,2.1f-i*.2f,4.5f-i*1.2f)));
  F can=cap(q,v(.3f,-4,0),v(1.4f,-15.5f,0),2.7f,.8f); F d=smin(smin(body,can,2),sp,.5f); d-=.28f*sinf(q.y*3.1f)*ss(7,3,r)*(q.y>-5?1:.2f);
  V ap=q-v(-1.5f,-1.8f,5.4f); ap=rz(ap,-.18f); F hole=ell(ap,v(2.3f,4.6f,2.6f)); d=smax(d,-hole,.5f); A(d,HD,part); 
  for(int w=0;w<3;w++){F an=(w==0?-1.75f:w==1?1.35f:.35f);for(int j=0;j<5;j++){F y=5-j*3.3f;F R=j<3?5.4f-fabsf(j-1.f)*.8f:2.6f-(j-3)*.6f;if(w==2&&j>0&&j<3)continue;V b=v(sinf(an)*R*.8f,y,cosf(an)*R*.8f);V t=v(sinf(an)*(R+4.6f-j*.45f),y+1.6f-(j>2?1.2f:0),cosf(an)*(R+4.2f-j*.4f));A(cap(q,b,t,1.15f,.3f),LN,part+1);}}
}
static void shellp(Smp&c,V q,F k){q=q*(1/k);V ap=rz(q-v(-1.5f,-1.8f,5.4f),-.18f);F e=len(v(ap.x/2.5f,ap.y/4.9f,ap.z/3));if(e<1.02f){c.mat=PU;c.dt+=1.4f;}else if(e<1.35f&&q.z>2){c.mat=LN;c.dt+=.6f;}else if(c.mat==HD){c.dt+=1+(sinf(q.y*3.1f)>.35f?.5f:-.5f);F b=sinf(q.y*1.05f+1);if(b>.5f){c.dt-=.9f;}}}
int main(){
  render("sheep_farm",GEO{
    V q=p-v(3,3,0); F b=ell(q,v(21,15.5f,14)); if(b<4){Cell e=cells(q*.19f);b-=(1-ss(0,.78f,e.a))*2.8f;} s(b*.75f,WO,1);
    V hd=p-v(-20,12,5); V hq=ry(hd,-.4f); F hh=smin(ell(hq-v(-1.5f,0,0),v(7.2f,5.8f,5.2f)),ell(hq-v(-7.5f,-3.4f,0),v(4.8f,4,3.9f)),3); s(hh,GT,2);
    F tf=ell(hd-v(2,5.6f,0),v(6.6f,4.6f,5.6f));if(tf<3){Cell e2=cells(p*.28f);tf-=(1-ss(0,.75f,e2.a))*1.8f;} s(tf*.75f,WO,10);
    s(ell(rz(hd-v(2.4f,1.2f,6.8f),.75f),v(4.4f,1.6f,2.2f)),GT,3); s(ell(rz(hd-v(-1,3,-6.2f),.3f),v(2,1.4f,4)),GT,3);
    static const V l[4]={v(-9,-10,7),v(-11,-10,-5),v(14,-10,7),v(12,-10,-5)};
    for(int i=0;i<4;i++){s(cap(p,l[i],l[i]-v(0,13.5f,0),2.7f,2.1f),GT,4+i);s(cyl(p-l[i]+v(0,14.6f,0),2.7f,1.6f,.6f),BK,20+i);}
    s(cyl(p-v(0,-27,0),30.5f,2,1.2f)+(fbm(p*.3f)-.5f)*1.6f,DG,9);
  },PNT{
    if(c.part==9){if(c.n.y<.6f&&c.p.y<-26.4f){c.mat=EA;c.dt+=.4f;}else c.dt+=(fbm(c.p*.45f)-.5f)*4;}
    if(c.mat==GT&&c.part>=4&&c.part<8)c.dt-=.5f; if(c.part==2){V q=ry(c.p-v(-20,12,5),-.4f);if(q.x<-8.5f)c.dt-=1.2f;}
  },{.e=18,.ox=.8f,.oy=-.6f,.k=.97f});
  render("goat_farm",GEO{
    V q=rz(p-v(4,2,0),-.16f); F b=smin(ell(q,v(14.5f,8.2f,7.6f)),ell(q-v(-8,.6f,0),v(8.4f,9.2f,7.4f)),3);
    F nk=cap(p,v(-9,6,1.5f),v(-15.5f,17.5f,2.5f),5.4f,3.9f); b=smin(b,nk,3); b+=(ns(v(p.x*.9f,p.y*.28f,p.z*.9f))-.5f)*.9f; s(b*.85f,GT,1);
    F hd=smin(cap(p,v(-15.5f,19,2.5f),v(-24.5f,14.2f,5),4.3f,2.6f),sph(p-v(-15.5f,19,2.5f),4.6f),1.5f); s(hd,GT,2);
    static Tube h1({v(-14.5f,22,4.6f),v(-12.5f,28.5f,5.6f),v(-6,32.5f,6.6f),v(1,31,7.6f),v(4.5f,26.5f,8)},2.2f,.7f),h2({v(-15.5f,22.4f,.4f),v(-15,29,-.6f),v(-9.5f,34,-1.6f),v(-2.5f,34,-2.6f)},2.1f,.7f); s(h1(p),LN,3); s(h2(p),LN,4);
    s(ell(rz(p-v(-9.8f,18.4f,7.4f),.5f),v(4.6f,1.7f,1.3f)),GT,5);
    s(cap(p,v(-22,11.8f,4.6f),v(-21,4.8f,4.8f),1.8f,.5f),LN,6);
    s(cap(p,v(17.5f,7,0),v(22.5f,12.5f,0),2.6f,1),GT,7);
    static const V k[4][3]={{v(-8,-3,4.6f),v(-10.5f,-9,5.4f),v(-10,-16.5f,5.4f)},{v(-9.5f,-2,-4),v(-16,-5.5f,-3),v(-16,-12.5f,-3)},{v(13,-2,4.6f),v(15.6f,-9.5f,5),v(13.8f,-19,5)},{v(12,-2,-4),v(17.8f,-10,-4),v(18.6f,-18.5f,-4)}};
    for(int i=0;i<4;i++){F w=i>1?3.3f:2.6f;s(smin(cap(p,k[i][0],k[i][1],w,1.9f),cap(p,k[i][1],k[i][2],1.8f,1.5f),1),GT,10+i);s(cyl(p-k[i][2]+v(0,1,0),2.2f,1.5f,.5f),BK,20+i);}
    s(rock(p-v(5,-26,0),v(27,8.6f,15),21,26,.8f),ST,8); s(rock(p-v(-17,-23,0),v(12,10.5f,12),8,18,.8f),ST,9);
  },PNT{
    V q=c.p-v(4,2,0);
    if(c.part==1){F k=fbm(c.p*.12f+v(3,7,2));c.dt+=.9f;if(c.p.x>3&&k>.45f)c.dt-=2;else if(c.p.x<=-5&&c.p.x>-9.5f&&c.p.y<9)c.dt-=1.8f;c.dt+=(ns(v(c.p.x*1.1f,c.p.y*.3f,c.p.z))-.5f)*1.2f;}
    if(c.part==2){c.dt+=.6f;if(c.p.x<-22)c.dt-=1.8f;else if(fabsf(c.p.y-18.6f+(c.p.x+15)*.35f)<1.1f)c.dt-=.9f;}
    if(c.part==3||c.part==4){c.dt-=.6f;F a;static Tube h1({v(-14.5f,22,4.6f),v(-12.5f,28.5f,5.6f),v(-6,32.5f,6.6f),v(1,31,7.6f),v(4.5f,26.5f,8)},2.2f,.7f),h2({v(-15.5f,22.4f,.4f),v(-15,29,-.6f),v(-9.5f,34,-1.6f),v(-2.5f,34,-2.6f)},2.1f,.7f);(c.part==3?h1:h2)(c.p,&a);if(fr(a*8)<.4f)c.dt-=1.2f;}
    if(c.part>=10&&c.part<14){c.dt+=.6f;if(c.p.y<-9)c.dt-=1.7f;}
    if(c.mat==ST){stone(c,1,.04f);if(c.n.y>.75f&&fbm(c.p*.3f)>.55f){c.mat=DG;}}
  },{.e=13,.ox=1.5f,.oy=1.2f,.k=.95f});
  render("murex_fishery",GEO{
    static Prof bk({{17,-26},{19,-25},{24,-8},{22.6f,-8},{18,-22}}); F a=atan2f(p.z,p.x),y=p.y; F w=sinf(a*13+(fr(y/4.4f)<.5f?PI:0))*.55f; s((bk(p)-w)*.75f,RP,1);
    s(tor(p-v(0,-8,0),23.4f,2.1f)-.35f*sinf(a*22+y*2),RP,2); s(cyl(p-v(0,-14,0),21,1),LN,3);
    static Tube hn({v(-23,-8,0),v(-20,9,-5),v(-6,20,-9),v(9,19,-9),v(21,8,-5),v(23,-8,0)},1.5f,1.5f); s(hn(p)-.3f*sinf((p.x+p.y)*1.5f),RP,4);
    s.d=s.d; V q;
    q=rz(ry(p-v(-9.5f,-1,8),-.2f),-.95f); shell(q,s,1.12f,10);
    q=rz(ry(p-v(10,-1,7),.5f),.8f); shell(q,s,1.12f,14);
    q=rz(ry(p-v(1,4,-5),.1f),-.1f); shell(q,s,1.15f,18);
    q=rz(ry(p-v(-12,-4,-9),-.4f),.5f); shell(q,s,1.0f,22);
  },PNT{
    V q;
    if(c.part==1){F a=atan2f(c.p.z,c.p.x),y=c.p.y;bool odd=fr(y/4.4f)<.5f;F u=fr(a*13/(2*PI)*1.f+(odd?.5f:0));c.dt+=(u<.5f?.5f:-.9f);if(fr(y/2.2f)<.2f)c.dt-=1;}
    if(c.part==2||c.part==4){c.dt+=fr((c.p.x+c.p.y*1.4f+c.p.z)/3)<.4f?-1:.3f;}
    if(c.part==3){c.mat=BK;c.dt-=2;}
    if(c.part/4==10/4||c.part==10||c.part==11)q=rz(ry(c.p-v(-9.5f,-1,8),-.2f),-.95f),shellp(c,q,1.12f);
    else if(c.part==14||c.part==15)q=rz(ry(c.p-v(10,-1,7),.5f),.8f),shellp(c,q,1.12f);
    else if(c.part==18||c.part==19)q=rz(ry(c.p-v(1,4,-5),.1f),-.1f),shellp(c,q,1.15f);
    else if(c.part>=22)q=rz(ry(c.p-v(-12,-4,-9),-.4f),.5f),shellp(c,q,1.0f);
  },{.e=26,.oy=-2});
  render("murex",GEO{V q=rz(ry(p-v(-1,5,0),-.12f),.42f); shell(q,s,2.15f,10);},PNT{V q=rz(ry(c.p-v(-1,5,0),-.12f),.42f);shellp(c,q,2.15f);},{.e=12,.ox=3.2f,.oy=.6f,.k=1.04f});
  puts("");
}
