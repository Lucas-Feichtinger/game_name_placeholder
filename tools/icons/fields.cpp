#include "sdf.h"
// slices of land for the field and pasture buttons: a along the row, b across it, h above the ground
static inline V sq(V p){return ry(p-v(0,-21,0),PI/4);}
static inline V at(F a,F b,F h=0){return ry(v(a,h+5,b),-PI/4)+v(0,-21,0);}
static F slab(V p,bool rows=false){V q=sq(p);F d=box(q,v(20.5f,5,20.5f),1)+(fbm(p*.25f)-.5f)*1.5f*ss(2,-4,q.y);if(rows)d-=.35f*sinf(q.x*1.35f)*(q.y>3?1:0);return d*.85f;}
static void ground(Smp&c,bool rows=false){V q=sq(c.p);if(q.y>3.6f&&c.n.y>.4f){if(rows){c.dt+=.2f+(ns(c.p*.7f)-.5f)*1.4f;if(fabsf(q.x)>18.2f||fabsf(q.z)>18.2f){c.mat=DG;c.dt+=(ns(c.p*.6f)-.5f)*2;}}else{c.mat=DG;c.dt+=(fbm(c.p*.45f)-.5f)*4;}}
  else if(q.y>2.2f+ns(c.p*.7f)*2.4f)c.mat=DG;else stone(c,1.2f,.14f);}
static F crown(V p,V c,F r,F rough=2.2f,F fine=.27f){F d=ell(p-c,v(r,r*.86f,r));if(d<4){Cell e=cells(p*fine);d-=(1-ss(0,.8f,e.a))*rough;}return d*.7f;}
static void leaves(Smp&c,F fine=.27f,F amt=1.4f){Cell e=cells(c.p*fine);c.dt+=(e.id-.5f)*amt-.1f;}
int main(){
  const Opt O{.oy=.5f,.k=1.04f};
  // four olive trees on dry grass
  render("_f_olive",GEO{
    s(slab(p),EA,1);static const F T[4][3]={{-9.5f,-9.5f,9},{9.5f,-9.5f,8.4f},{-9.5f,9.5f,8},{9.5f,9.5f,8.6f}};
    for(int i=0;i<4;i++){V b=at(T[i][0],T[i][1]);F k=T[i][2];F tr=smin(cap(p,b,b+v(.8f,4,0),2.1f,1.5f),cap(p,b+v(.8f,4,0),b+v(-1.6f,8,1),1.5f,1.1f),1);tr=smin(tr,cap(p,b+v(.8f,4,0),b+v(3,8,0),1.3f,.9f),1);s(tr,BK,10+i);
      F d=smin(crown(p,b+v(-1.5f,12.5f,0),k*.82f),crown(p,b+v(3,13.6f,1),k*.62f),2);s(d,LF,20+i);}
  },PNT{if(c.mat==EA)ground(c);if(c.mat==LF){leaves(c,.27f,1.8f);c.dt+=.5f;Cell e=cells(c.p*.21f+v(3,1,7));if(e.a<.15f&&c.n.z>0){c.mat=PO;c.dt=.2f;}}},O);
  // ploughed ground for grain, herbs and mulberry bushes
  render("_f_rows",GEO{s(slab(p,true),EA,1);},PNT{ground(c,true);},O);
  // three rows of vines on posts
  render("_f_vines",GEO{
    s(slab(p,true),EA,1);
    for(int r=0;r<3;r++){F b=-13+r*12.6f;V q=sq(p)-v(0,5,b);for(int k=-1;k<2;k++)s(cap(q,v(k*17.5f,0,0),v(k*17.5f,14.5f,0),1.2f),WD,10+r);for(int k=0;k<4;k++)s(cap(q,v(-13+k*8.7f,0,0),v(-12+k*8.7f,9,0),1.1f,.8f),BK,14+r);
      F d=box(q-v(0,11.5f,0),v(18.2f,3.6f,2.6f),2.4f);if(d<4){Cell e=cells(p*.3f);d-=(1-ss(0,.8f,e.a))*2.4f;}s(d*.65f,LG,20+r);
      for(int k=0;k<5;k++){V o=q-v(-14.5f+k*7.2f,7.4f,4);F g=1e9;for(int j=0;j<5;j++)g=mn(g,sph(o-v((j%2?1.3f:-1.2f)*(j<4),-j*1.35f+1.6f,(j%3)*.5f),1.7f));s(g,GP,30+r);}}
  },PNT{if(c.mat==EA)ground(c,true);if(c.mat==LG)leaves(c,.3f,1.6f);if(c.mat==GP)c.dt+=.6f;},O);
  // a fenced pasture with three sheep
  auto sheep=[](V p,S&s,V o,F turn,F k,int part){V q=ry(p-o,turn)*(1/k);auto A=[&](F d,int m,int pt){s(d*k*.8f,m,pt);};
    F b=ell(q-v(0,9,0),v(8.2f,6,5.4f));if(b<3){Cell e=cells(q*.36f+v(part,0,0));b-=(1-ss(0,.78f,e.a))*1.3f;}A(b*.8f,WO,part);A(smin(ell(q-v(-9,11.4f,0),v(3.3f,2.8f,2.6f)),ell(q-v(-11.6f,9.8f,0),v(2.3f,2,1.9f)),1),GT,part+1);A(ell(q-v(-7.6f,13.6f,0),v(2.8f,2,2.6f)),WO,part);
    for(int i=0;i<4;i++)A(cap(q,v(i&1?5:-4.6f,4,i&2?2.6f:-2.6f),v(i&1?5:-4.6f,.2f,i&2?2.6f:-2.6f),1.2f,1),GT,part+2);A(ell(rz(q-v(-7.4f,11.6f,2.7f),.6f),v(1.9f,.8f,1)),GT,part+3);};
  auto fence=[](V p,S&s,int part){V q=sq(p)-v(0,5,0);for(int k=0;k<2;k++)for(int i=0;i<4;i++){F x=-19+i*12.6f;V a=k?v(19,0,x):v(x,0,-19);s(cap(q,a,a+v(0,9.4f,0),1.35f),WD,part+k);}
    for(int k=0;k<2;k++)for(int j=0;j<2;j++){F y=3.6f+j*3.9f;s(k?cap(q,v(19,y,-19),v(19,y,19),.9f):cap(q,v(-19,y,-19),v(19,y,-19),.9f),WD,part+2+k);}};
  render("sheep_pasture",GEO{s(slab(p),EA,1);fence(p,s,10);sheep(p,s,at(-2,-9.5f),.25f,.92f,20);sheep(p,s,at(10,5),PI-.3f,.95f,30);sheep(p,s,at(-9,8),.3f,1.16f,40);},
    PNT{if(c.mat==EA)ground(c);if(c.mat==WD)wood(c,v(0,1,0),.8f);if(c.mat==GT)c.dt-=.8f;if(c.mat==WO)c.dt+=.2f;},O);
  // seedlings in fresh mounds, a spade
  render("_f_trees",GEO{
    s(slab(p),EA,1);static const F T[4][4]={{-8.5f,-10,9.2f,24},{11,-8,7.8f,19},{-9.5f,9,7.4f,17},{8,9,6.4f,13}};
    for(int i=0;i<4;i++){V b=at(T[i][0],T[i][1]);s(ell(p-b,v(6.4f,2,6.4f))+(ns(p*.7f)-.5f)*.9f,EA,10+i);s(cap(p,b,b+v(0,6,0),1.2f),BK,15+i);
      V q=p-b-v(0,3.4f,0);F H=T[i][3],R=T[i][2];F h=q.y/H;F a=atan2f(q.z,q.x);F lay=fr(h*4.2f);F r=R*(1-h)*(.72f+.42f*(1-lay))+.5f*sinf(a*7+floorf(h*4.2f)*2);F d=mx(len2(q.x,q.z)-r,mx(-q.y,q.y-H))*.45f;s(d,LG,20+i);}
  },PNT{if(c.part==1)ground(c);else if(c.mat==EA)c.dt+=(ns(c.p*.8f)-.5f)*2.2f;if(c.mat==LG){c.dt+=(ns(c.p*.9f)-.5f)*1.6f-1.1f;}},O);
  // goats among the rocks
  auto goat=[](V p,S&s,V o,F turn,F k,int part){V q=ry(p-o,turn)*(1/k);auto A=[&](F d,int m,int pt){s(d*k*.85f,m,pt);};
    F b=smin(ell(q-v(.5f,9.2f,0),v(7.4f,3.9f,3.7f)),ell(q-v(-4,9.6f,0),v(4.2f,4.4f,3.6f)),2);b=smin(b,cap(q,v(-5,11,0),v(-8.2f,16,0),2.7f,2),1.5f);A(b,GT,part);A(cap(q,v(-8.2f,16.8f,0),v(-12.4f,14.8f,0),2.2f,1.4f),GT,part+1);
    static Tube h({v(-7.8f,18.2f,0),v(-6.6f,21.4f,0),v(-3.2f,23,0),v(-.4f,21.6f,0)},1.1f,.5f);A(mn(h(q-v(0,0,1.2f)),h(q-v(0,0,-1.3f))),LN,part+2);A(cap(q,v(-11.4f,13.6f,0),v(-11,10.8f,0),.9f,.3f),LN,part+3);A(cap(q,v(7.6f,10.8f,0),v(10,13.6f,0),1.2f,.5f),GT,part+4);
    for(int i=0;i<4;i++)A(cap(q,v(i&1?5.4f:-4.2f,7,i&2?2:-2),v(i&1?6:-4.6f,0,i&2?2:-2),1.4f,1),GT,part+5);};
  render("goat_pasture",GEO{s(slab(p),EA,1);s(rock(p-at(-6,-8,1),v(13,8.4f,9.5f),21,22,.82f),ST,2);s(rock(p-at(14,-13,0),v(6.5f,7.4f,6),9,18,.82f),ST,3);s(rock(p-at(-2,15,0),v(5,3.4f,4.4f),13,14,.82f),ST,4);
      goat(p,s,at(-6.5f,-8.5f,8),.2f,1.0f,20);goat(p,s,at(12.5f,3.5f,0),PI-.35f,.86f,30);for(int i=0;i<3;i++)s(crown(p,at(-15+i*3.6f,10+i*2.f,2.4f),3.4f,1.6f,.4f),LF,50+i);},
    PNT{if(c.mat==EA)ground(c);if(c.mat==ST){stone(c,1,.04f);if(c.n.y>.75f&&fbm(c.p*.3f)>.56f)c.mat=DG;}if(c.mat==GT){if(c.part==20||c.part==30)c.dt+=.4f+(fbm(c.p*.2f)>.5f?-1.6f:0);if(c.part%10==5)c.dt-=1;}if(c.mat==LF)leaves(c,.4f,1.6f);},O);
  // flooded field inside a low bank
  render("_f_paddy",GEO{V q=sq(p);F b=slab(p);F in=mn(box(q-v(-9.6f,5.6f,0),v(8,2.4f,17.4f),.8f),box(q-v(9.6f,5.6f,0),v(8,2.4f,17.4f),.8f));s(mx(b,-in*.85f),EA,1);s(box(q-v(0,3.5f,0),v(18,.6f,18)),BL,2);},
    PNT{V q=sq(c.p);if(c.mat==BL)c.dt+=.5f+(ns(v(q.x*.16f,0,q.z*.5f))-.5f)*2.4f;else if(q.y>4.2f&&c.n.y>.4f){c.mat=DG;c.dt+=(ns(c.p*.6f)-.5f)*2.2f;}else ground(c);},O);
  // a stand of bamboo
  static const F C[11][3]={{-15,-13,32},{-5,-15,38},{6,-14,35},{15,-12,30},{-11,-3,37},{1,-4,41},{12,-2,34},{-14,8,27},{-3,8,33},{8,9,30},{15.5f,10,25}};
  render("_f_bamboo",GEO{s(slab(p),EA,1);for(int i=0;i<11;i++){V b=at(C[i][0],C[i][1]);V e=b+v(sinf(i*2.3f)*1.6f,C[i][2],0);F t;V u=norm(e-b);t=dot(p-b,u);F kn=fabsf(md(t+i*3,8.5f)-4.25f);F r=len(p-b-u*t);F R=1.75f+.45f*expf(-kn*kn*1.6f)-.02f*t;s(mx(r-R,fabsf(t-C[i][2]/2)-C[i][2]/2)*.85f,BA,10+i);}},
    PNT{if(c.mat==EA)ground(c);else{int i=c.part-10;V b=at(C[i][0],C[i][1]);F kn=md(c.p.y-b.y+i*3,8.5f)-4.25f;if(fabsf(kn)<.55f)c.dt-=1.7f;else if(kn>.5f&&kn<1.5f)c.dt+=.6f;c.dt-=.2f;}},O);
  // lacquer trees with their tapping cuts and cups
  render("_f_lacquer",GEO{
    s(slab(p),EA,1);static const F T[3][3]={{-11,-9,9.6f},{10,-8,9},{0,9,10.4f}};
    for(int i=0;i<3;i++){V b=at(T[i][0],T[i][1]);F tr=cap(p,b,b+v(.4f,16,0),2.9f,2.1f);tr=smin(tr,cap(p,b+v(.3f,12,0),b+v(5,19,0),1.5f,1),1);tr=smin(tr,cap(p,b+v(.3f,12,0),b+v(-5,19,0),1.5f,1),1);s(tr,BK,10+i);s(cyl(p-b-v(0,3.6f,3.3f),1.9f,1.9f,.3f),BA,20+i);
      F d=smin(crown(p,b+v(-4,21.5f,0),T[i][2]*.66f),crown(p,b+v(4.6f,22.4f,0),T[i][2]*.62f),2);d=smin(d,crown(p,b+v(.4f,26,-1),T[i][2]*.64f),2);s(d,RF,30+i);}
  },PNT{if(c.mat==EA)ground(c);if(c.mat==RF){leaves(c,.27f,1.9f);c.dt+=.1f;}if(c.mat==BK){static const F T[3][2]={{-11,-9},{10,-8},{0,9}};V b=at(T[c.part-10][0],T[c.part-10][1]);V q=c.p-b;F k=q.y-fabsf(q.x)*.7f;if(q.z>0&&q.y>6&&q.y<13&&fr(k/3)<.36f){c.mat=LR;c.dt=.4f;}else c.dt+=.5f+(ns(v(q.x,q.y*.3f,q.z))-.5f)*1.5f;}},O);
  // rows of low mulberry bushes
  render("_f_mulb",GEO{s(slab(p,true),EA,1);for(int r=0;r<3;r++)for(int k=0;k<3;k++){V b=at(-12.6f+k*12.6f,-12.6f+r*12.6f);s(cap(p,b,b+v(0,4,0),1.3f),BK,10);F z=6.2f+sinf(r*3+k*5.1f)*.6f;s(smin(crown(p,b+v(-1,8,0),z,1.8f,.34f),crown(p,b+v(2,10.4f,0),z*.72f,1.8f,.34f),2),LG,20+r*3+k);}},
    PNT{if(c.mat==EA)ground(c,true);if(c.mat==LG){leaves(c,.34f,1.8f);Cell b=cells(c.p*.3f+v(5,5,5));if(b.a<.24f&&c.n.z>.05f){c.mat=PU;c.dt=.6f;}}},O);
  // the Telchines' stockade: sharpened logs, a gate, the pole of their banner
  render("_stock",GEO{
    s(cyl(p-v(0,-27,0),29,2.2f,1.4f)+(fbm(p*.3f)-.5f)*1.6f,DG,1);
    for(int i=0;i<19;i++){F a=2*PI*i/19+.08f;V b=v(cosf(a)*21.5f,-26,-sinf(a)*19);if(b.z>14&&fabsf(b.x)<7.5f)continue;F H=23+2.2f*sinf(i*2.7f);F r=3.6f;V q=p-b;F d=mx(len2(q.x,q.z)-r*mn(1,(H+6-q.y)/7.5f),-q.y);s(d*.6f,i%3==1?OW:WD,10+i);}
    for(int i=0;i<4;i++)s(box(p-v(-5.2f+i*3.5f,-16,18.6f),v(1.7f,10,1.1f),.3f),OW,40+i);for(int k=-1;k<2;k+=2){V q=p-v(k*9,-26,17.8f);s(mx(len2(q.x,q.z)-3.7f*mn(1,(32-q.y)/7),-q.y)*.6f,WD,45+k);}
    s(cap(p,v(-11,.5f,18.6f),v(11,.5f,18.6f),1.9f),WD,50);for(int j=0;j<2;j++)s(box(p-v(0,-20+j*8.4f,19.9f),v(6.4f,.9f,.6f)),IR,51);
    s(rod(p,v(7,-24,-4),v(7,34,-4),1.2f),WD,55);
  },PNT{if(c.part==1){if(c.n.y<.6f&&c.p.y<-26)c.mat=EA;c.dt+=(fbm(c.p*.45f)-.5f)*4;}if((c.mat==WD||c.mat==OW)){if(c.n.y>.45f&&c.part<48&&c.part>=10){c.mat=EN;c.dt-=.6f;}else wood(c,v(0,1,0),1.3f);}},{.e=20,.oy=3,.k=.96f});
  puts("");
}
