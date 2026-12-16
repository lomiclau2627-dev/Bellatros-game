# Clasificación de los PR abiertos (revisada 14/12/2026)

Revisados archivo por archivo (`git diff base...rama`). No se ha cerrado, fusionado ni borrado nada.

## Cómo están encadenados
- PR 1-5 salen de `main` y están **contenidos enteros en el PR 6** (sus commits son antecesores de su rama).
- PR 6 → 7 → 8 → 9 → 10 → 11 → 12 → 13 → 14 es una cadena: cada uno usa como base la rama del anterior.

## Tabla

| PR | Título (resumen) | Área | Qué toca | Depende de |
|---|---|---|---|---|
| 1 | Editor de sprites y secuencias desde JSON | **Mixto** | A: `tools/editor_sprites/`, `animaciones/*.json`, `tools/limpiar_efectos.py` · B: `scripts/secuencias.gd`, `heroe/enemigo/personaje.gd` | main |
| 2 | Los 15 elementos | **Mixto** | A: 83 recortes `assets/efectos/`, `tools/recortar_elementos.py` · B: `estilos.gd`, `magia.gd`, `vfx.gd`, menú, ruleta | main (arrastra 1) |
| 3 | Combos y técnicas más fluidos | **Mixto** | A: `assets/sprites/` (12), `golpes_fluidos.py`, `pelos/ojos/equipo_propio.py`, creador de personajes · B: combos en `heroe.gd`, pruebas | main (arrastra 1, 2) |
| 4 | Corrige fallos: menú, Iluminación, reaparición, táctil | **Sistemas** (lo propio) | B: `menu.gd`, `forja.gd`, `juego.gd`, `hud.gd` (arrastra recursos de 1-2) | main (arrastra 1, 2) |
| 5 | Fases 2 y 3 RPG: atributos, nivel, ropa y equipo | **Sistemas** (lo propio) | B: `datos.gd`, `personaje.gd`, `prueba_atributos` (arrastra 1-2) | main (arrastra 1, 2) |
| 6 | Juego completo en una rama | **Mixto** (agregado) | todo lo de 1-5 + «Mis hojas» (`mis_hojas.gd`) + README | main |
| 7 | Animaciones más fluidas y Creador de NPC | **Sistemas** (casi todo) | B: interpolación de física, `npc.gd`, diálogos, `npcs.json` · A leve: `tools/creador_npc/` (editor de aspecto por capas) | 6 |
| 8 | Meditar: núcleos (Fase 1, parte 1) | **Sistemas** | B: `nucleos*.gd`, `nucleo_visual.gd`, menú; 1 shader de UI | 7 |
| 9 | Habilidades con IA, entrenamiento | **Sistemas** | B: `habilidades*.gd`, `entrenamiento.gd`, `proveedor_ia.gd` | 8 |
| 10 | Cierre Fase 1: afinidad y reinicio | **Sistemas** | B: `habilidades*.gd`, `forja.gd`, `prueba_reinicio` | 9 |
| 11 | Meditar: núcleos fieles a las referencias | **Mixto** | A: `assets/meditar/*.png`, `referencias/meditar/`, `tools/preparar_meditar.py` · B: `nucleo_meditar.gd`, `nucleo_visual_datos.gd`, menú | 10 |
| 12 | Animaciones de armas y piloto ESP-03 | **Mixto** (el mayor) | A: ~1.750 archivos (`produccion_anim/`, `tools/anim/`, `assets/sprites/armas/`, catálogo) · B: `armas_anim.gd`, ataque/bloqueo en `heroe.gd`, `personaje.gd`, `hud.gd`, acción «bloquear», `prueba_espadas` | 11 |
| 13 | Auditor de animaciones | **Visual** (auditor) | `.claude/agents/auditor-animaciones.md`, `tools/anim/auditor/`, `produccion_anim/AUDITORIA/` | 12 |
| 14 | Estructura de trabajo (este) | **Docs** | `docs/`, `.claude/agents/`, `CLAUDE.md`, plantilla de PR | 13 |

Por hilo responsable: visual = 13 (y la parte A de 1, 2, 3, 11, 12); sistemas = 4, 5, 7, 8 (Meditar), 9, 10
(Habilidades IA), parte B de 1, 2, 3, 11, 12.

## Orden de fusión recomendado
1. **PR 6** a `main` con *merge commit* (no squash). Así PR 1-5 quedan dentro de `main`; GitHub suele marcarlos
   como fusionados solos. Si no, revisar que no tengan nada extra y cerrarlos (tras revisión, decisión de Lomi).
2. Después, en orden, **7, 8, 9, 10, 11, 12, 13, 14**: al fusionar cada uno, GitHub cambia la base del siguiente a
   `main` (si no, cambiarla a mano). Merge commit, no squash, para no romper la cadena.
3. Antes de cada fusión: prueba headless de su escena (`tools/prueba_*.tscn`) en 0 fallos.

## Mixtos: propuesta
Reescribir la historia de PR ya encadenados rompería los siguientes y arriesga perder trabajo. Propuesta:
- **PR 1, 2, 3, 6, 7, 11**: se aceptan como *excepción histórica* (anteriores a la norma). No se dividen.
- **PR 12** (el único grande que mezcla): se puede dividir sin cerrar el original en
  - 12-A `[visual]` `produccion_anim/`, `tools/anim/`, `assets/sprites/armas/`, `animaciones/armas/catalogo.json`, `.gitignore`;
  - 12-B `[sistemas]` `scripts/armas_anim.gd`, `heroe.gd`, `personaje.gd`, `hud.gd`, `juego.gd`, `datos.gd`, `tools/prueba_espadas.*` (depende de 12-A).
  Solo si Lomi lo pide; si no, se fusiona tal cual como excepción documentada.
- A partir de ahora toda la norma de `docs/ESTRUCTURA_DE_TRABAJO.md` es obligatoria.
