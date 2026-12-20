from kit import *
G=IX
i=I(); i.solid('shipwright'); i.save('shipwright')
i=I(); i.solid('agora'); i.save('agora')
from plants import vleaf,bunch
i=I(); i.solid('vineyard')
L=[(6,14,5.2,-2.2),(14,9.5,5.4,-1.4),(22,12.5,5.4,-1.9),(31,8.5,5.6,-1.5),(40,12,5.4,-1.2),(49,9.5,5.4,-1.7),(57.5,14,5.2,-.8),(10,20,4.8,2.6),(53,20,4.8,.6),(26,19,4.6,2),(37,19.5,4.6,1.2)]
for x,y,r,a in L[7:]+L[:7]: vleaf(i,x,y,r,a,b=2.6+((x*7)%3-1)*.35)
bunch(i,17,24,[3,4,3,2,1]); bunch(i,46,24,[3,4,3,2,1]); bunch(i,31.5,22.5,[3,2,1],2.2)
vleaf(i,18.5,19.5,4.4,1.8,b=3); vleaf(i,45.5,19,4.4,1.3,b=3)
i.save('vineyard')
i=I(); i.solid('sculptor')
MBT=lambda y,xs,t: i.pts([(x,y) for x in xs],t,'MB')
MBT(24,range(28,36),2); MBT(25,range(29,36),0); MBT(26,[30],1); MBT(26,range(31,35),5); MBT(26,[35],1); MBT(27,range(30,35),1); MBT(28,range(31,35),3); MBT(29,range(30,35),3); MBT(30,range(31,35),3)
for y in range(22,33): i.px(36,y,4,'MB'); i.px(37,y,4 if y<29 else 5,'MB'); i.px(35,y,3,'MB') if y>27 else None
MBT(24,[40,41,42],0); MBT(25,[41,42],0); MBT(26,[41,42],3); MBT(27,[41,42],1)
MBT(33,range(36,40),1); MBT(32,[39,40],2); MBT(34,range(33,39),3); MBT(35,range(32,40),0); MBT(36,range(33,39),4); MBT(37,range(34,38),1); MBT(38,range(32,38),4); MBT(33,[33,34,35],3)
i.save('sculptor')
i=I(); i.solid('sailmaker')
# a sailmaker's needle with red thread, its stitches along the seam
for k in range(5): i.line(30+k*4,50-k*2.2,32+k*4,49-k*2.2,2,'LR')
i.tube([(47,5),(41,1.6),(33,4),(29,11),(35,15),(43,12),(47,17),(44,24)],.55,.55,'LR',base=3,ol=True)
i.seg(60.5,15.5,35,41,2,'IR',w1=.4,base=4)
for x,y in [(57,19),(58,18),(56,20)]: i.px(x,y,OL)
i.tube([(57.5,19.5),(52,12),(47,5)],.55,.55,'LR',base=3)
i.save('sailmaker')
