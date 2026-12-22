from kit import *
from smoke import smoke
G=IX
i=I(); i.solid('bamboo_poles'); i.save('poles')
i=I(); i.solid('_bamworks')
for x,y,h_,w in ((24,48,11,3.6),(32,50,14,4.4),(40,48,10,3.4)):  # flames licking up at the canes
    i.shape([(x-w,y),(x-w*.7,y-h_*.45),(x-w*.1,y-h_),(x+w*.5,y-h_*.5),(x+w,y)],'FI',lambda m,y=y,h_=h_:1.2+(Y-(y-h_))/h_*2.6)
smoke(i,[(23,17,2.8),(27,12,3.6),(24,6.5,3.4)]); smoke(i,[(41,15,2.6),(45,9.5,3.4)])
i.save('bamboo_workshop')
