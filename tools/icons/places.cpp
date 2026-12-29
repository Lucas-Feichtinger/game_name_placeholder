#include "sdf.h"
// the places out at sea that belong to nobody: the old lighthouse, the lair of the Telchines
static inline F oct(V p,F r){F a=fabsf(p.x),b=fabsf(p.z);return mx(mx(a,b),(a+b)*.7071f)-r;}
static inline F hex(F x,F z,F r){x=fabsf(x);z=fabsf(z);return mx(z,x*.866f+z*.5f)-r;}
// the basalt columns: half their width, where they stand, how high their heads are
struct Col{F r,x,z,top;};
static const Col CO[]={{4.4f,-23,-8,16},{4.4f,-15,-12,25},{4.2f,-19.4f,-1,6},{4.6f,-7,-14,18},{4.6f,1,-15,22},{4.4f,9,-14,17},{4.6f,17,-12,28},{4.4f,24.4f,-8,19},{4.2f,20.6f,-1,9},{4,-25,2,-6},{4,27,2,-3},{4,-21,8,-14},{4,23.4f,8,-13},{3.8f,-14,13,-20},{3.8f,17,14,-19}};
static const int NC=sizeof(CO)/sizeof(CO[0]);
int main(){
  // the lighthouse, lit: a square foot with the stair along its front, an eight-sided middle, a round head; a rock in the sea
  render("_light",GEO{
    s(rock(p-v(0,-30,0),v(27,7.5f,21),4,22,.8f),LS,1);
    V q=ry(p,.6f);F t=(q.y+16)/13;F w=mix(11.6f,10.2f,cl((t+1)*.5f));
    F d=mx(mx(fabsf(q.x),fabsf(q.z))-w,fabsf(q.y+13)-14);d=mx(d,-mx(mx(len2(q.x+3,mx(q.y+20,0))-3,-q.y-28),-(q.z-w+3)));s(d*.8f,LS,2);s(box(q-v(0,1.6f,0),v(11.8f,1.3f,11.8f),.3f),LS,3);
    for(int i=0;i<8;i++)s(box(q-v(13-i*3.2f,-25.6f+i*3.1f,13),v(1.7f,3.2f+i*.4f,2.6f),.2f),LS,20+i%2);
    s(mx(oct(q,mix(8,7,cl((q.y-2)/15))),fabsf(q.y-9)-7.4f)*.8f,LS,4);s(mx(oct(q,8.6f),fabsf(q.y-17)-1.1f)*.8f,LS,5);
    s(cone(q-v(0,21.4f,0),5.6f,5,4),LS,6);s(cyl(q-v(0,26,0),6.6f,1.1f,.3f),LS,7);
    s(mx(cone(q-v(0,28.7f,0),2.8f,5.6f,1.8f),-ell(q-v(0,31,0),v(4.6f,2,4.6f))),BZ,8);
    s(box(q-v(3.4f,10,8),v(1.2f,2.4f,2)),BP,9);s(box(q-v(-7.6f,9.5f,.5f),v(2,2.4f,1.2f)),BP,9);
  },PNT{V q=ry(c.p,.6f);if(c.part==1){c.mat=ST;stone(c,1);if(c.n.y>.75f){c.mat=GS;c.dt+=.3f;}if(c.p.y<-28)c.dt-=1;return;}if(c.part==8||c.part==9)return;
    F u=c.part==2||c.part>=20?(fabsf(ry(c.n,.6f).x)>.7f?q.z:q.x):atan2f(q.x,q.z)*7;F row=floorf(q.y/3.1f);F br=(u+(md(row,2)>.5f?2.6f:0))/5.2f;c.dt+=.1f+(h3((int)floorf(br),(int)row,c.part)-.5f)*1.5f;if(fr(q.y/3.1f)<.2f||fr(br)<.1f)c.dt-=.9f;
    if(c.part<6&&h3((int)floorf(br),(int)row,c.part+40)<.09f&&c.p.y<2){c.mat=GS;c.dt-=.2f;}},{.e=22,.oy=-2.5f,.k=.97f});
  // the lair: a crown of basalt columns with a cave glowing green, the great scallop of its forge, a trident of bronze over it
  render("_lair",GEO{
    for(int i=0;i<NC;i++){const Col&k=CO[i];V q=p-v(k.x,0,k.z);F d=mx(hex(q.x,q.z,k.r),mx(q.y-k.top,-30-q.y));d=mx(d,-mx(mx(len2(p.x*.9f,mx(p.y+12,0))-11,-(p.z+22)),0.f*p.x));s(d*.85f,BA2,10+i);}
    s(mx(fabsf(p.z+17.4f)-1,mx(fabsf(p.x)-13,fabsf(p.y+15)-14)),GF,2);
    s(mx(cyl(p-v(0,-30,-1),29,1.6f,.8f),0*p.x)+(fbm(p*.3f)-.5f)*1.4f,BA2,1);
    s(box(p-v(0,-25,9),v(8,5,4.4f),.8f),BA2,3);
    s(box(p-v(0,-25,13.6f),v(4.8f,2.6f,.8f),.6f),GF,2);
    {V o=rx(p-v(0,-20.4f,9),.12f);F a=atan2f(o.x,o.y),r=len2(o.x,o.y);F R=17.4f*(1-.1f*powf(fabsf(a)/1.4f,3))+1*fabsf(cosf(a*4.5f));F z=-2.6f*cl(r/17)*cl(r/17)+.8f*fabsf(cosf(a*4.5f))*cl(r/12);F d=mx(mx(r-R,(fabsf(a)-1.42f)*r),fabsf(o.z-z)-1.1f);s(d*.55f,SH,4);}
    {V q=p-v(0,0,13.4f);s(rod(q,v(0,-20,0),v(0,14,0),1.5f),OW,5);s(cap(q,v(-8,12,0),v(8,12,0),1.7f),BZ,6);for(int k=-1;k<2;k++){V o=q-v(k*8,12,0);F L=k?11:15;s(cap(o,v(0,0,0),v(0,L-6,0),1.6f),BZ,7);F tt=o.y-(L-7);F w=tt<2?3.2f*cl(tt/2+.4f):3.2f*(1-(tt-2)/8);s(mx(len2(o.x,o.z*1.8f)-w,mx(-tt,tt-10))*.6f,BZ,8);}}
    for(int k=0;k<2;k++){V o=ry(p-v(13.5f+k*1.f,-27+k*2.8f,12-k),.3f+k*.5f);s(box(o,v(4.4f,1.3f,2.2f),.5f),BZ,9);}
  },PNT{if(c.part>=10){const Col&k=CO[c.part-10];if(c.n.y>.7f){c.dt+=.4f;F e=hex(c.p.x-k.x,c.p.z-k.z,k.r);if(h3(c.part,1,2)<.34f){c.mat=GR;c.dt-=.9f;}else if(e>-1.1f)c.dt+=.6f;}else{c.dt+=(ns(v(c.p.x*.7f,c.p.y*.16f,c.p.z*.7f))-.5f)*1.6f;if(fr((c.p.y+c.part*3.7f)/9.3f)<.1f)c.dt-=.9f;}}
    if(c.part==2){c.dt=2.6f-fabsf(c.p.x)*.4f+(c.p.y+25)*-.2f+(ns(v(c.p.x*.6f,c.p.y*.3f,4))-.5f)*1.6f;}if(c.part==1)c.dt+=(fbm(c.p*.4f)-.5f)*3-.2f;
    if(c.part==4){V o=rx(c.p-v(0,-20.4f,9),.12f);F a=atan2f(o.x,o.y),r=len2(o.x,o.y);c.dt+=.3f;if(fabsf(cosf(a*4.5f))<.34f)c.dt-=1.4f;if(fr(r/6)<.16f)c.dt-=.4f;}},{.e=20,.oy=1,.k=.98f});
  puts("");
}
