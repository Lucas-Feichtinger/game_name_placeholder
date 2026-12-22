from faces import *
from smoke import smoke
G=IX
MET={G['BZ']:(18,1.4),G['GD']:(16,1),G['IR']:(26,1),G['SL']:(18,1)}
for a,n in (('_loam','loam'),('_rammed','rammed_earth'),('_mirror','mirrors'),('_pearls','pearls'),('_pit','earth_pit'),('_yard','rammers_yard'),('_mould','mirror_maker'),('_pearlf','pearl_fishery'),('_warw','war_workshop'),('_fort','fort'),('_xbow','squad_crossbowcart'),('_treb','squad_trebuchet')):
    i=I(); i.solid(a,gloss={**MET,G['PM']:(14,1.4)}); i.save(n)
i=I(); i.solid('_shen',gloss=MET)
for k,(x,y) in enumerate(((3,38),(0,33),(6,43),(-1,41),(3,29),(-2,36),(1,46))):  # chaff
    i.px(x,y,3+k%3,'WH'); i.px(x+1,y,2+k%3,'WH')
i.rim(); i.save('hall_of_shennong')
KW=dict(k=.84,ox=0,oy=-2.5)
i=I(); i.solid('_jiao',gloss=MET); eyes(i,skin='SA',brow='HK',bt=1,frown=1,**KW); nose(i,skin='SA',**KW); mouth(i,skin='SA',w=2,**KW); i.save('wrestling_ring')
KW=dict(k=.86,ox=1.5,oy=0)
i=I(); i.solid('_warr',gloss=MET); eyes(i,brow='HK',bt=1,frown=1,**KW); nose(i,**KW); mouth(i,w=2,**KW); i.save('squad_warriors')
