"""Turns a house's shape (h1.cpp ...) into what the game loads: a light triangle model and its painted skin.
python3 bake.py h1 [triangles]  ->  build/h1.bin, read by pack.gd"""
import numpy as np, subprocess, sys, os, time, struct
from skimage.measure import marching_cubes
import fast_simplification, xatlas
from ramps import NAMES, RGB
name=sys.argv[1]; want=int(sys.argv[2]) if len(sys.argv)>2 else 7000
DENS=float(os.environ.get('DENS','1.0'))          # skin texels per model texel (64 to a world unit)
os.makedirs('build',exist_ok=True); t0=time.time()
def say(*a): print(f'{time.time()-t0:5.1f}s',*a,flush=True)
# 1. the surface, as fine triangles, then as few as will do
subprocess.run([f'./{name}','grid','build/g.bin','1.0'],check=True)
raw=open('build/g.bin','rb').read(); nx,ny,nz=struct.unpack('3i',raw[:12]); lo=np.array(struct.unpack('3f',raw[12:24])); cell=struct.unpack('f',raw[24:28])[0]
vol=np.frombuffer(raw[28:],np.float32).reshape(nz,ny,nx)
V,F,_,_=marching_cubes(np.clip(vol,-3,3),0.0); V=V[:,::-1]*cell+lo; F=F[:,::-1]      # (z,y,x) -> (x,y,z)
say('fine',len(F))
# drop crumbs that float about
from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
nc,lab=connected_components(coo_matrix((np.ones(len(F)*2),(np.r_[F[:,0],F[:,1]],np.r_[F[:,1],F[:,2]])),shape=(len(V),len(V))),directed=False)
size=np.bincount(lab[F[:,0]],minlength=nc); F=F[size[lab[F[:,0]]]>60]
V,F=fast_simplification.simplify(V.astype(np.float32),F.astype(np.int32),target_count=want,agg=7.0)
def normals(V,F):
    n=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); a=np.linalg.norm(n,axis=1); return n/np.maximum(a,1e-9)[:,None],a
n,a=normals(V,F); keep=a>1e-4; F=F[keep]; n=n[keep]
# outward?  the volume tells
if np.einsum('ij,ij->i',V[F[:,0]],np.cross(V[F[:,1]],V[F[:,2]])).sum()<0: F=F[:,::-1]; n=-n
F=F[~((V[F][:,:,1].max(1)<-5.5)|((n[:,1]<-.9)&(V[F][:,:,1].max(1)<-4)))]                             # nothing to see under the ground
say('model',len(F))
# 2. cut it open and lay it flat
at=xatlas.Atlas(); at.add_mesh(V.astype(np.float32),F.astype(np.uint32))
co=xatlas.ChartOptions(); co.max_cost=4.0; co.normal_deviation_weight=1.0; co.max_iterations=2
po=xatlas.PackOptions(); po.padding=4; po.texels_per_unit=DENS; po.bilinear=True; po.rotate_charts=True; po.create_image=False; po.bruteForce=False
at.generate(co,po); vm,FI,UV=at[0]; W,H_=at.width,at.height
say('skin',W,H_,'charts',at.chart_count,'use %.2f'%at.utilization)
TW=int(np.ceil(W/16)*16); TH=int(np.ceil(H_/16)*16); P=V[vm]; uv=UV*np.array([W,H_])                  # in texels
n,_=normals(P,FI)
# 3. which texel lies where on the model
pos=np.zeros((TH,TW,3),np.float32); nor=np.zeros((TH,TW,3),np.float32); got=np.full((TH,TW),1e9,np.float32)
for f in range(len(FI)):
    a,b,c=uv[FI[f]]; x0,y0=np.floor(np.minimum(np.minimum(a,b),c)-1.6).astype(int); x1,y1=np.ceil(np.maximum(np.maximum(a,b),c)+1.6).astype(int)
    x0=max(x0,0);y0=max(y0,0);x1=min(x1,TW);y1=min(y1,TH)
    if x1<=x0 or y1<=y0: continue
    X,Y=np.meshgrid(np.arange(x0,x1)+.5,np.arange(y0,y1)+.5); d=(b[1]-c[1])*(a[0]-c[0])+(c[0]-b[0])*(a[1]-c[1])
    if abs(d)<1e-9: continue
    u=((b[1]-c[1])*(X-c[0])+(c[0]-b[0])*(Y-c[1]))/d; w=((c[1]-a[1])*(X-c[0])+(a[0]-c[0])*(Y-c[1]))/d; t=1-u-w
    # distance outside the triangle in texels (0 inside)
    def h(p,q): return max(np.hypot(*(q-p)),1e-6)
    ar=abs(d); out=np.maximum(0,np.maximum(np.maximum(-u*ar/h(b,c),-w*ar/h(a,c)),-t*ar/h(a,b)))
    sl=(slice(y0,y1),slice(x0,x1)); m=(out<1.5)&(out<got[sl])
    if not m.any(): continue
    got[sl]=np.where(m,out,got[sl]); p=u[...,None]*P[FI[f][0]]+w[...,None]*P[FI[f][1]]+t[...,None]*P[FI[f][2]]
    pos[sl]=np.where(m[...,None],p,pos[sl]); nor[sl]=np.where(m[...,None],n[f],nor[sl])
ok=got<1e8; inside=got<=0; ys,xs=np.where(ok); q=np.hstack([pos[ok],nor[ok]]).astype(np.float32)
open('build/q.bin','wb').write(struct.pack('i',len(q))+q.tobytes()); say('spots',len(q))
subprocess.run([f'./{name}','bake','build/q.bin','build/r.bin'],check=True)
r=np.fromfile('build/r.bin',np.float32).reshape(-1,7); say('painted; off the model by',np.round(np.percentile(r[:,6],[50,90,99]),2))
ramp=np.zeros((TH,TW),int); tone=np.zeros((TH,TW)); sky=np.zeros((TH,TW)); N=np.zeros((TH,TW,3)); ramp[ok]=r[:,0]; tone[ok]=r[:,1]; sky[ok]=r[:,2]; N[ok]=r[:,3:6]
# 4. bleed the edges outward, then the small versions: each texel the commonest stuff under it, at its mean tone
from scipy.ndimage import distance_transform_edt
iy,ix=distance_transform_edt(~ok,return_distances=False,return_indices=True); ramp=ramp[iy,ix];tone=tone[iy,ix];sky=sky[iy,ix];N=N[iy,ix]
wt=np.where(inside,1.0,np.where(ok,.25,.01))
levels=[]; k=1
while TW//k>=1 and TH//k>=1 and k<=16:
    h_,w_=TH//k,TW//k; B=lambda a:a[:h_*k,:w_*k].reshape(h_,k,w_,k,*a.shape[2:]).swapaxes(1,2).reshape(h_,w_,k*k,*a.shape[2:])
    rb,tb,sb,nb,wb=B(ramp),B(tone),B(sky),B(N),B(wt)
    votes=np.stack([(wb*(rb==i)).sum(-1) for i in range(len(NAMES))],-1); R=votes.argmax(-1); m=wb*(rb==R[...,None]); s=m.sum(-1)
    tt=(tb*m).sum(-1)/s; ss=(sb*m).sum(-1)/s; nn=(nb*m[...,None]).sum(-2)/s[...,None]; nn/=np.maximum(np.linalg.norm(nn,axis=-1,keepdims=True),1e-6)
    A=np.zeros((h_,w_,4),np.uint8); A[...,0]=R; A[...,1]=np.clip((tt+4)/8*255+.5,0,255); A[...,2]=np.clip(ss*255+.5,0,255); A[...,3]=255
    C=np.zeros((h_,w_,4),np.uint8); C[...,:3]=np.clip(nn*127.5+128,0,255); C[...,3]=255
    levels.append((A,C)); k*=2
# a Godot image wants every level down to 1x1
def chain(i):
    out=[l[i] for l in levels]; h_,w_=out[-1].shape[:2]
    while h_>1 or w_>1: h_=max(h_//2,1); w_=max(w_//2,1); out.append(out[-1][:h_*2 if out[-1].shape[0]>1 else 1:2 if out[-1].shape[0]>1 else 1,:w_*2 if out[-1].shape[1]>1 else 1:2 if out[-1].shape[1]>1 else 1][:h_,:w_])
    return b''.join(o.tobytes() for o in out)
# 5. for see-through previews every corner gets its plain colour
lit=np.array(RGB)/255.; ci=np.clip(uv.astype(int),0,[TW-1,TH-1]); col=lit[ramp[ci[:,1],ci[:,0]],np.clip(np.round(3.4+tone[ci[:,1],ci[:,0]]*.5),0,6).astype(int)]
vn=np.zeros_like(P); 
for k_ in range(3): np.add.at(vn,FI[:,k_],n)
vn/=np.maximum(np.linalg.norm(vn,axis=1,keepdims=True),1e-6)
L,T=chain(0),chain(1)
with open(f'build/{name}.bin','wb') as f:
    f.write(struct.pack('6i',len(P),len(FI),TW,TH,len(L),len(T)))
    f.write((P/64).astype(np.float32).tobytes()); f.write(vn.astype(np.float32).tobytes()); f.write((uv/[TW,TH]).astype(np.float32).tobytes())
    f.write(np.clip(col*255+.5,0,255).astype(np.uint8).tobytes()); f.write(FI[:,::-1].astype(np.int32).tobytes()); f.write(L); f.write(T)
say('done',len(P),'corners',len(FI),'triangles',TW,'x',TH)
