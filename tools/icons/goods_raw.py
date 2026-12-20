from kit import *
G=IX
GL=dict(wood={},poros={},limestone={},marble={G['MB']:(40,1)},copper={G['CU']:(22,1.4)},tin={G['TN']:(24,1.4)},bronze={G['BZ']:(26,1.5)},copper_ore={G['CU']:(14,1),G['GR']:(20,1)},jade_stone={G['JD']:(18,1.2)},charcoal={G['CH']:(10,1)},clay={G['CL']:(15,1.4)})
for n,g in GL.items(): i=I(); i.solid(n,gloss=g); i.save(n)
