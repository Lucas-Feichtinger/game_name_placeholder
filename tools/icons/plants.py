from kit import *
def vleaf(i,x,y,r,ang,ramp='LG',b=3):
    th=np.arctan2(Y-y,X-x)-ang; d=np.hypot(X-x,Y-y); R=r*(.66+.34*np.abs(np.cos(2.5*th))**.8)*(1-.25*(np.cos(th)<-.8))
    m=d<=R; v=np.abs(np.sin(2.5*th))<.2
    i.put(m,ramp,b-((X-x)/r*.7+(Y-y)/r*.9)*1.1-((np.abs(np.cos(2.5*th))>.96)&(d>1)&(d<r*.8))*1.0); return m
def bunch(i,x,y,rows,r=2.35,ramp='GP'):
    P=[]
    for k,n in enumerate(rows):
        for j in range(n): P.append((x+(j-(n-1)/2)*r*1.75+(k%2)*.2,y+k*r*1.5))
    for (a,b) in P: i.ell(a,b,r,r,ramp,base=2.5,k=1.6); i.px(a-.9,b-1,5,ramp)
def mulberry(i,cx,cy,r,ang,ramp='LG',b=3.2):
    c,s=math.cos(ang),math.sin(ang); u=((X-cx)*c+(Y-cy)*s)/r; v=(-(X-cx)*s+(Y-cy)*c)/r      # u: stem (-1) to tip (+1)
    w=np.interp(u,[-1.02,-.97,-.82,-.5,-.1,.35,.75,1.0],[0,.42,.7,.8,.74,.52,.22,0]); teeth=.055*(np.abs(((u*6.5)%1)-.5)*2); m=(abs(v)<=w+teeth-.03)&(abs(u)<=1)&~((u<-.82)&(abs(v)<.14*(-.82-u)/.18))
    side=(v*(1 if -s*.6+c*.8>0 else -1))<0
    t=b+np.where(side,.55,-.45)-((X-cx)/r*.3+(Y-cy)/r*.4)
    vein=abs(v)<.035*(32/r); k=((u+.0-abs(v)*.75)*3.4)%1; lat=(k<.13)&(abs(v)<w*.86)&(u<.8)
    i.put(m,ramp,np.where(vein,5,np.where(lat,t+1.1,t))); return m
