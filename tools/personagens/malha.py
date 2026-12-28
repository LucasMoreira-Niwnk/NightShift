"""malha.py rede|texel|glb lista.json [i/n]"""
import sys,json,struct,io,os
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
T='m/'
def rede(j):
    m=json.load(open(T+j['nome']+'.json')); g=np.fromfile(T+j['nome']+'.grade',np.int8).reshape(m['n'])
    ar=g>0; l,_=nd.label(ar); ar=l==l[0,0,0]; dentro=~ar; del l       # bolsa de ar fechada vira macico
    g=np.where(dentro,np.minimum(g,-1),g).astype(np.float32)
    # surface nets: um vertice por cubo que cruza a superficie
    c=np.zeros(tuple(s-1 for s in dentro.shape),np.uint8)
    for k in range(8):
        a,b,d=k>>2&1,k>>1&1,k&1; c+=dentro[a:dentro.shape[0]-1+a,b:dentro.shape[1]-1+b,d:dentro.shape[2]-1+d]
    z,y,x=np.nonzero((c>0)&(c<8)); id=np.full(c.shape,-1,np.int32); id[z,y,x]=np.arange(len(z))
    s=np.zeros((len(z),3),np.float32); q=np.zeros(len(z),np.float32); C=[(a,b,d) for a in(0,1) for b in(0,1) for d in(0,1)]
    for p in C:
        for e in range(3):
            if p[e]: continue
            r=list(p); r[e]=1; A=g[z+p[0],y+p[1],x+p[2]]; B=g[z+r[0],y+r[1],x+r[2]]; w=(A<0)!=(B<0); t=np.where(w,A/np.where(w,A-B,1),0)
            v=np.tile(np.array(p,np.float32),(len(z),1)); v[:,e]+=t; s+=v*w[:,None]; q+=w
    v=np.stack([z,y,x],1)+s/q[:,None]; v=v[:,::-1]*m['h']+np.array(m['o']); F=[]
    for e in range(3):
        o=[i for i in range(3) if i!=e]; S=[slice(1,-1)]*3; S[e]=slice(0,-1); S2=list(S); S2[e]=slice(1,None)
        A=dentro[tuple(S)]; B=dentro[tuple(S2)]; w=np.nonzero(A!=B); P=[w[i]+(0 if i==e else 1) for i in range(3)]
        def at(u,k):
            R=list(P); R[o[0]]=P[o[0]]-u; R[o[1]]=P[o[1]]-k; return id[R[0],R[1],R[2]]
        Q=np.stack([at(1,1),at(1,0),at(0,0),at(0,1)],1); vira=A[w]
        if e==1: vira=~vira
        Q[vira]=Q[vira][:,::-1]; F+=[Q[:,[0,1,2]],Q[:,[0,2,3]]]
    f=np.concatenate(F); assert f.min()>=0
    n,co=connected_components(coo_matrix((np.ones(len(f)),(f[:,0],f[:,1])),(len(v),len(v)))+coo_matrix((np.ones(len(f)),(f[:,1],f[:,2])),(len(v),len(v))),False)
    tam=np.bincount(co); f=f[tam[co[f[:,0]]]>=60]
    # volume positivo = faces pra fora
    a,b,d=v[f[:,0]],v[f[:,1]],v[f[:,2]]; vol=(np.cross(a,b)*d).sum()/6
    if vol<0: f=f[:,::-1]
    # Godot: frente no sentido horario
    v.astype(np.float32).tofile(T+j['nome']+'.v'); f[:,::-1].astype(np.int32).tofile(T+j['nome']+'.i')
    os.remove(T+j['nome']+'.grade'); print(j['nome'],len(v),len(f),'pecas',(tam>=60).sum(),'volume L %.2f'%(abs(vol)*1000),flush=True)
def le(n):
    b=open(T+n+'.m','rb').read(); a,i=struct.unpack('<II',b[:8]); o=8; r=[]
    for c,k,t in((a,3,'<f4'),(a,3,'<f4'),(a,2,'<f4'),(i//3,3,'<i4'),(a,1,'<i4')): r.append(np.frombuffer(b,t,c*k,o).reshape(c,k)); o+=c*k*4
    return r
def lado(j): return dict(cabeca=1024,corpo=2048,mao=1024 if j['roupa']=='colete' else 512,acess=512)[j['modo']]
def texel(j):
    v,n,uv,f,_=le(j['nome']); N=lado(j); P=uv[f]*N-.5; lo=np.floor(P.min(1)).astype(int)-1; hi=np.ceil(P.max(1)).astype(int)+1; w=hi-lo+1; k=w[:,0]*w[:,1]
    pos=np.zeros((N,N,3),np.float32); peso=np.full((N,N),-9.,np.float32); passo=np.cumsum(k)//4000000
    for g in range(passo[-1]+1):
        I=np.nonzero(passo==g)[0]
        if not len(I): continue
        t=np.repeat(I,k[I]); c=np.arange(len(t))-np.repeat(np.cumsum(k[I])-k[I],k[I]); x=lo[t,0]+c%w[t,0]; y=lo[t,1]+c//w[t,0]
        a,b,d=P[t,0],P[t,1],P[t,2]; D=(b[:,0]-a[:,0])*(d[:,1]-a[:,1])-(d[:,0]-a[:,0])*(b[:,1]-a[:,1]); D=np.where(abs(D)<1e-9,1e-9,D)
        l1=((x-a[:,0])*(d[:,1]-a[:,1])-(d[:,0]-a[:,0])*(y-a[:,1]))/D; l2=((b[:,0]-a[:,0])*(y-a[:,1])-(x-a[:,0])*(b[:,1]-a[:,1]))/D
        L=np.stack([1-l1-l2,l1,l2],1); m=L.min(1); ok=(m>-.35)&(x>=0)&(y>=0)&(x<N)&(y<N); t,x,y,L,m=t[ok],x[ok],y[ok],L[ok],m[ok]
        o=np.argsort(m,kind='stable'); t,x,y,L,m=t[o],x[o],y[o],L[o],np.minimum(m[o],0); ok=m>=peso[y,x]; t,x,y,L,m=t[ok],x[ok],y[ok],L[ok],m[ok]
        L=np.clip(L,0,1); L/=L.sum(1,keepdims=True); pos[y,x]=(v[f[t]]*L[:,:,None]).sum(1); peso[y,x]=m
    ok=peso>-9; e=np.zeros((ok.sum(),12),np.float32); e[:,:3]=pos[ok]; e.tofile(T+j['nome']+'.t'); np.save(T+j['nome']+'_ok.npy',ok); print(j['nome'],'uso %.0f%%'%(ok.mean()*100),flush=True)
def imagem(j,tinta=False):
    ok=np.load(T+j['nome']+'_ok.npy'); c=np.fromfile(T+j['nome']+'.c',np.float32).reshape(-1,12); a=np.zeros(ok.shape+(3,),np.float32); q=c[:,8:11]
    if tinta: k=c[:,11:12]*.85; q=q*(1-k)+np.array([.177,.203,.221],np.float32)*k      # tatuagem
    a[ok]=q; i=nd.distance_transform_edt(~ok,return_distances=False,return_indices=True); return a[i[0],i[1]],bool(c[:,11].max()>.5)
def jpeg(a): b=io.BytesIO(); Image.fromarray((a*255+.5).clip(0,255).astype(np.uint8)).save(b,'JPEG',quality=90,subsampling=0); return b.getvalue()
def textura(j): return jpeg(imagem(j)[0])
if __name__=='__main__':
    L=json.load(open(sys.argv[2])); a,b=map(int,(sys.argv[3] if len(sys.argv)>3 else '0/1').split('/'))
    for j in L[a::b]: globals()[sys.argv[1]](j)
