import numpy as np, json
from PIL import Image
fr=np.load('frames.npy',allow_pickle=True); idx=json.load(open('idx.json'))
CL=(245,245,251);CM=(200,200,206);CS=(150,150,156);CO=(22,20,30)
def mapear(sub):
    a=sub.copy(); rgb=a[:,:,:3].astype(int); al=a[:,:,3]>0
    lum=rgb.mean(axis=2)
    out=a.copy()
    for cond,col in [(lum<40,CO),((lum>=140)&(lum<185),CS),((lum>=185)&(lum<220),CM),((lum>=220)&(lum<250),CL)]:
        out[al&cond&(rgb.max(axis=2)-rgb.min(axis=2)<30)]=col+(255,)
    return out
def sombrear(sub):
    a=sub.copy(); h,w=a.shape[:2]
    rgb0=a[:,:,:3].astype(int).mean(axis=2); al0=a[:,:,3]>0
    if ((rgb0>185)&(rgb0<220)&al0).sum()>0.15*((rgb0>185)&al0).sum(): return mapear(sub)
    al=a[:,:,3]>0
    rgb=a[:,:,:3].astype(int); lum=rgb.mean(axis=2)
    borde=al&(lum<60)
    fill=al&~borde
    P=np.pad(fill,3)
    out=np.zeros((h,w,4),np.uint8)
    out[borde]=CO+(255,)
    def fuera(dy,dx):
        return ~P[3+dy:3+dy+h,3+dx:3+dx+w]
    s1=fill&(fuera(1,1)|fuera(0,1)|fuera(1,0))
    s2=fill&~s1&(fuera(2,1)|fuera(1,2)|fuera(2,2))
    hl=fill&~s1&~s2&(fuera(-1,-1)|fuera(-1,0))
    out[fill]=CL+(255,)
    out[s2]=CM+(255,)
    out[s1]=CS+(255,)
    # líneas interiores de la hoja (grises medios) -> sombra
    inner=fill&(lum<215)
    out[inner]=CS+(255,)
    return out
res=[sombrear(s) for s in fr]
np.save('sombreados.npy',np.array(res,dtype=object),allow_pickle=True)
# comparación: base 6 vs nuevo 1.6 ; base 12 vs 2.1
base=Image.open('/home/user/bellatros-game/assets/sprites/cuerpo_base.png').convert('RGBA')
k={tuple(v):i for i,v in enumerate(idx)}
c=Image.new('RGBA',(72*6,72),(60,50,80,255))
for j,(bi,ni) in enumerate([(6,(1,6)),(12,(2,1)),(14,(2,3))]):
    c.alpha_composite(base.crop(((bi%12)*72,(bi//12)*72,(bi%12)*72+72,(bi//12)*72+72)),(j*144,0))
    s=Image.fromarray(res[k[ni]]); c.alpha_composite(s,(j*144+72+(72-s.width)//2,69-s.height))
c.resize((c.width*4,c.height*4),Image.NEAREST).save('comp.png')
