from kit import *
G=IX
i=I(); i.solid('armour',gloss={G['BZ']:(16,1.7),G['GD']:(20,1)}); i.save('armour')
i=I(); i.solid('statues',gloss={G['GD']:(20,1)}); i.save('statues')
i=I(); i.solid('gold',gloss={G['GD']:(40,1.2)})
OWL=["....####.....",
     "..########...",
     ".##++##++##..",
     ".#+oo#+oo#...",
     ".##++#v++##..",
     "..###vv###...",
     "..##########.",
     ".+#+#+#######",
     ".#+#+#+######",
     ".+#+#+#######",
     "..#+#+######.",
     "...########..",
     "....##.###...",
     "...+#.+#.##.."]
for y,r in enumerate(OWL):
    for x,ch in enumerate(r):
        if ch!='.': i.px(14+x,40+y,{'#':1,'+':4,'o':0,'v':5}[ch],'GD')
i.save('gold')
i=I(); i.solid('tools',gloss={G['BZ']:(26,1.5),G['IR']:(30,1)}); i.save('tools')
