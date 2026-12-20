from kit import *
from smoke import smoke
G=IX; rng=np.random.default_rng(5)
i=I(); i.solid('salt',gloss={G['PC']:(40,1)},line=7)
for x,y in [(18,17),(45,24)]: i.pts([(x,y),(x-1,y),(x+1,y),(x,y-1),(x,y+1),(x-2,y),(x+2,y),(x,y-2),(x,y+2)],(255,255,255))
i.save('salt')
i=I(); i.solid('rice',gloss={G['PC']:(40,1),G['LR']:(16,1)}); i.save('rice')
i=I()
for pts in ([(23,20),(20,16),(24,12),(21,7),(25,3)],[(32.5,15.5),(36,12),(32,8),(35.5,4),(33,1)],[(40.5,20),(44,16),(40.5,12),(44.5,8),(42,4)]): i.tube(pts,1.5,.7,'SM',base=2,k=.8,ol=False)
i.rim(); j=I(); j.solid('incense',gloss={G['BZ']:(22,1.4)}); i.under(j); i.save('incense')
from plants import mulberry
i=I(); i.tube([(5,47),(2,51),(2,56)],1.2,1,'GS'); mulberry(i,32,38,30.5,-.3,b=2.6); j=I(); j.solid('_cocoons',gloss={G['WO']:(60,.8)}); i.under(j)
for pts in ([(4,27),(0.5,22),(5,17)],[(57,33),(62,28),(60,22)],[(26,8),(22,3),(28,1)],[(45,12),(51,8),(49,4)]): k=I(); k.tube(pts,.4,.4,'WO',base=3,ol=False); f=k.full()&~i.full(); i.o[f]=k.o[f]
i.px(34,55.5,OL); i.save('cocoons')
from plants import vleaf
i=I(); i.tube([(31,15),(32,9),(29.5,4),(31,0.5)],1.7,1.9,'BK',base=2.6); i.tube([(32,8),(39,5),(45,8),(49,4),(55,6)],.8,.5,'GS',base=2.4)
vleaf(i,17.5,11.5,12.5,2.75,b=3.1); vleaf(i,47,15,9,.2,b=2.7); j=I(); j.solid('_grapes',gloss={G['GP']:(46,1.8)}); i.under(j); vleaf(i,43,10.5,7.5,-.9,b=3.2); i.save('grapes')
i=I(); i.tube([(62,6),(48,11),(34,17),(20,17),(8,25),(3,34)],1.5,.8,'BK',base=2.6)
for a,b,c,d in [(48,11,56,24),(50,10,41,1),(38,15,30,3),(22,17,13,5),(34,17,47,30),(14,20,2,14),(8,25,12,44),(26,17,20,31),(60,7,62,20)]: i.leaf(a,b,c,d,3.1,'LF',base=2.4)
j=I(); j.solid('_olives',gloss={G['GO']:(34,1.8),G['PO']:(34,2)}); i.under(j)
for a,b,c,d in [(31,17,31,32),(44,13,60,17)]: i.leaf(a,b,c,d,2.7,'LF',base=2.8)
i.save('olives')
i=I(); i.solid('wool',gloss={}); i.save('wool')
i=I(); i.solid('_jade',gloss={G['JD']:(26,1.6)})
j=I()
for s_ in(-1,1): j.tube([(31.5,30),(31.5+s_*1.2,22),(31.5+s_*2.4,12),(31.5+s_*1.5,7),(31.5,4)],1.2,1.2,'LR',base=3.2)
j.ell(31.5,9.5,4.4,3.6,'LR',base=3); j.line(28,9,35,11,1,'LR'); j.line(28,11,35,8,4,'LR'); j.ell(31.5,3,2.6,2.4,'LR',base=3.4)
m=(np.hypot(X-31.5,Y-35)<8); k=j.full()&~((Y>23)); 
for y,x in zip(*np.where(j.full()&((Y<30)))): i.o[y,x]=j.o[y,x]; i.r[y,x]=j.r[y,x]; i.t[y,x]=j.t[y,x]
i.save('jade')
