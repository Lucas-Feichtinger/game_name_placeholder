from kit import *
from plants import *
G=IX; rng=np.random.default_rng(21)
# ---------- hide: a goatskin spread flat, hair side up, dark along the spine and pale at the flanks
i=I(); H=[(25,8),(26,2.5),(38,2.5),(39,8),(44,11.5),(50,9),(55,3.5),(62,9),(57,16.5),(51,21),(49.5,28),(50,37),(52,43),(58,48),(62.5,55),(55.5,61),(50,54.5),(44,51.5),(37,53.5),(34,57),(32,62.5),(30,57),(27,53.5),(20,51.5),(14,54.5),(8.5,61),(1.5,55),(6,48),(12,43),(14,37),(14.5,28),(13,21),(7,16.5),(2,9),(9,3.5),(14,9),(20,11.5)]
m=area(H); ax=np.abs(X-31.8)
# hair: short strokes that fall away from the spine
sx=np.sign(X-31.8); u=(X-31.8)*sx*.55+(Y)*.84; w=-(X-31.8)*sx*.84+(Y)*.55; hs_=rng.random((200,200)); cell=hs_[(np.floor(w/1.25)%200).astype(int),(np.floor((u+np.floor(w/1.25)*2.3)/4.2)%200).astype(int)]; fr_=((u+np.floor(w/1.25)*2.3)/4.2)%1
t=np.interp(ax,[0,1.6,3.2,8,13,17,22,31],[.3,.6,1.7,2.3,3.1,3.9,4.2,4.4])+(cell-.5)*1.5-(fr_>.78)*.7-(X-32)/32*.35
i.put(m,'HD',t)
pat=gf(rng.random((N,N)),2.6); sp=m&(pat>np.quantile(pat,.83))&(ax>4)&(ax<17); i.add(sp,-1.5)
ed=m&~ero(m,iterations=1); i.put(ed,'HD',np.where((X+Y)<(60),5,np.where((X-Y)>14,3.2,2.2))+0*X,ol=False)
i.save('hides')
# ---------- herring: three, freshly caught
HB=h('1e3440 2f5260 4f7c88 8fb0b4 c6d6d2 f4f6ee'); GOLD=h('e8d080')[0]
def herring(i,hx,hy,tx,ty,hh=6,bend=0.):
    f=1 if tx>=hx else -1; dx,dy=tx-hx,ty-hy; L=np.hypot(dx,dy); ux,uy=dx/L,dy/L
    u=((X-hx)*ux+(Y-hy)*uy)/L; v=(-(X-hx)*uy+(Y-hy)*ux)*f-bend*(1-(2*u-1)**2); uu=np.clip(u/.85,0,1); hb=hh*np.sin(np.pi*uu**.74)**.66
    body=(u>=0)&(u<=.85)&(np.abs(v)<=hb); tt=np.clip((u-.8)/.2,0,1); tail=(u>.8)&(u<=1)&(np.abs(v)<=1.2+tt*hh*1.15)&(np.abs(v)>=(tt-.42)*hh*1.25)
    dors=(u>.43)&(u<.56)&(v<0)&(v>=-hb-hh*.55*(1-(u-.43)/.13)); belly=(u>.5)&(u<.58)&(v>0)&(v<=hb+hh*.4*(1-(u-.5)/.08)); pect=(u>.25)&(u<.36)&(v>hh*.3)&(v<=hh*.3+hh*.75*(1-(u-.25)/.11))
    m=body|tail|dors|belly; n=v/np.maximum(hb,1)
    t=np.where(n<-.72,1,np.where(n<-.36,2,np.where(n<-.02,3,np.where(n<.55,4,5)))); t=np.where((t==4)&(((X*ux+Y*uy).astype(int)+2*np.round(v).astype(int))%4==0)&(u>.22)&(u<.8),3,t); t=np.where((t==3)&(((X*ux+Y*uy).astype(int)+np.round(v).astype(int))%3==0)&(u>.22),2,t)
    t=np.where(n>.82,4,t); t=np.where(tail&~body,np.where((np.round(v)%2)==0,2,3),t); t=np.where((dors|belly)&~body,np.where((np.round(u*L)%2)==0,1,2),t); t=np.where(body&pect,np.where((np.round(v)%2)==0,2,4),t)
    t=np.where(body&(np.abs(u-.2-.03*n*n)<.6/L)&(np.abs(n)<.8),1,t); t=np.where(body&(np.abs(u-.2-.03*n*n-1.3/L)<.6/L)&(np.abs(n)<.8),5,t); i.put(m,HB,t)
    ex,ey=hx+dx*.085+uy*f*hh*.2,hy+dy*.085-ux*f*hh*.2
    for a in(-1,0,1):
        for b in(-1,0,1):
            if abs(a)+abs(b)<2: i.px(round(ex)+a,round(ey)+b,GOLD)
    i.px(round(ex),round(ey),OL); i.line(hx+dx*.005,hy+dy*.005+1.2,hx+dx*.07,hy+dy*.07+1.6,1,HB)
i=I(); herring(i,2,24,59,4,7.6,1.0); herring(i,62,24,2,42,8.2,-.6); herring(i,3,45,61,59,8.2,-1.0); i.save('fish')
# ---------- mulberry leaves with ripe berries
i=I(); i.tube([(60,4),(47,9),(36,17),(27,27)],1.5,1.2,'BK',base=2.8)
mulberry(i,46,39,21,.95,b=2.5); mulberry(i,17.5,18,17.5,3.6,b=2.7); 
def berry(i,x,y):
    P=[(0,-3.4),(-2,-1.8),(2,-1.8),(-2.4,.8),(2.4,.8),(0,-.4),(-1.6,3.2),(1.7,3.2),(0,5)]
    for a,b in P: i.ell(x+a,y+b,1.75,1.75,'PU',base=1.5,k=1.4,ol=True)
    for a,b in P[:6]: i.px(x+a-.6,y+b-.7,4,'PU')
mulberry(i,23,43,21.5,2.0,b=3.0)
i.line(47,9,50,14,2,'GS'); berry(i,50.5,18); i.line(40,13,38,17,2,'GS'); berry(i,37.5,21); i.save('leaves')
# ---------- herbs: sage and lavender tied with a red cord
i=I(); tx,ty=21,45
def group(parts):
    """several small shapes under one dark rim"""
    M=np.zeros((N,N),bool)
    for m,_,_ in parts: M|=m
    e=dil(M)&~M; i.o[e]=(*OL,255); i.r[e]=None
    for m,r,t in parts: i.put(m,r,t,ol=False)
def lf(x0,y0,x1,y1,w,b):
    dx,dy=x1-x0,y1-y0; L=np.hypot(dx,dy); u=((X-x0)*dx+(Y-y0)*dy)/L/L; v=((Y-y0)*dx-(X-x0)*dy)/L; m=(u>=-.02)&(u<=1.02)&(np.abs(v)<=w*np.sin(np.pi*np.clip(u,0,1)**.8)**.75+.2); f=1 if (-dy*.6+dx*.8)>0 else -1
    return m,np.where(np.abs(v)<.5,b+1.3,np.where(v*f<0,b+.5,b-.7))
def stem(x0,y0,x1,y1,t): 
    dx,dy=x1-x0,y1-y0; L=np.hypot(dx,dy); u=((X-x0)*dx+(Y-y0)*dy)/L/L; v=((Y-y0)*dx-(X-x0)*dy)/L; return ((u>=0)&(u<=1)&(np.abs(v)<=.75),'GS',t)
def sage(ang,L,ramp,b):
    a=math.radians(ang); ex,ey=tx+math.sin(a)*L,ty-math.cos(a)*L; P=[stem(tx,ty,ex,ey,2)]; n=max(2,int(L/11))
    for k in range(n+1):
        f=.42+.5*k/n; x,y=tx+(ex-tx)*f,ty+(ey-ty)*f
        for sd in(-1,1):
            g=a+sd*(.85-.25*f); l=11.5-5*f; m,t=lf(x,y,x+math.sin(g)*l,y-math.cos(g)*l,2.9-f*.9,b-(sd>0)*.5); P.append((m,ramp,t))
    m,t=lf(ex-math.sin(a)*1.5,ey+math.cos(a)*1.5,ex+math.sin(a)*7,ey-math.cos(a)*7,2.5,b+.3); P.append((m,ramp,t)); group(P)
def lav(ang,L,b=3):
    a=math.radians(ang); ex,ey=tx+math.sin(a)*L,ty-math.cos(a)*L; P=[stem(tx,ty,ex,ey,2)]
    for k in range(6):
        f=.68+k*.066; x,y=tx+(ex-tx)*f,ty+(ey-ty)*f; r=2.9-abs(k-1.5)*.32
        for sd in(-1,1):
            cx_,cy_=x+math.cos(a)*sd*1.5,y+math.sin(a)*sd*1.5; m=((X-cx_)**2+(Y-cy_)**2)<=(r*.78)**2; P.append((m,'GP',b+.6-((X-cx_)*.5+(Y-cy_)*.7)-(sd>0)*.8))
    group(P)
sage(-24,29,'LF',2.5); sage(96,29,'LF',2.2); lav(-9,45); lav(81,45,2.7); sage(6,38,'LG',2.8); sage(65,38,'LG',2.6); lav(21,54); lav(52,54,2.8); sage(36,45,'LF',2.9); sage(20,27,'LG',3); sage(52,27,'LG',2.8)
for k in range(8):
    a=math.radians(217+(k-3.5)*8.5); L=18+(k*5%4); i.seg(tx,ty,tx+math.sin(a)*L,ty-math.cos(a)*L,1.15,'GS',base=2.8 if k<4 else 1.7)
i.tube([(15,41),(8,36.5),(5.5,42),(14,45)],1.05,1.05,'LR',base=3.1); i.tube([(22,50),(22,58),(28.5,57),(25,50)],1.05,1.05,'LR',base=2.6)
for k in range(3): i.seg(14.8+k*1.7,39.8+k*1.5,24.2+k*1.7,49+k*1.2-1.6,1.2,'LR',base=3.1-k*.3)
i.save('herbs')
# ---------- bow and arrows
i=I()
def arrow(x0,y0,x1,y1):
    dx,dy=x1-x0,y1-y0; L=math.hypot(dx,dy); ux,uy=dx/L,dy/L
    i.seg(x0,y0,x1-ux*5,y1-uy*5,.95,'WD',base=4.4)
    hd=area([(x1,y1),(x1-ux*8+uy*3.6,y1-uy*8-ux*3.6),(x1-ux*6,y1-uy*6),(x1-ux*8-uy*3.6,y1-uy*8+ux*3.6)]); sd=((X-x1)*-uy+(Y-y1)*ux)>0; i.put(hd,'BZ',np.where(sd,2.4,4.4))
    for s_ in(1,-1):
        f=area([(x0+ux*2.5,y0+uy*2.5),(x0+ux*13,y0+uy*13),(x0+ux*9.5+uy*3.9*s_,y0+uy*9.5-ux*3.9*s_),(x0-ux*1.5+uy*3.9*s_,y0-uy*1.5-ux*3.9*s_)]); q=(X-x0)*ux+(Y-y0)*uy
        i.put(f,'LR',(3.6 if s_*uy-ux*s_<0 else 2.5)-((q%3)<1)*.9)
    i.seg(x0,y0,x0+ux*13,y0+uy*13,.7,'WD',base=4,ol=False)
arrow(17,61,42,5.5); arrow(27,62,56,9)
i.line(9,9,57,57,4,'LN'); i.line(10,9,57,56,2,'LN')
W=[(10,5),(6,8),(8.5,13.5),(20,13.5),(34,17.5),(46.5,30),(51,44),(51,55),(56,58.5),(59.5,54.5)]
i.tube(W,1.5,1.5,'HD',base=3,k=1.6); q=curve(W,12)
i.tube([(13,13.2),(22,13.8),(33,17.2),(41,23.4),(47,31),(50.4,42),(51,51)],2.4,2.4,'HD',base=3.2,k=1.9)
i.tube([(32.5,17),(37.5,20.2),(41.5,24),(45.2,28.4)],3.1,3.1,'LR',base=2.6,k=1.6,tex=lambda u,v:((u%3)<1.1)*-1.1)
for x,y in [(21,13.6),(49.8,41)]: i.ell(x,y,2.9,2.9,'GD',base=3)
i.ell(8,7,2.2,2.2,'LN',base=3.4); i.ell(57.6,57,2.2,2.2,'LN',base=3)
i.save('bows')
