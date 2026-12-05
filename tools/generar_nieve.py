"""Suelo, plataformas y nieve en primer plano para el nivel de la ciudadela nevada (fondo de Lomi)."""
import numpy as np
from PIL import Image
rng = np.random.default_rng(7)
NIEVE = [(236, 243, 250), (214, 226, 240), (186, 202, 224), (150, 168, 198)]
PIEDRA = [(132, 126, 130), (112, 106, 112), (92, 86, 94), (66, 60, 70), (44, 40, 50)]

def borde_nieve(w, base, amp, seed):
    r = np.random.default_rng(seed)
    y = np.full(w, base, float)
    for k, a in [(3, amp), (7, amp * 0.6), (17, amp * 0.4)]:
        y += a * np.sin(np.arange(w) * 2 * np.pi * k / w + r.uniform(0, 6))
    return np.round(y).astype(int)

def suelo():
    w, h = 64, 96
    a = np.zeros((h, w, 4), np.uint8)
    # adoquines
    a[:, :, :3] = PIEDRA[3]; a[:, :, 3] = 255
    fila_h = 7
    for fy in range(8, 40, fila_h):
        desp = (fy // fila_h) % 2 * 6
        x = -desp
        while x < w:
            bw = rng.integers(9, 14)
            col = PIEDRA[rng.integers(0, 3)]
            for yy in range(fy + 1, min(fy + fila_h, h)):
                for xx in range(max(0, x + 1), min(w, x + bw)):
                    a[yy, xx, :3] = col
            for xx in range(max(0, x + 1), min(w, x + bw)):
                a[fy + 1, xx, :3] = np.minimum(np.array(col) + 22, 255)
            x += bw
    # tierra helada debajo
    for yy in range(40, h):
        t = (yy - 40) / (h - 40)
        a[yy, :, :3] = (np.array((58, 52, 64)) * (1 - t) + np.array((30, 26, 36)) * t).astype(int)
        for xx in range(w):
            if rng.random() < 0.03:
                a[yy, xx, :3] = PIEDRA[4]
    # nieve encima (borde que encaja al repetir)
    top = borde_nieve(w, 9, 1.2, 1)
    for xx in range(w):
        for yy in range(0, top[xx]):
            a[yy, xx, :3] = NIEVE[0] if yy < top[xx] - 3 else (NIEVE[1] if yy < top[xx] - 1 else NIEVE[2])
        a[top[xx], xx, :3] = NIEVE[3]
        a[0, xx, :3] = (250, 252, 255)
    # brillos de escarcha
    for _ in range(10):
        a[rng.integers(1, 5), rng.integers(0, w), :3] = (255, 255, 255)
    Image.fromarray(a).save('assets/fondo/suelo_nieve.png')

def plataforma():
    w, h = 96, 20
    a = np.zeros((h, w, 4), np.uint8)
    a[3:, :, :3] = PIEDRA[1]; a[3:, :, 3] = 255
    for x0 in range(0, w, 24):
        a[3:, x0, :3] = PIEDRA[4]
        a[3:, min(w - 1, x0 + 23), :3] = PIEDRA[3]
    a[11, :, :3] = PIEDRA[4]
    a[4, :, :3] = PIEDRA[0]
    a[h - 1, :, :3] = PIEDRA[4]
    top = borde_nieve(w, 5, 1.0, 3)
    for xx in range(w):
        for yy in range(0, top[xx]):
            a[yy, xx] = (*(NIEVE[0] if yy < top[xx] - 2 else NIEVE[1]), 255)
        a[top[xx], xx, :3] = NIEVE[3]
        # carámbanos
        if rng.random() < 0.08:
            for k in range(rng.integers(2, 5)):
                if 12 + k < h - 1:
                    pass
    for x in rng.choice(w - 2, 7, replace=False):
        for k in range(rng.integers(2, 5)):
            a[h - 1 + 0 if False else min(h - 1, 12 + k), x] = (*NIEVE[1 if k < 2 else 2], 255)
    a[0, :, :] = (250, 252, 255, 255)
    a[0, 0, 3] = 0; a[0, w - 1, 3] = 0
    Image.fromarray(a).save('assets/fondo/plataforma_nieve.png')

def primer_plano():
    w, h = 960, 40
    a = np.zeros((h, w, 4), np.uint8)
    top = borde_nieve(w, 24, 6, 9)
    for xx in range(w):
        for yy in range(max(0, top[xx]), h):
            c = NIEVE[0] if yy < top[xx] + 2 else NIEVE[1] if yy < top[xx] + 8 else NIEVE[2]
            a[yy, xx] = (*c, 255)
        if 0 <= top[xx] < h:
            a[top[xx], xx] = (255, 255, 255, 255)
    # huecos entre montones para que no tape tanto
    for x0 in range(0, w, 240):
        for xx in range(x0 + 90, x0 + 200):
            a[:, xx, 3] = 0
    Image.fromarray(a).save('assets/fondo/nieve_frontal.png')

suelo(); plataforma(); primer_plano()
