"""Genera las capas de fondo de la Llanura del Orio (pixel art) en assets/fondo/.
Uso: python3 tools/generar_fondo.py assets/fondo
"""
import sys, os, math
import numpy as np
from PIL import Image

rng = np.random.default_rng(7)
W, H = 480, 270

def ruido1d(n, octavas=5, semilla=0, rep=True):
    r = np.random.default_rng(semilla)
    out = np.zeros(n)
    amp, tot = 1.0, 0
    for o in range(octavas):
        pasos = 4 * 2 ** o
        p = r.random(pasos + 1)
        if rep:
            p[-1] = p[0]
        x = np.linspace(0, pasos, n, endpoint=False)
        i = x.astype(int); f = x - i
        f = f * f * (3 - 2 * f)
        out += amp * (p[i] * (1 - f) + p[np.minimum(i + 1, pasos)] * f)
        tot += amp; amp *= 0.5
    return out / tot

BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0

def dither_mix(c1, c2, t, h, w):
    """mezcla dos colores con tramado ordenado; t en 0..1 (array h x w)"""
    b = np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]
    m = (t > b)[..., None]
    return np.where(m, np.array(c2), np.array(c1))

def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))

def cielo(dst):
    img = np.zeros((H, W, 4), np.uint8); img[..., 3] = 255
    stops = [(0, (22, 20, 54)), (0.35, (64, 40, 98)), (0.62, (150, 70, 112)), (0.82, (236, 128, 96)), (1.0, (255, 196, 120))]
    for y in range(H):
        t = y / (H - 1)
        for k in range(len(stops) - 1):
            if stops[k][0] <= t <= stops[k + 1][0]:
                u = (t - stops[k][0]) / (stops[k + 1][0] - stops[k][0])
                ca, cb = stops[k][1], stops[k + 1][1]
                # banding pixel art: 10 pasos por tramo con tramado
                q = u * 10; base = int(q); fr = q - base
                c1 = lerp(ca, cb, base / 10); c2 = lerp(ca, cb, min(1, (base + 1) / 10))
                row = dither_mix(c1, c2, np.full((1, W), fr), 1 + (y % 4), W)[-1]
                img[y, :, :3] = row
                break
    # estrellas
    for _ in range(70):
        x, y = rng.integers(0, W), rng.integers(0, 90)
        v = rng.integers(150, 255)
        img[y, x, :3] = (v, v, min(255, v + 20))
    # sol con halo
    cx, cy, r = 330, 168, 22
    Y, X = np.mgrid[0:H, 0:W]
    d = np.sqrt((X - cx) ** 2 + (Y - cy) ** 2)
    halo = np.clip(1 - (d - r) / 90, 0, 1) ** 2
    halo_q = np.floor(halo * 5) / 5
    col = np.array([255, 190, 120])
    img[..., :3] = np.clip(img[..., :3] * (1 - 0.35 * halo_q[..., None]) + col * 0.35 * halo_q[..., None], 0, 255)
    disc = d <= r
    img[disc, :3] = (255, 228, 160)
    img[(d <= r) & (d > r - 3) & (Y > cy), :3] = (255, 196, 120)
    # nubes por capas, iluminadas desde abajo (sol)
    for (cy0, x0, w0, s) in [(70, 40, 150, 1), (110, 230, 190, 2), (52, 330, 120, 3), (140, 30, 120, 4), (95, 400, 110, 5)]:
        n = ruido1d(w0, 4, s, rep=False)
        for i in range(w0):
            x = (x0 + i) % W
            env = math.sin(math.pi * i / w0) ** 0.6
            hgt = int(env * (6 + n[i] * 16))
            for k in range(hgt):
                y = cy0 - k
                if 0 <= y < H:
                    t = k / max(1, hgt)
                    if k < 2:
                        c = (255, 176, 130)
                    elif t < 0.5:
                        c = (206, 112, 128)
                    else:
                        c = (132, 72, 120)
                    img[y, x, :3] = c
            for k in range(2):
                y = cy0 + 1 + k
                if 0 <= y < H and env > 0.3:
                    img[y, x, :3] = (255, 200, 150) if k == 0 else (240, 150, 120)
    Image.fromarray(img).save(dst)

def cordillera(dst, ancho, base, amp, semilla, c_cuerpo, c_luz, c_niebla, octavas=6):
    img = np.zeros((H, ancho, 4), np.uint8)
    n = ruido1d(ancho, octavas, semilla)
    top = (base - n * amp).astype(int)
    for x in range(ancho):
        for y in range(top[x], H):
            t = (y - top[x]) / max(1, H - top[x])
            img[y, x, :3] = c_cuerpo; img[y, x, 3] = 255
        # borde iluminado del lado del sol (pendiente)
        if x > 0 and top[x] <= top[x - 1]:
            for k in range(2):
                if top[x] + k < H:
                    img[top[x] + k, x, :3] = c_luz
    # niebla en la base con tramado
    for y in range(H):
        t = np.clip((y - (base - 10)) / 70, 0, 1)
        if t > 0:
            m = img[y, :, 3] > 0
            row = dither_mix(c_cuerpo, c_niebla, np.full((1, ancho), t * 0.9), 4, ancho)[y % 4]
            img[y, m, :3] = row[m]
    Image.fromarray(img).save(dst)

def copas(dst, ancho, base, semilla, oscuro, medio, luz, tam=(14, 26), dens=0.07, troncos=False):
    r = np.random.default_rng(semilla)
    img = np.zeros((H, ancho, 4), np.uint8)
    Y, X = np.mgrid[0:H, 0:ancho]
    n = ruido1d(ancho, 5, semilla)
    # masa de bosque
    for x in range(ancho):
        t = int(base - n[x] * 30)
        img[t:, x, :3] = oscuro; img[t:, x, 3] = 255
    cnt = int(ancho * dens)
    for _ in range(cnt):
        cx = r.integers(0, ancho); rad = r.integers(*tam)
        cy = int(base - n[cx] * 30) - r.integers(0, rad)
        if troncos:
            tw = max(2, rad // 5)
            for xx in range(cx - tw, cx + tw):
                xx %= ancho
                img[cy:, xx, :3] = (40, 28, 34); img[cy:, xx, 3] = 255
                if xx == (cx + tw - 1) % ancho:
                    img[cy:, xx, :3] = (70, 46, 46)
        for dx in range(-rad - 2, rad + 3):
            for dy in range(-rad - 2, rad + 3):
                # copa irregular
                ang = math.atan2(dy, dx)
                rr = rad * (0.85 + 0.15 * math.sin(ang * 5 + cx))
                d = math.hypot(dx, dy * 1.15)
                if d <= rr:
                    x, y = (cx + dx) % ancho, cy + dy
                    if 0 <= y < H:
                        # luz desde arriba a la derecha
                        l = (dx * 0.5 - dy * 0.85) / rad
                        b = BAYER[y % 4, x % 4]
                        if l > 0.55 + b * 0.25:
                            c = luz
                        elif l > -0.1 + b * 0.3:
                            c = medio
                        else:
                            c = oscuro
                        if d > rr - 1.2:
                            c = oscuro if l < 0.5 else medio
                        img[y, x, :3] = c; img[y, x, 3] = 255
    Image.fromarray(img).save(dst)

def suelo(dst):
    w, h = 64, 96
    img = np.zeros((h, w, 4), np.uint8)
    r = np.random.default_rng(3)
    tierra = [(58, 36, 40), (78, 50, 48), (98, 64, 56)]
    for y in range(8, h):
        t = min(1, (y - 8) / 70)
        for x in range(w):
            b = BAYER[y % 4, x % 4]
            c = tierra[2] if t < 0.15 + b * 0.1 else (tierra[1] if t < 0.5 + b * 0.2 else tierra[0])
            img[y, x, :3] = c; img[y, x, 3] = 255
    for _ in range(14):
        sx, sy = r.integers(2, w - 6), r.integers(18, h - 6)
        sw, sh = r.integers(3, 6), r.integers(2, 4)
        for x in range(sx, sx + sw):
            for y in range(sy, sy + sh):
                img[y, x % w, :3] = (120, 104, 112) if y == sy else (88, 76, 90)
        img[sy + sh, sx:sx + sw, :3] = (40, 26, 32)
    # hierba superior
    for x in range(w):
        gh = 8 + int(2 * math.sin(x * 0.7) + r.integers(0, 2))
        for y in range(0, gh + 3):
            if y >= 8 - (gh - 8):
                pass
        top = 10 - gh // 2
        for y in range(max(0, top), 13):
            c = (148, 206, 92) if y <= top + 1 else ((88, 160, 76) if y < 10 else (46, 104, 64))
            img[y, x, :3] = c; img[y, x, 3] = 255
        if r.random() < 0.35:
            for k in range(r.integers(2, 5)):
                y = top - k
                if y >= 0:
                    img[y, x, :3] = (172, 226, 110); img[y, x, 3] = 255
    for x in range(w):
        if r.random() < 0.5:
            img[13, x, :3] = (46, 104, 64)
    Image.fromarray(img).save(dst)

def plataforma(dst):
    w, h = 96, 20
    img = np.zeros((h, w, 4), np.uint8)
    r = np.random.default_rng(5)
    for y in range(3, h):
        for x in range(w):
            bloque = (x // 24 + (y // 8)) % 2
            c = (122, 112, 128) if bloque else (108, 98, 116)
            if x % 24 == 0 or y % 8 == 3:
                c = (62, 54, 70)
            if y == h - 1:
                c = (44, 36, 52)
            img[y, x, :3] = c; img[y, x, 3] = 255
    for x in range(w):
        mh = 3 + (r.random() < 0.4)
        for y in range(0, mh):
            img[y, x, :3] = (120, 190, 84) if y < 2 else (66, 130, 70); img[y, x, 3] = 255
        if r.random() < 0.18:
            for y in range(mh, mh + r.integers(2, 7)):
                if y < h:
                    img[y, x, :3] = (66, 130, 70); img[y, x, 3] = 255
    Image.fromarray(img).save(dst)

def ruinas(dst):
    w, h = 960, 270
    img = np.zeros((h, w, 4), np.uint8)
    r = np.random.default_rng(11)
    for cx in [80, 300, 340, 620, 860]:
        ph = r.integers(70, 140); pw = r.integers(18, 28)
        top = 232 - ph
        for y in range(top, 232):
            for x in range(cx - pw // 2, cx + pw // 2):
                rel = (x - (cx - pw // 2)) / pw
                c = (70, 62, 92) if rel < 0.3 else ((96, 86, 118) if rel < 0.8 else (128, 112, 140))
                if (y - top) % 18 == 0:
                    c = (46, 40, 66)
                img[y, x, :3] = c; img[y, x, 3] = 255
        # capitel roto
        for x in range(cx - pw // 2 - 4, cx + pw // 2 + 4):
            for y in range(top - 6, top):
                if r.random() < 0.9:
                    img[y, x, :3] = (110, 98, 130) if y > top - 3 else (140, 126, 156); img[y, x, 3] = 255
        # enredaderas
        for v in range(4):
            vx = cx - pw // 2 + r.integers(0, pw)
            for y in range(top - 4, top + r.integers(20, ph)):
                vx2 = vx + int(2 * math.sin(y * 0.2 + v))
                img[y, vx2, :3] = (60, 120, 70); img[y, vx2, 3] = 255
                if r.random() < 0.3:
                    img[y, vx2 + 1, :3] = (100, 170, 80); img[y, vx2 + 1, 3] = 255
    Image.fromarray(img).save(dst)

def marco_hojas(dst):
    w, h = 960, 80
    img = np.zeros((h, w, 4), np.uint8)
    r = np.random.default_rng(13)
    n = ruido1d(w, 5, 21)
    for x in range(w):
        d = int(10 + n[x] * 26)
        img[:d, x, :3] = (12, 28, 26); img[:d, x, 3] = 255
        img[max(0, d - 2):d, x, :3] = (28, 60, 46)
    for _ in range(40):
        vx = r.integers(0, w); ln = r.integers(20, 75)
        for y in range(0, ln):
            x = (vx + int(3 * math.sin(y * 0.15 + vx))) % w
            if y < h:
                img[y, x, :3] = (22, 48, 40); img[y, x, 3] = 255
                if y % 6 == 0:
                    for dx in (-2, -1, 1, 2):
                        img[y, (x + dx) % w, :3] = (34, 74, 52); img[y, (x + dx) % w, 3] = 255
    Image.fromarray(img).save(dst)

def hierba_frontal(dst):
    w, h = 960, 40
    img = np.zeros((h, w, 4), np.uint8)
    r = np.random.default_rng(17)
    for x in range(w):
        gh = int(8 + 22 * (ruido1d(w, 4, 31)[x]) ** 2 + r.integers(0, 5))
        for y in range(h - gh, h):
            img[y, x, :3] = (14, 34, 30) if (x + y) % 7 else (22, 48, 38); img[y, x, 3] = 255
    Image.fromarray(img).save(dst)

if __name__ == '__main__':
    d = sys.argv[1]
    os.makedirs(d, exist_ok=True)
    cielo(f'{d}/cielo.png')
    cordillera(f'{d}/montanas_lejanas.png', 960, 190, 90, 1, (96, 66, 128), (196, 120, 150), (190, 112, 128))
    cordillera(f'{d}/montanas.png', 960, 215, 70, 2, (62, 46, 96), (150, 86, 130), (120, 74, 112))
    copas(f'{d}/bosque_lejano.png', 960, 222, 3, (34, 44, 74), (50, 64, 96), (120, 92, 130), tam=(10, 18), dens=0.08)
    ruinas(f'{d}/ruinas.png')
    copas(f'{d}/bosque.png', 960, 236, 4, (18, 42, 50), (34, 74, 66), (96, 150, 88), tam=(18, 32), dens=0.035, troncos=True)
    suelo(f'{d}/suelo.png')
    plataforma(f'{d}/plataforma.png')
    marco_hojas(f'{d}/marco_hojas.png')
    hierba_frontal(f'{d}/hierba_frontal.png')
