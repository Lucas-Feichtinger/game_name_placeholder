#include "sdf.h"
int main(){
  // the window's picture: a temple on a blue field in a gold ring
  render("_ring",GEO{F r=len2(p.x,p.y);F dome=3.6f*(1-(r/27)*(r/27));s(mx(r-28,mx(p.z-dome,-(p.z+4)))*.8f,FB,1);s(len2(r-28.4f,p.z-1.2f)-2.6f,GD,2);},PNT{if(c.part==1){c.dt+=-.6f+mx(0,(6-c.p.y)*.05f);F k=fbm(v(c.p.x*.07f,c.p.y*.16f,3));if(k>.56f&&c.p.y>-6)c.dt+=1.4f;}},{.e=0,.k=1});
  puts("");
}
