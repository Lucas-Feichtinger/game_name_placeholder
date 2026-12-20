from kit import *
G=IX
i=I(); i.solid('mill'); i.save('mill')
i=I(); i.solid('bakery',gloss={G['CR']:(20,1)})
f=(i.M==G['FI'])&(i.P>=0); bot=np.where(f.any(0),N-1-np.argmax(f[::-1],0),0); d=bot[None,:]-Y; hg=2.6+5.2*np.abs(np.sin(X*.62+.9))**.8*np.exp(-((X-33)/9)**2)+((X%3)==1)
i.put(f,'FI',np.where(d<hg*.38,4,np.where(d<hg*.66,3,np.where(d<hg,2,np.where(d<hg+1.2,1,0)))),ol=False); i.save('bakery')
i=I(); i.solid('winepress',gloss={G['GP']:(60,1.6),G['WN']:(60,1.6)}); i.save('winepress')
i=I(); i.solid('olive_press',gloss={G['GO']:(26,1.5),G['PO']:(26,1.5)}); i.save('olive_press')
i=I(); i.solid('potter',gloss={G['CL']:(24,1)}); i.save('potter')
