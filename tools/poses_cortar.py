import numpy as np, json
from PIL import Image, ImageDraw
from scipy import ndimage
im=Image.open('/root/.claude/uploads/5758cf18-b63b-5d58-a2e9-f6d6768cba2c/6debbec2-image.png').convert('RGBA')
a=np.array(im); m=a[:,:,3]>0
lab,n=ndimage.label(ndimage.binary_dilation(m,iterations=1))
objs=ndimage.find_objects(lab)
boxes=[]
for i,sl in enumerate(objs):
    h=sl[0].stop-sl[0].start; w=sl[1].stop-sl[1].start
    if h*w<20: continue
    boxes.append((sl,i+1))
bandas=[(0,80),(80,160),(160,215),(215,285),(285,350),(350,400),(400,460)]
filas=[]
for y0,y1 in bandas:
    f=[b for b in boxes if y0<=b[0][0].start<y1]
    f.sort(key=lambda b:b[0][1].start)
    filas.append(f)
frames=[]
for r,f in enumerate(filas):
    for c,(sl,l) in enumerate(f):
        sub=a[sl].copy(); sub[lab[sl]!=l]=0
        frames.append((r,c,sub))
json.dump([(r,c) for r,c,_ in frames],open('idx.json','w'))
S=3
out=Image.new('RGBA',(12*72*S,len(filas)*72*S),(60,50,80,255))
d=ImageDraw.Draw(out)
for k,(r,c,sub) in enumerate(frames):
    h,w=sub.shape[:2]
    cell=Image.new('RGBA',(72,72),(0,0,0,0))
    cell.paste(Image.fromarray(sub),((72-w)//2,69-h))
    out.alpha_composite(cell.resize((72*S,72*S),Image.NEAREST),(c*72*S,r*72*S))
    d.text((c*72*S+4,r*72*S+4),f'{r}.{c}',fill=(255,255,0,255))
out.save('vista.png')
np.save('frames.npy',np.array([f[2] for f in frames],dtype=object),allow_pickle=True)
