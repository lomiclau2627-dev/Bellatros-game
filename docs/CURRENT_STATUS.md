# Estado actual de Belatross

Actualizado: **16/12/2026**. Este es el documento que se lee primero. Cada hilo, al terminar, actualiza aquí sus
filas (ver «Informe final» en [ESTRUCTURA_DE_TRABAJO.md](ESTRUCTURA_DE_TRABAJO.md) §7).

Leyenda de columnas:
- **Escrito**: el código o recurso existe en una rama.
- **Probado**: su prueba automática pasó en el hilo que lo hizo (no se ha repetido en esta revisión).
- **Integrado**: está en `main`. Hoy `main` sigue en el estado del 05/12 (5 commits); **nada de los PR 1-16 está
  fusionado**. La cadena de PR y su orden de fusión: [CLASIFICACION_PR.md](CLASIFICACION_PR.md).

## 1. Sistemas (área B, código)

| Sistema | Escrito | Probado | Integrado | PR | Dónde probar |
|---|---|---|---|---|---|
| Movimiento, salto, plataformas, menú (Mapa, Inventario, Meditar, Ajustes), táctil | sí | sí | parcial (base del 05/12) | 4, 6 | `tools/prueba_juego.tscn` |
| Combos de golpes y técnicas por dirección | sí | sí | no | 3 | `tools/prueba_golpes.tscn` |
| 15 elementos, ruleta de afinidad, efectos propios | sí | sí | no | 2 | `tools/prueba_elementos.tscn` |
| Editor de secuencias desde JSON (`secuencias.gd`) | sí | sí | no | 1 | escena principal |
| Atributos y nivel (RPG fase 2) | sí | sí | no | 5 | `tools/prueba_atributos.tscn` |
| Ropa y equipo (RPG fase 3), ropa visible por capas, pelo y ojos | sí (con piezas provisionales de Claude) | sí | no | 5, 3 | `tools/prueba_pelo.tscn` |
| «Mis hojas» (cargar hojas propias desde el dispositivo) | sí | sí | no | 6 | `tools/prueba_pelo.tscn` |
| Fluidez (interpolación de física) y NPC | sí | sí | no | 7 | `tools/prueba_fluidez.tscn`, `tools/prueba_npc.tscn` |
| Meditar: núcleos mágico/físico, ruleta por evolución | sí | sí | no | 8, 11 | `tools/prueba_nucleos.tscn`, `tools/prueba_meditar_visual.tscn` |
| Habilidades con IA (Iluminación), entrenamiento, modificaciones | sí (sin clave usa intérprete local provisional) | sí | no | 9, 10 | `tools/prueba_habilidades.tscn`, `tools/prueba_reinicio.tscn` |
| Meditar Fase 1 completa (fondo vivo, giro del núcleo, constelación, ventana de evolución, mejoras, Diario, subetapas) | sí | sí (148 ok) | no | 15 | `tools/probar_fase1.sh` |
| Presentación de Meditar con el núcleo y estrellas **actuales** del personaje | sí (16/12) | sí | no | 15 | `tools/probar_fase1.sh` |
| Animaciones de armas en juego (catálogo, capa de arma, solo «aprobada», bloqueo) | sí | sí (prueba_espadas 0 fallos) | no | 12 | `tools/prueba_espadas.tscn -- --comprobar` |
| Equipar armas en la partida normal | **no** (solo en pruebas) | — | no | — | — |
| Usar la animación de correr con arma al moverse | **no** | — | no | — | — |
| Ataque de magia de tierra en juego (avance real 14 px) y tipo «mezcla» en `armas_anim.gd` | parcial (tipo «mezcla» escrito, sin probar en juego) | no | no | 12 | — |
| Aplicar las correcciones de secuencias del Editor de sprites | **no** (espera la orden «aplica las secuencias») | — | no | — | — |
| Mapa, misiones, inventario completo, guardado completo | **no** (diseño aprobado) | — | no | — | — |

## 2. Recursos visuales (área A)

| Recurso | Estado | PR | Notas |
|---|---|---|---|
| Hoja base `heroe_poses.png` (de Lomi) y fondo de la ciudadela | aprobado | main | original: no se edita |
| 13 hojas de efectos por elemento | aprobadas | 2 | Tierra y Luz provisionales ([REGISTRO_RECURSOS.md](REGISTRO_RECURSOS.md)) |
| Núcleos de Meditar (referencias de Lomi) | aprobados | 11 | |
| Fondo de Meditar en bucle (UI-MED-FONDO-01) y estrella de constelación (UI-MED-CONST-01) | **aprobados por Lomi 14/12** | 16 | falta fusionar |
| Núcleo de luz animado (10 fotogramas de Lomi) | provisional | — | en archivos del proyecto (`belatross/efectos/nucleo_luz/`); no necesita auditor |
| Peinados, ojos y equipo visible de Claude | provisionales | 3 | se sustituirán por las prendas de Lomi |
| Animaciones de armas | ver §3 | 12 | |
| Prendas equipables propias | pendiente | — | Lomi sigue creando personajes |
| Magia (salvo tierra) | pendiente | — | esperando instrucciones de Lomi |

## 3. Animaciones de armas: versión vigente de cada una

Fuente de verdad: `animaciones/armas/catalogo.json` (rama del PR 12, `claude/project-thread-yoy6l3`, último
commit 5d1177b) y `produccion_anim/AUDITORIA/registro_revisiones.json` (rama del PR 13,
`claude/project-thread-xs5ijc`, último commit 6f85f05). Reglas: [ANIMATION_STANDARDS.md](ANIMATION_STANDARDS.md).

«Juego» = estado en el catálogo (solo «aprobada» entra en la partida). «Auditor» = último veredicto.

| Familia | ID | Acción | Juego | Versión vigente | Auditor | Correcciones de Lomi incorporadas / pendientes |
|---|---|---|---|---|---|---|
| Espada 1 mano | ESP-03 | ataque_1 | aprobada | v3 (variante) | CORREGIBLE (1.ª auditoría: método antiguo) | Lomi la aprobó 13/12 como variante; el combate con espada es a dos manos |
| Espada 2 manos | ESP-01-2M | guardia | aprobada | guardia 107 brazos -42° | CORREGIBLE (brazo no nace del hombro, 14/12) | «mantén la cabeza original»; brazos rectos 45° abajo. **Pendiente**: rehacer con las reglas del hombro |
| | ESP-03-2M / 04-2M / 05-2M / 06-2M | ataques y bloqueo | aprobadas | v5 del corte vertical (113 -20°) | CORREGIBLE (estela en anticipación y en bloqueo) | más recorrido hacia abajo, manos hasta las rodillas, estocada desde la cadera |
| | ESP-07-2M | correr (arma guardada) | validada | v4 (d2a7874) | APROBADA | falta Lomi |
| | ESP-02-2M | caminar | no existe | — | — | las celdas 48-53 son de 3/4; preguntar a Lomi de qué celdas sacar las piernas |
| Espada y escudo | ESC-01 / 03 / 05 / 06 | guardia, tajo, estocada, bloqueo | aprobadas (v4, 14/12 20:03) | v4 | **RECHAZADA** ESC-01 y ESC-06 en la 1.ª auditoría (anterior a la v4); pendiente revisar la v4 con las reglas del hombro | escudo delante y SIEMPRE tapa la mano; espada detrás; brazo cercano oculto; cabeza delante de los brazos; tajo con brazo 45°+ abajo |
| | ESC-07 | correr | validada | v4 | APROBADA | falta Lomi |
| Dagas | DAG-01 / 03 / 04 / 05 / 06 | guardia, tajo, puñalada, descendente, bloqueo | aprobadas | **v13** (f64e95c / 313e21b) | APROBADA (tras 13 rondas) | guardia = tronco y brazo cercano de 113 (-12°), brazo lejano oculto, piernas 98, dagas en X bajo el puño. DAG-04 v14 (cabeza 113) aprobada por el auditor pero **Lomi prefiere la v13** |
| | DAG-07 | correr | validada | v3 | APROBADA | falta Lomi |
| | guardia desde PDB | guardia | — | en curso | — | rehacer desde la pose PDB del Mezclador (con sus manos, salen en Λ, no en X) |
| Hacha | HAC-01 / 03 / 04 / 06 | guardia, tajo, golpe, bloqueo | aprobadas | reusa poses 2M | APROBADA HAC-01; CORREGIBLE el resto (sin peso propio, estela en bloqueo) | «de momento bien». **Pendiente**: hacer con PHB y PHG1-4 del Mezclador |
| | HAC-07 | correr | validada | v4 | APROBADA | falta Lomi |
| Lanza | LAN-01 / 03 / 04 / 06 | guardia, estocada, golpe alto, bloqueo | aprobadas | la del catálogo (14/12 15:22) | CORREGIBLE LAN-01/03; APROBADA LAN-04/06 | asta delante de todo salvo los puños; sin tapar el agarre |
| | LAN-07 | correr | validada | v3 | APROBADA | falta Lomi |
| Arco | ARC-01 / 03 / 04 | guardia, tensar y disparar, disparo rápido | aprobadas | la del catálogo (ARC-04 del 14/12 15:22) | APROBADA ARC-01; CORREGIBLE 03/04 (sin mano en la cuerda) | ARC-04 = primera parte del tensado |
| | ARC-07 | correr | validada | v4 | APROBADA | falta Lomi |
| Magia | MAG-01 / 03 / 04 / 05 / 06 | guardia, lanzar, invocar, escudo | validadas | v1 | PENDIENTE | **no aprobada**: Lomi dará instrucciones nuevas |
| Magia de tierra | PMTA1-12 | ataque normal | no está en el catálogo (poses del Mezclador) | **v4** (5d1177b) | APROBADA | 2 pisotones: el segundo es un paso (la pierna de atrás pasa delante y pisa, avance 14 px) + 2 puñetazos. Falta Lomi y la integración (sistemas) |
| Pisada + puñetazos (de Lomi) | 8 poses clave | — | — | v1 (Mezclador) | CORREGIBLE | piernas fijas tras pisar, golpes con brazo estirado, cabeza ±2 px, 1-2 intermedios |

Correr (XXX-07): celdas 54-59 enteras con el arma **guardada** (espalda o cinto), 15 fps. El Editor de sprites
tiene cambios de Lomi aún no aplicados: correr = solo fotogramas 1-4; `esp2m_guardia` termina con correr 80-84 +
corte 16; `esp_corte_h` termina 1,2,2,2; `tecnica_abajo` sin los 2 últimos.

Entregas de cada versión (GIF y tiras) en los archivos del proyecto, `belatross/animaciones/<familia>_vN/`.
Las versiones anteriores a la vigente son historial: no se vuelven a abrir.
Desde el 16/12 las 25 carpetas de versiones antiguas están en `belatross/archivo/animaciones/` y la producción
intermedia (`produccion_anim/WORKING`, `GENERATED`, `VALIDATED`) ya no va en git: se regenera con `tools/anim`
(copia en `belatross/archivo/produccion_anim_intermedia_2026-12-16.zip`). Ver [LIMPIEZA_PRODUCCION.md](LIMPIEZA_PRODUCCION.md).

## 4. Auditor de animaciones

- Agente: `.claude/agents/auditor-animaciones.md`; herramientas en `tools/anim/auditor/` (PR 13).
- Procedimiento y checklist: `tools/anim/auditor/PROCEDIMIENTO.md`. Registro de rondas:
  `produccion_anim/AUDITORIA/registro_revisiones.json`; 1.ª auditoría completa: `estados.json` e
  `informe_auditoria.md`.
- Pendiente del auditor: revisar ESC-01/06 v4, guardia 2M (celdas 1148/1149) y hacha (1084) con las reglas del
  hombro y la oclusión, y llevar a Lomi una sola tarjeta con lo que haya que rehacer.

## 5. Herramientas

| Herramienta | Estado | Dónde |
|---|---|---|
| Pipeline de animación (recetas, producir, validar, aprobar, biblioteca, trasplante, mezclador.py) | hecho | `tools/anim/` (PR 12), guía `tools/anim/LEEME.md` |
| Auditor automático | hecho | `tools/anim/auditor/` (PR 13) |
| Editor de sprites (artefacto, 37 animaciones y 55 poses) | hecho | fuente `tools/editor_sprites/`; enlace en la memoria del proyecto |
| Mezclador de poses (artefacto) | hecho | réplica `tools/anim/mezclador.py`; enlace en la memoria del proyecto |
| Creador de personajes y de NPC (artefactos) | hechos | `tools/creador_personajes/`, `tools/creador_npc/` |
| Creador de NPC final: encaje de brazos, pelos y cascos (16/12) | hecho, pendiente de confirmar por Lomi | `tools/creador_npc_final/` (metadato «ajustes», sin tocar PNG) |
| Panel de armas (63 armas del vestuario clasificadas, propuesta sin aprobar) | hecho | artefacto; datos en archivos del proyecto |

## 6. Demo publicada
Sale de una **fusión local** de ramas, no de `main`: hoy `nqf2q5` (PR 15) + `tutnxt` (PR 16) + `yoy6l3` (PR 12).
Cómo publicarla: [ARCHITECTURE.md](ARCHITECTURE.md) §5. Cuando la cadena esté en `main`, se publica desde `main`.
