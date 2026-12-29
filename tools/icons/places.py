from kit import *
G=IX
def sea(i,y0,x0=1,x1=62):
    """the sea in front of a rock: one wave line, darker below"""
    top=y0+1.2*np.sin(X*.5+.8); m=(Y>=top)&(Y<=63)&(X>=x0)&(X<=x1); i.put(m,'BL',np.maximum(2.3-(Y-top)*.2,1)+np.where(np.abs((Y-top)-3.2-1.1*np.sin(X*.55+1))<.6,1.3,0),ol=False)
    for x in range(x0,x1+1): i.px(x,int(round(y0+1.2*math.sin(x*.5+.8))),4 if x%6 else 3,'BL')
def flame(i,x,y,h):
    """a fire of driftwood: a red coat, orange, yellow, a white heart, its tip blown over"""
    for k,(w,s,t,ramp) in enumerate(((5.4,1,1,'FI'),(4,.8,2,'FI'),(2.7,.58,3,'FI'),(1.4,.34,4,'FI'))):
        H=h*s; q=[(x-w*.7,y),(x-w,y-H*.28),(x-w*.62,y-H*.55),(x-w*.1+.4,y-H*.8),(x+1.8*s,y-H),(x+w*.62,y-H*.66),(x+w*.5,y-H*.52),(x+w,y-H*.34),(x+w*.7,y)]
        i.shape(q,ramp,t,ol=k==0,smooth=True)
i=I(); i.solid('_light',gloss={G['BZ']:(18,1.2)}); flame(i,31.5,8.5,12.5)
for x,y in((25,3),(39,1),(23,-1)): i.px(x,y,2,'FI')                      # sparks
for s in(-1,1):                                                         # rays, broken: short and long
    for (dx,dy,n) in((9,0,6),(8,5,5),(8.4,-5,4)):
        for k in range(n): i.px(31.5+s*(dx+k),3+dy+dy*k*.12,3 if k<n-2 else 2,'SL')
sea(i,57); i.erase(Y>63); i.rim(); i.save('lighthouse')
i=I(); i.solid('_lair',gloss={G['BZ']:(18,1.2)},glow=('FI','GF')); i.save('telchines_lair')
