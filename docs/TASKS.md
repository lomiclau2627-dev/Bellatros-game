# Tareas pendientes

Priorizadas dentro de cada área. Al abrir un hilo para una tarea, se usa la plantilla de encargo de
[ESTRUCTURA_DE_TRABAJO.md](ESTRUCTURA_DE_TRABAJO.md) §7. Al terminar, se borra la fila y se actualiza
[CURRENT_STATUS.md](CURRENT_STATUS.md). El detalle de cada animación está en CURRENT_STATUS §3.

## Integración (Coordinación)
| # | Tarea | Depende de |
|---|---|---|
| I1 | Fusionar la cadena de PR en `main` (6, luego 7→16, merge commit) | decisión de Lomi; orden en [CLASIFICACION_PR.md](CLASIFICACION_PR.md) |
| I2 | Sacar de git la producción intermedia de `produccion_anim/` (WORKING, GENERATED, VALIDATED) y dejar lo aprobado; mover (no borrar) versiones viejas a una carpeta de archivo | I1 y decisión de Lomi |
| I3 | Script que regenere CURRENT_STATUS §3 desde `catalogo.json` y `registro_revisiones.json` | I1 |
| I4 | Abrir los hilos «Sistemas y mecánicas» y «Futuras fases» cuando haya trabajo | — |

## Sistemas y mecánicas (área B)
| # | Tarea | Notas |
|---|---|---|
| S1 | Equipar armas en la partida normal (hoy solo en pruebas) | catálogo y `Personaje.equipar_arma` ya existen |
| S2 | Usar la animación de correr con arma (XXX-07) al moverse con arma | cuando Lomi apruebe las XXX-07 |
| S3 | Integrar el ataque de magia de tierra (PMTA1-12): restar el avance de 14 px con desplazamiento real; probar el tipo «mezcla» de `armas_anim.gd` en juego | cuando Lomi apruebe la v4 |
| S4 | Aplicar las secuencias corregidas en el Editor de sprites a `animaciones/*.json` | solo con la orden «aplica las secuencias» |
| S5 | Asignar control a ESP-06-2M (bloqueo) y revisar controles de armas | — |
| S6 | Fase 4 RPG: armas como objetos del inventario (hoy `Datos.OBJETOS` no tiene armas) | diseño en la memoria del proyecto |
| S7 | Mapa, misiones, inventario completo y guardado completo | diseño RPG aprobado el 06/12 |
| S8 | Sustituir las técnicas de afinidad provisionales y la IA local por el proveedor real | hilo «Habilidades con IA», archivado: reabrir con resumen |

## Recursos visuales (área A)
| # | Tarea | Notas |
|---|---|---|
| V1 | Presentar a Lomi (una tarjeta) las aprobadas por el auditor sin su visto bueno: magia de tierra v4 y correr XXX-07 de las 6 familias | — |
| V2 | Rehacer la guardia de dagas desde la pose PDB del Mezclador (hoy salen en Λ, deben ir en X) | auditor antes de Lomi |
| V3 | Hacha con las poses PHB y PHG1-4 del Mezclador; espada y escudo con PEEGA y PEEGE | aclarar con Lomi los prefijos A, GE y GA |
| V4 | Revisar con las reglas del hombro y la oclusión: ESC-01/06 v4, guardia 2M (1148/1149), hacha (1084) | auditor; una sola tarjeta a Lomi |
| V5 | Corregibles de la 1.ª auditoría: estela en anticipación (2M, hacha), estela en bloqueos, hacha sin peso, arco sin mano en la cuerda, LAN-03 estela tras el regatón | — |
| V6 | Pisada + puñetazos de Lomi: intermedios con las correcciones del auditor | método poses clave + intermedios |
| V7 | ESP-02-2M caminar | preguntar a Lomi de qué celdas sacar las piernas |
| V8 | Magia (salvo tierra) | esperar instrucciones de Lomi |
| V9 | Hojas de efectos propias de Tierra y Luz | pedirlas a Lomi ([REGISTRO_RECURSOS.md](REGISTRO_RECURSOS.md)) |
| V10 | Prendas equipables de Lomi como capas (pantalón, pechera, botas, guantes, casco, accesorio) | cuando Lomi termine sus personajes |
| V11 | Núcleo de luz animado: decidir si se aprueba y cómo se integra | efecto de UI, no necesita auditor |
| V12 | Unificar duplicados en los archivos del proyecto: dos copias de las poses de Lomi y dos carpetas de auditoría | mover, no borrar |
