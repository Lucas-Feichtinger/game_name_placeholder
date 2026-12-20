from kit import *
from smoke import smoke
G=IX
i=I(); i.solid('stonemason'); i.save('stonemason')
i=I(); i.solid('marble_quarry'); i.save('marble_quarry')
i=I(); i.solid('copper_mine'); i.save('copper_mine')
i=I(); i.solid('charcoal_burner'); smoke(i,[(46,3.6,3.4),(40.5,3.4,4.4),(36,8,4.8),(31.5,12.5,4.2),(28.6,16.5,3)]); i.save('charcoal_burner')
i=I(); i.solid('clay_pit'); i.save('clay_pit')
