#include "sdf.h"
static inline F ibox(V p,V b,F a,F r=0){return box(ry(p,a),b,r);}
int main(){
  // a honey-coloured block half dressed, mallet and chisel at work on it
  render("stonemason",GEO{
    V q=ry(p-v(-2,-10,0),PI/4); F b=box(q,v(16.5f,11,16.5f),.7f);
    F rg=ss(1.5f,-.5f,q.z); s((b-rg*(1.1f+(ns(p*.27f+v(4,1,2))-.5f)*4.2f))*.75f,PS,1);
    V t=norm(v(.38f,1,-.05f)); V c0=v(-1,1.5f,7); s(cap(p,c0,c0+t*12,1.4f,1.9f),IR,2); s(cyl(rz(p-(c0+t*12.6f),-.36f),2.9f,1,.4f),IR,2);
    V m=c0+t*21; V h=norm(v(.9f,-.34f,.45f)); s(rod(p,m-t*7,m+t*6.5f,6.6f)-.5f,WD,3); s(cap(p,m,m+h*25,1.9f,2.3f),WD,4);
    static const F K[6][4]={{-25,-20,14,3},{-21,-20.5f,20,2.2f},{25,-20,12,2.6f},{19,-20.5f,20,2},{2,-20.5f,29,2.4f},{-8,-20.6f,27,1.8f}};
    for(int i=0;i<6;i++)s(rock(p-v(K[i][0],K[i][1],K[i][2]),v(K[i][3]*1.2f,K[i][3]*.8f,K[i][3]),i+3,9),PS,10+i);
  },PNT{
    if(c.mat==PS&&c.part==1){V q=ry(c.p-v(-2,-10,0),PI/4);
      if(q.z<1){c.dt+=(fbm(c.p*.3f+v(1,1,1))-.5f)*4-.5f;} else {c.dt+=.35f;F e,y;
        if(c.n.y>.8f){e=mn(16.5f-fabsf(q.x),mn(16.5f-q.z,q.z-1));if(fabsf(e-3)<.5f)c.dt-=.9f;else if(e>3.4f&&fr(q.x/3.6f)<.2f)c.dt-=.7f;}
        else{F w=c.n.x<0?q.z:q.x;e=c.n.x<0?mn(16.5f-w,w-1):16.5f-fabsf(w);e=mn(e,11-fabsf(q.y));if(fabsf(e-2.8f)<.5f)c.dt-=1.1f;else if(e>3.2f&&fr((w+q.y*.6f)/3.1f)<.25f)c.dt-=1;}}
      if(h3(floorf(c.p.x*.7f),floorf(c.p.y*.7f),floorf(c.p.z*.7f))<.03f)c.dt-=1.5f;}
    if(c.part==3){wood(c,v(.38f,1,-.05f),.9f);} if(c.part==4)wood(c,v(.9f,-.34f,.45f),.7f);
  },{.oy=-1.5f});
  // marble block hanging from shear legs over the quarry step
  render("marble_quarry",GEO{
    V a=v(-29,-29,4),b=v(29,-29,4),t=v(0,33,-3);
    s(cap(p,a,t+v(1.8f,3,0),2.6f,2.1f),WD,1); s(cap(p,b,t+v(-1.8f,3,0),2.6f,2.1f),WD,2);
    s(tor(rz(rx(p-v(0,32,-3),.3f),0),3,1.4f),RP,3); s(rod(p,v(0,30,-1),v(0,14,0),.95f),RP,4);
    s(cyl(rx(p-v(0,22,0),PI/2),3.6f,1.8f,.5f),WD,5); s(sph(p-v(0,22,2),1.3f),IR,15);
    V q=ry(p-v(0,-5.5f,0),PI/4); F k=box(q,v(11.5f,10.5f,11.5f),.6f); s(k,MB,6);
    F bx=box(q,v(12.4f,11.4f,12.4f),1); s(mx(bx,fabsf(q.x-3)-1.1f),RP,7); s(mx(bx,fabsf(q.z+3)-1.1f),RP,7);
    s(rod(p,v(0,14,0),v(-7.6f,5.8f,1),.95f),RP,8); s(rod(p,v(0,14,0),v(7.6f,5.8f,1),.95f),RP,8);
    V g=ry(p-v(0,-28.5f,-3),PI/4); s(box(g,v(15.5f,3.4f,15.5f),.7f),MB,9); 
    s(rock(p-v(-21,-29,13),v(5,3.6f,4),4,10),MB,10);s(rock(p-v(19,-29.5f,14),v(4,3,3.4f),6,10),MB,11);
  },PNT{
    if(c.mat==MB){V o=c.part==6?v(0,-5.5f,0):v(0,-28,-1);V q=ry(c.p-o,PI/4); F w=q.x*.16f+q.y*.23f-q.z*.11f+(fbm(c.p*.16f)-.5f)*3.4f; F e=fabsf(fr(w*.55f)-.5f); if(e<.06f)c.dt-=1.9f;else if(e<.11f)c.dt-=.8f;
      if(c.part==9){c.dt-=.4f;if(c.n.y<.5f&&fr((q.x+q.z)/4.4f)<.2f)c.dt-=1.2f;}}
    if(c.part==1)wood(c,v(25,60,-12),1.1f);if(c.part==2)wood(c,v(-24,60,-12),1.1f);
    if(c.mat==RP)c.dt+=fr((c.p.x+c.p.y*1.2f+c.p.z)/2.6f)<.45f?-.8f:.4f;
  },{.e=20,.oy=2,.k=.95f});
  // timbered adit in the hill, ore with green and copper in it, a pick
  render("copper_mine",GEO{
    F hill=rock(p-v(0,-10,-9),v(29,33,20),11,34,.8f); hill=mn(hill,rock(p-v(-19,-18,0),v(13,13,12),7,20,.82f)); hill=mn(hill,rock(p-v(20,-17,-2),v(12,16,12),3,20,.82f));
    V m=p-v(0,-25,8); F hole=mx(mx(fabsf(m.x)-10+m.y*.04f,m.y-23),-(m.z+14)); hill=mx(hill,-hole); hill=mx(hill,-(p.y+25)); s(hill*.9f,ST,1);
    s(mx(mx(fabsf(m.x)-11,mx(m.y-24,-m.y)),fabsf(m.z+13)-1),BP,2);
    s(box(rz(p-v(-11.5f,-13,10),-.04f),v(2.7f,12.5f,2.7f),.6f),WD,3); s(box(rz(p-v(11.5f,-13,10),.04f),v(2.7f,12.5f,2.7f),.6f),WD,4); s(box(rz(p-v(0,1.6f,10.4f),-.03f),v(17,2.9f,3.1f),.6f),WD,5);
    s(box(p-v(-4.5f,-25.5f,14),v(.8f,.8f,17)),IR,6); s(box(p-v(4.5f,-25.5f,14),v(.8f,.8f,17)),IR,6); for(int i=0;i<4;i++)s(box(p-v(0,-26.2f,6+i*7),v(8,.7f,1.4f)),OW,7);
    static const F L[8][5]={{19,-22.5f,20,6.2f,1},{27,-23,15,4.6f,2},{12.5f,-24,26,4.4f,3},{22,-24,27,4.6f,4},{20,-16.5f,17,4.6f,5},{28.5f,-24.4f,23,3,6},{14,-24.4f,18,3.4f,8},{25.5f,-17.5f,18,3,9}};
    for(int i=0;i<8;i++)s(rock(p-v(L[i][0],L[i][1],L[i][2]),v(L[i][3],L[i][3]*.85f,L[i][3]),L[i][4]*13,16,.8f),HD,10+i);
    s(cap(p,v(-27,-25,23),v(-16.5f,-1,17),1.5f,1.6f),WD,20);
    {V q=p-v(-16.8f,-1.5f,17.5f);q=rz(q,.42f);F r=len2(q.x,q.y+17);F a=fabsf(q.x);s(mx(mx(len2(r-17,q.z)-mx(.5f,2.1f-a*.13f),a-13.5f),-(q.y+12)),IR,21);}
  },PNT{
    if(c.part==1){stone(c,1.2f,.05f);F k=fbm(c.p*.13f+v(5,2,8));if(k>.6f){c.mat=GR;c.dt-=.3f;}}
    if(c.mat==HD){F k=ns(c.p*.27f+v(c.part*1.7f,0,0));if(k>.6f){c.mat=GR;c.dt+=.2f;}else if(k<.36f){c.mat=CU;c.dt+=.8f;}else{c.mat=ST;c.dt-=1.1f;}}
    if(c.part==3||c.part==4||c.part==20)wood(c,v(0,1,0),1.2f);if(c.part==5)wood(c,v(1,0,0),1.2f);
  },{.oy=-5.5f,.k=.95f});
  // smoking earth mound over the stacked billets
  render("charcoal_burner",GEO{
    F r=len2(p.x,p.z),a=atan2f(p.z,p.x); V q=p-v(-3,-22,-2); F R=len2(q.x,q.z);
    F md_=ell(q,v(26,36,25)); md_=mx(md_,-q.y)+(fbm(p*.22f)-.5f)*2.4f; 
    V w=ry(q,.0f); F cut=mx(fabsf(w.x-4)-9.5f+mx(0,w.y)*.28f,-(w.z-7)); cut=mx(cut,w.y-20); F body=mx(md_,-cut); s(body*.85f,EA,1);
    for(int i=0;i<6;i++){F x=-3.6f+i*3.1f;if(i<4)s(rod(p,v(-6.5f+i*5,-22,18-fabsf(i-1.5f)),v(-4.5f+i*3.7f,-1.6f-fabsf(i-1.5f)*2.2f,11),1.7f),CH,10+i);}
    s(box(p-v(1,-13,9.5f),v(10.5f,9.5f,1)),FI,2);
    s(cyl(p-v(-3,12.5f,-2),4.6f,1.6f,.6f),CH,3);
    V l[3]={v(16,-21,17),v(24,-21,14),v(20,-14.4f,15.4f)}; V u=norm(v(.9f,0,-.55f))*-1.f; u=norm(v(.45f,0,-.9f));
    for(int i=0;i<3;i++)s(rod(p,l[i]+u*6,l[i]-u*8,3.9f),BK,20+i);
  },PNT{
    if(c.part==1){F k=fbm(c.p*.17f+v(2,5,1));if(k>.5f&&c.n.y>.15f){c.mat=DG;c.dt+=-.2f+(k-.5f)*5;grit(c,.8f);}else{stone(c,1.2f,.08f);}
      F g=1e9;V h[3]={v(-14.5f,-15.5f,18),v(-23,-15.5f,9),v(17.5f,-8,9)};for(int i=0;i<3;i++)g=mn(g,len((c.p-h[i])*v(1,1.2f,.5f)));if(g<1.6f){c.mat=FI;c.dt=-1.1f;}else if(g<2.7f){c.mat=EA;c.dt-=2.4f;}}
    if(c.part==2)c.dt=2.6f-mx(0,c.p.y+18)*.2f;
    if(c.mat==CH)c.dt+=(ns(c.p*.7f)-.3f)*2.4f;
    V l[3]={v(16,-21,17),v(24,-21,14),v(20,-14.4f,15.4f)};V u=norm(v(.45f,0,-.9f)); if(c.part>=20&&c.part<23)bark(c,l[c.part-20]+u*6,l[c.part-20]-u*8,3.9f);
  },{.oy=0,.k=.97f});
  // a slice of ground with the stepped red pit in it
  render("clay_pit",GEO{
    V q=ry(p-v(0,-13,0),PI/4); F slab=box(q,v(21.5f,9,21.5f),1); slab=slab+(fbm(p*.25f)-.5f)*1.6f*ss(1,-4,q.y);
    F a=box(q-v(1,9,1),v(15.5f,5.5f,15.5f),1.2f),b=box(q-v(-1.5f,5,-1.5f),v(11,8.5f,11),1.2f); s(mx(mx(slab,-a),-b),CL,1);
    s(box(q-v(-1.5f,-2.9f,-1.5f),v(11,.5f,11)),BL,2);
    // ladder down the back wall, shovel in the ledge, a heap of dug clay
    V t=v(-9.5f,9.5f,-7);V f=v(-4.5f,-16,1); V sd=norm(v(.75f,0,.45f))*3.f; s(rod(p,f-sd,t-sd,.95f),WD,3);s(rod(p,f+sd,t+sd,.95f),WD,3); for(int i=1;i<6;i++){V m=mix(f,t,i/6.f);s(rod(p,m-sd,m+sd,.75f),WD,3);}
    V g=v(16,-5.5f,1); V d=norm(v(.22f,1,-.1f)); s(cap(p,g+d*4,g+d*27,1.4f),WD,4); s(rod(p,g+d*27-v(3.4f,0,0),g+d*27+v(3.4f,0,0),1.5f),WD,4);
    {V h=rz(p-g,-.22f);s(box(h-v(0,.5f,0),v(4.4f,6,1),.8f),IR,5);}
    static const F K[6][5]={{-19,-1.6f,7,5.6f,1},{-11,-2,14.5f,5.2f,2},{-15,2.5f,10,4.6f,3},{-23,-2.6f,1.5f,3.8f,4},{-5,-3,19.5f,3.4f,5},{-17,-3,14.5f,3.6f,6}};for(int i=0;i<6;i++)s(rock(p-v(K[i][0],K[i][1],K[i][2]),v(K[i][3],K[i][3]*.8f,K[i][3]),K[i][4]*17,9,.86f),CL,20+i);
  },PNT{
    V q=ry(c.p-v(0,-13,0),PI/4);
    if(c.part==1){bool out=fabsf(q.x)>20.4f||fabsf(q.z)>20.4f;if(q.y>8&&c.n.y>.5f){c.mat=DG;c.dt+=(fbm(c.p*.4f)-.5f)*3.6f+.2f;}else if(out){if(q.y>6+ns(c.p*.6f)*2){c.mat=DG;c.dt-=.2f;}else if(q.y>1+ns(c.p*.3f)*3){c.mat=EA;c.dt+=.6f;stone(c,1,.12f);}else{c.dt+=sinf(q.y*1.5f+ns(c.p*.2f)*3)*.9f;}}
      else{c.dt+=sinf(q.y*1.9f+ns(c.p*.25f)*2)*.6f+(ns(c.p*.5f)-.5f)*1.6f;}}
    if(c.part==2)c.dt+=(ns(c.p*.35f)-.4f)*2.2f;
    if(c.mat==WD)wood(c,v(.2f,1,0),.8f);
    if(c.part>=20)c.dt+=(ns(c.p*.6f)-.5f)*1.4f;
  },{.oy=.5f,.k=.98f});
  puts("");
}
