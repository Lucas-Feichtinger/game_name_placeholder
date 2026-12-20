#include "sdf.h"
int main(){
  // slices of ploughed land for the grain and flax fields
  for(int f=0;f<2;f++)render(f?"_slab_flax":"_slab_grain",GEO{
    V q=ry(p-v(0,-21,0),PI/4); F d=box(q,v(20.5f,5,20.5f),1)+(fbm(p*.25f)-.5f)*1.5f*ss(2,-4,q.y); d-=.35f*sinf(q.x*1.35f)*(q.y>3?1:0); s(d*.85f,EA,1);
  },PNT{V q=ry(c.p-v(0,-21,0),PI/4);if(q.y>3.6f&&c.n.y>.4f){c.dt+=.2f+(ns(c.p*.7f)-.5f)*1.4f;if(fabsf(q.x)>18.2f||fabsf(q.z)>18.2f){c.mat=DG;c.dt+=(ns(c.p*.6f)-.5f)*2;}}else if(q.y>2.2f+ns(c.p*.7f)*2.4f){c.mat=DG;}else stone(c,1.2f,.14f);},{.oy=.5f,.k=1.04f});
  // folded blue cloth with a light border, a spool of red thread
  render("_tailor",GEO{
    V q=ry(p-v(2,-16,0),PI/4); for(int i=0;i<3;i++){V b=q-v(0,-5+i*4.6f,0);F w=.5f*sinf(b.x*.4f+i*2)+.4f*sinf(b.z*.5f+i);s((box(b,v(17.5f-i*.6f,2.5f,17.5f-i*.5f),2.2f)+w*.25f)*.9f,FB,1+i);}
    V o=p-v(-19,-21,19); s(cyl(o-v(0,5.6f,0),5.2f,1.2f,.4f),WD,5); s(cyl(o+v(0,5.6f,0),5.2f,1.2f,.4f),WD,5); s(cyl(o,4.4f,4.8f,.6f)-.18f*sinf(o.y*4),LR,6);
  },PNT{
    V q=ry(c.p-v(2,-16,0),PI/4); if(c.part<4){F e=mn(17.2f-fabsf(q.x),17.2f-fabsf(q.z));c.dt-=.1f;if(c.part==3&&c.n.y>.6f){if(e>2&&e<3.6f){c.mat=LN;c.dt+=.2f;}else c.dt+=(ns(v(q.x*.25f,0,q.z*.12f))-.5f)*1.6f;}}
    if(c.part==6)c.dt+=sinf(c.p.y*4)*.7f+.6f;
  },{.oy=-1.5f,.k=.98f});
  puts("");
}
