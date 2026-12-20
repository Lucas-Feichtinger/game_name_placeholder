from kit import *
G=IX; rng=np.random.default_rng(3)
def iso(a,b,h=0,k=1.04,oy=.5,y0=-16.5):  # a,b: along the slab's two axes; h: height over it -> pixel
    import math
    c=math.cos(math.pi/4); x=c*a+c*b; z=-c*a+c*b; Yw=y0+h; return 31.5+x*k, 31.5+oy-(Yw*.8660-z*.5)*k
def ear(i,x,y,L=9,tilt=0,lit=0,w=1.9):
    """one ear of wheat, tip at the top"""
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
def stalks(i,x0,y0,x1,y1,ramp,t): i.line(x0,y0,x1,y1,t,ramp)
# ---------- grain farm: standing wheat, a sickle in front of it
i=I(); i.solid('_slab_grain'); P=[]
for a in np.arange(-15,16,6):
    for b in np.arange(-15,16,6): P.append((a+rng.uniform(-.9,.9),b+rng.uniform(-.9,.9)))
P.sort(key=lambda p:p[1]-p[0])
for a,b in P:
    x,y=iso(a,b); hgt=rng.uniform(21,26); t=rng.uniform(-.16,.16)+.05; x1=x+math.sin(t)*hgt
    for d in(0,1): i.line(x+d,y,x1+d,y-hgt+8,(2 if d==0 else 0)+(b-a>6),'SW')
    ear(i,x1+.5,y-hgt+9,12.5,t,lit=.3)
i.rim()
def sickle(i,cx,cy,r,a0,a1,hx,hy,hl,ha,w=3.4):
    q=np.hypot(X-cx,Y-cy); an=np.degrees(np.arctan2(Y-cy,X-cx))%360; a0%=360; sp=(a1-a0)%360; f=((an-a0)%360)/sp; m=(f<=1)&(q<=r)&(q>=r-w*np.clip(np.sin(np.pi*np.clip(f*.93+.07,0,1))**.6,0,1))
    i.seg(hx,hy,hx+math.cos(ha)*hl,hy+math.sin(ha)*hl,2.1,'WD',base=3.6); i.put(m,'IR',np.where(q>r-1.1,2,np.where(q>r-2.3,4,5))-(f>.8)*.5); 
sickle(i,38,40,17.5,-40,172,21.5,41.5,14,2.2)
i.save('grain_farm')
# ---------- flax field in bloom
i=I(); i.solid('_slab_flax'); P=[]
for a in np.arange(-15,16,5):
    for b in np.arange(-15.5,16,5): P.append((a+rng.uniform(-.8,.8),b+rng.uniform(-.8,.8)))
P.sort(key=lambda p:p[1]-p[0])
def bloom(i,x,y,r=3.1,t=2.6):
    th=np.arctan2(Y-y,X-x); d=np.hypot(X-x,Y-y); pet=np.cos(2.5*(th+np.pi/2)); m=d<=r*(.74+.34*abs(pet))
    e=dil(m)&~m; i.put(m,'FB',t-((X-x)/r*.6+(Y-y)/r*.8)*1.1-((abs(pet)<.3)&(d>1))*1.2); i.px(x,y,4,'WH')
for n,(a,b) in enumerate(P):
    x,y=iso(a,b); hgt=rng.uniform(15,22); t=rng.uniform(-.12,.12); x1=x+math.sin(t)*hgt
    i.line(x,y,x1,y-hgt,2,'GS'); i.line(x+1,y,x1+1,y-hgt,0,'GS')
    for f,s in((.35,-1),(.5,1),(.68,-1)):
        lx,ly=x+(x1-x)*f,y-hgt*f; i.line(lx,ly,lx+s*2.4,ly-2.6,3 if s<0 else 1,'GS')
    if n%6==4: i.ell(x1,y-hgt,1.6,1.6,'SW',base=2)
    else: bloom(i,x1,y-hgt)
i.rim(); i.save('flax_field')
# ---------- linen weaver: the upright loom
i=I()
i.put((X>=13)&(X<=50)&(Y>=10)&(Y<=52),[(0x2c,0x23,0x22)],0,ol=False)
for x in range(14,51,2):                                   # warp threads
    for y in range(30,52): i.px(x,y,3 if y<36 or y>39 else 2,'LN')
m=(X>=13)&(X<=50)&(Y>=10)&(Y<=33); u=X-13; v=Y-10
t=3.6+.5*np.sin(X*.35)-(X>44)*.8-(Y<14)*1.6+(((X+Y)%2==0)&(Y%3==0))*-.5; i.put(m,'LN',t)
def row(y0,y1,ramp,t=2): k=m&(Y>=y0)&(Y<=y1); i.put(k,ramp,t-(X>44)*.8,ol=False)
row(16,16,'FB',1); row(24,24,'FB',1); row(27,29,'RF',2.6); 
key=["######.","#....#.","#.##.#.","#.#..#.","#.####."]
for y in range(5):
    for x in range(14,50):
        if key[y][(x-14)%7]=='#': i.px(x,18+y,1+(x<30),'FB')
for x in range(13,51): 
    if (x//2)%2: i.px(x,28,4,'WH')
i.seg(8.5,62,9.5,2,2.9,'WD',base=3.4); i.seg(54.5,62,53.5,2,2.9,'WD',base=3)                      # posts
i.seg(3.5,8,60,7.2,3.9,'WD',base=3.6,k=2.2)                                                              # cloth beam with its roll
i.put((abs(Y-7.6)<=4.6)&(X>=13)&(X<=50),'LN',4.2-(Y-7.6)*.62-(X>44)*.7-((X.astype(int)%9)==4)*.6)
i.add((X>=13)&(X<=50)&(Y>=13)&(Y<=14),-1.4)
i.seg(5,38.5,58.5,38,1.7,'WD',base=3.8)                                                                     # heddle rod on its pegs
for x in range(14,51,4): i.px(x,37,4,'LN'); i.px(x,39,3,'LN'); i.px(x,40,2,'LN')
for k in range(7):                                                                                         # clay weights
    x=15.5+k*5.5; mm=(np.abs(X-x)<=1.1+np.clip((Y-49)/6,0,1)*1.5)&(Y>=49)&(Y<=57); i.put(mm,'TC',3-(X-x)*.75-(Y-53)*.12); i.px(x,50.5,OL)
i.seg(39,31,57,26.5,1.5,'WD',base=4); i.seg(43,30,51,28,2.4,'FB',base=2.2); 
for s_ in(0,1,2,3): i.line(44+s_*2,28.6-s_*.5,45+s_*2,32-s_*.5,1,'FB')
i.save('linen_weaver')
# ---------- tailor
i=I(); i.solid('_tailor',gloss={G['LR']:(30,1)})
def rot(cx,cy,a): c,s=math.cos(a),math.sin(a); return (X-cx)*c+(Y-cy)*s,-(X-cx)*s+(Y-cy)*c
def shears(i,x0,y0,x1,y1,L=58,op=.11):
    """Greek spring shears: a bow of iron, two arms, two broad blades standing open"""
    a=math.atan2(y1-y0,x1-x0); k=math.hypot(x1-x0,y1-y0)/L; S0,V0=rot(x0,y0,a); S0=S0/k; V0=V0/k
    ring=np.hypot(S0-7,V0); bow=(ring<=7.4)&(ring>=4.3)&(S0<=8)
    for sd in(1,-1):
        c_,s_=math.cos(op*sd),math.sin(op*sd); S=(S0-7)*c_+V0*s_+7; V=-(S0-7)*s_+V0*c_; W=V*sd
        ax=np.interp(S,[7,16,25],[5.9,4.2,2.6]); arm=(S>=7)&(S<=26)&(abs(W-ax)<=1.65)
        out=np.interp(S,[22,26.5,31,58],[3.4,7.6,7.4,.9]); bl=(S>=22)&(S<=58.5)&(W<=out)&(W>=np.interp(S,[22,26,58],[1.8,-.6,-.6])); m=arm|bl
        lit=.9 if sd>0 else 0
        t=np.where(bl,np.where(W<1.2,5,np.where(W<2.2,1.8,np.where(W>out-1.2,1.6,3+lit))),2.6+lit-(W-ax)*.7*sd); i.put(m,'IR',t)
    i.put(bow,'IR',3.5-((X-x0)*.12+(Y-y0)*.16))
shears(i,57,3.5,14,46.5)
i.save('tailor')
# ---------- parchment maker: a skin laced into its frame, the crescent knife
i=I()
for x,r in((9,0),(54.5,1)): i.seg(x+.4,62,x-.4,1.5,2.7,'WD',base=3.5-r*.5)
for y,r in((7.5,0),(56,1)): i.seg(1.5,y+.5,62,y-.5,2.7,'WD',base=3.6-r*.3)
for x in(9,54.5):
    for y in(7.5,56):
        for k in(-2,0,2): i.line(x-3,y+k+1.5,x+3,y+k-1.5,2 if k<2 else 1,'RP')
SK_=[(17,15),(21,12.5),(27,15),(32,14),(37,15),(43,12.5),(47,15),(46,21),(48.5,26),(47,32),(48.5,39),(46,44),(47,49),(42.5,51),(37,48.5),(32,50),(26,48.5),(21,51),(16.5,49),(17.5,43),(15,38),(16.5,32),(15,26),(17.5,20)]
pegs=[(17,15),(21,12.5),(32,14),(43,12.5),(47,15),(48.5,26),(48.5,39),(47,49),(42.5,51),(32,50),(21,51),(16.5,49),(15,38),(15,26)]
to=[(12,11),(21,10.5),(32,10.5),(43,10.5),(51.5,11),(51.5,26),(51.5,39),(51.5,52.5),(42.5,53),(32,53),(21,53),(12,52.5),(12,38),(12,26)]
for (a,b),(c,d) in zip(pegs,to): i.seg(a,b,c,d,.8,'RP',base=2.4)
i.shape(SK_,'PM',lambda m:3.9-((X-32)/17*.55+(Y-32)/19*.75)*1.0+.45*np.sin(X*.33+np.sin(Y*.2)*1.6)-(np.hypot((X-32)/16,(Y-32)/18)>.97)*1.2,smooth=True)
hair=area(curve([(15,25),(22,24),(25,31),(22,38),(26,44),(24,53),(14,53)],10,True))&(np.array([[r is not None and r is rp('PM') for r in row] for row in i.r]))
i.put(hair,'HD',3.4-((X-20)*.05+(Y-38)*.03)+(rng.random((N,N))-.5)*2.2,ol=False); i.add(dil(hair)&~hair&np.array([[r is rp('PM') for r in row] for row in i.r]),-1.2)
for a,b in pegs: i.px(a,b,1,'HD')
# lunellum: crescent blade, handle set square to it
q=np.hypot(X-36,Y-31); an=np.degrees(np.arctan2(Y-31,X-36)); w=np.clip(1-abs(an-45)/72,0,1)**.5
i.seg(44,39,60,55,2.2,'WD',base=3.8); i.put((q<=15.5)&(q>=15.5-6.2*w)&(abs(an-45)<=71),'IR',np.where(q>14,5,np.where(q>12.9,2.4,3.6-(an-45)*.012))); i.seg(43,38,47,42,2.6,'IR',base=2.4)
i.save('parchment_maker')
# ---------- architects' guild: Ionic capital, bronze compass standing on it
i=I(); cx=31.5
sh=(abs(X-cx)<=12.6+np.clip(Y-50,0,20)*.06)&(Y>=45)&(Y<=63); u=(X-cx)/13.2; fl=np.arcsin(np.clip(u,-1,1))/np.pi*9; t=3.9-u*1.7-(abs((fl%1)-.5)<.27)*1.5-(Y<47)*1.1; i.put(sh,'TM',t)
i.put((abs(X-cx)<=13.6)&(Y>=42)&(Y<=45),'TM',3.6-u*1.4)
i.put((abs(X-cx)<=16)&(Y>=33)&(Y<=42),'TM',2.6-u*.9)                                                     # egg and dart
for k in range(-2,3):
    ex=cx+k*6.2; i.put(((X-ex)/2.5)**2+((Y-36.5)/4.6)**2<=1,'TM',4.6-(X-ex)*.5-(Y-36)*.22-(k>0)*.7)
for sd in(-1,1):                                                                                              # volutes
    vx,vy=cx+sd*19.5,39.5; d=np.hypot(X-vx,Y-vy); th=np.arctan2(Y-vy,(X-vx)*-sd); ph=(np.log(np.maximum(d,.3)/11.4)/-.165-(th+np.pi/2))/(2*np.pi)
    f=ph%1; t=np.where(f<.3,1,np.where(f<.62,4.4,3.3))-((X-vx)*.05+(Y-vy)*.07)-(sd>0)*.5; t=np.where(d<2.3,4.6-(X-vx)*.5,t); t=np.where((d>=2.3)&(d<3.1),1,t); i.put(d<=11.4,'TM',t)
ch=(abs(X-cx)<=20)&(Y>=28)&(Y<=33.4+1.6*((X-cx)/20)**2*-1); i.put(ch,'TM',np.where(Y>=32,1.6,4.2)-u*.5); i.line(cx-19,28,cx+19,28,5,'TM')
i.put((abs(X-cx)<=23)&(Y>=23)&(Y<=27),'TM',np.where(Y<24,5,4-(Y-24)*.5)-(X>cx+8)*.7); 
for k in range(-3,4): i.px(cx+k*6+.5,25.5,2,'TM'); i.px(cx+k*6+1.5,25.5,2,'TM')
for sd in(-1,1): i.seg(cx+sd*1.5,5,cx+sd*13.5,20.5,1.7,'BZ',w1=1.1,base=3.5-(sd>0)*.6); i.seg(cx+sd*13.2,20,cx+sd*15,23,.7,'IR',w1=.3,base=3)
i.tube([(cx-8.5,12.5),(cx,15),(cx+8.5,12.5)],.8,.8,'BZ',base=3); i.ell(cx,4.2,3.7,3.7,'BZ',base=3.2); i.px(cx-.4,4,0,'BZ'); i.px(cx+.6,4,0,'BZ')
i.save('architects_guild')
