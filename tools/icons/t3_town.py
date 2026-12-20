from kit import *
from plants import *
from smoke import smoke
G=IX
i=I(); i.solid('_bath',gloss={G['BL']:(30,1),G['TC']:(30,1)})
j=I()
for pts in ([(24,34),(21,30),(25,26),(21.5,21),(24.5,16)],[(33,36),(36.5,31),(32.5,26.5),(36,21),(33,17)],[(43,33),(40,29),(43.5,25),(41,21)]): j.tube(pts,1.7,.8,'SM',base=2.5,k=.7,ol=False)
f=j.full()
for y,x in zip(*np.where(f)): i.o[y,x]=j.o[y,x]; i.r[y,x]=j.r[y,x]; i.t[y,x]=j.t[y,x]
i.save('bathhouse')
i=I(); i.solid('_gym',gloss={G['BZ']:(22,1.5)})
def wreath(i,cx,cy,r,a0,a1,n,ramp='LF',l=5.6,w=1.5,b=2.8):
    for k in range(n):
        a=math.radians(a0+(a1-a0)*k/(n-1)); x,y=cx+math.cos(a)*r,cy+math.sin(a)*r; d=a+math.pi/2*(1 if a1>a0 else -1)
        for s_ in(-1,1): i.leaf(x,y,x+math.cos(d+s_*.55)*l,y+math.sin(d+s_*.55)*l,w,ramp,base=b if s_<0 else b-.5)
wreath(i,17,19.5,9.5,100,-75,8); wreath(i,17,19.5,9.5,80,255,8)
i.save('gymnasium')
i=I(); i.solid('dye_works',gloss={G['PU']:(30,1)}); i.save('dye_works')
i=I(); i.solid('_smelt',gloss={G['CU']:(20,1)}); smoke(i,[(43,3.4,3),(37.5,3.6,3.6),(33,6.5,3.4)]); i.save('copper_smelter')
i=I(); i.solid('_toolsm',gloss={G['IR']:(26,1.2)})
for x,y,t in [(28,15,3),(24,18,2),(21,14,3),(31,11,2),(18,19,2),(26,10,3),(33,18,3)]: i.px(x,y,t,'FI')
i.save('toolsmith')
i=I(); i.solid('tin_mine',gloss={G['TN']:(16,1)}); i.save('tin_mine')
i=I(); i.solid('_found',gloss={G['BZ']:(26,1.4),G['IR']:(26,1)})
for x,y,t in [(47,33,3),(37,30,2),(50,38,2),(35,36,3),(44,27,2)]: i.px(x,y,t,'FI')
i.save('bronze_foundry')
i=I(); i.solid('barracks',gloss={G['BZ']:(18,1.4),G['LR']:(34,1),G['GD']:(30,1)}); i.save('barracks')
i=I(); i.solid('_tower')
def flame(i,cx,by,h,w):
    """a tongue of fire: dark red rim of heat, orange, yellow heart"""
    for k,(f,t) in enumerate([(1,1),(.8,2),(.55,3),(.3,4)]):
        u=(by-Y)/(h*f); m=(u>=0)&(u<=1)&(np.abs(X-cx-np.sin(u*5+1)*w*.16*f)<=w*f*np.sqrt(np.clip(u*1.9+.25,0,1))*(1-np.clip(u,0,1))**.75)
        i.put(m,'FI',t,ol=k==0)
flame(i,31.5,16.5,15.5,7.4)
i.save('watchtower')
