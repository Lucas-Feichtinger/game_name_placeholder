from kit import *
G=IX; YAW,E=.36,math.radians(13)
def pj(x,y,z,c0=(1,-14,0)):
    c,s=math.cos(YAW),math.sin(YAW); wx=c*x+s*z+c0[0]; wz=-s*x+c*z+c0[2]; wy=y+c0[1]; return 31.5+wx,31.5-(wy*math.cos(E)-wz*math.sin(E))
def sea(i,y0=55.5,foam=()):
    """the sea the ship sits in: one wave line, darker below"""
    top=y0+1.2*np.sin(X*.5+.8); m=(Y>=top)&(Y<=63)&(X>=1)&(X<=62); i.put(m,'BL',np.maximum(2.3-(Y-top)*.2,1)+np.where(np.abs((Y-top)-3.2-1.1*np.sin(X*.55+1))<.6,1.3,0))
    for x in range(2,62):
        y=int(round(y0+1.2*math.sin(x*.5+.8))); i.px(x,y,4 if (x%6) else 3,'BL')
    for x,y in foam: i.px(x,y,4,'BL')
def oars(i,n,x0,dx,z=5.4,L=1,ramp='WD',t=4):
    for k in range(n):
        x=x0+k*dx; a=pj(x,1.4,z); b=pj(x+3.6,-9.5*L,z+8); i.line(a[0],a[1],b[0],b[1],t,ramp); i.line(a[0]+1,a[1],b[0]+1,b[1],1,ramp)
def rope(i,x0,y0,x1,y1,sag=1.5):
    """a thin line that hangs a little, only where nothing is drawn yet"""
    f=i.full().copy(); n=int(max(abs(x1-x0),abs(y1-y0)))
    for k in range(n+1):
        u=k/max(n,1); x=int(round(x0+(x1-x0)*u)); y=int(round(y0+(y1-y0)*u+sag*4*u*(1-u)))
        if 0<=x<64 and 0<=y<64 and not f[y,x]: i.px(x,y,2,'RP')
def eye(i,x,y,z):
    """the painted eye on the bow"""
    a,b=pj(x,y,z); a,b=int(round(a)),int(round(b))
    for k,r in enumerate(("kkkk.","kwbwk","kwbwk",".kkk.")):
        for j,c in enumerate(r):
            if c!='.': i.px(a-2+j,b-2+k,{'k':(0x1e,0x1a,0x1e),'b':(0x2a,0x22,0x2c),'w':(0xf6,0xf0,0xde)}[c])
def pennant(i,x,y,ramp,w=9,t=3):
    for k in range(w):
        h=int(round((w-k)*.36)); dy=int(round(math.sin(k*.8)*.8))
        for j in range(-h,h+1): i.px(x-1-k,y+j+dy,t-(j>0)-(k%4==3),ramp)
def ship(src,name,after=None,gl=None,**o):
    i=I(); i.solid(src,gloss=gl or {}); 
    if o.get('oars'): oars(i,*o['oars'][0],**o['oars'][1])
    if after: after(i)
    sea(i,o.get('sea',55.5)); i.rim(); i.save(name); return i
DOL=["....##.......",".....###.....","...#######...",".###########.","####.########","##......#####","..........###",".........##.#","........##..."]
def dolphin(i):
    for y,r in enumerate(DOL):
        for x,ch in enumerate(r):
            if ch=='#': i.px(25+x,26+y,2 if y>2 else 3,'FB')
    i.px(27,30,0,'FB')
ship('_trade','ship_trade',lambda i:(dolphin(i),rope(i,16,35,11,42),rope(i,48,36,53,38),eye(i,-19,3.6,4),pennant(i,32,5,'FB',9,2)),oars=((9,-14,3.5),{}))
ship('_gaul','ship_gaulos',lambda i:(rope(i,13,33,10,38),rope(i,45,34,51,37),eye(i,-16.6,3.4,7)),gl={G['GD']:(20,1.2)})
ship('_war','ship_warship',lambda i:(rope(i,15,35,9,40),rope(i,49,37,53,39),eye(i,-21,3.2,3.6),pennant(i,32,4,'LR',10,3)),gl={G['BZ']:(18,1.4),G['GD']:(20,1.2)},oars=((11,-16,3.3),{}))
ship('_junk','ship_junk',lambda i:(eye(i,-19.6,3.6,6.4),pennant(i,29,1,'LR',9,3)))
def flag(i,x,y,ramp='CH',w=12,h=6.4):
    """flies to the bow, with the wind that fills the sail"""
    m=(X<=x)&(X>=x-w)&(Y-np.sin((x-X)*.55)*1>=y)&(Y-np.sin((x-X)*.55)*1<=y+h); i.put(m,ramp,1.6+np.cos((x-X)*.55)*.8)
def swords(i):
    for s in(-1,1):
        x=30; y=29; a=[(x-8*s,y-5.5),(x,y),(x+6*s,y+5)]; i.line(a[0][0],a[0][1],a[2][0],a[2][1],4,'IR'); i.line(a[0][0],a[0][1]+1,a[2][0],a[2][1]+1,3,'IR'); i.line(x+4*s+1.5*s,y+5.6,x+4*s-.5*s,y+1.4,3,'GD'); i.px(x+7*s,y+6,3,'WD'); i.px(x+8*s,y+7,2,'WD')
SK_=["..######..",".########.","##########","##########","#..####..#","#..####..#","####..####",".########.","..#.##.#..","..#.##.#.."]
def skull(i):
    for y,r in enumerate(SK_):
        for x,ch in enumerate(r):
            if ch=='#': i.px(25+x,21+y,5 if x<6 and y<6 else 4,'LN')
            elif 3<y<7 : i.px(25+x,21+y,0,'CH')
    for s in(-1,1):
        for k in range(-7,8): i.px(30-.5+k,34.5+s*k*.42,4,'LN'); 
        for a in(-8,8):
            for b in(-1,0): i.px(29.5+a,34.5+s*a*.42+b,5,'LN')
ship('_raidship','ship_raider',lambda i:(swords(i),rope(i,16,35,10,42),rope(i,47,36,53,38),eye(i,-19,3.6,4),flag(i,31,2)),oars=((9,-14,3.5),dict(ramp='OW',t=4)))
ship('_pirship','ship_pirate',lambda i:(skull(i),rope(i,16,35,10,42),rope(i,48,36,53,38),eye(i,-19,3.6,4),flag(i,31,1)),oars=((9,-14,3.5),dict(ramp='OW',t=4)))
i=I(); i.solid('_trade'); oars(i,9,-14,3.5); dolphin(i); rope(i,16,35,11,42); rope(i,48,36,53,38); eye(i,-19,3.6,4); pennant(i,32,5,'FB',9,2)   # for the shield in the bar: a lens of sea
m=(((X-31.5)/27)**2+((Y-55)/6.4)**2<=1)&(Y>=53.5+1.2*np.sin(X*.5+.8)); i.put(m,'BL',2.4-(Y-54)*.2+np.where(np.abs((Y-54)-3-1.1*np.sin(X*.55+1))<.6,1.3,0))
for x in range(N):
    c=np.where(m[:,x])[0]
    if len(c) and 6<x<57: i.px(x,c[0],4,'BL')
i.save('sign_ships')
i=I(); i.solid('_krak',gloss={G['GP']:(26,1)})
for cx,s in((22,-1),(41,1)):                                  # slit pupils under an angry brow
    cy=37
    for dx in(0,1):
        for dy in(-2,-1,0,1,2): i.px(cx+dx,cy+dy,(0x16,0x0e,0x18))
    i.px(cx-1,cy-2,5,'SL')
    for k in range(-5,7):
        y=cy-5+int(round(-s*(k-.5)*.45)); i.px(cx+k,y,0,'GP'); i.px(cx+k,y-1,2,'GP'); i.px(cx+k,y+1,0,'GP')
sea(i,56); 
for x,y in((7,53),(12,51),(52,51),(57,53),(20,53),(44,53)): i.px(x,y,4,'BL')
i.save('ship_kraken')
