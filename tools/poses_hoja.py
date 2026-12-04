import numpy as np, json
from PIL import Image
fr=np.load('sombreados.npy',allow_pickle=True); idx=json.load(open('idx.json'))
EFECTOS={(4,6),(4,7),(4,8),(4,9),(5,4),(5,5),(5,6)}
base=Image.open('/home/user/bellatros-game/assets/sprites/cuerpo_base.png').convert('RGBA')
celdas=[];mapa={}
for (r,c),sub in zip(idx,fr):
    if (r,c) in EFECTOS: continue
    m=sub[:,:,3]>0; h,w=m.shape
    if w>h*1.1:
        cx=w/2
    else:
        ys,xs=np.nonzero(m[:10]); cx=xs.mean()
    cell=Image.new('RGBA',(72,72),(0,0,0,0))
    cell.alpha_composite(Image.fromarray(sub),(int(round(36-cx)),69-h))
    mapa[f'{r}.{c}']=len(celdas); celdas.append(cell)
# base al final, desde una fila nueva
while len(celdas)%12: celdas.append(Image.new('RGBA',(72,72)))
off=len(celdas)
for i in range(69):
    celdas.append(base.crop(((i%12)*72,(i//12)*72,(i%12)*72+72,(i//12)*72+72)))
filas=(len(celdas)+11)//12
hoja=Image.new('RGBA',(12*72,filas*72))
for i,cl in enumerate(celdas): hoja.alpha_composite(cl,((i%12)*72,(i//12)*72))
hoja.save('/home/user/bellatros-game/assets/sprites/heroe_poses.png')
json.dump({'mapa':mapa,'base':off},open('mapa.json','w'))
print(mapa, off, hoja.size)
