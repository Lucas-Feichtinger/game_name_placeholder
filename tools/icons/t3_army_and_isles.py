from kit import *
from plants import *
G=IX; rng=np.random.default_rng(13)
i=I(); i.solid('_armr',gloss={G['BZ']:(16,1.7),G['IR']:(26,1)}); i.save('armourer')
i=I(); i.solid('_bowy')
k=I(); k.tube([(41.5,0.5),(45,2.5),(50,9),(54.5,19),(56,30),(53.5,41),(47.5,50),(43,53.5)],1.5,1.5,'WD',base=4,k=1.6); k.tube([(52.6,14),(55,22),(56,31),(54.4,39)],2.5,2.5,'WD',base=4,k=2); k.tube([(55,24),(56,30),(55.4,35)],3,3,'LR',base=2.6,k=1.6,tex=lambda u,v:((u%3)<1.1)*-1.1); k.line(41,1,43,53,4,'LN')
for y,x in zip(*np.where(k.full())): i.o[y,x]=k.o[y,x]; i.r[y,x]=k.r[y,x]; i.t[y,x]=k.t[y,x]
for a,b,c,d in [(33,54,36,52),(38,56,41,55),(30,56.5,32,56),(46,56,49,54.5)]: i.tube([(a,b),((a+c)/2,min(b,d)-1.6),(c,d)],.7,.5,'EN',base=3)
i.save('bowyer')
def iso(a,b,h,k,oy,y0): c=math.cos(math.pi/4); return 31.5+(c*a+c*b)*k, 31.5+oy-((y0+h)*.8660-(-c*a+c*b)*.5)*k
def shoot(i,x,y,h,n=4,w=.8,ramp='LG',base=3):
    """a tuft of young rice: blades that arch outwards"""
    for j in range(n):
        s_=(j-(n-1)/2); x1=x+s_*2.1; y1=y-h+abs(s_)*1.4; i.line(x+s_*.35,y,x+s_*1.0,y-h*.55,base-(s_>0),ramp); i.line(x+s_*1.0,y-h*.55,x1,y1,base+1-(s_>0),ramp)
i=I(); i.solid('_paddy',gloss={G['BL']:(30,1)})
for lv,zc,hz in ((2,14.2,7.3),(1,7,14.5),(0,0,21.5)):
    lo=zc-hz+(3.4); hi=zc+hz-3.4 if lv==2 else {0:-1.5+0,1:6.2}[lv]-2.0 if False else None
    top=-3+lv*7.4; x0=zc-hz+3.6; x1={0:-9.2,1:-2.0,2:18}[lv]
    P=[(a,b) for a in np.arange(x0,x1+1.1,5.2) for b in np.arange(-15.8,16.5,5.2)]
    P.sort(key=lambda p:p[1]-p[0])
    for a,b in P:
        if lv==2 and a>6 and b<-6: continue
        x,y=iso(a,b,top-1.2,1.02,-.5,-18); shoot(i,x+rng.uniform(-.5,.5),y,rng.uniform(6,7.6),3 if lv==2 else 4)
i.save('rice_paddy')
i=I(); i.solid('_salt',gloss={G['BL']:(26,1),G['PC']:(40,.8)}); i.save('salt_works')
i=I(); i.solid('_mulb'); i.save('mulberry_farm')
i=I(); i.solid('_bamc',gloss={G['IR']:(30,1)}); i.save('bamboo_cutter')
i=I(); i.solid('_herb'); P=[]
for r,x0 in enumerate((-12.6,0,12.6)):
    for b in np.arange(-14.5,15.5,5.8): P.append((x0,b,r))
P.sort(key=lambda p:p[1]-p[0])
def tuft(i,x,y,kind):
    for j in range(5):
        s_=j-2; i.leaf(x,y,x+s_*2.5,y-6.5+abs(s_)*1.3,1.3,'LG' if kind!=1 else 'LF',base=2.8 if s_<1 else 2.1,vein=False)
    if kind==0:
        for dx,dy in((-2.6,-8),(2.4,-8.4),(0,-10.4)): i.ell(x+dx,y+dy,1.8,1.8,'LR',base=3.4)
    if kind==1:
        for dx in(-2.2,0,2.2): i.ell(x+dx,y-9-(dx==0)*1.6,1.1,2.6,'GP',base=3.2)
    if kind==2:
        for dx,dy in((-2.4,-7.8),(2.4,-8),(0,-10)): i.ell(x+dx,y+dy,1.9,1.7,'GD',base=3.6)
for a,b,r in P:
    if a>8 and b<-12: continue
    x,y=iso(a,b,6.4,1.03,0,-20); tuft(i,x,y,r)
j=I(); j.solid('_herb'); m=(j.P>=10)&(j.P<30)                                                                # the near fence stands in front
for y,x in zip(*np.where(m|(dil(m)&(Y>30)&(j.o[...,0]==OL[0])&(j.o[...,3]>0)&dil(m)&~(j.P>=0)))): i.o[y,x]=j.o[y,x]; i.r[y,x]=j.r[y,x]; i.t[y,x]=j.t[y,x]
i.save('incense_garden')
i=I(); i.solid('jade_mine',gloss={G['JD']:(20,1.2)}); i.save('jade_mine')
