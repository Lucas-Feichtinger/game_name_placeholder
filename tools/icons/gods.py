from kit import *
from plants import *
G=IX; rng=np.random.default_rng(5)
def ear(i,x,y,L=9,tilt=0,lit=0):
    ux,uy=math.sin(tilt),-math.cos(tilt); K=[]; n=max(3,int(L/2.3))
    for k in range(n):
        d=k*(L-2)/(n-1)
        for s in(-1,1): K.append((x+ux*d-uy*s*1.15,y+uy*d+ux*s*1.15,tilt+s*.5,s))
    K.append((x+ux*(L-.6),y+uy*(L-.6),tilt,0)); M=np.zeros((N,N),bool); ms=[]
    for a,b,g,s in K:
        vx,vy=math.sin(g),-math.cos(g); u=(X-a)*vx+(Y-b)*vy; v=-(X-a)*vy+(Y-b)*vx; m=(u/1.9)**2+(v/1.15)**2<=1; ms.append((m,a,b,s)); M|=m
    e=dil(M)&~M; i.o[e]=(*OL,255)
    for y_,x_ in zip(*np.where(e)): i.r[y_,x_]=None
    for m,a,b,s in ms: i.put(m,'WH',3+lit-(s>0)*1.3-((Y-b)*.5),ol=False)
# Demeter
i=I()
for x0,y0,x1,y1,t in((37,37,25,15,-.34),(41,35,33.5,10,-.14),(45,34,43.5,8,.05),(49,35,52.5,11,.22),(52,38,58,19,.42)):
    i.seg(x0,y0,x1,y1,.8,'SW',base=2); ear(i,x1,y1+6,13,t)
for a in((42,34,30,26),(50,35,60,30)): i.leaf(*a,2.6,'LG',base=3)
h_=I(); h_.solid('_dem',gloss={G['LR']:(26,1.5),G['GO']:(26,1.5),G['CU']:(26,1.5),G['GP']:(22,1.4),G['SL']:(26,1)}); h_.under(i) if False else None
f=h_.full(); i.o[f]=h_.o[f]; i.t[f]=h_.t[f]; i.r[f]=h_.r[f]
bunch(i,55,44,(3,4,3,2,1),2.5); i.save('god_demeter')
# Poseidon
i=I(); i.solid('_pos',gloss={G['GD']:(18,1.3)})
def breaker(i,x,y,s,base):
    """one curling wave"""
    P=[(x-11*s,y+9*s),(x-8*s,y+1*s),(x-2*s,y-5*s),(x+5*s,y-4*s),(x+7.4*s,y+1.4*s),(x+3.4*s,y+4*s),(x+.8*s,y+1.6*s)]; i.tube(P,4.6*s,1.1*s,'BL',base=base,k=1.7)
m=np.zeros((N,N),bool)
for x,y,s,b in((14.5,47,1.12,2.8),(49,48,1.05,2.4)): breaker(i,x,y,s,b)
top=56.5+1.6*np.sin(X*.42+.8); m=(Y>=top)&(Y<=63)&(X>=1)&(X<=62); i.put(m,'BL',2.3-(Y-top)*.2+np.where(np.abs((Y-top)-2.6-1.2*np.sin(X*.5))<.6,1.4,0))
for x in range(2,62):
    y=int(round(56.5+1.6*math.sin(x*.42+.8))); i.px(x,y,4 if x%5 else 3,'BL')
for x,y in((17,37),(24,40),(46,39),(57,41),(7,40),(36,47),(27,50)): i.px(x,y,4,'BL')
i.save('god_poseidon')
# Athena
i=I(); i.solid('_owl',gloss={G['GD']:(24,1)})
for cx in(25,37):
    i.put((X-cx)**2+(Y-20)**2<=3.9**2,'SL',3.4-(Y-20)*.25,ol=False); i.put((X-cx)**2+(Y-20)**2<=2.6**2,[(0x1a,0x12,0x16)],0,ol=False); i.px(cx-1,19,5,'LN')
for a in((10,55,3,47),(16,56,10,45),(50,53,54,42),(53,53,62,46),(54,56,62,57),(8,57,1,60)): i.leaf(*a,2.3,'LF',base=2.8)
for x,y in((19,60),(46,61)): i.ell(x,y,2.6,2.4,'GO',base=2.8)
i.save('god_athena')
# Hephaestus
i=I()
def flame(i,cx,by,h,w):
    for k,(f,t) in enumerate([(1,1),(.8,2),(.55,3),(.32,4)]):
        u=(by-Y)/(h*f); m=(u>=0)&(u<=1)&(np.abs(X-cx-np.sin(u*5+1)*w*.14*f)<=w*f*np.sqrt(np.clip(u*1.9+.3,0,1))*(1-np.clip(u,0,1))**.75); i.put(m,'FI',t,ol=k==0)
for a in((14,50,30,9),(50,50,28,8),(31,58,58,20)): flame(i,*a)
h_=I(); h_.solid('_hep',gloss={G['GD']:(40,1),G['IR']:(26,1)}); f=h_.full(); i.o[f]=h_.o[f]; i.t[f]=h_.t[f]; i.r[f]=h_.r[f]; i.save('god_hephaestus')
