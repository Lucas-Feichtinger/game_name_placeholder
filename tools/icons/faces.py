"""Eyes, brows and mouths for the heads of body.h, set pixel by pixel."""
from kit import *
TURN,HS,HCY=-.34,1.25,3.5
def proj(x,y,z,e=8,k=1,ox=0,oy=0):
    c,s=math.cos(TURN),math.sin(TURN); px=c*x+s*z; pz=-s*x+c*z; a=math.radians(e); Yw=y*HS+HCY
    return 31.5+ox+px*HS*k, 31.5+oy-(Yw*math.cos(a)-pz*HS*math.sin(a))*k
LID=(0x2e,0x1a,0x16); WHITE=(0xf4,0xea,0xdc); GREY=(0xc8,0xb4,0xa4)
def eyes(i,skin='SN',brow='HB',bt=1,iris=((0x3a,0x22,0x1a),(0x6a,0x42,0x28)),closed=False,frown=0,dy=0,lash=False,nobrow=False,**kw):
    x,y=proj(4.2,1.1,10.4,**kw); nx,ny=int(round(x)),int(round(y))+dy; x,y=proj(-4.2,1.1,10.4,**kw); fx,fy=int(round(x)),int(round(y))+dy
    if closed:
        for a,b in((nx-2,0),(nx-1,1),(nx,1),(nx+1,1),(nx+2,0)): i.px(a,ny+b,LID)
        for a,b in((fx-1,1),(fx,1),(fx+1,1),(fx+2,0)): i.px(a,fy+b,LID)
    else:
        for a in range(nx-2,nx+3): i.px(a,ny-1,LID)
        if lash: i.px(nx+3,ny-1,LID); i.px(nx+3,ny-2,LID); i.px(fx-2,fy-1,LID)
        for a,c in((nx-2,GREY),(nx-1,iris[0]),(nx,iris[0]),(nx+1,WHITE),(nx+2,GREY)): i.px(a,ny,c)
        for a,c in((nx-1,iris[1]),(nx,iris[0]),(nx+1,WHITE)): i.px(a,ny+1,c)
        i.px(nx-2,ny+1,2,skin); i.px(nx+2,ny+1,2,skin)
        for a in range(fx-1,fx+3): i.px(a,fy-1,LID)
        for a,c in((fx-1,GREY),(fx,iris[0]),(fx+1,iris[0]),(fx+2,WHITE)): i.px(a,fy,c)
        for a,c in((fx,iris[1]),(fx+1,iris[0])): i.px(a,fy+1,c)
        i.px(fx+2,fy+1,2,skin)
    if not nobrow:
        for n,a in enumerate(range(nx-2,nx+4)): i.px(a,ny-4+(1 if n>4 else 0)+(frown if n<2 else 0),bt+(n<3),brow)
        for n,a in enumerate(range(fx-2,fx+3)): i.px(a,fy-4+(1 if n<1 else 0)+(frown if n>2 else 0),bt+1-(n>3),brow)
def mouth(i,skin='SN',lip=None,w=3,smile=0,**kw):
    x,y=proj(0,-6.3,10.8,**kw); x,y=int(round(x)),int(round(y)); D=(0x6e,0x2e,0x28)
    for a in range(x-w+1,x+w+1): i.px(a,y-(smile if a in(x-w+1,x+w) else 0),D)
    for a in range(x-w+2,x+w): i.px(a,y+1,lip if lip else (0xc4,0x74,0x5c))
def nose(i,skin='SN',**kw):
    x,y=proj(1.9,-3.9,11.2,**kw); x,y=int(round(x)),int(round(y)); i.px(x,y,1,skin); i.px(x-1,y+0,2,skin); x,y=proj(-1.4,-4.1,12,**kw); i.px(x,y,2,skin)
