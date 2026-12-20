from faces import *
G=IX
def man(src,name,skin='SN',m=True,n=True,post=None,gl=None,**k):
    i=I(); i.solid(src,gloss=gl or {}); eyes(i,skin,**k)
    if n: nose(i,skin)
    if m: mouth(i,skin,**(m if isinstance(m,dict) else {}))
    if post: post(i)
    i.save(name); return i
def laurel(i):
    """golden leaves in pairs along the hair line, tips to the front"""
    L=[]
    for s in(-1,1):
        for j in range(7):
            a=(1.95-j*.27)*s
            for up in(1,-1):
                r=12.2; b=a-.36*s; q0=(r*math.sin(a),8.2,r*math.cos(a)-1.4); q1=((r+1.2)*math.sin(b),8.2+(3.4 if up>0 else -2.2),(r+1.2)*math.cos(b)-1.4)
                depth=-math.sin(TURN)*q0[0]+math.cos(TURN)*q0[2]
                if depth>-3 and abs(a)>.28: L.append((depth,q0,q1,up,s))
    for d,q0,q1,up,s in sorted(L,key=lambda l:(l[0],l[3])):
        x,y=proj(*q0); x1,y1=proj(*q1); i.leaf(x,y,x1,y1,1.75,'GD',base=(3.9 if up>0 else 2.9)-(s>0)*.5,vein=False)
man('_p1','person1',brow='HB',bt=0,m=dict(w=2))
def lips(i):
    x,y=proj(0,-6.2,10.8); x,y=int(round(x)),int(round(y)); 
    for a in(0,1,2): i.px(x-1+a,y-1,(0xc8,0x4e,0x44))
    for a in(-1,0,1,2): i.px(x+a-0,y,(0x8a,0x2e,0x2c))
    for a in(0,1): i.px(x+a,y+1,(0xdc,0x70,0x62))
man('_p2','person2',brow='HB',bt=1,lash=True,iris=((0x2c,0x3a,0x20),(0x5a,0x7a,0x3a)),m=False,post=lips,gl={G['GD']:(24,1.2)})
man('_p3','person3',brow='HK',bt=0,m=dict(w=2))
man('_p4','person4',nobrow=True,m=dict(w=2))
man('_p5','person5',brow='HB',bt=1,post=laurel,gl={G['GD']:(24,1.2)},iris=((0x1e,0x34,0x4e),(0x4a,0x78,0xa4)))
man('_p11','person11','SA',brow='HK',bt=0)
man('_p12','person12','SA',brow='HK',bt=1,closed=True,m=dict(smile=1),gl={G['SA']:(40,1)})
man('_p13','person13','SA',brow='HK',bt=0,m=dict(w=2),gl={G['GD']:(24,1.2)})
