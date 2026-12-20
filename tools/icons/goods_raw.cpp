#include "sdf.h"
static F hexa(P2 p){static const P2 q[]={{-23,16},{-20,20},{-13,16.5f},{0,14},{13,16.5f},{20,20},{23,16},{18.5f,9},{17,0},{18.5f,-9},{23,-16},{20,-20},{13,-16.5f},{0,-14},{-13,-16.5f},{-20,-20},{-23,-16},{-18.5f,-9},{-17,0},{-18.5f,9}};return poly(p,q,20);}
int main(){
  // three logs
  static const V U=norm(v(-.62f,0,.78f)),SD=v(.78f,0,.62f); static const V LA[3]={SD*-10.2f+v(0,-13,0),SD*10.2f+v(0,-13,0),SD*.2f+v(0,4.6f,0)};
  render("wood",GEO{
    for(int i=0;i<3;i++){F o=i==0?1.5f:i==1?-2:0;F a=atan2f(dot(p-LA[i],v(0,1,0)),dot(p-LA[i],SD));s(rod(p,LA[i]+U*(18+o),LA[i]-U*(19-o),10)+.35f*sinf(a*7+i),BK,1+i);}
    s(rod(p,LA[2]+v(2,6,0)-U*6,LA[2]+v(6.5f,14.5f,1)-U*7,2.6f),BK,5);
  },PNT{
    if(c.part<4){int i=c.part-1;F o=i==0?1.5f:i==1?-2:0;bark(c,LA[i]+U*(18+o),LA[i]-U*(19-o),10);}
    else bark(c,LA[2]+v(2,6,0)-U*6,LA[2]+v(6.5f,14.5f,1)-U*7,2.6f);
  },{.e=24,.oy=0,.k=1.06f});
  // dressed building stone: three squared honey blocks in two courses
  render("poros",GEO{
    V q=ry(p,PI/4); s(box(q-v(0,-13.5f,-11),v(10.5f,8,10.4f),.7f),PS,1); s(box(q-v(0,-13.5f,11),v(10.5f,8,10.4f),.7f),PS,2); s(box(q-v(0,3.2f,0),v(10.5f,8,10.4f),.7f),PS,3);
  },PNT{
    V q=ry(c.p,PI/4);V o=c.part==1?v(0,-13.5f,-11):c.part==2?v(0,-13.5f,11):v(0,3.2f,0);q=q-o;c.dt+=c.part==2?-.2f:c.part==1?.15f:0;
    bool top=c.n.y>.8f;F a=top?q.x:(c.n.x<0?q.z:q.x),b=top?q.z:q.y;F e=mn(10.5f-fabsf(a),(top?10.4f:8)-fabsf(b));
    if(fabsf(e-2.2f)<.45f)c.dt-=.9f;else if(e>2.6f&&!top&&fr((b+.3f)/2.75f)<.34f)c.dt-=.9f;else if(e>2.6f&&top&&fr(a/3.3f)<.22f)c.dt-=.7f;
    if(h3(floorf(c.p.x*.6f),floorf(c.p.y*.6f),floorf(c.p.z*.6f))<.045f)c.dt-=1.9f;
  },{.oy=-2,.k=1.28f});
  // raw limestone: rough broken lumps
  static const F R[5][8]={{-11,-9,3,15,12.5f,13,3,.8f},{12,-11,2,13.5f,11,12,12,.8f},{1,6,-5,13,11.5f,11,23,.78f},{-2,-17.5f,18,7.5f,5.5f,6.5f,31,.82f},{19,-18.5f,15,5,3.8f,4.6f,44,.82f}};
  render("limestone",GEO{for(int i=0;i<5;i++)s(rock(p-v(R[i][0],R[i][1],R[i][2]),v(R[i][3],R[i][4],R[i][5]),R[i][6],17,R[i][7])+(ns(p*.35f)-.5f)*1.1f,LS,1+i);},
   PNT{c.dt+=(fbm(c.p*.28f+v(c.part*3,0,0))-.5f)*2.6f;Cell e=cells(c.p*.13f+v(c.part*2.3f,1,0));if(e.b-e.a<.06f)c.dt-=1.8f;if(h3(floorf(c.p.x*.7f),floorf(c.p.y*.7f),floorf(c.p.z*.7f))<.04f)c.dt-=1.4f;},{.e=26,.oy=-2,.k=1.12f});
  // marble: one sawn, polished block with grey veins
  render("marble",GEO{
    V q=ry(p-v(0,-1,0),PI/4); s(box(q,v(15.5f,19.5f,15.5f),.6f),MB,1); s(rock(p-v(-21,-21.5f,14),v(5.5f,4,5),5,11,.84f),MB,2); s(rock(p-v(18,-22.5f,15),v(4,2.8f,3.6f),7,11,.84f),MB,3);
  },PNT{
    V q=ry(c.p-v(0,-1,0),PI/4); F w=q.x*.09f+q.y*.12f-q.z*.07f+(fbm(q*.11f+v(2,4,1))-.5f)*2.8f; F e=fabsf(fr(w*.62f+.2f)-.5f),e2=fabsf(fr(w*1.5f+q.y*.05f)-.5f); if(e<.04f)c.dt-=2.4f;else if(e<.09f)c.dt-=1.1f;else if(e2<.05f)c.dt-=.8f;
    if(c.n.x<-.5f){F g=(q.z*.5f+q.y)*.2f;if(fr(g*.33f+.3f)<.2f)c.dt+=.9f;}
  },{.oy=1.5f,.k=1.05f});
  // copper: an oxhide ingot, its four corners drawn out, on a second one
  render("copper",GEO{
    V q=rz(rx(ry(p-v(0,2,6),.18f),-.62f),-.16f); F d=ext(hexa({q.x,q.y})-.6f,q.z,3.4f)-.7f; d+=(ns(p*.2f)-.5f)*.9f; s(d*.9f,CU,1);
    V w=rz(rx(ry(p-v(4,-11,-4),-.2f),-1.15f),.16f); s((ext(hexa({w.x,w.y})-.6f,w.z,3.4f)-.7f+(ns(p*.2f+v(4,0,0))-.5f)*.9f)*.9f,CU,2);
  },PNT{
    c.dt+=(fbm(c.p*.12f)-.5f)*1.5f-.35f;if(c.part==1){V q=rz(rx(ry(c.p-v(0,2,6),.18f),-.62f),-.16f);if(fabsf(hexa({q.x,q.y})+3)<.5f&&q.z>1)c.dt-=1.2f;
      F l=fabsf(fabsf(q.x)*.89f+(q.y-6)*.455f);if(q.z>1&&q.y<7&&q.y>-6&&(l<.95f||fabsf(q.y+4.6f)<.95f)&&fabsf(q.x)<6.4f)c.dt-=2.4f;} if(h3(floorf(c.p.x*.45f),floorf(c.p.y*.45f),floorf(c.p.z*.45f))<.02f)c.dt-=1;
  },{.e=24,.oy=0,.k=1.1f});
  // tin: round cast cakes
  static Prof cake=Prof({{8.5f,-5.6f},{12.6f,-4},{14.6f,-.2f},{14.2f,3.4f},{12.4f,5.2f},{10.6f,5},{9.6f,4},{.1f,4}}).sm(5);
  static const V TP[5]={v(-13.8f,-17,6),v(13.8f,-17,6),v(0,-17,-17),v(.5f,-6,0),v(-1,4.8f,-1)};
  render("tin",GEO{for(int i=0;i<5;i++){V q=p-TP[i];if(i==3)q=rz(q,-.05f);if(i==4)q=rz(rx(q,.08f),.1f);s(cake(q)+(ns(p*.2f+v(i*5,0,0))-.5f)*.7f,TN,1+i);} },
   PNT{V q=c.p-TP[c.part-1];F r=len2(q.x,q.z);c.dt+=(fbm(c.p*.14f+v(c.part*4,0,0))-.5f)*2-.7f;if(c.part==5&&c.n.y>.7f){q=ry(q,.5f);if((fabsf(q.x)<1&&fabsf(q.z)<6)||(fabsf(q.z)<1.1f&&fabsf(q.x)<5.5f))c.dt-=2;}},{.e=25,.oy=-3.5f,.k=1.07f});
  // bronze: cast bars, two and one
  auto bar=[](V q,F L){F w=6.4f-q.y*.22f,l=L-q.y*.22f;return mx(mx(fabsf(q.x)-l,fabsf(q.z)-w),fabsf(q.y)-5.2f);};
  render("bronze",GEO{V q=ry(p,.62f);s((bar(q-v(0,-13,8),21)-.7f)*.9f,BZ,1);s((bar(q-v(-1.5f,-13,-8),21)-.7f)*.9f,BZ,2);s((bar(ry(q-v(0,-1.2f,0),-.12f),21)-.7f)*.9f,BZ,3);},
   PNT{V q=ry(c.p,.62f);if(c.part==3)q=ry(q,-.12f);c.dt+=(ns(v(q.x*.14f,q.y,q.z*.7f))-.5f)*1.5f;if(c.n.y>.8f){F z=c.part==1?q.z-8:c.part==2?q.z+8:q.z;if(fabsf(fabsf(q.x)-16.5f)<.6f||(fabsf(fabsf(z)-3.2f)<.45f&&fabsf(q.x)<16.5f))c.dt-=1.1f;if(c.part==3&&len2(q.x,z)<2.4f)c.dt-=1.6f;}},{.e=30,.oy=-5,.k=1.07f});
  // copper ore: brown rock shot through with green and bright metal
  static const F O[4][7]={{-5,-5,0,20,16.5f,17,9},{16,-13,9,11,9,10,14},{-16,-17.5f,16,7,5.4f,6.4f,27},{4,-19.5f,20,5,4,4.6f,33}};
  render("copper_ore",GEO{for(int i=0;i<4;i++)s(rock(p-v(O[i][0],O[i][1],O[i][2]),v(O[i][3],O[i][4],O[i][5]),O[i][6],20,.8f)+(ns(p*.3f)-.5f)*1.4f,HD,1+i);},
   PNT{F k=fbm(c.p*.11f+v(c.part*2.1f,3,1)),m=fabsf(fbm(c.p*.12f+v(7,c.part,2))-.5f);if(m<.035f){c.mat=CU;c.dt+=1.5f;}else if(k>.56f){c.mat=GR;c.dt+=.4f+(ns(c.p*.6f)-.5f)*1.6f;}else{c.dt+=-.5f+(fbm(c.p*.3f)-.5f)*2.4f;}},{.e=26,.ox=.5f,.oy=-4.5f,.k=1.24f});
  // jade in the rough: a river boulder cut open
  render("jade_stone",GEO{
    V c0=v(-2,-2,0);F b=ell(p-c0,v(24,21,19))+(ns(p*.14f)-.5f)*3.4f;V n=norm(v(-.42f,.34f,.84f));F cut=dot(p-c0,n)-6.5f;F d=mx(b,cut);s(d*.85f,ST,1);
    s(rock(p-v(19,-17,15),v(8.4f,6,7),14,12,.84f),ST,2); s(rock(p-v(-18,-21,19),v(4.4f,3.2f,4),18,12,.84f),JD,3);
  },PNT{
    V c0=v(-2,-2,0),n=norm(v(-.42f,.34f,.84f));
    if(c.part==1&&dot(c.n,n)>.96f&&fabsf(dot(c.p-c0,n)-6.5f)<.5f){F b=ell(c.p-c0,v(24,21,19))+(ns(c.p*.14f)-.5f)*3.4f;if(b>-1.6f)c.dt+=.6f;else if(b>-3.4f){c.mat=HD;c.dt-=.8f;}else{c.mat=JD;F w=c.p.x*.05f+c.p.y*.09f+(fbm(c.p*.1f)-.5f)*2.6f;c.dt+=-1.6f+sinf(w*7)*.8f;if(fabsf(fr(w)-.5f)<.05f)c.dt+=1.4f;}}
    else if(c.mat==ST){stone(c,1.1f,.05f);if(c.part==2){F m=fabsf(fbm(c.p*.16f)-.5f);if(m<.05f){c.mat=JD;c.dt+=.6f;}}}
    else c.dt+=(ns(c.p*.4f)-.5f)*1.5f;
  },{.e=22,.oy=-1,.k=1.08f});
  // charcoal in a basket, a few lumps still glowing
  static const std::vector<V> CO=[]{std::vector<V> o;for(int l=0;l<3;l++){int n=l==0?9:l==1?6:2;F R=l==0?16:l==1?9.5f:3;for(int i=0;i<n;i++){F a=i*2*PI/n+l*.7f+hs(i+l*9+3)*.5f;o.push_back(v(cosf(a)*R,-7+l*6.5f+hs(i*3+l)*2,sinf(a)*R));}}return o;}();
  render("charcoal",GEO{
    static Prof bk({{17,-25},{19,-24},{25,-8},{23.4f,-8},{18,-21}}); F a=atan2f(p.z,p.x),y=p.y; F w=sinf(a*13+(fr(y/4.4f)<.5f?PI:0))*.6f; s((bk(p)-w)*.75f,RP,1);
    s(tor(p-v(0,-8,0),24.4f,2.2f)-.35f*sinf(a*22+y*2),RP,2);
    for(size_t i=0;i<CO.size();i++){V q=p-CO[i];if(len(q)>13){s(len(q)-11,CH,20+i);continue;}F an=h3(i,1,2)*6,b=h3(i,3,4)*1.2f-.6f;q=rz(ry(q,an),b);F d=rock(q,v(7.6f,5.8f,6),i*7+3,10,.8f);s(d,CH,20+i);}
  },PNT{
    if(c.part==1){F a=atan2f(c.p.z,c.p.x),y=c.p.y;bool odd=fr(y/4.4f)<.5f;F u=fr(a*13/(2*PI)+(odd?.5f:0));c.dt+=(u<.5f?.6f:-.9f);if(fr(y/2.2f)<.2f)c.dt-=1;}
    if(c.part==2)c.dt+=fr((c.p.x+c.p.y*1.4f+c.p.z)/3)<.4f?-1:.3f;
    if(c.part>=20){int i=c.part-20;c.dt+=(ns(v(c.p.x*.25f,c.p.y*1.1f,c.p.z*.25f))-.5f)*2.6f+.35f;if(i%4==1||i==9){F m=fabsf(fbm(v(c.p.x+c.p.y*.6f,c.p.y-c.p.x*.4f,c.p.z)*.17f+v(i,0,0))-.5f);if(m<.05f){c.mat=FI;c.dt=m<.025f?.4f:-.9f;}}}
  },{.e=28,.oy=-.5f,.k=1.0f});
  // clay: a wet slab with a hand pressed into it
  auto hand=[](F x,F y){F d=len2(mx(fabsf(x)-3.4f,0),mx(fabsf(y+5)-3.6f,0))-3.2f;auto c=[&](F ax,F ay,F bx,F by,F r){F px=x-ax,py=y-ay,vx=bx-ax,vy=by-ay;F h=cl((px*vx+py*vy)/(vx*vx+vy*vy));return len2(px-vx*h,py-vy*h)-r;};
    d=mn(d,c(-5,-1,-7.6f,8.5f,1.75f));d=mn(d,c(-1.8f,0,-2.6f,11.6f,1.85f));d=mn(d,c(1.9f,0,2.3f,11.4f,1.85f));d=mn(d,c(5.2f,-1,7,8,1.7f));d=mn(d,c(5.2f,-6.5f,12,-1.2f,2));return d;};
  render("clay",GEO{
    V q=rz(rx(ry(p-v(-1,-1,2),.2f),-.72f),-.1f);F d=box(q,v(23,19.5f,6.5f),5)+(ns(p*.1f+v(2,0,3))-.5f)*4.4f+(ns(p*.23f)-.5f)*1.2f; F hd=hand(q.x,q.y-.5f);d=smax(d,-mx(hd,-(q.z-3.1f)),1.3f); s(d*.75f,CL,1);
    s(ell(p-v(22.5f,-17.5f,16),v(6.4f,5.4f,5.8f))+(ns(p*.2f)-.5f)*1.4f,CL,2); s(ell(p-v(-23,-20.5f,17),v(4.4f,3.4f,3.8f))+(ns(p*.2f)-.5f)*1,CL,3);
  },PNT{V q=rz(rx(ry(c.p-v(-1,-1,2),.2f),-.72f),-.1f);c.dt+=(fbm(c.p*.1f)-.5f)*1.2f;if(c.part==1&&hand(q.x,q.y-.5f)<-.2f&&q.z>0)c.dt-=1.1f;},{.e=26,.oy=0,.k=1.12f});
  puts("");
}
