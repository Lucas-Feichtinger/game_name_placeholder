#include "sdf.h"
// one pole along x or upright: its joints as rings, a pale cut end
static inline F pole(V p,V a,V b,F r,F off){V u=norm(b-a);F t=dot(p-a,u),L=len(b-a);V q=p-a-u*t;F k=fabsf(md(t+off,13)-6.5f);return mx(len(q)-(r+.6f*expf(-k*k*.7f)),fabsf(t-L/2)-L/2);}
static inline void joints(Smp&c,V a,V b,F off){V u=norm(b-a);F t=dot(c.p-a,u);if(fabsf(dot(c.n,u))>.7f){c.mat=EN;c.dt+=.4f;return;}F k=md(t+off,13)-6.5f;if(fabsf(k)<.6f)c.dt-=2;else if(k>.5f&&k<1.9f)c.dt+=.8f;V q=c.p-a-u*t;c.dt+=(ns(v(q.x*.8f+q.z,t*.06f,q.y))-.5f)*1.1f;}
int main(){
  // bamboo poles: straight and golden, standing in a sheaf, tied twice with red cord
  {static const F B[7][4]={{-13,0,29,-9},{-6.5f,-5,33,-5},{0,-6,30,0},{6.8f,-5,34,5},{13,0,28,9},{-4,6,35,-3},{5,6,32,4}};
  render("bamboo_poles",GEO{
    for(int i=0;i<7;i++)s(pole(p,v(B[i][0]*1.05f,-31,-B[i][1]),v(B[i][0]*.92f+B[i][3]*.55f,B[i][2],-B[i][1]),4.5f,i*4)*.9f,SW,1+i);
    for(int k=0;k<2;k++){F y=k?11:-14;V q=p-v(0,y,0);F e=len2(q.x/1.62f,q.z)-11.6f;s(len2(e,q.y)*.62f-1.5f,LR,20+k);}
    s(sph(p-v(2,-14,12.6f),2.7f),LR,22);s(cap(p,v(2,-14,13),v(-3,-23,14),1.3f,1),LR,23);s(cap(p,v(2,-14,13),v(7,-22,14),1.3f,1),LR,23);
  },PNT{if(c.part<10){int i=c.part-1;joints(c,v(B[i][0]*1.05f,-31,-B[i][1]),v(B[i][0]*.92f+B[i][3]*.55f,B[i][2],-B[i][1]),i*4);c.dt+=.25f-(i>4?.7f:0);}else c.dt+=fr((c.p.x+c.p.y*1.4f)/2.6f)<.4f?-1:.4f;},{.e=22,.oy=1,.k=1.04f});}
  // bamboo workshop: poles turned over a bed of embers on two trestles, green going in on the left, golden on the right
  render("_bamworks",GEO{
    for(int i=0;i<3;i++){F z=9-i*9;s(pole(p,v(-31,7,z),v(31,7,z),4.2f,i*5)*.9f,(p.x<-4+i*7?BA:SW),1+i);}
    for(int k=0;k<2;k++){F x=k?22:-22;s(cap(p,v(x,1,-15),v(x,1,15),2.2f),WD,10);for(int j=0;j<2;j++)s(cap(p,v(x,1,j?12:-12),v(x+(k?3:-3),-25,j?17:-17),2.2f),WD,11);}
    for(int i=0;i<11;i++){F a=i*2*PI/11;s(rock(p-v(cosf(a)*16,-22.5f,sinf(a)*13),v(4.8f,4,4.4f),i+2,9),ST,20+i);}
    s(ell(p-v(0,-24,0),v(13,4.6f,10.5f))+(ns(p*.6f)-.5f)*1.6f,CH,40);
  },PNT{if(c.part<10){int i=c.part-1;F z=9-i*9;joints(c,v(-31,7,z),v(31,7,z),i*5);}
    if(c.part==10||c.part==11)wood(c,v(0,1,.3f),.8f);
    if(c.part==40){Cell e=cells(c.p*.3f);if(e.id>.35f){c.mat=FI;c.dt+=e.id*1.5f-.2f;}}
  },{.e=27,.oy=1,.k=1.0f});
  puts("");
}
