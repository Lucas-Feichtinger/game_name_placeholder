from kit import *
def smoke(i,puffs,front=False):
    """puffs back to front: (x,y,r); soft rounded clouds in warm grey with a thin rim"""
    M=np.zeros((N,N),bool); t=np.zeros((N,N)); 
    for x,y,r in puffs:
        m=(X-x)**2+(Y-y)**2<=r*r; t=np.where(m,2.5-((X-x)/r*.7+(Y-y)/r*.9)*1.1,t); M|=m
    if not front: M&=~i.full()
    R=rp('SM'); e=dil(M)&~M&~i.full(); i.o[e]=(*OL,255); i.r[e]=None
    i.put(M,'SM',t,ol=False); return i
