from kit import *
G=IX; rng=np.random.default_rng(4)
def tufts(i,n,seed):
    """dry grass and a few flowers along the edge"""
    r=np.random.default_rng(seed); D=rp('DG'); Z=[(x,y) for y in range(3,60) for x in range(2,62) if i.r[y,x] is D and i.t[y,x]>=2]
    for k in r.permutation(len(Z))[:n]:
        x,y=Z[k]; i.px(x,y-1,4,'DG'); i.px(x,y,1,'DG')
        if k%4==0: i.px(x,y-1,3,'GD')
i=I(); i.solid('_path'); tufts(i,16,2)
r=np.random.default_rng(8); D=rp('HD'); Z=[(x,y) for y in range(8,56) for x in range(3,59) if all(i.r[y+b,x+a] is D for a in(-3,0,4) for b in(-2,0,3))]; put=[]
for k in r.permutation(len(Z)):                           # pebbles
    x,y=Z[k]
    if all(abs(x-a)+abs(y-b)>11 for a,b in put):
        put.append((x,y)); big=len(put)%2
        for a,b,t in([(0,0,4),(1,0,5),(2,0,3),(0,1,3),(1,1,3),(2,1,2)] if big else [(0,0,5),(1,0,3)]): i.px(x+a,y+b,t,'ST')
        for a in range(0,4 if big else 3): i.px(x+a,y+(2 if big else 1),1,'HD')
i.save('path')
i=I(); i.solid('_road'); tufts(i,16,5); i.save('road')
i=I(); i.solid('_anch',gloss={G['IR']:(20,1.2)}); i.save('harbor')
i=I(); i.solid('_crat'); i.save('warehouse')
i=I(); i.solid('_wood')
old=np.pad(np.array(Image.open(HERE+'/axe.png').convert('RGBA')),((4,4),(4,4),(0,0))); m=old[...,3]>0; i.o[m]=old[m]; i.r[m]=None   # the axe the player chose stays as it is
i.save('woodcutter_camp')
