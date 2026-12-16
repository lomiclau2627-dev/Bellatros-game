# Informe de auditoría de recursos — Belatross

Fecha: 2026-12-13T18:41:15Z · Herramienta: `tools/anim/auditar.py` (se puede repetir; no modifica originales).

## Resumen
- **140 PNG** analizados: 14 con rejilla detectada, 6 sin rejilla (sprites sueltos), 102 hojas de efectos.
- **28 animaciones** del personaje en código y JSON; 10 JSON de efectos.
- **28 capturas** de la demo (no son sprites).
- **0 sprites de armas**: las armas actuales son polígonos en código. La espada del piloto se dibuja con la paleta del personaje.
- Originales copiados a `produccion_anim/ORIGINAL/` con SHA-256 (`origen.json`).

## Hojas con rejilla
| archivo | tamaño | celda | llenas | vacías | duplicadas |
|---|---|---|---|---|---|
| repo:assets/sprites/cuerpo_base.png | 864×432 | 72 | 69 | 3 | 0 grupos |
| repo:assets/sprites/equipo/capucha.png | 864×864 | 72 | 124 | 20 | 22 grupos |
| repo:assets/sprites/equipo/piernas.png | 864×864 | 72 | 111 | 33 | 10 grupos |
| repo:assets/sprites/equipo/pies.png | 864×864 | 72 | 124 | 20 | 12 grupos |
| repo:assets/sprites/equipo/torso.png | 864×864 | 72 | 124 | 20 | 3 grupos |
| repo:assets/sprites/equipo/yelmo.png | 864×864 | 72 | 124 | 20 | 22 grupos |
| repo:assets/sprites/heroe_poses.png | 864×864 | 72 | 124 | 20 | 1 grupos |
| repo:assets/sprites/ojos.png | 864×864 | 72 | 122 | 22 | 22 grupos |
| repo:assets/sprites/pelos/coleta.png | 864×864 | 72 | 124 | 20 | 22 grupos |
| repo:assets/sprites/pelos/corto.png | 864×864 | 72 | 124 | 20 | 22 grupos |
| repo:assets/sprites/pelos/largo.png | 864×864 | 72 | 124 | 20 | 22 grupos |
| repo:assets/sprites/pelos/mono.png | 864×864 | 72 | 124 | 20 | 22 grupos |
| repo:assets/sprites/pelos/punta.png | 864×864 | 72 | 124 | 20 | 22 grupos |
| proyecto:belatross/sprites/base_limpia_72.png | 864×432 | 72 | 69 | 3 | 0 grupos |

## Imágenes sin rejilla
| archivo | tamaño | sprites | tamaño típico | uso |
|---|---|---|---|---|
| proyecto:belatross/sprites/vista_previa_limpia.png | 1728×864 | 71 | [68, 82] | vista previa de la hoja base |
| proyecto:belatross/referencias/base_poses_extra.png | 420×460 | 54 | [36, 43] | poses base de Lomi (estático, salto, caída...) |
| proyecto:belatross/referencias/menu_meditacion.png | 1376×768 | 234 | [13, 13] | referencia de interfaz (Meditar) |
| proyecto:belatross/referencias/solo_referencia_poses_1.png | 956×418 | 106 | [37, 46] | no se usa en producción (decisión previa del proyecto) |
| proyecto:belatross/referencias/solo_referencia_poses_2.png | 956×418 | 56 | [38, 45] | no se usa en producción (decisión previa del proyecto) |
| proyecto:belatross/referencias/tipos_cuerpo.png | 658×202 | 2 | [371, 99] | complexiones (razas) |

## Hoja maestra (`assets/sprites/heroe_poses.png`)
- Celda 72 × 72 confirmada por análisis (sin cruces de línea), 12 × 12, 124 celdas con figura.
- **Uso**: solo desde la fila 5 (celdas 48-116 de Lomi; 120-127 son barridos generados). Las filas 1-4 no se usan (Lomi, 13/12).
- Paleta: 6 tonos del personaje. Celdas con algún píxel fuera de esa paleta: [0, 99, 106, 109, 112, 115, 120, 121, 123, 124, 125, 126, 127] (auras de color de las técnicas y restos de 1-2 px en las primeras filas).
- Casi duplicadas (silueta ≥ 97 % igual): 3 pares, p. ej. [[12, 14, 0.993], [63, 122, 1.0], [80, 123, 0.972]].
- Celdas que ninguna animación usa: [2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 41, 42, 43, 44, 45, 46, 53, 64, 65, 66, 67, 68, 69, 75, 84, 87, 94, 96, 97, 105, 106, 109, 111, 112, 113, 115, 116].
- `cuerpo_base.png` (repo) y `sprites/base_limpia_72.png` (proyecto) son el mismo archivo: True.

## Animaciones existentes
- **aire**: salto_inicio, subir, caer
- **ataque sin arma**: golpe1_1, golpe1_2, golpe1_3, golpe2_1, golpe2_2, golpe2_3, golpe3_1, golpe3_2, golpe3_3
- **locomoción**: quieto, agachado, caminar, correr, frenar
- **postura**: carga, guardia, salto_completo
- **reacción**: dano, morir
- **técnica**: tecnica, tecnica_arriba, tecnica_abajo, tec_cortina, tec_oleada, tec_embestida

## Poses reutilizables para armas
- guardia: [98, 87, 84, 86]
- anticipacion_atras: [61, 63, 81, 89, 105]
- brazo_al_frente_medio: [116, 107, 113]
- brazo_extendido: [60, 104, 107]
- brazo_cruzado: [85, 65]
- brazos_en_alto: [90, 92, 114]
- agachado: [103, 83]
- caminar: [48, 49, 50, 51, 52, 53]
- correr: [54, 55, 56, 57, 58, 59]
- golpe_recibido: [95, 97]
- _nota: solo desde la fila 5 (celda 48): las 4 primeras filas no se usan (Lomi, 13/12)

## Equipo y armas
- Capas de ropa: capucha.png, piernas.png, pies.png, torso.png, yelmo.png (rejilla 72, alineadas con la hoja maestra).
- Peinados: coleta.png, corto.png, largo.png, mono.png, punta.png.
- Armas: ninguna en sprite. Forma vectorial en `scripts/magia.gd` (espada, lanza, hacha, daga).

## Duplicados entre archivos
- repo:assets/sprites/cuerpo_base.png = proyecto:belatross/sprites/base_limpia_72.png

## Comprimidos
- WOTU_sprites.zip: 52.0 MB · fuera de producción
- Belatross_codigo.zip: 2.5 MB · 233 entradas
- salida.zip: 66.5 MB · fuera de producción

## Incompletos / avisos
- No hay sprites de armas ni de escudo: la familia Espadas parte de un arma dibujada por el sistema.
- No hay poses con objeto en la mano: el arma se compone sobre poses de puño (el puño queda encima de la empuñadura).
- La 1.ª hoja (celdas 0-46) y la 2.ª (48-116) tienen sombreado algo distinto: cada animación usa poses de una sola hoja.

## Siguiente fase
Sistema de producción (`tools/anim/`) y piloto **ESP-03 corte horizontal** con espada de una mano.
