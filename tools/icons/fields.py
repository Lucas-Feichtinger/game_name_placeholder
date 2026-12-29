from kit import *
from plants import *
G=IX; rng=np.random.default_rng(17)
def iso(a,b,h=0,k=1.04,oy=.5,y0=-16.5): c=math.cos(math.pi/4); x=c*a+c*b; z=-c*a+c*b; return 31.5+x*k, 31.5+oy-((y0+h)*.8660-z*.5)*k
def ear(i,x,y,L=9,tilt=0,lit=0):
    ux,uy=math.sin(tilt),-math.cos(tilt); K=[]; n=max(3,int(L/2.3))
    for k in range(n):
        d=k*(L-2)/(n-1)
        for s in(-1,1): K.append((x+ux*d-uy*s*1.15,y+uy*d+ux*s*1.15,tilt+s*.5,s))
    K.append((x+ux*(L-.6),y+uy*(L-.6),tilt,0)); M=np.zeros((N,N),bool); ms=[]
    for a,b,g,s in K:
        vx,vy=math.sin(g),-math.cos(g); u=(X-a)*vx+(Y-b)*vy; v=-(X-a)*vy+(Y-b)*vx; m=(u/1.9)**2+(v/1.15)**2<=1; ms.append((m,a,b,s)); M|=m
    e=dil(M)&~M; i.o[e]=(*rp('WH')[0],255)
    for y_,x_ in zip(*np.where(e)): i.r[y_,x_]=rp('WH'); i.t[y_,x_]=0
    for m,a,b,s in ms: i.put(m,'WH',3+lit-(s>0)*1.3-((Y-b)*.5),ol=False)
def grid(step_a,step_b,lim=15.5,ja=.6,jb=.3):
    P=[(a+rng.uniform(-ja,ja),b+rng.uniform(-jb,jb)) for a in np.arange(-lim,lim+.1,step_a) for b in np.arange(-lim,lim+.1,step_b)]; P.sort(key=lambda p:p[1]-p[0]); return P
_save=I.save
def _middle(i,name):
    """low fields sit in the middle of their square"""
    y=np.where(i.full().any(1))[0]; i.shift(0,-int((y[0]-(N-1-y[-1]))//2)) if y[0]>4 else None; return _save(i,name)
I.save=_middle
i=I(); i.solid('_f_olive'); i.save('olive_trees')
# ---------- grain: three rows of ripe ears with ground between them
i=I(); i.solid('_f_rows')
for a,b in grid(5.2,10.4,15.6):
    x,y=iso(a,b); hgt=rng.uniform(15,18); t=rng.uniform(-.14,.14); x1=x+math.sin(t)*hgt
    for d in(0,1): i.line(x+d,y,x1+d,y-hgt+7,(2 if d==0 else 1),'SW')
    ear(i,x1+.5,y-hgt+8,11,t,lit=.3)
i.rim(); i.save('grain_field')
i=I(); i.solid('_f_vines'); i.save('vine_rows')
i=I(); i.solid('sheep_pasture'); i.save('sheep_pasture')
i=I(); i.solid('_f_trees'); i.save('plant_trees')
i=I(); i.solid('goat_pasture'); i.save('goat_pasture')
# ---------- paddy: young rice in lines, sky in the water
def shoot(i,x,y,h,n=4,base=3):
    for j in range(n):
        s_=(j-(n-1)/2); x1=x+s_*2.1; y1=y-h+abs(s_)*1.4; i.line(x+s_*.35,y,x+s_*1.0,y-h*.55,base-(s_>0),'LG'); i.line(x+s_*1.0,y-h*.55,x1,y1,base+1-(s_>0),'LG')
i=I(); i.solid('_f_paddy',gloss={G['BL']:(30,1)})
P=[(a,b) for a in(-14.2,-9.4,-4.8,4.8,9.6,14.4) for b in np.arange(-14.6,15,5.6)]; P.sort(key=lambda p:p[1]-p[0])
for a,b in P: x,y=iso(a,b,-.6); shoot(i,x,y,rng.uniform(8.5,10.5),4)
i.save('paddy_field')
# ---------- bamboo: canes with tufts of narrow leaves
i=I(); i.solid('_f_bamboo'); C=[(-15,-13,32),(-5,-15,38),(6,-14,35),(15,-12,30),(-11,-3,37),(1,-4,41),(12,-2,34),(-14,8,27),(-3,8,33),(8,9,30),(15.5,10,25)]
for n,(a,b,h) in enumerate(sorted(C,key=lambda p:p[1]-p[0])):
    x,y=iso(a,b); top=y-h*.866*1.04
    for f,s,d in ((0,1,0),(0,-1,0),(.26,1,1),(.26,-1,1) if n%2 else (.3,-1,1),(.5,1 if n%2 else -1,1)):
        Y0=top+(y-top)*f+1
        for r in(0,1): i.leaf(x,Y0,x+s*(7.6-r*2),Y0+(-4.4 if d==0 else -2.4)+r*4.6,1.5,'LG',base=3.2-(s>0)*.7-d*.3,vein=False)
i.save('bamboo_grove')
# ---------- herb beds
def tuft(i,x,y,kind):
    for j in range(5):
        s_=j-2; i.leaf(x,y,x+s_*2.5,y-7.5+abs(s_)*1.3,1.3,'LG' if kind!=1 else 'LF',base=2.8 if s_<1 else 2.1,vein=False)
    if kind==0:
        for dx,dy in((-2.6,-9),(2.4,-9.4),(0,-11.4)): i.ell(x+dx,y+dy,1.8,1.8,'LR',base=3.4)
    if kind==1:
        for dx in(-2.2,0,2.2): i.ell(x+dx,y-10-(dx==0)*1.6,1.1,2.8,'GP',base=3.2)
    if kind==2:
        for dx,dy in((-2.4,-8.8),(2.4,-9),(0,-11)): i.ell(x+dx,y+dy,1.9,1.7,'GD',base=3.6)
i=I(); i.solid('_f_rows')
P=[(r*12.6-12.6,b,r) for r in range(3) for b in np.arange(-15.4,15.6,6.1)]; P.sort(key=lambda p:p[1]-p[0])
for a,b,r in P: x,y=iso(a,b); tuft(i,x,y,r)
i.rim(); i.save('herb_beds')
i=I(); i.solid('_f_lacquer'); i.save('lacquer_trees')
i=I(); i.solid('_f_mulb'); i.save('mulberry_bushes')
I.save=_save
# ---------- the Telchines' stockade: their sea-green banner, torn at its end, with a trident of bronze
i=I(); i.solid('_stock')
def wave(u): return 1.5*np.sin(u*.42+.3)
u=X-39; v=Y-wave(u); m=(u>=0)&(u<=21-3.4*abs(np.sin(v*.62)))&(v>=2)&(v<=17); i.put(m,'GR',1.9+np.cos(u*.42+.3)*.9)
TR=["#..#..#","#..#..#","##.#.##",".#####.","...#...","...#...","...#...","...#...","...#..."]
for y,r in enumerate(TR):
    for x,c in enumerate(r):
        if c=='#':
            a,b=45+x,5+y+int(round(wave(x+6)))
            if not i.full()[b+5,a+5]: continue
            i.px(a+1,b+1,0,'GR')
for y,r in enumerate(TR):
    for x,c in enumerate(r):
        if c=='#': i.px(45+x,5+y+int(round(wave(x+6))),4 if y<3 else 3,'SL')
i.save('telchines_stockade')
