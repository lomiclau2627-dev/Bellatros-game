import json,sys,numpy as np
from PIL import Image
from scipy import ndimage as nd
import os; A=os.environ.get('CREADOR','.')+'/';d=json.load(open(A+'vestuario/vestuario.json'))
hero=np.array(Image.open(A+'heroe_poses.png').convert('RGBA')).astype(int)
def hcell(f): return hero[(f//12)*72:(f//12)*72+72,(f%12)*72:(f%12)*72+72]
def refcell(capa,k):
    c=d['capas'][capa];h=np.array(Image.open(A+'vestuario/'+capa+'.png').convert('RGBA'));cw,ch=c['celda']
    n=c['poses'].index(k)*c['periodo']+c['referencia'];x=(n%c['columnas'])*cw;y=(n//c['columnas'])*ch
    return h[y:y+ch,x:x+cw]
capa=sys.argv[1];k=int(sys.argv[2]);mp=sys.argv[3]
ref=nd.binary_fill_holes(refcell(capa,k)[:,:,3]>40);pts=np.argwhere(ref)[:,::-1].astype(float);piv=pts.mean(0)
for f in [int(x) for x in sys.argv[4].split(',')]:
    H=hcell(f)[:,:,3]>40;v=d[mp][str(f)]
    def iou(rot,x,y):
        a=np.deg2rad(rot);R=np.array([[np.cos(a),-np.sin(a)],[np.sin(a),np.cos(a)]]);q=np.round((pts-piv)@R.T+piv+[x,y]).astype(int)
        ok=(q[:,0]>=0)&(q[:,0]<72)&(q[:,1]>=0)&(q[:,1]<72);m=np.zeros((72,72),bool);m[q[ok,1],q[ok,0]]=True
        return (m&H).sum()/(m|H).sum()
    best=(iou(0,v[1],v[2]),0,0,0);b0=best[0]
    for rot in range(-70,71,5):
        for dx in range(-14,15,2):
            for dy in range(-14,15,2):
                s=iou(rot,v[1]+dx,v[2]+dy)
                if s>best[0]: best=(s,rot,dx,dy)
    s,r0,x0,y0=best
    for rot in range(r0-4,r0+5):
        for dx in range(x0-2,x0+3):
            for dy in range(y0-2,y0+3):
                s=iou(rot,v[1]+dx,v[2]+dy)
                if s>best[0]: best=(s,rot,dx,dy)
    print(f,v[:3],'iou0',round(b0,3),'mejor',round(best[0],3),best[1:],'piv',piv.round(1))
