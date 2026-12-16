# Limpieza de producción intermedia (16/12/2026, aprobada por Lomi y ejecutada)

Punto 9 del plan de la auditoría del 16/12. **Mover, nunca borrar.** Lomi lo aprobó el 16/12 a las 21:32 UTC;
los pasos 1 a 3 de §3 están hechos (zip comprobado: 1.168 archivos idénticos; 25 carpetas movidas, 276 archivos).

## 1. Repositorio: `produccion_anim/`

| Carpeta | Archivos | Tamaño | Qué es | Propuesta |
|---|---|---|---|---|
| `WORKING/` | 219 | 1,2 MB | poses clave de cada producción | **sacar de git** (se regenera) |
| `GENERATED/` | 655 | 6,5 MB | salida de `producir.py` (fotogramas, tiras, GIF, `meta.json`) | **sacar de git** (se regenera) |
| `VALIDATED/` | 294 | 2,6 MB | copia de lo que pasó `validar.py` | **sacar de git** (se regenera) |
| `APPROVED/` | 537 | 5,1 MB | lo aprobado por Lomi (26 animaciones) | se queda |
| `ORIGINAL/`, `REFERENCES/` | 6 | 0,4 MB | originales con SHA-256 | se quedan (intocables) |
| `recetas/`, `datos/`, `biblioteca/`, `MEZCLAS/` | 360 | 2,3 MB | fuentes para producir | se quedan |
| `AUDITORIA/`, `catalogo/`, `registro/`, `pruebas/` | 27 | 1,3 MB | informes y registro | se quedan |

Total que sale de git: **1.168 archivos, ~10,3 MB** (siguen en el historial de git).

### Qué se ha comprobado (16/12, rama de este PR, sin las tres carpetas)
- Godot 4.5 no lee `produccion_anim/` (`.gdignore`); el juego usa `assets/sprites/armas/` y
  `animaciones/armas/catalogo.json`, que **no cambian**.
- Las 12 escenas `tools/prueba_*.tscn` pasan con 0 fallos.
- Regeneración en una copia: `producir.py` + `validar.py` para los 37 pares id/arma rehacen los 1.168 archivos.
  `VALIDATED/` sale **idéntico píxel a píxel** (solo cambian fechas en informes y campos nulos en `meta.json`).
  `WORKING/` y `GENERATED/` también, **salvo HAC-01/03/04/06**: el código de poses por partes cambió después de
  aprobarlas y hoy producen píxeles algo distintos. No se pierde nada: la versión aprobada está en
  `APPROVED/` (idéntica a la `GENERATED/` actual) y el juego usa la exportada.

### Qué cambia al trabajar
- Antes de `auditor/auditor.py`, `auditor/galeria.py`, `auditor/informe.py`, `exportar.py` o `aprobar.py`, regenerar:
  ```
  python3 tools/anim/producir.py <ID> --arma <arma>
  python3 tools/anim/validar.py <ID> --arma <arma>
  ```
  (o `python3 tools/anim/pipeline.py`). Sin `VALIDATED/`, `exportar.py` quitaría del catálogo las 5 de magia
  «validada» (MAG-01/03/04/05/06), así que siempre validar antes de exportar.
- Copia exacta de las tres carpetas antes de quitarlas: `belatross/archivo/produccion_anim_intermedia_2026-12-16.zip`
  en los archivos del proyecto (se crea al aprobar).

## 2. Archivos del proyecto: `belatross/animaciones/` (49 carpetas, 28 MB)

Destino: `belatross/archivo/animaciones/<misma carpeta>/` (se mueve la carpeta entera, sin renombrar ni tocar archivos).
Ninguna herramienta ni el juego lee estas carpetas (`tools/anim` solo lee `belatross/referencias`, `sprites`,
`capturas` y `codigo`).

### Se mueven al archivo (25 carpetas, 276 archivos, ~13 MB)
| Familia | Carpetas | Vigente (se queda) |
|---|---|---|
| Dagas | `dagas`, `dagas_v2` … `dagas_v12` (12) | `dagas_v13` (vigente), `dagas_v14` (DAG-04 alternativa) |
| Espada y escudo | `espada_y_escudo`, `_v2`, `_v3` (3) | `espada_y_escudo_v4` |
| Lanza | `lanza`, `lanza_v2` (2) | `lanza_v3` |
| Espada a dos manos | `espada_2_manos`, `espada_2_manos_partes`, `espada_2m_v2`, `corte_vertical` (4) | `espada_2m_v3` |
| Magia de tierra | `magia_tierra_ataque`, `_v2`, `_v3` (3) | `magia_tierra_ataque_v4` |
| Auditoría fase 1 | `auditoria` (13/12; 5 de sus 6 archivos son copia exacta de `produccion_anim/catalogo/`) | `auditor` (14/12) |

### Se quedan (24 carpetas)
`ESP-03`, `arco`, `arco_v2`, `hacha`, `magia`, `correr_*` (6), `dagas_v13`, `dagas_v14`, `dagas_vestuario_punal`,
`espada_y_escudo_v4`, `lanza_v3`, `espada_2m_v3`, `magia_tierra_ataque_v4`, `auditor`, `biblioteca`,
`brazos_fieles`, `espadas_largas`, `meditar_bucle_y_constelacion`, `poses_de_lomi`.

Notas:
- **`arco` no se mueve**: `arco_v2` solo rehízo el disparo rápido; la guardia y el tensado vigentes están en `arco`.
- **`poses_de_lomi` no se mueve**: son las poses que Lomi guardó en el Mezclador (originales suyos, con su id).
  Coinciden píxel a píxel con `produccion_anim/MEZCLAS/` salvo `PEEGA1_kixe`, una versión anterior de PEEGA1
  (la vigente es `PEEGA1_mvfe`). Se deja todo como está.
- Dudosas que se quedan hasta que Lomi diga: `dagas_vestuario_punal`, `brazos_fieles`, `espadas_largas`, `biblioteca`.

## 3. Orden al aprobar
1. Crear el zip de `WORKING/`, `GENERATED/`, `VALIDATED/` en `belatross/archivo/` y comprobar que abre.
2. Mover las 25 carpetas a `belatross/archivo/animaciones/`.
3. Quitar el borrador del PR y fusionarlo.
4. Actualizar la línea de `CURRENT_STATUS.md` sobre entregas (las antiguas están en `belatross/archivo/`).
