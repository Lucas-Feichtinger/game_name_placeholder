from kit import *
G=IX
i=I(); i.solid('_lime',gloss={G['IR']:(20,1.2)}); D=rp('DG'); r=np.random.default_rng(3)
for x in range(8,44):                                      # blades of dry grass along the back edge
    c=[y for y in range(2,24) if i.r[y,x] is D]
    if c and r.random()<.75:
        y=c[0]; n=1+int(r.random()<.45); 
        for k in range(1,n+1): i.px(x,y-k,3+(k==n),'DG')
i.rim(); i.save('limestone_quarry')
i=I(); i.solid('_temp',gloss={G['GD']:(20,1.3)}); i.save('temple')
i=I(); i.solid('_bred'); i.save('bread')
