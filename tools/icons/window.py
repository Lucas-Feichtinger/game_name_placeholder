from kit import *
G=IX
i=I(); i.solid('_ring',line=4,gloss={G['GD']:(24,1)})
t=np.array(Image.open(HERE+'/out/temple.png').convert('RGBA')); s=Image.fromarray(t).resize((46,46),Image.LANCZOS); a=np.array(s); a[...,3]=np.where(a[...,3]>110,255,0)
m=((X-31.5)**2+(Y-31.5)**2<=26.4**2)&(Y>=44+1.0*np.sin(X*.5)); i.put(m,'DG',2.4-(Y-44)*.12+np.sin(X*1.3+Y*2.1)*.5,ol=False)
for y in range(46):
    for x in range(46):
        if a[y,x,3] and (x+9-31.5)**2+(y+7-31.5)**2<=27.4**2: i.o[y+7,x+9]=a[y,x]
i.save('icon'); Image.fromarray(i.room()).resize((256,256),0).save(HERE+'/out/icon_256.png')
