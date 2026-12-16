# Arquitectura técnica

Godot **4.5**, GDScript, export **Web nothreads**. Escena principal: `escenas/juego.tscn`.
Autoloads: `Datos` (`scripts/datos.gd`) y `VFX` (`scripts/vfx.gd`). Las rutas citadas existen en la cadena de PR
(ver [CURRENT_STATUS.md](CURRENT_STATUS.md)); `main` aún solo tiene la base del 05/12.

## 1. Scripts principales (`scripts/`)

| Grupo | Archivos | Qué hace |
|---|---|---|
| Partida | `juego.gd`, `inicio.gd`, `hud.gd`, `ui.gd` | nivel, personalización y ruleta antes de jugar, HUD y botones táctiles |
| Personajes | `personaje.gd`, `heroe.gd`, `enemigo.gd`, `npc.gd` | base común (capas de pelo/ropa/ojos, `equipar_arma`), héroe (combos `golpeN_M`, técnicas, impactos), IA enemiga, NPC con diálogo |
| Animación | `secuencias.gd`, `armas_anim.gd` | secuencias desde `animaciones/*.json`; animaciones de arma desde `animaciones/armas/catalogo.json` (solo «aprobada») |
| Magia y elementos | `magia.gd`, `estilos.gd`, `vfx.gd`, `efectos_info.gd`, `receta.gd`, `orbita_armas.gd` | 15 elementos, papel de cada uno, efectos, recetas de técnica |
| Menú | `menu.gd` | Mapa, Inventario, Meditar, Ajustes; la entrada se gestiona en `_unhandled_input` (Esc vuelve atrás) |
| Meditar | `nucleos.gd`, `nucleos_datos.gd`, `nucleo_meditar.gd`, `nucleo_visual.gd`, `nucleo_visual_datos.gd`, `fondo_meditar.gd` | núcleos mágico/físico, evolución, presentación, fondo en capas |
| Habilidades | `forja.gd` (Iluminación), `habilidades.gd`, `habilidades_datos.gd`, `proveedor_ia.gd`, `entrenamiento.gd` | creación de habilidades por IA (proveedor intercambiable; sin clave, intérprete local), zona de entrenamiento |
| Datos y hojas | `datos.gd`, `mis_hojas.gd` | objetos, `ASPECTO`/`ORDEN_CAPA`, atributos, guardado de hojas propias en `user://hojas` |

## 2. Datos

| Ruta | Contenido | Lo escribe |
|---|---|---|
| `assets/sprites/heroe_poses.png` | hoja maestra de Lomi (12 filas; 120-127 = barridos de Claude) | nadie (original) |
| `assets/sprites/armas/` | capas de arma por animación (`<anim>__<arma>.png`, lienzo 128x96, pie 64,93) | área A |
| `animaciones/*.json` | secuencias del Editor de sprites | área A (con la orden de Lomi) |
| `animaciones/armas/catalogo.json` | interfaz A→B de animaciones de arma | `tools/anim/exportar.py` |
| `npcs/npcs.json` | NPC fijos | Creador de NPC |
| `produccion_anim/` | producción intermedia de animaciones (`.gdignore`, Godot no la importa) | área A |

Interfaz entre áreas (campos de animación, objeto y efecto): [ESTRUCTURA_DE_TRABAJO.md](ESTRUCTURA_DE_TRABAJO.md) §3.

## 3. Herramientas (`tools/`)
- Recursos (área A): `tools/anim/` (pipeline de animación, guía `tools/anim/LEEME.md`), `tools/anim/auditor/`,
  `editor_sprites/`, `creador_personajes/`, `creador_npc/`, `*_propios.py`, `recortar_elementos.py`,
  `preparar_meditar.py`, `preparar_fondo_meditar.py`.
- Pruebas (área B): `tools/prueba_*.tscn` y `tools/probar_fase1.sh`.

## 4. Pruebas
Godot no viene instalado en los contenedores de Claude: descargar la 4.5 de las releases de GitHub.
```
godot --headless --fixed-fps 60 res://tools/prueba_<sistema>.tscn      # termina con fallos=0
godot --headless --fixed-fps 60 res://tools/prueba_espadas.tscn -- --comprobar
bash tools/probar_fase1.sh                                              # Meditar Fase 1 (148 comprobaciones)
godot --headless res://tools/prueba_reinicio.tscn -- --fase=1 ; ... -- --fase=2   # guardado entre procesos
```
Capturas: `xvfb-run godot ... -- --capturas=<dir>`. Parámetros de la web: `?lento=0.2` (cámara lenta),
`?elem=hielo` (elemento inicial), `?pj=<código BT1.>` (personaje).

## 5. Publicar la demo web
1. Exportar solo el paquete: `godot --headless --export-pack "Web" index.pck` (no necesita plantillas).
   Si cambia el motor: plantilla `web_nothreads_release.zip` sacada del `.tpz` en streaming (el proxy no deja
   pedir rangos).
2. Los artefactos sirven pocos tipos y como mucho 15 MB por binario: `index.wasm` va con gzip como
   `motor.wasm` y el `.pck` como `datos.wasm`; el `index.html` propio los descomprime. Actualizar `fileSizes`.
3. Publicar desde la rama que tenga todo (hoy la fusión local de PR 12 + 15 + 16; tras fusionar, `main`).
Enlaces de la demo y de los artefactos: en la memoria del proyecto, no en el repo.
