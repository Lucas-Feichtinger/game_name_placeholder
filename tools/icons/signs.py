from kit import *
G=IX
i=I(); i.solid('_sel',gloss={G['GD']:(30,1)}); i.save('sign_select')
i=I(); i.solid('_dem2',gloss={G['IR']:(22,1.2)}); 
for x,y,t in((8,40,4),(12,36,3),(24,38,4),(30,41,3),(4,46,3),(39,45,4),(50,47,3)): i.px(x,y,t,'LS')
i.save('sign_demolish')
i=I(); i.solid('_mov',gloss={G['GD']:(30,1)}); i.save('sign_move')
i=I(); i.solid('_upg',gloss={G['GD']:(30,1)}); i.save('sign_upgrade')
i=I(); i.solid('_cpy'); i.save('sign_copy')
i=I(); i.solid('_bld',gloss={G['IR']:(24,1),G['BZ']:(20,1)}); i.save('sign_build')
i=I(); i.solid('_helm',gloss={G['BZ']:(16,1.7),G['GD']:(20,1)}); i.save('sign_soldiers')
i=I(); i.solid('_prod',gloss={G['GD']:(20,1.2)})
for x,h,r in((15,12,'TC'),(24,20,'SL'),(33,27,'LG'),(42,16,'FB')):          # what is made, what is used
    i.put((X>=x)&(X<=x+6)&(Y<=49)&(Y>49-h),r,np.where(X<x+2,4,np.where(X<x+5,3,2))-(1 if r=='LG' else 0)*0)
for x in range(12,52): i.px(x,50,0,'BP')
for y in range(18,51): i.px(12,y,0,'BP')
i.save('sign_production')
i=I(); i.solid('_stor',gloss={G['TC']:(20,1.1),G['BP']:(18,1.6)}); i.save('sign_storage')
i=I(); i.solid('_trade',gloss={G['GD']:(30,1),G['TC']:(20,1.1)}); i.save('sign_trade')
i=I(); i.solid('_warn',line=4,gloss={G['RF']:(40,1),G['GD']:(24,1)}); i.save('warn')
i=I(); i.solid('_up',line=4,gloss={G['GN']:(40,1),G['GD']:(24,1)}); i.save('up')
i=I(); i.solid('_badge',line=4,gloss={G['BZ']:(22,1.2)}); i.save('badge')
