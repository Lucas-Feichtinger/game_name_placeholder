from kit import *
from smoke import smoke
G=IX
i=I(); i.solid('_house'); i.save('house')
i=I(); i.solid('_templ',gloss={G['GD']:(20,1.3),G['SL']:(18,1)}); i.save('temple')
