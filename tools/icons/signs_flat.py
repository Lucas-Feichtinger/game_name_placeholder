from kit import *
# the white flag over a squad that runs: torn linen on a spear shaft
i=I()
i.seg(13,62,19,3,2.0,'WD')
C=curve([(19,6),(29,3),(40,8),(51,8),(62,4)],10)+[(58,14),(62,21),(56,25),(60,35)]+curve([(60,35),(49,40),(38,38),(27,33),(16,37)],10)
m=area(C); wave=np.sin((X-Y*.25)*.29+.5)
i.put(m,'LN',np.where(m,4.1+wave*1.5-(Y-20)*.02,0))
i.ell(19.3,3.5,3.2,3.2,'BZ')
for y in (9,33): i.line(15,y,20,y+1,1,'BP')
i.save('flee')
# the pin of the production ledger: a red pin stuck in slantwise
i=I()
i.seg(6,59,27,38,.9,'IR',w1=2.6)
i.seg(17,27,38,48,3.6,'LR')
i.seg(28,37,44,21,7.5,'LR',w1=8.5)
i.seg(34,10,55,31,4.2,'LR',base=3.4)
i.seg(35.5,29.5,46,19,1.1,'LR',ol=False,base=4.6,k=0)
i.save('sign_pin')
