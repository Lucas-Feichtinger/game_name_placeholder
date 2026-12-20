from kit import *
G=IX
i=I(); i.solid('sheep_farm')
i.pts([(10,21),(10,22)],OL); i.px(9,21,5,'GT'); i.px(3,23,0,'GT'); i.line(3,25,7,25,1,'GT'); i.px(11,23,2,'GT'); i.save('sheep_farm')
i=I(); i.solid('goat_farm')
i.pts([(16,16),(17,16)],OL); i.px(15,16,3,'WH'); i.px(9,19,0,'GT'); i.line(9,21,13,21,0,'GT'); i.px(17,14,3,'GT'); i.save('goat_farm')
i=I(); i.solid('murex_fishery',gloss={G['PU']:(20,1.5)}); i.save('murex_fishery')
i=I(); i.solid('murex',gloss={G['PU']:(20,1.5),G['LN']:(30,1)}); i.save('murex')
