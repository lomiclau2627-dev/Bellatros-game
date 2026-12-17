import sys, heapq, json
import numpy as np
from PIL import Image, ImageDraw
H = np.array(Image.open(__import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)), '../../produccion_anim/ORIGINAL/heroe_poses.png')))
def cell(n):
    r, c = divmod(n, 12); return H[r*72:r*72+72, c*72:c*72+72].copy()
# partes: 1 cabeza, 2 brazo izq (lado izq. imagen), 3 brazo der, 4 tronco, 5 piernas
def rows(a):
    return np.where(a.any(1))[0]
def runs(row):
    xs = np.where(row)[0]
    if not len(xs): return []
    out=[[xs[0],xs[0]]]
    for x in xs[1:]:
        if x==out[-1][1]+1: out[-1][1]=x
        else: out.append([x,x])
    return out
def segment(c, _yw=None):
    a = c[..., 3] > 0
    ys = rows(a); top, bot = int(ys.min()), int(ys.max())
    # cabeza: círculo bajo la coronilla
    r6 = runs(a[top + 6]); hx = (r6[0][0] + r6[-1][1]) / 2 if r6 else 36
    # la cabeza más ancha en filas top+4..top+9
    best=None
    for y in range(top+3, top+11):
        for r0, r1 in runs(a[y]):
            if r0 <= hx <= r1 or abs((r0+r1)/2-hx) < 6:
                if best is None or r1-r0 > best[1]-best[0]: best=(r0,r1)
    if best and best[1]-best[0] <= 18: hx = (best[0]+best[1])/2
    hy = top + 7.5
    # separación de piernas: la columna central del cuerpo se queda vacía (entrepierna) 2 filas seguidas
    split = None
    cx = hx
    for y in range(top + 12, bot - 1):
        rr = runs(a[y])
        if not rr: continue
        r = min(rr, key=lambda r: 0 if r[0] <= cx <= r[1] else min(abs(r[0]-cx), abs(r[1]-cx)))
        if y >= top + 19 and not a[y, int(round(cx))] and not a[min(71, y + 1), int(round(cx))]:
            # hay cuerpo a ambos lados
            if a[y, :int(cx)].any() and a[y, int(cx)+1:].any():
                split = y; break
        cx = 0.6 * cx + 0.4 * (r[0] + r[1]) / 2
    if split is None: split = min(bot - 6, top + 30)
    seeds = np.zeros((72, 72), int)
    yy, xx = np.mgrid[0:72, 0:72]
    seeds[a & ((xx - hx) ** 2 + (yy - hy) ** 2 <= 6.5 ** 2)] = 1
    seeds[split + 1:][a[split + 1:]] = 5
    # tronco: centro entre la cabeza y las piernas
    ty0, ty1 = top + 16, split - 2
    mid = []
    for y in range(ty0, ty1 + 1):
        rr = runs(a[y])
        if rr:
            r = min(rr, key=lambda r: abs((r[0]+r[1])/2 - hx))
            m = (r[0] + r[1]) / 2
            mid.append(m)
            for x in range(int(m) - 1, int(m) + 2):
                if a[y, x] and seeds[y, x] == 0: seeds[y, x] = 4
    band = a & (seeds == 0); band[:top + 11] = False; band[split:] = False
    if _yw is None: band[:] = False
    else: band[_yw + 1:] = False
    yb, xb = np.where(band)
    if len(xb):
        i = np.argmin(xb); seeds[yb[i], xb[i]] = 2
        j = np.argmax(xb); seeds[yb[j], xb[j]] = 3
    dark = c[..., :3].max(-1) < 100
    cost = np.where(dark, 6.0, 1.0)
    lab = np.zeros((72, 72), int); dist = np.full((72, 72), np.inf)
    pq = []
    for y, x in zip(*np.where(seeds)):
        dist[y, x] = 0; lab[y, x] = seeds[y, x]; heapq.heappush(pq, (0, y, x, seeds[y, x]))
    while pq:
        d, y, x, l = heapq.heappop(pq)
        if d > dist[y, x] or lab[y, x] != l: continue
        for dy, dx in ((1,0),(-1,0),(0,1),(0,-1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < 72 and 0 <= nx < 72 and a[ny, nx]:
                nd = d + cost[ny, nx] * (0.55 if l in (2, 3) else 1.0)
                if nd < dist[ny, nx]:
                    dist[ny, nx] = nd; lab[ny, nx] = l; heapq.heappush(pq, (nd, ny, nx, l))
    # cintura recta (como trasplante.empalmar): fila más estrecha de tronco+piernas entre el pecho y la entrepierna
    tl = (lab == 4) | (lab == 5)
    best = None
    hb = int(np.where((lab == 1).any(1))[0].max()) if (lab == 1).any() else top + 14
    for y in range(max(top + 15, hb + 5), max(max(top + 15, hb + 5) + 1, split - 1)):
        xs = np.where(tl[y])[0]
        if len(xs):
            w = xs.max() - xs.min()
            if best is None or w <= best[1]: best = (y, w)
    if best:
        yw = best[0]
        lab[(np.arange(72)[:, None] > yw) & (lab == 4)] = 5
        lab[(np.arange(72)[:, None] <= yw) & (lab == 5)] = 4
        if _yw is None:
            return segment(c, yw)
    return lab, dict(top=top, piernas=int(split))
COL = np.array([[0,0,0],[230,80,80],[80,140,240],[80,200,90],[240,200,60],[190,90,220]], np.uint8)
def vis(cells, path, z=7):
    W = 6
    o = Image.new('RGBA', (W * 72 * z, ((len(cells) + W - 1) // W) * 72 * z), (60, 60, 70, 255))
    for i, n in enumerate(cells):
        c = cell(n); lab, _ = segment(c)
        v = c.copy().astype(float)
        m = lab > 0
        v[m, :3] = v[m, :3] * 0.45 + COL[lab[m]] * 0.55
        im = Image.fromarray(v.astype(np.uint8)).resize((72 * z, 72 * z), 0)
        r, cc = divmod(i, W)
        o.alpha_composite(im, (cc * 72 * z, r * 72 * z))
        ImageDraw.Draw(o).text((cc*72*z+4, r*72*z+4), str(n), fill=(255,255,255,255))
    o.save(path)
if __name__ == '__main__':
    a, b = int(sys.argv[1]), int(sys.argv[2])
    vis(list(range(a, b)), sys.argv[3])
