import json,sys,numpy as np
from PIL import Image
from scipy.signal import fftconvolve
import os
A=os.environ.get('CREADOR','tools/creador_npc_final/')+'/';d=json.load(open(A+'vestuario.json'))
aj=json.load(open('/tmp/ajustes_cab.json'))
SKIP={4,5,7};usadas=set(v[0] for v in d['fotogramas_cabeza'].values())
out={};rep=[]
for capa in ['pelo','casco','cabeza','cara']:
    c=d['capas'][capa];h=np.array(Image.open(A+'vestuario/'+capa+'.png').convert('RGBA')).astype(float)
    cw,ch=c['celda'];an=c['anclas']['cabeza'];bl={k:b for b,k in enumerate(c['poses'])}
    def cel(p,k): i=bl[k]*c['periodo']+p;x=(i%c['columnas'])*cw;y=(i//c['columnas'])*ch;return (h[y:y+ch,x:x+cw,3]>40).astype(float)
    def corr(a,b):
        cc=fftconvolve(a,b[::-1,::-1],mode='full');iy,ix=np.unravel_index(np.argmax(cc),cc.shape)
        return ix-(cw-1),iy-(ch-1),cc[iy,ix]/np.sqrt(a.sum()*b.sum())
    R={}
    for p in c['piezas']:
        b0=cel(p,0)
        if b0.sum()<15: continue
        for k in c['poses']:
            m=cel(p,k)
            if m.sum()<15: continue
            R[(p,k)]=corr(m,b0)
    med={}
    for k in c['poses']:
        v=[(r[0],r[1]) for (p,kk),r in R.items() if kk==k and r[2]>0.9]
        if v: med[k]=np.median(np.array(v),0)
    for p in c['piezas']:
        sus=c.get('sustitutas',{}).get(str(p),{})
        dev={k:np.array(R[(p,k)][:2])-med[k] for k in c['poses'] if (p,k) in R and k in med}
        buenas=[k for k,v in dev.items() if np.abs(v).max()<2 and str(k) not in sus]
        for k,v in dev.items():
            if k in SKIP or k not in usadas or str(k) in sus or np.abs(v).max()<4: continue
            if str(k) in aj.get(capa,{}).get(str(p),{}): continue
            cands=[(corr(cel(p,k),cel(p,j))[2],j) for j in buenas if j not in SKIP]
            if not cands: continue
            s,j=max(cands)
            e=[j,int(round(an[str(k)][0]-an[str(j)][0])),int(round(an[str(k)][1]-an[str(j)][1]))]
            out.setdefault(capa,{}).setdefault(str(p),{})[str(k)]=e
            rep.append((capa,c['piezas'].index(p)+1,k,[float(x) for x in v],j,round(float(s),2)))
for r in rep: print(r)
print(len(rep))
json.dump(out,open('/tmp/sust_cab.json','w'))
