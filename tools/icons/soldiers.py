from faces import *
G=IX; KW=dict(k=.9,ox=1.5,oy=1.5)
i=I(); i.solid('_hop',gloss={G['BZ']:(18,1.5),G['GD']:(20,1.2),G['IR']:(26,1)}); eyes(i,nobrow=True,**KW); i.save('squad_hoplites')
def bow(i,x,y0,y1,d=9):
    """a horn bow standing at the left, its string to the right of it"""
    m=(y0+y1)/2; h=(y1-y0)/2
    i.line(x+5,y0+1,x+5,y1-1,4,'LN')
    i.tube([(x+6.5,y0),(x+2.5,y0+h*.18),(x-d*.45,y0+h*.5),(x+.5,m),(x-d*.45,y1-h*.5),(x+2.5,y1-h*.18),(x+6.5,y1)],1.35,1.35,'WD',base=3.4,k=1.6); i.tube([(x-.9,m-5),(x+.7,m),(x-.9,m+5)],1.9,1.9,'LR',base=2.8,k=1.4,tex=lambda u,v:((u%3)<1)*-1)
i=I(); i.solid('_arch'); eyes(i,brow='HB',bt=0,**KW); nose(i,**KW); mouth(i,w=2,**KW); bow(i,6.5,9,62); i.save('squad_archers')
def kopis(i,x,y,L=43):
    """the curved Greek sabre, point up"""
    P=[(x,y),(x-1.4,y-10),(x-.2,y-22),(x+3.4,y-33),(x+9.5,y-L)]; q=curve(P,12); t=np.linspace(0,1,len(q)); w=np.interp(t,[0,.2,.55,.8,.93,1],[2.1,2.2,3.8,3.9,2.6,.3]); M=np.zeros((N,N),bool); V=np.zeros((N,N)); B=np.full((N,N),9e9)
    for k,(a,b) in enumerate(q):
        a0,b0=q[max(k-1,0)]; a1,b1=q[min(k+1,len(q)-1)]; l=math.hypot(a1-a0,b1-b0)+1e-9; nx,ny=-(b1-b0)/l,(a1-a0)/l; d=np.hypot(X-a,Y-b); M|=d<=w[k]; s_=d<B; B[s_]=d[s_]; V[s_]=((X-a)*nx+(Y-b)*ny)[s_]/max(w[k],.4)
    i.put(M,'IR',np.where(V<-.25,5,np.where(V<.35,3,2))); i.seg(x-4.5,y+1,x+4.5,y+1,1.6,'GD',base=3.4); i.seg(x,y+3,x+1,y+12,1.8,'WD',base=3.4); i.ell(x+1.2,y+13,2.6,2.4,'GD',base=3.4)
i=I(); i.solid('_raid',gloss={G['GD']:(20,1.2)}); eyes(i,brow='HK',bt=0,frown=1,**KW); nose(i,**KW); mouth(i,w=2,**KW)
x,y=proj(4.2,1.1,10.4,**KW); x,y=int(round(x)),int(round(y))                                          # the patch over his left eye
for a,b,w in((x-2,y-1,6),(x-2,y,6),(x-2,y+1,6),(x-1,y+2,4)):
    for k in range(w): i.px(a+k,b,(0x1c,0x14,0x16) if b>y-1 else (0x35,0x2a,0x2c))
for k in range(1,8): i.px(x-2-k,y-1-k*.5,(0x1c,0x14,0x16)); 
for k in range(1,9): i.px(x+3+k,y-1-k*.1,(0x1c,0x14,0x16))
kopis(i,8,48); i.save('squad_raiders')
i=I(); i.solid('_guard',gloss={G['IR']:(26,1)}); eyes(i,brow='HB',bt=0,frown=1,**KW); nose(i,**KW); mouth(i,w=2,**KW)
i.save('squad_guards')
