from kit import *
from plants import *
G=IX; rng=np.random.default_rng(11)
i=I(); i.solid('linen'); i.save('linen')
i=I(); i.solid('purple',gloss={G['GD']:(20,1)}); i.save('purple')
i=I(); i.solid('silk',gloss={}); i.save('silk')
def blade(i,x0,y0,x1,y1,w,b=2.8): i.leaf(x0,y0,x1,y1,w,'BA',base=b)
i=I()
for a in [(15,30,1,18),(14,29,3,38),(50,24,63,12),(50,25,62,32),(14,12,4,3)]: blade(i,*a,2.6)
j=I(); j.solid('_bamboo'); i.under(j)
i.tube([(40,36),(46,33),(50,28)],.8,.6,'BA',base=2); 
for a in [(45,34,58,44),(46,33,61,24),(24,50,9,47),(24,51,12,59)]: blade(i,*a,2.7,3)
i.save('bamboo')
i=I(); i.solid('parchment',gloss={G['LR']:(20,1)}); i.save('parchment')
# ---------- diagrammata: the plan of a temple between two rollers, a bronze compass on it
i=I(); P=[(8,9),(55,6.5),(56.5,52),(9.5,55)]
i.shape(P,'PM',lambda m:4.1-((X-32)/26*.5+(Y-32)/26*.5)-(X<13)*1.2-(X>52.5)*.9-(gf(rng.random((N,N)),1.6)>.545)*.8)
INK=h('4a3024')[0]; IN2=h('96683e')[0]; BLU=h('3c6890')[0]
def pl(x0,y0,x1,y1,c=INK): i.line(x0,y0,x1,y1,c)
for y,x0,x1 in((43,17,47),(41,18,46),(39,19,45)): pl(x0,y,x1,y)
for x in (20,21,26,27,32,33,38,39,43,44): pl(x,27,x,38,INK if x in(20,26,32,38,43) else IN2)
for x in (20,26,32,38,43): pl(x-1,26,x+2,26)
pl(18,24,46,24); pl(18,25,46,25,IN2); pl(18,23,32,13); pl(46,23,32,13); pl(21,22,43,22,IN2)
i.ell(32,19,1.9,1.9,[BLU],base=0,ol=False); pl(16,47,48,47,BLU); pl(16,46,16,48,BLU); pl(48,46,48,48,BLU); pl(50,13,50,43,BLU); pl(49,13,51,13,BLU); pl(49,43,51,43,BLU)
for x in (6.5,57): i.seg(x-.6,4.5,x+.8,59,3.1,'PM',base=3.3,k=1.8); 
for x,y0,y1 in((6,2,57),(56.2,1,58)):
    for y in(y0+1.5,y1+2.4): i.seg(x-.2,y-1.6,x+.2,y+1.6,2,'WD',base=3.6)
def leg(x0,y0,x1,y1): i.seg(x0,y0,x1,y1,1.5,'BZ',w1=.9,base=3.6)
leg(44,30.5,30.5,56); leg(44.5,30.5,56,55); i.seg(30.5,56,29,59,.7,'IR',w1=.3,base=4); i.seg(56,55,57,58.5,.7,'IR',w1=.3,base=4)
i.tube([(37.5,45.5),(44,47.5),(50.5,45)],.7,.7,'BZ',base=3.4); i.ell(44.2,29.4,3.3,3.3,'BZ',base=3.4); i.px(44,29,0,'BZ'); i.px(45,29,0,'BZ')
i.save('diagrammata')
# ---------- chiton: pinned at the shoulders, belted, a blue key along the hem
i=I(); B=[(14,6),(21,3),(27,6.5),(32,8),(37,6.5),(43,3),(50,6),(57,20),(50,24),(47,21),(46.5,31),(49,42),(52.5,61),(43,62.5),(32,61.5),(21,62.5),(11.5,61),(15,42),(17.5,31),(17,21),(14,24),(7,20)]
def foldtone(m):
    f=np.where(Y<31,np.sin((X-32)*(.62+.012*(31-Y))+1.1),np.sin((X-32)*(.66-.0055*(Y-31))+1.1)); t=3.7-(X-32)/20*.8+f*.75-(f<-.78)*1.0; t-= (np.abs(Y-35)<1.2)*1.1; return t
m=i.shape(B,'LN',foldtone)
neck=area(curve([(26,2),(32,9.5),(38,2),(38,-3),(26,-3)],8,True)); i.erase(neck&(Y<9)); 
ins=area([(27,6),(32,9.5),(37,6),(36,11),(32,13.5),(28,11)]); 
hem=m&(Y>=49); t0=foldtone(m)
KEY=["########","........","######..","#....#..","#.##.#..","#.#..#..","#.####..","........","########"]
def hemy(x): return 49+1.1*np.sin((x-32)*.36+1.1)+abs(x-32)*-.03
for x in range(64):
    for k in range(9):
        y=int(round(hemy(x)+k))
        if 0<=y<64 and m[y,x] and KEY[k][(x-4)%8]=='#': i.px(x,y,int(np.clip(round(t0[y,x]-2.2),0,3)),'FB')
for y,xs in((25,None),):
    pass
sl=m&(((Y>18+abs(X-32)*.0)&(abs(X-32)>15.5)&(Y<25)&(Y>15.5+ (25-abs(X-32))*.55))); i.put(sl,'FB',t0-1.8,ol=False)
belt=m&(Y>=32.5)&(Y<=35.5); i.put(belt,'RF',2.9-(X-32)/16*.9-(Y>34.5)*.8,ol=False); i.add(m&(Y>35.5)&(Y<37.5),-1.1); i.add(m&(Y>30.5)&(Y<32.5),-.8)
i.tube([(31,34),(29,40),(30,46)],.9,.7,'RF',base=2.6); i.tube([(33,34),(35.5,39),(34.5,44)],.9,.7,'RF',base=2.2); i.ell(32,34,2.2,2,'GD',base=3.4)
for x in(20.5,43.5): i.ell(x,5.2,2.4,2.4,'GD',base=3.4); i.px(x-.6,4.4,5,'GD')
i.save('chitons')
# ---------- sail: bellied out on its yard
i=I(); i.seg(32,63,32,0.5,1.9,'WD',base=3.4)
U=(X-32)/25; S=[(7,10),(57,10),(58.5,22),(60,36),(58,51),(46,48.5),(32,47.5),(18,48.5),(6,51),(4,36),(5.5,22)]
def st(m): 
    v=(Y-29)/21; b=3.9-((X-27)/27)*.95-np.abs(v+.12)**2*1.6-(Y<14)*1.0; b+=.5*np.cos((X-32)*.42)*(Y<26)*(26-Y)/14; return b
m=i.shape(S,'LN',st); t0=st(m)
for x0,x1 in((14,21),(43,50)):
    r=m&(X>=x0+(X*0)-(((Y-29)/20)**2*-1.6+1.6)*np.sign(32-x0)*1.0)&(X<=x1-(((Y-29)/20)**2*-1.6+1.6)*np.sign(32-x0)*1.0); i.put(r,'RF',t0-1.5,ol=False)
for y in (22,36): i.add(m&(np.abs(Y-(y+2*(1-U*U)))<.6),-.9)
i.seg(1.5,8,62.5,7,2.5,'WD',base=3.7)
for x in range(7,61,6): i.seg(x-.6,5,x+.6,10.5,.9,'RP',base=2.4)
i.ell(32,7.5,3.1,3.1,'RP',base=1.8)
for a,b,c,d in((6,51,20,62),(58,51,44,62)): i.seg(a,b,c,d,.8,'RP',base=2.2)
for x,y in((6,50.5),(58,50.5)): i.ell(x,y,1.7,1.7,'GD',base=3)
i.ell(32,2,2.2,2.2,'GD',base=3.2)
# a dolphin in blue
BT=lambda m:2.4-((X-33)*.03+(Y-29)*.14)
for P_ in ([(33,25),(35.5,20.5),(39.5,19.5),(38.5,25)],[(30,32),(31.5,37.5),(34.5,36.5),(34.5,31)],[(41.5,35),(38.5,40),(43,38.5),(46.5,41.5),(45.5,35)]): i.shape(P_,'FB',1,ol=False)
i.shape([(22.5,33.5),(25,30.8),(27.5,27),(32,24.2),(37.5,24.5),(42.3,28),(44.8,34),(44,37),(41.6,36),(39,32.2),(35,31),(31,32.6),(27,34.4)],'FB',BT,ol=False,smooth=True)
i.shape([(27,33.6),(31,31.4),(35,30),(38.5,31.4),(35,31.2),(31,32.8)],'FB',4,ol=False); i.px(28,30,(255,255,255))
i.save('sails')
