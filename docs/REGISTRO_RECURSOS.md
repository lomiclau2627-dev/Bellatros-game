# Registro de recursos visuales (faltantes, provisionales y entregados)

Lo rellena el área B al pedir y el área A al entregar. Un recurso = una fila. El `id` es el de la interfaz
(`docs/ESTRUCTURA_DE_TRABAJO.md` §3).

## Faltan (pedidos al área visual)
| id | tipo | para qué sistema | especificación (tamaño, fotogramas, fps, ancla) | pedido por (hilo) | fecha |
|---|---|---|---|---|---|
| ESP-02-2M | animación | combate con espada a dos manos (caminar) | celdas 48-53 con brazos a dos manos, 128x96, pie 64,93 | Recursos visuales (pendiente propio) | 13/12 |
| hoja_tierra | efectos | elementos: Tierra | hoja de efectos propia (hoy provisional) | Coordinación | 06/12 |
| hoja_luz | efectos | elementos: Luz | hoja de efectos propia (hoy provisional) | Coordinación | 06/12 |

## Provisionales en uso
| id | qué se usa en su lugar | dónde | sustituir cuando |
|---|---|---|---|
| efectos Tierra | roca de la hoja de magma sin lava | `scripts/estilos.gd` / `assets/efectos/` | llegue `hoja_tierra` |
| efectos Luz | piezas doradas de la hoja de curación | `scripts/estilos.gd` / `assets/efectos/` | llegue `hoja_luz` |
| magia (animaciones MAG) | estado PENDIENTE de auditoría | `animaciones/armas/catalogo.json` | auditoría + aprobación de Lomi |

## Entregados
| id | ruta | estado | PR | fecha |
|---|---|---|---|---|
| 22 animaciones (ESP-03, ESP-03-2M…) | `animaciones/armas/catalogo.json` | aprobada (otras 9 validadas) | #12 | 13-14/12 |
