"""Recorta los efectos de los elementos nuevos a partir de las hojas dibujadas que pasó Lomi.

Uso: python3 tools/recortar_elementos.py <carpeta_con_las_hojas> [efecto ...]

Cada efecto se define con una zona de su hoja (en píxeles de la hoja original, 1200x896) y un modo:
  gap   -> se parte en fotogramas por los huecos verticales vacíos
  grid  -> la zona se reparte en N celdas iguales
  boxes -> una caja por fotograma
Luego se limpia el fondo blanco, se reduce a la escala de píxel del juego (1/4) y se guarda como tira
horizontal en assets/efectos/<nombre>.png. El juego lee el nº de fotogramas de assets/efectos/info.json.

Tierra no tiene hoja propia todavía: sus efectos salen de las piezas de roca de la hoja de magma
quitándoles la lava (provisional hasta que Lomi pase la hoja de tierra).
"""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

HOJAS = {
    'agua': '6b5a8e51', 'hielo': '732d8793', 'rayo': 'a40f2c92', 'magma': '9a243559',
    'oscuridad': '924573a5', 'gravedad': '0a434247', 'cosmico': '170df067', 'metal': '1a069a6c',
    'sonido': '300a1aff', 'vapor': '088404a1', 'curacion': 'b92c4cf1',
}

# nombre: (hoja, modo, datos, ancla, umbral de cobertura, filtro)
RAYO_X = (22, 1168)
PILARES_MAGMA = [(12, 500, 113, 598), (113, 490, 205, 598), (205, 468, 288, 598), (288, 452, 378, 598)]
E = {
    # --- Agua
    'agua_orbe': ('agua', 'gap', ((5, 157, 300, 242), 6), 'centro'),
    'agua_chorro': ('agua', 'gap', ((20, 340, 1150, 452), 10), 'centro'),
    'agua_estrella': ('agua', 'gap', ((195, 497, 590, 600), 4), 'centro'),
    'agua_salpicon': ('agua', 'boxes', [(600, 505, 660, 600), (690, 505, 790, 600), (798, 495, 922, 600), (926, 510, 1058, 600), (1062, 535, 1192, 600)], 'abajo'),
    'agua_geiser': ('agua', 'boxes', [(615, 750, 682, 866), (682, 700, 787, 866), (788, 700, 906, 866), (908, 636, 992, 866), (995, 740, 1092, 866), (1094, 805, 1194, 866)], 'abajo'),
    'agua_geiser_peq': ('agua', 'gap', ((150, 758, 596, 866), 5), 'abajo'),
    # --- Hielo
    'hielo_orbe': ('hielo', 'gap', ((10, 8, 745, 124), 8), 'centro'),
    'hielo_estallido': ('hielo', 'boxes', [(448, 160, 590, 296), (592, 160, 742, 296), (744, 160, 892, 296), (895, 183, 1038, 296), (1042, 183, 1195, 298)], 'abajo'),
    'hielo_carambano': ('hielo', 'gap', ((22, 330, 1180, 398), 10), 'centro'),
    'hielo_barrera': ('hielo', 'boxes', [(25, 457, 127, 520), (175, 462, 272, 520), (308, 462, 430, 520), (452, 450, 580, 519), (582, 437, 728, 519), (745, 415, 880, 519), (890, 418, 1020, 520), (1022, 418, 1195, 524)], 'abajo'),
    'hielo_nova': ('hielo', 'boxes', [(25, 593, 135, 630), (180, 600, 300, 630), (352, 600, 452, 630), (502, 590, 690, 628), (690, 555, 812, 630), (845, 532, 1003, 632), (1020, 525, 1195, 640)], 'abajo'),
    'hielo_tajo': ('hielo', 'comp', ((18, 660, 1168, 742), 6, 400), 'centro'),
    'hielo_pincho': ('hielo', 'boxes', [(270, 785, 376, 862), (455, 768, 573, 862), (600, 770, 730, 862), (780, 735, 968, 864)], 'abajo'),
    # --- Rayo (rejilla de 8 columnas)
    'rayo_rayo': ('rayo', 'grid', ((RAYO_X[0], 40, RAYO_X[1], 156), 8), 'centro', 0.25),
    'rayo_zigzag': ('rayo', 'grid', ((RAYO_X[0], 180, RAYO_X[1], 298), 8), 'centro', 0.25),
    'rayo_orbe': ('rayo', 'grid', ((RAYO_X[0], 322, RAYO_X[1], 442), 8), 'centro', 0.3),
    'rayo_tajo': ('rayo', 'grid', ((RAYO_X[0], 465, RAYO_X[1], 582), 8), 'centro', 0.3),
    'rayo_descarga': ('rayo', 'grid', ((RAYO_X[0], 607, RAYO_X[1], 722), 8), 'abajo', 0.25),
    'rayo_chispas': ('rayo', 'grid', ((RAYO_X[0], 750, RAYO_X[1], 864), 8), 'centro', 0.25),
    # --- Magma
    'magma_orbe': ('magma', 'boxes', [(12, 5, 135, 126), (600, 8, 775, 128)], 'centro'),
    'magma_chorro': ('magma', 'boxes', [(700, 330, 1150, 425)], 'centro'),
    'magma_ola': ('magma', 'boxes', [(10, 345, 636, 412)], 'abajo'),
    'magma_pilar': ('magma', 'boxes', PILARES_MAGMA, 'abajo'),
    'magma_volcan': ('magma', 'boxes', [(960, 440, 1190, 672)], 'abajo'),
    'magma_impacto': ('magma', 'boxes', [(820, 35, 940, 125), (1000, 40, 1075, 128), (1075, 20, 1190, 128)], 'abajo'),
    'magma_estallido': ('magma', 'boxes', [(722, 452, 928, 592)], 'abajo'),
    'magma_erupcion': ('magma', 'comp', ((22, 760, 596, 866), 4, 300), 'abajo'),
    # --- Oscuridad
    'oscuridad_singular': ('oscuridad', 'comp', ((80, 0, 1192, 124), 6, 30), 'centro'),
    'oscuridad_pincho': ('oscuridad', 'gap', ((58, 150, 1195, 318), 15), 'abajo'),
    'oscuridad_orbe': ('oscuridad', 'boxes', [(8, 357, 76, 423), (110, 357, 189, 428), (950, 643, 1042, 735)], 'centro'),
    'oscuridad_tajo': ('oscuridad', 'boxes', [(665, 645, 925, 697), (697, 733, 888, 775), (725, 812, 845, 848)], 'centro'),
    'oscuridad_impacto': ('oscuridad', 'boxes', [(20, 472, 191, 595), (962, 450, 1178, 598)], 'abajo'),
    'oscuridad_anillo': ('oscuridad', 'boxes', [(393, 473, 808, 598)], 'centro'),
    'oscuridad_tentaculos': ('oscuridad', 'boxes', [(3, 645, 360, 748), (3, 762, 358, 862)], 'abajo'),
    'oscuridad_humo': ('oscuridad', 'boxes', [(386, 642, 645, 750), (383, 758, 646, 862)], 'abajo'),
    # --- Gravedad
    'gravedad_singular': ('gravedad', 'gap', ((18, 5, 1157, 123), 10), 'centro'),
    'gravedad_escombros': ('gravedad', 'gap', ((35, 157, 1167, 320), 15), 'abajo'),
    'gravedad_aplastar': ('gravedad', 'gap', ((7, 393, 1193, 460), 8), 'abajo'),
    'gravedad_campo': ('gravedad', 'gap', ((25, 512, 1182, 640), 10), 'abajo'),
    # --- Cósmico
    'cosmico_galaxia': ('cosmico', 'boxes', [(20, 38, 138, 133), (158, 38, 275, 133), (290, 33, 438, 138), (450, 13, 598, 155), (613, 13, 760, 157), (775, 15, 922, 155)], 'centro'),
    'cosmico_orbe': ('cosmico', 'gap', ((20, 197, 590, 285), 8), 'centro'),
    'cosmico_cometa': ('cosmico', 'boxes', [(607, 197, 713, 288), (727, 197, 835, 287)], 'centro'),
    'cosmico_rayo': ('cosmico', 'boxes', [(470, 330, 988, 432)], 'centro'),
    'cosmico_estallido': ('cosmico', 'boxes', [(1007, 320, 1178, 444)], 'centro'),
    'cosmico_anillo': ('cosmico', 'boxes', [(30, 518, 85, 570), (110, 510, 195, 580), (217, 500, 322, 588), (343, 490, 467, 598), (488, 480, 626, 606), (645, 470, 796, 614), (813, 460, 980, 621), (1000, 455, 1195, 628)], 'centro'),
    'cosmico_estrella': ('cosmico', 'gap', ((22, 646, 780, 733), 6), 'centro'),
    'cosmico_meteoro': ('cosmico', 'grid', ((790, 632, 1178, 736), 4), 'centro'),
    'cosmico_pulso': ('cosmico', 'gap', ((22, 772, 1172, 895), 4), 'centro'),
    # --- Metal
    'metal_sierra': ('metal', 'boxes', [(190, 15, 292, 108), (330, 15, 440, 108), (478, 15, 578, 110), (622, 15, 718, 110), (765, 15, 862, 110), (908, 15, 1005, 110)], 'centro'),
    'metal_arco': ('metal', 'boxes', [(60, 240, 125, 287), (200, 232, 275, 287), (335, 222, 428, 287), (475, 230, 580, 287), (610, 235, 728, 288), (748, 226, 878, 288)], 'centro'),
    'metal_pincho': ('metal', 'boxes', [(200, 315, 278, 368), (345, 313, 430, 370), (483, 307, 578, 370), (617, 300, 723, 370), (757, 288, 872, 370), (890, 268, 1020, 372), (1035, 228, 1170, 375)], 'abajo'),
    'metal_pilar': ('metal', 'boxes', [(25, 690, 150, 736), (170, 648, 312, 750), (313, 630, 458, 750), (458, 575, 600, 748), (600, 575, 745, 748), (745, 575, 885, 748), (885, 575, 1030, 748), (1030, 575, 1180, 748)], 'abajo'),
    'metal_destello': ('metal', 'boxes', [(487, 483, 568, 557), (621, 477, 718, 566), (765, 477, 868, 573), (900, 490, 1030, 575), (1040, 490, 1180, 575)], 'centro'),
    'metal_metralla': ('metal', 'boxes', [(175, 380, 305, 462), (315, 380, 450, 462), (460, 380, 600, 462), (603, 380, 742, 462), (748, 375, 890, 462)], 'abajo'),
    # --- Sonido
    'sonido_anillo': ('sonido', 'gap', ((20, 45, 888, 137), 6), 'centro'),
    'sonido_ondas': ('sonido', 'boxes', [(30, 175, 140, 272), (175, 165, 290, 275), (311, 165, 443, 282), (458, 162, 593, 283), (606, 162, 740, 286), (752, 160, 885, 288), (897, 157, 1030, 288), (1040, 157, 1173, 288)], 'centro'),
    'sonido_cresta': ('sonido', 'gap', ((20, 307, 1182, 386), 6), 'abajo'),
    'sonido_pulso': ('sonido', 'gap', ((42, 418, 742, 484), 8), 'centro'),
    'sonido_resonancia': ('sonido', 'gap', ((20, 517, 1176, 612), 6), 'centro'),
    'sonido_eco': ('sonido', 'boxes', [(38, 657, 140, 737), (165, 665, 288, 732), (310, 667, 436, 728), (460, 670, 582, 725), (610, 675, 728, 720), (757, 678, 850, 716)], 'centro'),
    'sonido_estallido': ('sonido', 'boxes', [(35, 782, 132, 862), (166, 778, 293, 862), (307, 770, 446, 862), (455, 770, 596, 862), (600, 775, 742, 862), (751, 772, 888, 862), (895, 772, 1032, 862), (1040, 800, 1160, 862)], 'abajo'),
    # --- Vapor
    'vapor_nucleo': ('vapor', 'gap', ((42, 0, 1192, 124), 10), 'centro'),
    'vapor_chorro': ('vapor', 'gap', ((42, 155, 1177, 292), 10), 'abajo'),
    'vapor_nube': ('vapor', 'boxes', [(24, 372, 172, 450), (212, 357, 387, 450), (410, 347, 605, 450), (610, 337, 795, 450), (803, 327, 992, 450), (1004, 318, 1197, 450)], 'abajo'),
    'vapor_anillo': ('vapor', 'gap', ((57, 488, 1192, 592), 6), 'centro'),
    'vapor_bocanada': ('vapor', 'gap', ((53, 616, 1185, 740), 6), 'abajo'),
    'vapor_rayo': ('vapor', 'boxes', [(415, 760, 1190, 866)], 'abajo'),
    # --- Curación
    'curacion_orbe': ('curacion', 'gap', ((612, 50, 1190, 128), 8), 'centro'),
    'curacion_aura': ('curacion', 'grid', ((3, 187, 597, 292), 6), 'centro'),
    'curacion_ola': ('curacion', 'grid', ((598, 187, 1197, 298), 6), 'abajo'),
    'curacion_hojas': ('curacion', 'gap', ((8, 360, 598, 447), 4), 'centro'),
    'curacion_pilar': ('curacion', 'gap', ((8, 672, 596, 864), 4), 'abajo'),
    # --- Luz (de la misma hoja: las piezas doradas de luz sagrada)
    'luz_motas': ('curacion', 'gap', ((25, 42, 577, 136), 8), 'centro'),
    'luz_escudo': ('curacion', 'grid', ((608, 352, 1194, 462), 6), 'abajo'),
    'luz_estrella': ('curacion', 'grid', ((8, 510, 598, 610), 6), 'centro'),
    'luz_pulso': ('curacion', 'grid', ((610, 515, 1196, 610), 6), 'abajo'),
    # --- Tierra (provisional: roca de la hoja de magma sin la lava)
    'tierra_roca': ('magma', 'boxes', [(50, 180, 158, 282), (162, 170, 250, 245), (238, 226, 308, 282)], 'centro', 0.4, 'tierra'),
    'tierra_pilar': ('magma', 'boxes', PILARES_MAGMA, 'abajo', 0.4, 'tierra'),
    'tierra_ola': ('magma', 'boxes', [(10, 345, 636, 412)], 'abajo', 0.4, 'tierra'),
    'tierra_polvo': ('magma', 'boxes', [(855, 162, 1163, 281)], 'abajo', 0.4, 'tierra'),
    'tierra_pinchos': ('magma', 'boxes', [(440, 465, 636, 598)], 'abajo', 0.4, 'tierra'),
    'tierra_estallido': ('magma', 'comp', ((22, 760, 596, 866), 4, 300), 'abajo', 0.4, 'tierra'),
}


# hojas de dibujo oscuro: el halo blanquecino del borde se quita para que no brille sobre el fondo del juego
OSCURAS = {'oscuridad', 'cosmico', 'gravedad', 'magma', 'metal'}


def mascara(a, oscura=False):
    a = a.astype(int)
    d = 255 - a.min(axis=2)
    ch = a.max(axis=2) - a.min(axis=2)
    m = (d >= 14) | (ch >= 10)
    if oscura:
        m = (d >= 45) | (ch >= 40)
    lab, n = ndimage.label(m)
    if n == 0:
        return m
    sizes = ndimage.sum(m, lab, range(1, n + 1))
    return np.isin(lab, [i + 1 for i, s in enumerate(sizes) if s >= 6])


def sin_lava(rgb):
    """Convierte lava/brasas (rojos, naranjas, amarillos) en tierra y roca, conservando la luz del dibujo."""
    a = rgb.astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    lava = (r - b > 45) & (r > 110)
    lum = (0.3 * r + 0.55 * g + 0.15 * b) / 255.0
    oscuro = np.array([62, 46, 34.0])
    claro = np.array([196, 160, 112.0])
    t = np.clip((lum - 0.15) / 0.75, 0, 1)[..., None]
    tierra = oscuro * (1 - t) + claro * t
    out = a.copy()
    out[lava] = tierra[lava]
    # la roca negra con brillo violeta/rojizo pasa a pardo
    roca = (~lava) & (lum < 0.45)
    out[roca] = out[roca] * 0.6 + np.array([70, 55, 42.0]) * 0.4
    return out.clip(0, 255).astype(np.uint8)


def reducir(rgb, m, f=4, umbral=0.4):
    h, w = m.shape
    H, W = (h + f - 1) // f, (w + f - 1) // f
    pad = lambda x: np.pad(x, ((0, H * f - h), (0, W * f - w)) + ((0, 0),) * (x.ndim - 2))
    r = pad(rgb).reshape(H, f, W, f, 3).transpose(0, 2, 1, 3, 4).reshape(H, W, f * f, 3)
    mm = pad(m).reshape(H, f, W, f).transpose(0, 2, 1, 3).reshape(H, W, f * f)
    out = np.zeros((H, W, 4), np.uint8)
    cov = mm.mean(axis=2)
    for y in range(H):
        for x in range(W):
            if cov[y, x] >= umbral:
                out[y, x, :3] = np.median(r[y, x][mm[y, x]], axis=0)
                out[y, x, 3] = 255
    return out


def cajas(a, modo, datos):
    if modo == 'boxes':
        return list(datos)
    if modo == 'grid':
        (x0, y0, x1, y1), n = datos
        w = (x1 - x0) / n
        return [(int(x0 + i * w), y0, int(x0 + (i + 1) * w), y1) for i in range(n)]
    if modo == 'gap':
        (x0, y0, x1, y1), gap = datos
        m = mascara(a[y0:y1, x0:x1])
        col = m.any(axis=0)
        segs, ini, vacio, ult = [], None, 0, 0
        for x, c in enumerate(col):
            if c:
                if ini is None:
                    ini = x
                ult, vacio = x, 0
            elif ini is not None:
                vacio += 1
                if vacio >= gap:
                    segs.append((ini, ult))
                    ini = None
        if ini is not None:
            segs.append((ini, ult))
        return [(x0 + s, y0, x0 + e + 1, y1) for s, e in segs if e - s >= 12]
    if modo == 'comp':
        (x0, y0, x1, y1), dil, minimo = datos
        m = mascara(a[y0:y1, x0:x1])
        lab, n = ndimage.label(ndimage.binary_dilation(m, iterations=dil))
        objs = ndimage.find_objects(lab)
        sizes = ndimage.sum(m, lab, range(1, n + 1))
        out = [(x0 + sl[1].start, y0 + sl[0].start, x0 + sl[1].stop, y0 + sl[0].stop) for i, sl in enumerate(objs) if sizes[i] >= minimo]
        return sorted(out)
    raise ValueError(modo)


def construir(nombre, carpeta, salida):
    spec = E[nombre]
    hoja, modo, datos, ancla = spec[:4]
    umbral = spec[4] if len(spec) > 4 else 0.4
    filtro = spec[5] if len(spec) > 5 else None
    ruta = [os.path.join(carpeta, f) for f in os.listdir(carpeta) if f.startswith(HOJAS[hoja])][0]
    a = np.array(Image.open(ruta).convert('RGB'))
    frames = []
    for (x0, y0, x1, y1) in cajas(a, modo, datos):
        sub = a[y0:y1, x0:x1]
        m = mascara(sub, hoja in OSCURAS)
        if not m.any():
            continue
        ys, xs = np.where(m.any(axis=1))[0], np.where(m.any(axis=0))[0]
        sub = sub[ys[0]:ys[-1] + 1, xs[0]:xs[-1] + 1]
        m = m[ys[0]:ys[-1] + 1, xs[0]:xs[-1] + 1]
        if filtro == 'tierra':
            sub = sin_lava(sub)
        fr = reducir(sub, m, 4, umbral)
        if hoja in OSCURAS:
            c = fr[..., :3].astype(int)
            claro = (c.min(axis=2) >= 200) & (c.max(axis=2) - c.min(axis=2) < 30)
            # solo se quita el blanco del borde, no los brillos del interior
            borde = claro & ~ndimage.binary_erosion(fr[..., 3] > 0, iterations=1)
            fr[borde] = 0
        if fr[..., 3].any():
            frames.append(fr)
    W = max(fr.shape[1] for fr in frames) + 2
    H = max(fr.shape[0] for fr in frames) + 2
    tira = np.zeros((H, W * len(frames), 4), np.uint8)
    for i, fr in enumerate(frames):
        h_, w_ = fr.shape[:2]
        ox = i * W + (W - w_) // 2
        oy = H - 1 - h_ if ancla == 'abajo' else (H - h_) // 2
        tira[oy:oy + h_, ox:ox + w_] = fr
    Image.fromarray(tira).save(os.path.join(salida, nombre + '.png'))
    return len(frames), W, H


if __name__ == '__main__':
    carpeta = sys.argv[1]
    salida = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'efectos')
    ruta_info = os.path.join(salida, 'info.json')
    info = json.load(open(ruta_info)) if os.path.exists(ruta_info) else {}
    nombres = sys.argv[2:] or list(E)
    for n in nombres:
        k, W, H = construir(n, carpeta, salida)
        info[n] = k
        print(n, k, W, H)
    json.dump(dict(sorted(info.items())), open(ruta_info, 'w'), indent=1)
    # el juego lee el nº de fotogramas de esta tabla (los .json sueltos no entran en la exportación web)
    gd = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'scripts', 'efectos_info.gd')
    with open(gd, 'w') as f:
        f.write('class_name EfectosInfo\nextends RefCounted\n## Generado por tools/recortar_elementos.py: nº de fotogramas de cada efecto de los elementos nuevos.\n\nconst FRAMES := {\n')
        for k, v in sorted(info.items()):
            f.write('\t"%s": %d,\n' % (k, v))
        f.write('}\n')
