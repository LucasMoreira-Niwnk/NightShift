import json
from collections import Counter,defaultdict
A,B=[json.load(open(f'.local/soma{v}.json')) for v in(40,47)]
D=lambda X:{r[0]:r for r in X if r[0].startswith('door')}
da,db=D(A),D(B); print('portas diferentes:',[(da.get(k),db.get(k)) for k in sorted(set(da)|set(db)) if da.get(k)!=db.get(k)])
a=[r for r in A if not r[0].startswith('door')]; b=[r for r in B if not r[0].startswith('door')]
idx=defaultdict(list)
for r in b: idx[(r[0],round(r[1]),round(r[3]))].append(r)
miss=[]
for r in a:
    ok=next((c for dx in(-1,0,1) for dz in(-1,0,1) for c in idx[(r[0],round(r[1])+dx,round(r[3])+dz)] if r[7]==c[7] and all(abs(p-s)<=.03 for p,s in zip(r[1:7],c[1:7]))),None)
    if ok: idx[(ok[0],round(ok[1]),round(ok[3]))].remove(ok)
    else: miss.append(r)
extra=[r for v in idx.values() for r in v]
inside=lambda r:abs(r[1])<8.3 and -24.5<r[3]<12.5
print(len(a),len(b),'| so 4.0',len(miss),'| so 4.7',len(extra))
for n,L in(('4.0',miss),('4.7',extra)):
    I=[r for r in L if inside(r) or r[1]>100 or r[1]<-100]; print(n,'no predio e setores',len(I),'| fora (plantas, arvores, grade)',len(L)-len(I))
    for r in sorted(I):
        if abs(r[1])<9 and max(r[4:7])>=1.0: print("   ",r)
