from kit import *
from plants import *
from smoke import smoke
G=IX; rng=np.random.default_rng(8)
i=I(); i.solid('shrine',gloss={G['GD']:(20,1)}); i.save('shrine')
i=I(); i.solid('silkworm_house'); i.save('silkworm_house')
i=I(); i.solid('_silkloom',gloss={G['LR']:(24,1)}); i.save('silk_weaver')
i=I(); i.solid('porcelain_kiln',gloss={G['PC']:(34,1)}); smoke(i,[(51,4,3.4),(45.5,3.2,4),(41,6,3.6),(37,8.5,2.8)]); i.save('porcelain_kiln')
i=I(); i.solid('_incmaker'); i.save('incense_maker')
i=I(); i.solid('_lactree',gloss={G['LR']:(16,1.2)})
for x,y,x1,y1 in [(6,6,0,13),(10,2,2,1),(12,4,9,13),(17,1,10,0.5),(19,4,24,0),(50,4,44,12),(54,6,62,1),(55,8,63,14),(52,10,56,19),(46,6,40,2),(58,4,57,0)]: i.leaf(x,y,x1,y1,2.8,'LG',base=2.9)
i.save('lacquer_plantation')
i=I(); i.solid('lacquer_workshop',gloss={G['LR']:(22,1.5),G['LK']:(22,1.5),G['GD']:(24,1)}); i.save('lacquer_workshop')
i=I(); i.solid('jade_carver',gloss={G['JD']:(26,1.6),G['LK']:(22,1)}); i.px(2,21,2,'JD'); i.px(3,21,3,'JD'); i.px(3,20,2,'JD'); i.px(3,22,3,'JD'); i.pts([(6,21),(6,22)],OL); i.px(5,21,5,'JD'); i.line(1,25,4,25,1,'JD'); i.save('jade_carver')
i=I(); i.solid('jadehouse',gloss={G['GD']:(20,1)}); i.save('jadehouse')
