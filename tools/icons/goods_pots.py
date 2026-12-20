from kit import *
G=IX
i=I(); i.solid('pottery',gloss={G['BP']:(30,1.6),G['TC']:(34,1)})
# a horse painted on the jar in black glaze
HRS=["...........##..",
     "..........####.",
     "..........#####",
     "#........####.#",
     "##..########...",
     ".############..",
     ".###########...",
     "..##########...",
     "..###...####...",
     ".##.#....##.##.",
     ".#..##...#...##",
     "##...#...##...#",
     "#...##....##..."]
for y,r in enumerate(HRS):
    for x,ch in enumerate(r):
        if ch=='#' and i.P[22+y,16+x]==1: i.px(16+x,22+y,1 if x<10 else 0,'BP')
i.px(27,24,3,'TC')
i.save('pottery')
i=I(); i.solid('wine',gloss={G['BP']:(26,1.8),G['WN']:(18,1.4)}); 
i.save('wine')
i=I(); i.solid('oil',gloss={G['LN']:(40,1),G['OI']:(14,1.2),G['TC']:(30,1)})
i.line(14,30,24,20,1,'LF')
for a,b,c,d in [(16,28,13,23),(19,25,17,19),(22,22,21,16),(17,27,22,28),(20,24,25,25),(23,21,28,21)]: i.leaf(a,b,c,d,1.3,'LF',ol=False,vein=False,base=1.2)
i.ell(19.5,28.5,1.5,1.7,'PO',base=1.4,ol=False); i.ell(24,23.8,1.4,1.6,'PO',base=1.4,ol=False)
i.save('oil')
i=I(); i.solid('ceramics',gloss={G['PC']:(40,1),G['PB']:(40,1)})
PEO=["......33......",
     "..22.3113.22..",
     ".2112311321 12",
     ".21112112111 2",
     "..211122111 2.",
     ".3321110112233",
     "31122100122113",
     "31111200211113",
     ".333112211333.",
     "...3321.233...",
     "...2..1...2...",
     "..22..1..22...",
     ".222.11.222...",
     "...2211122...."]
for y,r in enumerate(PEO):
    for x,ch in enumerate(r):
        if ch in '0123': i.px(17+x,26+y,int(ch) if x<9 else max(0,int(ch)-1) if ch!='0' else 0,'PB')
i.save('ceramics')
i=I(); i.solid('lacquer',gloss={G['LR']:(20,1.4)}); i.save('lacquer')
i=I(); i.solid('lacquerware',gloss={G['LR']:(30,1.6),G['GD']:(26,1.2),G['LK']:(30,1.5)}); i.save('lacquerware')
