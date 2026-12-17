# Patada 80/123: brazos a la pose 9 (patada) y todo el cuerpo inclinado -12° (ajuste IoU con el héroe)
import json,numpy as np
from PIL import Image
import os; A=os.environ.get('CREADOR','.')+'/';P=A+'vestuario/vestuario.json';d=json.load(open(P))
def refcell(capa,k):
    c=d['capas'][capa];h=np.array(Image.open(A+'vestuario/'+capa+'.png').convert('RGBA'));cw,ch=c['celda']
    n=c['poses'].index(k)*c['periodo']+c['referencia'];x=(n%c['columnas'])*cw;y=(n//c['columnas'])*ch
    return h[y:y+ch,x:x+cw,3]>40,c
FR=[80,123];ROT=-12;G=np.array([3,-1])
for f in FR:
    for k in ('fotogramas_brazos','fotogramas_brazos_b'): d[k][str(f)]=[9,1,5]
a=np.deg2rad(ROT);R=np.array([[np.cos(a),-np.sin(a)],[np.sin(a),np.cos(a)]])
m,_=refcell('top',9);yy,xx=np.nonzero(m);Pc=np.array([xx.mean(),yy.mean()])
for capa,c in d['capas'].items():
    if c.get('cabeza') or capa in('arma','espalda'): continue
    if not c.get('mapa') or 9 not in c['poses']: continue
    for f in FR:
        mp=d[c['mapa']];v=mp.get(str(f))
        if not v or v[0]!=9: print('salto',capa,f,v);continue
        d0=np.array(d['fotogramas'][str(f)][1:3])
        ref,_=refcell(capa,9);ox,oy=c['origen'];H,W=ref.shape;yy,xx=np.mgrid[0:H,0:W]
        corte=c.get('corte') or {};li=(corte.get('lineas') or {}).get('9')
        mitades=[(None,v)] if not li else [(False,v),(True,d[corte['mapa_b']].get(str(f),v))]
        e=[0,0,0,0,0,ROT,ROT if li else 0]
        for lado,vv in mitades:
            mm=ref if lado is None else ref&((li[0]*(xx-ox)+li[1]*(yy-oy)>li[2])==lado)
            pl=np.array([xx[mm].mean(),yy[mm].mean()]);u=np.array(vv[1:3])+pl-(Pc+d0)
            ex,ey=np.round(R@u-u+G).astype(int)
            j=2 if lado else 0;e[j]=int(ex);e[j+1]=int(ey)
        c.setdefault('encaje_fotograma',{})[str(f)]=e
        print(capa,f,e)
json.dump(d,open(P,'w'),indent=1,ensure_ascii=False)
