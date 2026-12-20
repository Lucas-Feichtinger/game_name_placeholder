"""Painter for the 64x64 icons: takes the ray-marched shapes (sdf.h) or flat shapes drawn here and turns both into
clean pixels: colour ramps of 4-7 tones, one dark rim, light from the top left."""
import numpy as np, math, sys, os
from PIL import Image
from scipy.ndimage import binary_dilation as dil, binary_erosion as ero, gaussian_filter as gf
from pal import RAMP,IX,OL,h
N=72  # the 64x64 an icon is drawn for and 4 more on every side: what reaches over is not cut off
Y,X=np.mgrid[0:N,0:N].astype(float)-4
HERE=os.path.dirname(os.path.abspath(__file__))
def rp(r): return RAMP[IX[r]] if isinstance(r,str) else RAMP[r] if isinstance(r,(int,np.integer)) else r
class I:
    def __init__(s): s.o=np.zeros((N,N,4),np.uint8); s.t=np.zeros((N,N)); s.r=np.empty((N,N),object)
    # --- flat shapes
    def put(s,m,ramp,t,ol=True,clip=None):
        if clip is not None: m=m&clip
        if ol:
            e=dil(m)&~m
            if clip is not None: e&=clip
            s.o[e]=(*OL,255); s.r[e]=None
        R=rp(ramp); t=np.clip(np.round(t*np.ones((N,N))),0,len(R)-1).astype(int)
        s.o[m]=np.dstack([np.array(R)[t],np.full((N,N),255)])[m]; s.t[m]=t[m]
        for y,x in zip(*np.where(m)): s.r[y,x]=R
        return m
    def px(s,x,y,c,ramp=None):
        """one pixel: a colour, or a tone of a ramp"""
        x,y=int(round(x))+4,int(round(y))+4
        if 0<=x<N and 0<=y<N:
            if ramp is not None: R=rp(ramp); s.r[y,x]=R; s.t[y,x]=c; c=R[int(np.clip(c,0,len(R)-1))]
            else: s.r[y,x]=None
            s.o[y,x]=(*c,255)
    def pts(s,l,c,ramp=None):
        for x,y in l: s.px(x,y,c,ramp)
    def line(s,x0,y0,x1,y1,c,ramp=None,only=None):
        n=int(max(abs(x1-x0),abs(y1-y0)))
        for k in range(n+1):
            x=x0+(x1-x0)*k/max(n,1); y=y0+(y1-y0)*k/max(n,1)
            if only is None or only[(int(round(y))+4)%N,(int(round(x))+4)%N]: s.px(x,y,c,ramp)
    def add(s,m,d):
        """lighter or darker by d tones under m (a mask or a list of points)"""
        if isinstance(m,list):
            k=np.zeros((N,N),bool)
            for x,y in m:
                if 0<=int(x)+4<N and 0<=int(y)+4<N: k[int(y)+4,int(x)+4]=True
            m=k
        D=d*np.ones((N,N))
        for y,x in zip(*np.where(m)):
            R=s.r[y,x]
            if R is None or not s.o[y,x,3]: continue
            s.t[y,x]=np.clip(s.t[y,x]+D[y,x],0,len(R)-1); s.o[y,x,:3]=R[int(round(s.t[y,x]))]
    def erase(s,m): s.o[m]=0; s.r[m]=None
    def full(s): return s.o[...,3]>0
    def rim(s,m=None):
        """dark rim round everything drawn so far"""
        m=s.full() if m is None else m; e=dil(m)&~m&~s.full(); s.o[e]=(*OL,255); s.r[e]=None
    def under(s,other):
        """lays this picture under another one"""
        f=other.full(); s.o[f]=other.o[f]; s.t[f]=other.t[f]; s.r[f]=other.r[f]; return s
    def shift(s,dx,dy):
        s.o=np.roll(s.o,(dy,dx),(0,1)); s.t=np.roll(s.t,(dy,dx),(0,1)); s.r=np.roll(s.r,(dy,dx),(0,1)); return s
    # --- ray-marched shapes
    def solid(s,name,gloss={},line=2.0,edge=.75,ink=True,fix=None,rim=True,soft=1,cov=.5,glow=('FI',)):
        a=np.fromfile(f'{HERE}/buf/{name}.bin',np.float32); W=int((a.size//8)**.5); S=W//N
        a=a.reshape(W,W,8).reshape(N,S,N,S,8).transpose(0,2,1,3,4).reshape(N,N,S*S,8)
        P=np.full((N,N),-1); M=np.zeros((N,N),int); T=np.zeros((N,N)); Z=np.full((N,N),1e6); NX=np.zeros((N,N)); NY=np.zeros((N,N))
        for y in range(N):
            for x in range(N):
                b=a[y,x]; hit=b[:,0]>0
                if hit.mean()<cov: continue
                b=b[hit]; pid,cn=np.unique(b[:,0],return_counts=True); p=pid[cn.argmax()]; b=b[b[:,0]==p]
                mid,cn=np.unique(b[:,1],return_counts=True); m=int(mid[cn.argmax()]); b=b[b[:,1]==m]
                n=len(RAMP[m]); lit=b[:,2].mean(); t=max(0,(lit-.1)/.9)**.8*(n-1)+b[:,3].mean()
                g=gloss.get(m) or gloss.get('*')
                if g and (b[:,7]**g[0]).mean()>g[2] if g and len(g)>2 else g and (b[:,7]**g[0]).mean()>.5: t+=g[1]
                P[y,x]=int(p)-1; M[y,x]=m; T[y,x]=t; Z[y,x]=b[:,4].mean(); NX[y,x]=b[:,5].mean(); NY[y,x]=b[:,6].mean()
        F=P>=0
        # lit edges and dark creases where a face turns inside one part
        dT=np.zeros((N,N))
        for dy,dx in((0,1),(1,0)):
            A=(slice(0,N-dy),slice(0,N-dx)); B=(slice(dy,N),slice(dx,N))
            same=(P[A]==P[B])&F[A]&F[B]&(abs(Z[A]-Z[B])<3)
            turn=(NX[B]-NX[A]) if dx else (NY[A]-NY[B])
            for (m,sg) in ((same&(turn>edge),1),(same&(turn<-edge),-1)):
                br=T[A]>=T[B]
                if sg>0: dT[A]=np.maximum(dT[A],m*br*.9); dT[B]=np.maximum(dT[B],m*~br*.9)
                else: dT[A]=np.where(m&~br,-.9,dT[A]); dT[B]=np.where(m&br,-.9,dT[B])
        T=T+dT*soft
        seam=np.zeros((N,N),bool); dark=np.zeros((N,N),bool)
        for dy,dx in((0,1),(1,0),(0,-1),(-1,0)):
            Pq=np.roll(P,(-dy,-dx),(0,1)); Zq=np.roll(Z,(-dy,-dx),(0,1))
            ok=np.ones((N,N),bool)
            if dy==1: ok[-1]=False
            if dy==-1: ok[0]=False
            if dx==1: ok[:,-1]=False
            if dx==-1: ok[:,0]=False
            near=ok&F&(Pq>=0)&(Pq!=P)&(Zq<Z)
            dark|=near&(Z-Zq>line); seam|=near&(Z-Zq<=line)
            jump=ok&F&(Pq==P)&(Z-Zq>line*2.2); seam|=jump
        if rim: e=dil(F)&~F; s.o[e]=(*OL,255); s.r[e]=None
        s.P=P; s.Z=Z; s.M=M; gl={IX[g] for g in glow}
        for y,x in zip(*np.where(F)):
            R=RAMP[M[y,x]]; t=T[y,x]
            if M[y,x] in gl: seam[y,x]=False
            elif ink and dark[y,x]: s.o[y,x]=(*OL,255); s.r[y,x]=None; continue
            if seam[y,x]: t=min(t-2,1)
            t=float(np.clip(round(t),0,len(R)-1)); s.r[y,x]=R; s.t[y,x]=t; s.o[y,x]=(*R[int(t)],255)
        return F
    # --- shapes
    def ell(s,x,y,a,b,ramp,ang=0,base=None,k=1.7,ol=True):
        ca,sa=np.cos(ang),np.sin(ang); u=((X-x)*ca+(Y-y)*sa)/a; v=(-(X-x)*sa+(Y-y)*ca)/b; R=rp(ramp)
        base=(len(R)-1)/2 if base is None else base
        return s.put(u*u+v*v<=1,R,base-((X-x)/max(a,b)*.6+(Y-y)/max(a,b)*.8)*k,ol)
    def seg(s,x0,y0,x1,y1,w,ramp,ol=True,w1=None,base=None,k=1.5,clip=None):
        dx,dy=x1-x0,y1-y0; L=np.hypot(dx,dy); u=((X-x0)*dx+(Y-y0)*dy)/L/L; v=((X-x0)*-dy+(Y-y0)*dx)/L; R=rp(ramp)
        ww=w+((w1 if w1 is not None else w)-w)*np.clip(u,0,1); nx,ny=-dy/L,dx/L; f=1 if nx*.6+ny*.8>0 else -1
        base=(len(R)-1)/2 if base is None else base
        return s.put((u>=0)&(u<=1)&(abs(v)<=ww),R,base-f*v/np.maximum(ww,.5)*k,ol,clip)
    def tube(s,pts,w0,w1,ramp,base=None,k=1.4,ol=True,clip=None,tex=None):
        """a round band along a smooth curve; tex(u along, v across) adds tones"""
        q=curve(pts,12); d=np.full((N,N),9e9); V=np.zeros((N,N)); U=np.zeros((N,N)); W=np.zeros((N,N)); Lt=0; R=rp(ramp)
        L=sum(np.hypot(q[i+1][0]-q[i][0],q[i+1][1]-q[i][1]) for i in range(len(q)-1)); f0=1
        for i in range(len(q)-1):
            (x0,y0),(x1,y1)=q[i],q[i+1]; dx,dy=x1-x0,y1-y0; l=np.hypot(dx,dy)+1e-9
            u=np.clip(((X-x0)*dx+(Y-y0)*dy)/l/l,0,1); e=np.hypot(X-x0-u*dx,Y-y0-u*dy); v=((X-x0)*-dy+(Y-y0)*dx)/l
            nx,ny=-dy/l,dx/l; f=1 if nx*.6+ny*.8>0 else -1
            m=e<d; d=np.where(m,e,d); V=np.where(m,f*np.sign(v)*e,V); at=(Lt+u*l); U=np.where(m,at,U); W=np.where(m,w0+(w1-w0)*at/L,W); Lt+=l
        base=(len(R)-1)/2 if base is None else base
        t=base-V/np.maximum(W,.5)*k
        if tex: t=t+tex(U,V)
        return s.put(d<=W,R,t,ol,clip)
    def shape(s,pts,ramp,t,ol=True,smooth=False,clip=None):
        m=area(curve(pts,10,True) if smooth else pts); s.put(m,ramp,t(m) if callable(t) else t,ol,clip); return m
    def leaf(s,x0,y0,x1,y1,w,ramp,ol=True,vein=True,bend=0,full=.7,base=None):
        dx,dy=x1-x0,y1-y0; L=np.hypot(dx,dy); u=((X-x0)*dx+(Y-y0)*dy)/L/L; v=((Y-y0)*dx-(X-x0)*dy)/L-bend*4*u*(1-u); R=rp(ramp)
        m=(u>=0)&(u<=1)&(abs(v)<=w*np.sin(np.pi*np.clip(u,0,1)**.85)**full+.15); f=1 if (-dy*.6+dx*.8)>0 else -1
        b=(len(R)-1)/2 if base is None else base
        t=np.where(v*f<0,b+.8,b-.6)
        if vein: t=np.where(abs(v)<.5,b-1.4,t)
        return s.put(m,R,t,ol)
    def room(s):
        """the finished picture: the rim closed all round, cut to a square of 64, or more if it needs the room"""
        o=np.pad(s.o,((2,2),(2,2),(0,0))); f=o[...,3]>0; e=dil(f&(o[...,:3].max(2)>75))&~f; e[4:-4,4:-4]=False; o[e]=(*OL,255)
        ys,xs=(np.where((o[...,3]>0).any(a))[0] for a in(1,0)); W=len(o); S=max(64,ys[-1]-ys[0]+1,xs[-1]-xs[0]+1); S+=S%2
        y,x=(max(min((W-S)//2,q[0]),q[-1]+1-S) for q in(ys,xs)); return o[y:y+S,x:x+S]
    def save(s,name):
        os.makedirs(f'{HERE}/out',exist_ok=True); i=Image.fromarray(s.room()); i.save(f'{HERE}/out/{name}.png')
        return s
def curve(p,k=8,closed=False):
    p=[tuple(map(float,a)) for a in p]; n=len(p); o=[]
    for i in range(n if closed else n-1):
        if closed: a,b,c,d=p[(i-1)%n],p[i],p[(i+1)%n],p[(i+2)%n]
        else: a,b,c,d=p[max(i-1,0)],p[i],p[i+1],p[min(i+2,n-1)]
        for j in range(k):
            t=j/k; o.append(tuple(.5*(2*b[q]+(c[q]-a[q])*t+(2*a[q]-5*b[q]+4*c[q]-d[q])*t*t+(-a[q]+3*b[q]-3*c[q]+d[q])*t**3) for q in(0,1)))
    if not closed: o.append(p[-1])
    return o
def area(p,ss=4):
    """pixels at least half covered by the polygon p"""
    from PIL import ImageDraw
    K=ss*2; im=Image.new('L',(N*K,N*K)); ImageDraw.Draw(im).polygon([((x+4.5)*K,(y+4.5)*K) for x,y in p],fill=1)
    return np.array(im).reshape(N,K,N,K).mean((1,3))>=.5
def sheet(names,fn,S=256,W=5,bg=(38,30,26),small=True,src='out'):
    rows=(len(names)+W-1)//W; v=Image.new('RGBA',(W*S,rows*(S+(44 if small else 0))),(*bg,255))
    for i,n in enumerate(names):
        p=f'{HERE}/{src}/{n}.png'
        if not os.path.exists(p): continue
        im=Image.open(p).convert('RGBA'); x,y=(i%W)*S,(i//W)*(S+(44 if small else 0)); k=(S-8)//64
        v.alpha_composite(im.resize((64*k,64*k),0),(x+(S-64*k)//2,y+(S-64*k)//2))
        if small:
            for j,z in enumerate((40,28,22)): v.alpha_composite(im.resize((z,z),Image.BOX if z==32 else Image.LANCZOS),(x+20+j*56,y+S+2))
    v.convert('RGB').save(fn)
def zoom(n,fn='z.png',k=15,src='out'):
    from PIL import ImageDraw
    im=Image.open(f'{HERE}/{src}/{n}.png').convert('RGBA'); v=Image.new('RGBA',(64*k+24,64*k+24),(38,30,26,255)); v.alpha_composite(im.resize((64*k,64*k),0),(24,24)); d=ImageDraw.Draw(v)
    for a in range(0,64,4):
        d.text((24+a*k,6),str(a),fill='white'); d.text((2,24+a*k),str(a),fill='white')
        d.line([(24+a*k,24),(24+a*k,24+64*k)],fill=(90,90,90,255)); d.line([(24,24+a*k),(24+64*k,24+a*k)],fill=(90,90,90,255))
    v.convert('RGB').save(f'{HERE}/{fn}')
