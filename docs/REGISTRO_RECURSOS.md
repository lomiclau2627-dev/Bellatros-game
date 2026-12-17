# Registro de recursos visuales (faltantes, provisionales y entregados)

Lo rellena el área B al pedir y el área A al entregar. Un recurso = una fila. El `id` es el de la interfaz
(`docs/ESTRUCTURA_DE_TRABAJO.md` §3).

## Faltan (pedidos al área visual)
| id | tipo | para qué sistema | especificación (tamaño, fotogramas, fps, ancla) | pedido por (hilo) | fecha |
|---|---|---|---|---|---|
| ESP-02-2M | animación | combate con espada a dos manos (caminar) | celdas 48-53 con brazos a dos manos, 128x96, pie 64,93 | Recursos visuales (pendiente propio) | 13/12 |
| hoja_tierra | efectos | elementos: Tierra | hoja de efectos propia (hoy provisional) | Coordinación | 06/12 |
| hoja_luz | efectos | elementos: Luz | hoja de efectos propia (hoy provisional) | Coordinación | 06/12 |
| fondo_meditar_bucle | fondo animado | Meditar (`scripts/fondo_meditar.gd`) | bucle perfecto (el último fotograma empalma con el primero) de `referencias/meditar/arbol_noche.png`, 1376x768, fotogramas PNG numerados en `assets/ui/meditacion_bucle/`, 12 fps (`FondoMeditar.BUCLE_FPS`); estrellas, hierba, aura de la silueta, niebla y luciérnagas como hoy | Implementar sistema de meditación y núcleos | 14/12 |
| estrella_constelacion | sprite | Meditar › Núcleo físico (constelación) | estrella más pequeña y con menos detalle que `assets/meditar/estrella_poses.png`, diseño propio; 1 imagen PNG con alfa, cuadrada (~64 px), centrada, en `assets/meditar/estrella_constelacion.png` | Implementar sistema de meditación y núcleos | 14/12 |
| UI-MENU-ESPADA | sprite | Menú principal (puntero de la entrada elegida) | espada pequeña como la del diseño de Lomi, ~22x8 px a escala del juego (mejor x4), PNG con alfa en `assets/ui/menu/espada.png` | Sistemas: ojos, inventario y menú | 17/12 |

## Provisionales en uso
| id | qué se usa en su lugar | dónde | sustituir cuando |
|---|---|---|---|
| efectos Tierra | roca de la hoja de magma sin lava | `scripts/estilos.gd` / `assets/efectos/` | llegue `hoja_tierra` |
| efectos Luz | piezas doradas de la hoja de curación | `scripts/estilos.gd` / `assets/efectos/` | llegue `hoja_luz` |
| fondo de Meditar | capas animadas por código (no cierran un bucle exacto) | `scripts/fondo_meditar.gd` | llegue `fondo_meditar_bucle` (se usa solo al haber fotogramas) |
| estrellas de la constelación física | estrellas de la presentación (`estrella_poses.png`) | `scripts/nucleo_meditar.gd` | llegue `estrella_constelacion` (se usa sola al existir el archivo) |
| espada del menú | dibujada por código | `scripts/menu.gd _dibujar_espada` | llegue `UI-MENU-ESPADA` |
| magia (animaciones MAG) | estado PENDIENTE de auditoría | `animaciones/armas/catalogo.json` | auditoría + aprobación de Lomi |

## Entregados
| id | ruta | estado | PR | fecha |
|---|---|---|---|---|
| 22 animaciones (ESP-03, ESP-03-2M…) | `animaciones/armas/catalogo.json` | aprobada (otras 9 validadas) | #12 | 13-14/12 |
| UI-MENU-PERGAMINO | `assets/ui/menu/pergamino.png` (de `referencias/menu/pergamino_lomi.png` con `tools/preparar_pergamino.py`: solo se quita el fondo negro y se recorta) | de Lomi | 23 | 17/12 |
