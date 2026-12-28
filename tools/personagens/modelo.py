"""Junta malhas, esqueleto, formas de rosto e movimentos num .glb. uso: modelo.py lista.json [pessoa]"""
import sys,json,struct,io,os
import numpy as np
from PIL import Image
from malha import le,textura,imagem,jpeg
P_=json.load(open('gente.json'))['pessoas']
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
gau=lambda d,s:np.exp(-(d/s)**2)
eixo=lambda y:.158+(.100-.158)*(ss(0,.90,y)*.35+.65*np.clip(y/.90,0,1))
CAB=np.array([0,1.668,.012])
ROSTO_COMPLETO=('daniel','henrique')  # os unicos vistos de perto; o resto so pisca, mexe os olhos e abre a boca
# ------------------------------------------------------------ esqueleto (nomes do humanoide do Godot)
def dedos(f):
    R={}; O=np.array([.715,1.430,-.014]); L=[.070,.080,.074,.058]
    for i,n in enumerate(('Index','Middle','Ring','Little')):
        b=np.array([.094-(.008 if i==3 else 0),.001,.030-.02*i]); a=(1.5-i)*.085; d=np.array([np.cos(a),-.03,np.sin(a)])
        R[n]=[O+f*(b+d*L[i]*k) for k in(0,.46,.76,1.05)]
    R['Thumb']=[O+f*np.array(q) for q in((.022,-.004,.030),(.050,-.009,.053),(.074,-.0115,.068),(.092,-.013,.077))]
    return R
def ossos(p):
    e=.0315*p['rosto']; o=[('Hips',None,(0,.93,-.005)),('Spine','Hips',(0,1.03,-.005)),('Chest','Spine',(0,1.15,-.005)),('UpperChest','Chest',(0,1.28,-.008)),('Neck','UpperChest',(0,1.475,-.014)),('Head','Neck',(0,1.575,0)),
      ('Jaw','Head',(0,1.648,.017)),('LeftEye','Head',(e,1.6715,.0805)),('RightEye','Head',(-e,1.6715,.0805))]
    D=dedos(.90 if p['fem'] else 1.)
    for S,s in(('Left',1),('Right',-1)):
        m=lambda v:(s*v[0],v[1],v[2])
        o+=[(S+'Shoulder','UpperChest',m((.035,1.43,-.012))),(S+'UpperArm',S+'Shoulder',m((.182,1.430,-.014))),(S+'LowerArm',S+'UpperArm',m((.455,1.430,-.014))),(S+'Hand',S+'LowerArm',m((.700,1.430,-.014)))]
        for n,q in D.items():
            pai=S+'Hand'
            for k,t in enumerate(('Metacarpal','Proximal','Distal') if n=='Thumb' else ('Proximal','Intermediate','Distal')): o.append((S+n+t,pai,m(q[k]))); pai=S+n+t
        o+=[(S+'UpperLeg','Hips',m((.101,.90,-.004))),(S+'LowerLeg',S+'UpperLeg',m((float(eixo(.50)),.50,.002))),(S+'Foot',S+'LowerLeg',m((.153,.085,-.018))),(S+'Toes',S+'Foot',m((.170,.030,.085)))]
    return o
class Pesos:
    def __init__(s,n,O): s.i={o[0]:k for k,o in enumerate(O)}; s.w=np.zeros((n,len(O)),np.float32)
    def p(s,o,w): s.w[:,s.i[o]]+=w
    def fim(s):
        k=np.argsort(-s.w,1)[:,:4]; w=np.take_along_axis(s.w,k,1); w/=w.sum(1,keepdims=True); k[w==0]=0; return k.astype(np.uint8),w.astype(np.float32)
def pele_corpo(v,O):
    W=Pesos(len(v),O); x,y,z=v.T; ax=abs(x); resto=np.ones(len(v))
    arm=ss(-.06,.06,ax-.185+np.minimum(y-1.43,0)*.6)*(y>1.10); leg=ss(.935,.80,y)*(1-arm)
    for S,l in(('Left',ss(-.02,.02,x)),('Right',ss(.02,-.02,x))):
        a=arm*l; e=ss(.405,.505,ax); h=ss(.67,.715,ax)*.7; W.p(S+'UpperArm',a*(1-e)); W.p(S+'LowerArm',a*e*(1-h)); W.p(S+'Hand',a*e*h)
        sh=ss(.04,.13,ax)*ss(1.30,1.42,y)*(1-arm)*.7*l; W.p(S+'Shoulder',sh); resto=resto-sh
        g=leg*l; k=ss(.555,.445,y); f=ss(.125,.065,y); t=ss(.070,.105,z)*(y<.09); W.p(S+'UpperLeg',g*(1-k)); W.p(S+'LowerLeg',g*k*(1-f)); W.p(S+'Foot',g*k*f*(1-t)); W.p(S+'Toes',g*k*f*t)
    resto=np.clip(resto-arm-leg,0,1); a,b,c=ss(.96,1.08,y),ss(1.09,1.21,y),ss(1.22,1.34,y); n=ss(1.475,1.54,y)*.5
    W.p('Hips',resto*(1-a)); W.p('Spine',resto*a*(1-b)); W.p('Chest',resto*b*(1-c)); W.p('UpperChest',resto*c*(1-n)); W.p('Neck',resto*c*n); return W.fim()
def pele_mao(v,O,p):
    W=Pesos(len(v),O); D=dedos(.90 if p['fem'] else 1.); f=.9 if p['fem'] else 1.; q=v*[1,1,1]; S='Left'; res=np.ones(len(v)); melhor=None; dist=[];tt=[]
    for n in('Index','Middle','Ring','Little'):
        a,b=D[n][0],D[n][3]; d=(b-a)/np.linalg.norm(b-a); t=(q-a)@d; dist.append(np.linalg.norm(q-a-t[:,None]*d,axis=1)); tt.append(t)
    b=np.argmin(dist,0)
    A,B,C_,E=D['Thumb']; d=(E-A)/np.linalg.norm(E-A); t=(q-A)@d; r=np.linalg.norm(q-A-np.clip(t,0,1)[:,None]*d,axis=1)
    th=ss(.024*f,.014*f,r)*ss(-.004,.016,t)*(q[:,2]>-.014+f*.022); u1,u2=np.dot(B-A,d),np.dot(C_-A,d); k1,k2=ss(u1-.006,u1+.006,t),ss(u2-.005,u2+.005,t)
    solto=np.maximum(th,(t>.030*f)*(r<.020*f)*(q[:,2]>-.014+f*.047)*1.)
    for n,k in(('Metacarpal',solto*(1-k1)),('Proximal',solto*k1*(1-k2)),('Distal',solto*k1*k2)): W.p(S+'Thumb'+n,k)
    res=1-solto
    for i,n in enumerate(('Index','Middle','Ring','Little')):
        t=tt[i]; w=(b==i)*ss(-.007,.008,t)*res; a=D[n][0]; j1,j2=np.linalg.norm(D[n][1]-a),np.linalg.norm(D[n][2]-a); k1,k2=ss(j1-.006,j1+.006,t),ss(j2-.005,j2+.005,t)
        W.p(S+n+'Proximal',w*(1-k1)); W.p(S+n+'Intermediate',w*k1*(1-k2)); W.p(S+n+'Distal',w*k1*k2)
        res=res-w
    pul=ss(.680,.715,q[:,0]); W.p(S+'Hand',res*pul); W.p(S+'LowerArm',res*(1-pul)); return W.fim()
def oca(q):
    c,r=np.array([0,-.0615,.058]),np.array([.0235,.0150,.0245]); a=np.linalg.norm((q-c)/r,axis=1); return a*(a-1)/np.maximum(np.linalg.norm((q-c)/r**2,axis=1),1e-5)
def pele_cabeca(v,O,mat,p):
    W=Pesos(len(v),O); q=(v-CAB)/[p['feicao']['boca'],1,1]; x,y,z=q.T; ax=abs(x); cab=mat==6
    yy=v[:,1]+2.5*np.maximum(v[:,2]-.05,0); h=np.where(cab,1.,ss(1.525,1.595,yy)); pe=(1-h)*ss(1.49,1.445,v[:,1])
    J=np.array([-.020,.005]); fi=np.degrees(np.arctan2(y-J[0],z-J[1])); meio=np.degrees(np.arctan2(-.0600-ax**2*1.2-J[0],np.maximum(z,.03)-J[1]))
    larg=5+15*np.clip((ax-.0195)/.030,0,1); lado=ss(larg,-larg,fi-meio); baixo=y<-.0600-ax**2*1.2; dy=abs(y+.0600+ax**2*1.2)
    k=.5*np.clip(ax/.0205,0,1)**2.2*gau(dy,.016); boca=np.where(baixo,1-k,k)            # abre em arco: os cantos ficam no meio do caminho
    w=np.where((ax<.0205)&(z>.045),boca,lado); w=np.where(oca(q)<.0004,baixo*1.,w)
    w*=ss(-102,-66,fi)*ss(-.004,.028,z)*(~cab)*h
    W.p('UpperChest',pe); W.p('Neck',1-h-pe); W.p('Jaw',w); W.p('Head',h-w); return W.fim()
# ------------------------------------------------------------ formas de rosto
def formas(v,mat,p):
    E=p['feicao']; q=(v-CAB)/[E['boca'],1,1]; x,y,z=q.T; L=p['rosto']/E['boca']; ax=abs(x); sx=np.sign(x); lx=ax/L; inc=.0012+E['olhoInc']*.001; vivo=(mat!=6)&~((oca(q)<.0010)); fr=ss(.030,.055,z)*vivo; F={}
    def add(n,dx=0,dy=0,dz=0,w=1.):
        d=np.stack(np.broadcast_arrays(dx*w,dy*w,dz*w),1).astype(np.float32); F[n]=np.where(abs(d)<1e-6,0,d)
    # olhos
    for lado,s in(('esquerdo',1),('direito',-1)):
        e=np.stack([lx-.0315,y-.0035,z-.0685],1); u=np.clip(e[:,0]/.0150,-1,1); al=(.0058-.0012*p['idade']+.0012*p['fem'])*E['olho']; ba=(.0036+.0006*p['fem'])*(.5+.5*E['olho'])
        ro=np.sqrt(np.maximum(.0147**2-e[:,0]**2,.007**2)); tu=np.arcsin(np.clip((inc*u+al*(1-u*u))/ro,-1,1)); tl=np.arcsin(np.clip((inc*u-ba*(1-u*u))/ro,-1,1)); te=np.arctan2(e[:,1],e[:,2]); m=(tu+tl)/2
        rad=np.linalg.norm(e,axis=1); g=ss(.0235,.0170,rad)*(abs(e[:,0])<.0150)*(x*s>0)*(e[:,2]>0)*(mat!=6); cima=te>m
        wu=(1-ss(0,1.05,te-tu))*cima; wl=(1-ss(0,.80,tl-te))*~cima; alvo=tl+(tu-tl)*.18
        def gira(dt):
            r=np.hypot(e[:,1],e[:,2])+.0004*(abs(dt)>1e-3); return r*np.sin(te+dt)-e[:,1],r*np.cos(te+dt)-e[:,2]
        a,b=gira(((alvo-tu)*wu+(alvo-tl)*wl)*g); add('piscar_'+lado,0,a,b)
        a,b=gira((.30*wu-.10*wl)*g); add('arregalar_'+lado,0,a,b)
    # sobrancelhas
    sb=gau(y-.024,.013)*ss(.060,.045,lx)*fr; add('sobrancelha_sobe',0,.0060,0,sb); add('sobrancelha_franze',-sx*.0028*gau(lx-.018,.016),-.0042*gau(lx-.016,.018),.0008,sb)
    add('sobrancelha_preocupada',0,.0060*gau(lx-.014,.013)-.0015*gau(lx-.045,.014),0,sb)
    # boca
    my=y+.0600+ax**2*1.2; up=my>0; boca=gau(np.maximum(ax-.018,0),.016)*gau(np.maximum(abs(my)-.006,0),.013)*fr; canto=gau(np.hypot(ax-.0225,(y+.0605)),.016)*fr; lab=gau(np.maximum(ax-.010,0),.011)*fr
    add('sorriso',sx*(.0062*canto+.0015*gau(np.hypot(ax-.043,y+.028),.018)*fr),.0058*canto+.0034*gau(np.hypot(ax-.043,y+.028),.018)*fr,-.0030*canto+.0018*gau(np.hypot(ax-.043,y+.028),.018)*fr)
    add('triste',sx*.0008*canto,-.0060*canto,-.0010*canto)
    add('labios_bico',-x*.38,(.0008*np.where(up,1,-1)),.0070*gau(ax,.020),boca); add('labios_esticados',sx*.0052*canto,0,-.0030*canto)
    add('labio_superior_sobe',0,.0050,.0006,lab*up*gau(np.maximum(my-.004,0),.011)); add('labio_inferior_desce',0,-.0050,.0004,lab*~up*gau(np.maximum(-my-.005,0),.012))
    add('labios_apertados',0,np.where(up,-.0011,.0011),-.0012,boca); add('labio_inferior_dentro',0,.0024,-.0046,lab*~up*gau(np.maximum(-my-.003,0),.008))
    # bochechas
    c=gau(np.hypot(ax-.046,(y+.050)*1.05),.021)*ss(.005,.030,z)*vivo; add('bochechas_cheias',sx*.0088,0,.0062,c); add('bochechas_fundas',-sx*.0050,0,-.0030,c)
    add('bochechas_sobem',sx*.0010,.0050,.0022,gau(np.hypot(ax-.040,y+.022),.017)*fr)
    return F
def olhos(p):
    r=.0136; n,m=20,28; a=np.linspace(0,np.pi,n+1); b=np.linspace(0,2*np.pi,m,endpoint=False); v=[];f=[]
    for i in a:
        for k in b: v.append((np.sin(i)*np.cos(k),np.sin(i)*np.sin(k),np.cos(i)))
    for i in range(n):
        for k in range(m): A,B,C,D=i*m+k,i*m+(k+1)%m,(i+1)*m+k,(i+1)*m+(k+1)%m; f+=[(A,C,B),(B,C,D)]
    v=np.array(v); f=np.array(f); a,b,c=v[f[:,0]],v[f[:,1]],v[f[:,2]]; ok=np.linalg.norm(np.cross(b-a,c-a),axis=1)>1e-6; f=f[ok]
    if (np.cross(b-a,c-a)*a).sum()<0: f=f[:,::-1]
    uv=np.stack([.5+v[:,0]*.48,.5-v[:,1]*.48],1); N=256; g=(np.mgrid[0:N,0:N]+.5)/N; X=(g[1]-.5)/.48*r; Y=-(g[0]-.5)/.48*r; R=np.hypot(X,Y); an=np.arctan2(Y,X)
    rng=np.random.default_rng(3); raio=np.interp((an+np.pi)/(2*np.pi)*90,np.arange(91),rng.uniform(.65,1.25,91)); iris=np.array(p['olho'])[None,None]*raio[...,None]*1.25
    c=np.ones((N,N,3))*[.72,.69,.66]; c=c*(1-.25*ss(.007,.0125,R)[...,None]*[.2,1,1]); k=ss(.0066,.0058,R)[...,None]; c=c*(1-k)+iris*k; c*=1-.5*(gau(R-.0062,.0006))[...,None]; k=ss(.0031,.0025,R)[...,None]; c=c*(1-k)+.012*k
    k=ss(.0013,.0007,np.hypot(X-.0022,Y-.0026))[...,None]; c=c*(1-k)+.95*k
    b_=io.BytesIO(); Image.fromarray((np.clip(c,0,1)**(1/2.2)*255).astype(np.uint8)).save(b_,'JPEG',quality=93,subsampling=0); e=.0315*p['rosto']; cen=np.array([e,1.6715,.0805])
    V=np.concatenate([v*r+cen,v*r+cen*[-1,1,1]]).astype('<f4'); return V,np.concatenate([v,v]).astype('<f4'),np.concatenate([uv,uv]).astype('<f4'),np.concatenate([f,f+len(v)]),b_.getvalue(),len(v)
# ------------------------------------------------------------ movimentos
def qe(x=0,y=0,z=0):
    x,y,z=np.radians([x,y,z])/2; cx,sx,cy,sy,cz,sz=np.cos(x),np.sin(x),np.cos(y),np.sin(y),np.cos(z),np.sin(z)
    return np.array([sx*cy*cz+cx*sy*sz,cx*sy*cz-sx*cy*sz,cx*cy*sz+sx*sy*cz,cx*cy*cz-sx*sy*sz])   # Ry*Rx*Rz
def mul(a,b): x,y,z,w=a; X,Y,Z,W=b; return np.array([w*X+x*W+y*Z-z*Y,w*Y-x*Z+y*W+z*X,w*Z+x*Y-y*X+z*W,w*W-x*X-y*Y-z*Z])
def movimentos():
    from math import sin,cos,pi,tau
    pulso=lambda t,c,l:float(np.exp(-((t-c)/l)**2)); liga=lambda t,a,b,c,d:float(ss(a,b,t)*(1-ss(c,d,t)))
    D=('Index','Middle','Ring','Little')
    def mao(P,S,c,th=None):
        for i,n in enumerate(D):
            k=c[i] if hasattr(c,'__len__') else c
            P[S+n+'Proximal']=dict(z=-k*.9); P[S+n+'Intermediate']=dict(z=-k); P[S+n+'Distal']=dict(z=-k*.6)
        th=(np.mean(c) if th is None else th); P[S+'ThumbMetacarpal']=dict(y=th*.35,z=-th*.2); P[S+'ThumbProximal']=dict(y=th*.4); P[S+'ThumbDistal']=dict(y=th*.5)
    def braco(P,S,frente=0,abre=12,cot=14,torce=0,mz=0,my=0,mx=12): P[S+'Shoulder']=dict(z=-4); P[S+'UpperArm']=dict(frente=frente,abre=abre,torce=torce); P[S+'LowerArm']=dict(y=-cot); P[S+'Hand']=dict(x=mx,y=my,z=mz)
    def base(t,T,sent=False):
        P={}; r=sin(tau*t/T*round(T/3.6)); P['Spine']=dict(x=.6*r); P['Chest']=dict(x=-1.0*r); P['UpperChest']=dict(x=-.8*r); P['Head']=dict(x=.9*r)
        for S in('Left','Right'): braco(P,S); mao(P,S,18)
        P['m']={}
        for c in(T*.3,T*.82):
            k=pulso(t,c,.09)
            for l in('esquerdo','direito'): P['m']['piscar_'+l]=max(P['m'].get('piscar_'+l,0),k)
        if sent:
            P['_y']=-.395
            for S in('Left','Right'): P[S+'UpperLeg']=dict(x=-86,y=(5 if S=='Left' else 5)); P[S+'LowerLeg']=dict(x=84); P[S+'Foot']=dict(x=2); braco(P,S,frente=10,abre=9,cot=50,mx=72); mao(P,S,14)
        return P
    M={}
    def parado(t): return base(t,7.2)
    def sentado(t): return base(t,7.2,True)
    def andar(t):
        T=1.1; f=tau*t/T; P=base(t,T); P['m']={}
        for S,k in(('Left',0),('Right',pi)):
            s=sin(f+k); P[S+'UpperLeg']=dict(x=-24*s-3); P[S+'LowerLeg']=dict(x=8+44*max(0,cos(f+k))**1.5); P[S+'Foot']=dict(x=-6*s-3); P[S+'Toes']=dict(x=-14*max(0,-s)); braco(P,S,frente=-22*s+2,abre=10,cot=13-8*s); mao(P,S,24)
        P['_y']=-.022+.016*cos(2*f); P['Hips']=dict(y=-5*sin(f)); P['UpperChest']=dict(y=9*sin(f)); P['Spine']=dict(x=2); P['Chest']={}; P['Head']=dict(y=-4*sin(f),x=1); return P
    def virar(t):
        P=base(t,6.); a=62*(liga(t,.8,2.8,4.2,5.4)); P['Neck']=dict(y=a*.42); P['Head']=dict(y=a*.58,x=-2*a/62); P['UpperChest']=dict(y=a*.14); o=24*liga(t,.35,.6,1.4,2.4); P['LeftEye']=dict(y=o); P['RightEye']=dict(y=o); return P
    def digitar(t):
        P=base(t,4.,True)
        for S,k in(('Left',0.),('Right',1.7)):
            braco(P,S,frente=16,abre=4,cot=74,torce=14,mx=72); mao(P,S,[22+11*max(0,sin(tau*t/4*(9+i*2)+k+i*1.9))*(1 if t<3.2 else 0) for i in range(4)],16)
        P['Head']=dict(x=9+1.2*sin(tau*t/2)); return P
    def telefone(t):
        P=base(t,7.2,True); braco(P,'Right',frente=74,abre=0,cot=144,torce=10,mx=20,mz=0); mao(P,'Right',[58,60,62,64],26); P['Head']=dict(z=-9,x=4,y=3*sin(tau*t/7.2)); P['Neck']=dict(z=-4); return P
    def pegar(t):
        P=base(t,4.8); a=liga(t,.4,1.7,2.3,3.6); g=liga(t,1.7,2.0,4.0,4.6); braco(P,'Right',frente=58*a,abre=12-6*a,cot=14+16*a+44*liga(t,2.3,3.2,3.7,4.7),mz=-6*a,mx=12+45*a); mao(P,'Right',18-8*a+38*g,18+22*g); P['Spine']=dict(x=12*a); P['Chest']=dict(x=8*a); P['Head']=dict(x=14*a); return P
    def bater(t):
        P=base(t,2.4); b=max(0,sin(tau*t/2.4*4))**3*(1 if t<1.8 else 0); braco(P,'Right',frente=46,abre=16,cot=104-38*b,mx=30); mao(P,'Right',72,40); braco(P,'Left',frente=52,abre=22,cot=84,mx=82,mz=0); mao(P,'Left',4,2); P['Head']=dict(x=-3); P['m'].update(sobrancelha_preocupada=.9,arregalar_esquerdo=.6,arregalar_direito=.6); P['Jaw']=dict(x=5+5*b); return P
    def falar(t):
        P=base(t,4.); ab=lambda c,l=.09:pulso(t,c,l); j=sum(k*ab(c) for c,k in((.35,9),(.75,5),(1.1,11),(1.7,7),(2.05,10),(2.6,4),(2.95,9),(3.3,6))); P['Jaw']=dict(x=j)
        P['m'].update(labios_apertados=max(ab(.55,.05),ab(1.9,.05),ab(3.12,.05)),labios_bico=.75*max(ab(.75),ab(2.6)),labios_esticados=.7*max(ab(1.7),ab(3.3)),labio_inferior_dentro=max(ab(1.4,.06),ab(2.33,.06)),labio_superior_sobe=.35*max(ab(1.1),ab(2.05)),labio_inferior_desce=.5*max(ab(1.1),ab(2.05),ab(.35)),sobrancelha_sobe=.5*pulso(t,1.1,.3))
        P['Head']=dict(x=2*sin(tau*t/2),y=3*sin(tau*t/4)); return P
    def teste(t):
        P=base(t,24.); P['m']={}; L=lambda i:liga(t,i*1.5,i*1.5+.45,i*1.5+1.0,i*1.5+1.45)
        P['Head']=dict(y=45*L(0)-45*L(1),x=0); P['Neck']=dict(x=18*L(2)); 
        for S in('Left','Right'): braco(P,S,frente=80*L(3),abre=12+70*L(4),cot=14+100*L(5),mz=45*L(6),torce=0); mao(P,S,10+70*L(7),10+30*L(7)); P[S+'UpperLeg']=dict(x=-70*L(8)*(S=='Left')); P[S+'LowerLeg']=dict(x=80*L(8)*(S=='Left'))
        P['LeftEye']=P['RightEye']=dict(y=22*L(9)*(1 if t<14.25 else -1)); P['Jaw']=dict(x=18*L(10),y=0); P['m']=dict(piscar_esquerdo=L(11),piscar_direito=L(11),bochechas_cheias=L(12),sorriso=L(13),labios_bico=L(14),triste=L(15)); return P
    for n,f,T in(('parado-loop',parado,7.2),('sentado-loop',sentado,7.2),('andar-loop',andar,1.1),('virar_cabeca',virar,6.),('digitar-loop',digitar,4.),('telefone-loop',telefone,7.2),('pegar',pegar,4.8),('bater_no_vidro-loop',bater,2.4),('falar-loop',falar,4.),('teste_movimentos',teste,24.)): M[n]=(f,T)
    return M
def rot(o,d):
    dir_=o.startswith('Right')
    if 'frente' in d or 'abre' in d or 'torce' in d:
        a=mul(qe(x=-d.get('frente',0)),mul(qe(z=-(90-d.get('abre',0))+4),qe(x=d.get('torce',0)))); 
    else: a=qe(d.get('x',0)+.06,d.get('y',0),d.get('z',0))   # .06 grau: o Godot joga fora osso igual ao repouso e a pose anterior grudava
    espelha=dir_ and not any(k in o for k in('Eye','UpperLeg','LowerLeg','Foot','Toes'))
    return a*[1,-1,-1,1] if espelha else a
MOV=movimentos()
# ------------------------------------------------------------ glb
def glb(dest,nome,p,cab=None,corpo=None,mao=None,anima=True,acess=None):
    O=ossos(p); idx={o[0]:i for i,o in enumerate(O)}; B=bytearray(); G=dict(asset=dict(version='2.0',generator='nightshift personagens'),scene=0,scenes=[dict(nodes=[0])],nodes=[dict(name=nome,children=[])],meshes=[],materials=[],textures=[],images=[],samplers=[dict(magFilter=9729,minFilter=9987)],accessors=[],bufferViews=[],skins=[])
    def acc(a,t,c,alvo=None,lim=False):
        while len(B)%4:B.append(0)
        d=a.tobytes(); G['bufferViews'].append(dict(buffer=0,byteOffset=len(B),byteLength=len(d),**({'target':alvo} if alvo else {}))); B.extend(d)
        G['accessors'].append(dict(bufferView=len(G['bufferViews'])-1,componentType=c,count=a.size//dict(SCALAR=1,VEC2=2,VEC3=3,VEC4=4,MAT4=16)[t],type=t,**(dict(min=np.atleast_1d(a.min(0)).tolist(),max=np.atleast_1d(a.max(0)).tolist()) if lim else {}))); return len(G['accessors'])-1
    for o,pai,pos in O:
        G['nodes'].append(dict(name=o,translation=[float(k) for k in (np.array(pos)-(np.array(O[idx[pai]][2]) if pai else 0))])); G['nodes'][1+idx[pai] if pai else 0].setdefault('children',[]).append(len(G['nodes'])-1)
    ib=np.tile(np.eye(4,dtype='<f4'),(len(O),1,1)); ib[:,3,:3]=-np.array([o[2] for o in O]); G['skins'].append(dict(name='Esqueleto',joints=list(range(1,len(O)+1)),skeleton=1,inverseBindMatrices=acc(ib,'MAT4',5126)))
    def malha(no,v,n,uv,f,jpg,js,ws,rug,F=None):
        n=n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9); A=dict(POSITION=acc(v.astype('<f4'),'VEC3',5126,34962,True),NORMAL=acc(n.astype('<f4'),'VEC3',5126,34962),TEXCOORD_0=acc(uv.astype('<f4'),'VEC2',5126,34962),JOINTS_0=acc(js,'VEC4',5121,34962),WEIGHTS_0=acc(ws,'VEC4',5126,34962))
        i=acc(f.astype('<u2').ravel(),'SCALAR',5123,34963); assert len(v)<65536
        while len(B)%4:B.append(0)
        G['bufferViews'].append(dict(buffer=0,byteOffset=len(B),byteLength=len(jpg))); B.extend(jpg); k=len(G['images']); G['images'].append(dict(name=no,mimeType='image/jpeg',bufferView=len(G['bufferViews'])-1)); G['textures'].append(dict(source=k,sampler=0)); G['materials'].append(dict(name=no,pbrMetallicRoughness=dict(baseColorTexture=dict(index=k),metallicFactor=0,roughnessFactor=rug)))
        pr=dict(attributes=A,indices=i,material=k); me=dict(name=no,primitives=[pr])
        if F: pr['targets']=[dict(POSITION=acc(d.astype('<f4'),'VEC3',5126,34962,True)) for d in F.values()]; me['extras']=dict(targetNames=list(F)); me['weights']=[0.]*len(F)
        G['meshes'].append(me); G['nodes'].append(dict(name=no,mesh=len(G['meshes'])-1,skin=0)); G['nodes'][0]['children'].append(len(G['nodes'])-1); return len(G['nodes'])-1
    F=None
    if cab:
        v,n,uv,f,m=le(cab['nome']); m=m[:,0]; F=formas(v,m,p); F=F if nome.lower() in ROSTO_COMPLETO else {k:d for k,d in F.items() if k.startswith('piscar')}; noc=malha('Cabeca',v,n,uv,f[:,::-1],textura(cab),*pele_cabeca(v,O,m,p),.62,F)
        v,n,uv,f,j,k=olhos(p); js=np.zeros((len(v),4),np.uint8); js[:k,0]=idx['LeftEye']; js[k:,0]=idx['RightEye']; ws=np.zeros((len(v),4),np.float32); ws[:,0]=1; malha('Olhos',v,n,uv,f,j,js,ws,.18)
    if acess:
        v,n,uv,f,m=le(acess['nome']); js=np.zeros((len(v),4),np.uint8); js[:,0]=idx['Head']; ws=np.zeros((len(v),4),np.float32); ws[:,0]=1; malha('Acessorios',v,n,uv,f[:,::-1],textura(acess),js,ws,.35)
    if corpo: v,n,uv,f,m=le(corpo['nome']); malha('Corpo',v,n,uv,f[:,::-1],textura(corpo),*pele_corpo(v,O),.85)
    if mao:
        v,n,uv,f,m=le(mao['nome']); f=f[:,::-1]; j,w=pele_mao(v,O,p); troca=np.array([idx[o[0].replace('Left','Right')] for o in O],np.uint8)
        im,tat=imagem(mao)      # tatuagem so no braco esquerdo
        malha('Maos',np.concatenate([v,v*[-1,1,1]]),np.concatenate([n,n*[-1,1,1]]),np.concatenate([uv,uv]) if not tat else np.concatenate([uv*[.5,1],uv*[.5,1]+[.5,0]]),np.concatenate([f,f[:,::-1]+len(v)]),jpeg(np.hstack([imagem(mao,True)[0],im]) if tat else im),np.concatenate([j,troca[j]]),np.concatenate([w,w]),.62)
    if anima:
        G['animations']=[]
        for nm,(fn,T) in MOV.items():
            fps=15 if T<20 else 10; K=int(round(T*fps)); ts=np.linspace(0,T,K+1); Ps=[fn(float(t)) for t in ts]
            if 'loop' in nm: Ps[-1]=Ps[0]
            t_=acc(ts.astype('<f4'),'SCALAR',5126,None,True); S=[];C=[]
            def canal(no,path,a,t): S.append(dict(input=t_,output=acc(a.astype('<f4'),t,5126),interpolation='LINEAR')); C.append(dict(sampler=len(S)-1,target=dict(node=no,path=path)))
            for o,_,pos in O:
                Q=np.array([rot(o,P.get(o,{})) for P in Ps])
                for i in range(1,len(Q)):
                    if Q[i]@Q[i-1]<0: Q[i]*=-1
                canal(1+idx[o],'rotation',Q,'VEC4')
            canal(1,'translation',np.array([[0,.9303+P.get('_y',0),-.005] for P in Ps]),'VEC3')
            if F: canal(noc,'weights',np.array([[max(P['m'].get(k,0),.0005) for k in F] for P in Ps]).ravel(),'SCALAR')
            
            G['animations'].append(dict(name=nm,samplers=S,channels=C))
    while len(B)%4:B.append(0)
    G['buffers']=[dict(byteLength=len(B))]; J=json.dumps(G,separators=(',',':')).encode(); J+=b' '*(-len(J)%4); os.makedirs(os.path.dirname(dest),exist_ok=True)
    open(dest,'wb').write(struct.pack('<III',0x46546C67,2,28+len(J)+len(B))+struct.pack('<II',len(J),0x4E4F534A)+J+struct.pack('<II',len(B),0x4E4942)+B); print(dest,len(B)//1024,'KB',flush=True)
if __name__=='__main__':
    D={j['nome']:j for j in json.load(open(sys.argv[1]))}; so=sys.argv[2:]
    for n,j in D.items():
        q=j['pessoa']; p=P_[q]
        if so and n.split('_')[-1] not in so: continue
        if n.startswith('cabeca_'): glb(f'modelos/completos/{q}.glb',q.capitalize(),p,j,D['corpo_'+q],D['mao_'+q],acess=D.get('acess_'+q)); glb(f'modelos/cabecas/{q}.glb',q.capitalize(),p,j,anima=False,acess=D.get('acess_'+q))
        elif j['modo']=='corpo' and not n.startswith('corpo_'): glb(f'modelos/corpos_sem_cabeca/{n}.glb',n,p,None,j,D.get('mao_'+n,D['mao_'+q]),anima=False)
