"""Genera la hoja del héroe a partir del cuerpo base (cuerpo_base.png, rejilla 72x72, 12 columnas).
Pinta piel, pelo, camisa, pantalón, cinturón y botas por zonas de cada fotograma.
Uso: python3 tools/vestir_personaje.py assets/sprites/cuerpo_base.png assets/sprites/heroe.png
"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

C, COLS = 72, 12
OUT = np.array([22, 20, 30])

def ramp(colors, lum):
    # colors: lista de 4 tonos de oscuro a claro; lum 0..1
    idx = np.clip((lum * len(colors)).astype(int), 0, len(colors) - 1)
    return np.array(colors)[idx]

SKIN = [(150, 88, 70), (196, 126, 96), (232, 170, 132), (252, 214, 180)]
HAIR = [(120, 60, 20), (200, 110, 30), (245, 170, 50), (255, 226, 120)]
SHIRT = [(30, 50, 90), (45, 80, 140), (70, 120, 190), (120, 170, 230)]
PANTS = [(40, 32, 44), (62, 50, 70), (88, 72, 96), (120, 100, 128)]
BOOT = [(50, 30, 20), (90, 56, 34), (130, 84, 50), (160, 110, 70)]
BELT = [(90, 50, 20), (150, 90, 30), (210, 150, 60), (240, 200, 110)]

PRESETS = {
    'heroe': None,
    'bandido': dict(HAIR=[(20, 16, 24), (40, 30, 40), (62, 48, 58), (90, 70, 80)],
                    SHIRT=[(90, 20, 30), (140, 34, 40), (190, 56, 52), (230, 100, 80)],
                    PANTS=[(36, 30, 26), (56, 46, 38), (80, 66, 52), (104, 88, 70)],
                    SKIN=[(120, 70, 56), (168, 104, 80), (204, 142, 108), (230, 180, 140)]),
}

def vestir(fr):
    a = fr[..., 3] > 0
    rgb = fr[..., :3].astype(int)
    if not a.any():
        return fr
    sat = rgb.max(-1) - rgb.min(-1)
    outline = (rgb.max(-1) < 45) & a
    body = a & ~outline & (sat < 40)
    ys, xs = np.where(a)
    top, bot = ys.min(), ys.max()
    h = bot - top + 1
    lum = (rgb.mean(-1) - 40) / 215.0
    lum = np.clip(lum, 0, 0.999)
    out = fr.copy()
    Y = np.arange(fr.shape[0])[:, None].repeat(fr.shape[1], 1)
    X = np.arange(fr.shape[1])[None, :].repeat(fr.shape[0], 0)
    # cabeza: centro de las filas superiores
    hx = xs[ys < top + 10].mean()
    zone = np.full(a.shape, 'skin', dtype=object)
    legs_line = bot - int(h * 0.36)
    torso = (Y >= top + 13) & (Y < legs_line) & (np.abs(X - hx) <= 6)
    zone[torso] = 'shirt'
    zone[(Y >= legs_line)] = 'pants'
    zone[(Y >= legs_line) & (Y <= legs_line + 1) & (np.abs(X - hx) <= 7)] = 'belt'
    zone[Y >= bot - 3] = 'boot'
    zone[(Y < top + 5)] = 'hair'
    zone[(Y < top + 11) & (X < hx - 2) & (Y >= top + 5)] = 'hair'  # pelo por detrás
    pal = {'skin': SKIN, 'shirt': SHIRT, 'pants': PANTS, 'belt': BELT, 'boot': BOOT, 'hair': HAIR}
    for z, cols in pal.items():
        m = body & (zone == z)
        out[m, :3] = ramp(cols, lum[m])
    # ojo y ceja mirando a la derecha
    ey, ex = top + 7, int(round(hx)) + 3
    for (yy, xx, col) in [(ey, ex, (30, 24, 40)), (ey + 1, ex, (30, 24, 40)), (ey, ex + 1, (250, 250, 255)), (ey - 2, ex, (140, 70, 20)), (ey - 2, ex + 1, (140, 70, 20))]:
        if a[yy, xx]:
            out[yy, xx, :3] = col
    # mechones de pelo: puntas inclinadas hacia atrás (izquierda), estilo anime
    hxi = int(round(hx))
    spikes = [(-8, 5, 3), (-5, 7, 3), (-2, 8, 3), (1, 6, 3), (4, 4, 2), (-10, 4, 2)]
    for dx, hgt, w0 in spikes:
        for k in range(hgt):
            y = top + 3 - k
            lean = (k * 2) // 3
            w = max(1, w0 - (k * w0) // hgt)
            for j in range(w):
                xx = hxi + dx - lean + j
                if 0 <= y < fr.shape[0] and 0 <= xx < fr.shape[1]:
                    shade = 3 if j == w - 1 and k > 1 else (1 if k < 2 else 2)
                    out[y, xx, :3] = HAIR[shade]
                    out[y, xx, 3] = 255
    # mechón que cae sobre la frente
    for k in range(3):
        y, xx = top + 4 + k, hxi + 3 - k
        if 0 <= y < fr.shape[0] and 0 <= xx < fr.shape[1]:
            out[y, xx, :3] = HAIR[2]; out[y, xx, 3] = 255
    # recontorno
    alpha = out[..., 3] > 0
    ring = ndimage.binary_dilation(alpha) & ~alpha
    out[ring, :3] = OUT
    out[ring, 3] = 255
    return out

def main(src, dst, preset='heroe'):
    if PRESETS.get(preset):
        globals().update(PRESETS[preset])
    s = np.array(Image.open(src).convert('RGBA'))
    res = s.copy()
    rows = s.shape[0] // C
    for r in range(rows):
        for c in range(COLS):
            sl = (slice(r * C, (r + 1) * C), slice(c * C, (c + 1) * C))
            res[sl] = vestir(s[sl])
    Image.fromarray(res).save(dst)

if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2], sys.argv[3] if len(sys.argv) > 3 else 'heroe')
