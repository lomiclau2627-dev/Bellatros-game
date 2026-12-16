# Sistema de animaciones por familias de armas (Belatross)

Produce, valida, exporta e integra animaciones de arma a partir de la hoja maestra del personaje
(`assets/sprites/heroe_poses.png`) sin redibujar el cuerpo. Todo es Python 3 + Pillow + NumPy.

## Carpetas (`produccion_anim/`, Godot no la importa: lleva `.gdignore`)
| carpeta | qué hay |
|---|---|
| `ORIGINAL/` | copias de los originales con su SHA-256 (`origen.json`). Nunca se editan. |
| `REFERENCES/` | referencia anatómica |
| `WORKING/` | poses clave de cada producción, para revisarlas (no va en git: se regenera) |
| `GENERATED/` | resultado de producir: fotogramas, hojas, `meta.json`, vistas previas (no va en git: se regenera) |
| `VALIDATED/` | lo que pasó el validador (pendiente de tu aprobación; no va en git: se regenera, valida antes de exportar) |
| `APPROVED/` | lo aprobado: es lo único que usa el juego |
| `REJECTED/` | lo que no pasó el validador o rechazaste, con su informe |
| `ENTRADA/` | deja aquí PNG de armas nuevas o JSON de metadatos |
| `catalogo/` | auditoría: catálogos, referencia visual, informe |
| `datos/` | `familias.json` y `armas/<id>.json` |
| `recetas/` | una receta por animación (poses clave, impacto, desplazamiento...) |
| `registro/` | `registro.jsonl` (qué originales, herramientas y modelos se usaron), último lote, pendientes |

## Comandos
```
python3 tools/anim/auditar.py                 # fase 1: auditoría (repetible)
python3 tools/anim/pipeline.py                # detecta cambios y hace todo lo que toque
nohup python3 tools/anim/pipeline.py --vigilar 30 > produccion_anim/registro/vigilar.log 2>&1 &   # en segundo plano
python3 tools/anim/producir.py ESP-03 --arma espada_corta
python3 tools/anim/validar.py ESP-03 --arma espada_corta
python3 tools/anim/aprobar.py ESP-03          # tu visto bueno → APPROVED → entra en el juego
python3 tools/anim/aprobar.py ESP-03 --rechazar "motivo"
python3 tools/anim/probar_sistema.py          # el validador detecta errores inyectados
godot --headless --fixed-fps 60 res://tools/prueba_espadas.tscn -- --comprobar
```
Escena de pruebas con ventana: `res://tools/prueba_espadas.tscn` (←/→ lado, ↑ animación, espacio, `.` paso a paso, L lenta, H hitbox, A arma).

## Cómo se hace cada fotograma
- **A reutilizar**: celdas de la hoja maestra desde la fila 5 (las 4 primeras no se usan, Lomi 13/12), píxel a píxel.
- **B poses nuevas por partes** (`poses.py`): sobre la guardia 98 se borra el brazo delantero y se redibuja (hombro, codo, puño) con el grosor, contorno y paleta del personaje; el resto queda intacto y el validador lo comprueba. En Godot van en `assets/sprites/armas/cuerpo_armas.png` (índices 1000+); las capas (pelo, ojos, ropa) se rehacen solas desde su celda base.
- **Arma**: se compone encima; el puño queda encima de la empuñadura.
- **C IA visual** (opcional, `ia_visual.py`): solo para poses que no existen. Sin clave no se usa.
- **D componer**: arma girada o en escorzo y estelas con contorno de 1 px, en Python.
- **E validar**: `validar.py` (dimensiones, alfa, paleta, cuerpo intacto, arma en la mano, saltos, pies,
  vacíos, hitbox, compatibilidad con Godot). Corrige lo sencillo, revalida y si no, a `REJECTED/`.
Primero se hacen las poses clave (`WORKING/`) y luego los intermedios (solo se interpola el arma si el cuerpo no cambia).

## Familias
Las armas de una familia comparten receta (movimiento, impacto, hitbox relativa); el sistema solo redibuja la
capa del arma. Un arma más larga que `largo_max` de su empuñadura, o asimétrica, pide receta propia.
Armas por PNG: se giran por vecino más cercano y conservan sus colores. La familia sale del nombre del
archivo (espada, hacha, lanza, arco, bastón...) o de la forma.

## En Godot
- `scripts/armas_anim.gd` (ArmasAnim) lee `animaciones/armas/catalogo.json`.
- El cuerpo usa la hoja maestra (ropa, pelo y ojos siguen funcionando); la capa del arma
  (`assets/sprites/armas/<anim>__<arma>.png`) va delante o detrás según el fotograma.
- `Personaje.equipar_arma(id)`; el héroe con arma ataca con la animación de su familia: daño en la ventana
  de impacto (una vez por enemigo), desplazamiento real por fotograma (no el del dibujo), efectos sincronizados
  (`Heroe.efecto_arma`), recuperación y vuelta al estado normal. Izquierda = volteo, hitbox incluida.
- El juego solo usa animaciones «aprobada». `ArmasAnim.permitir_validadas` solo lo activa la escena de pruebas.

## Herramientas externas
- **Aseprite** (19,99 $, de pago) o **LibreSprite** (gratis): cada hoja lleva `hoja_completa.aseprite.json`
  con fotogramas y etiquetas para abrirla o retocarla. No hace falta para producir.
- **Gemini** (Google AI Studio): `GEMINI_API_KEY`; ~0,034 $ por imagen 1K en los modelos de imagen más baratos.
  Su salida se trata como boceto: se normaliza a la escala, paleta, contorno y apoyo del personaje y se valida.

## Biblioteca maestra de poses (13/12)

Todo en `produccion_anim/biblioteca/`: una ficha por pose (`poses/<ID>.json`) con sus versiones (`poses/<ID>/vN.png`), el índice `biblioteca.json` y `fijadas.json` (la versión de cada pose que usa cada animación aprobada).

- Categorías: GUA guardia, MOV movimiento, ATQ ataques, DEF defensa, SAL saltos, DAN daño, REC recuperación, HAB habilidades.
- Tipos: `original` (celda de tu hoja, filas 5+, sin tocar) y `derivada` (brazos redibujados sobre la guardia 98; guarda su construcción).
- Las recetas nombran la pose por ID (`"cuerpo": "GUA-003"`); producir.py la resuelve con `biblioteca.resolver_receta`. Una animación aprobada usa siempre la versión fijada, aunque la pose tenga versiones nuevas.
- Para entrar, una pose pasa: anatomía y paleta, cuerpo intacto fuera de lo redibujado, brazos que nacen del hombro y que no sea un duplicado.

```
python3 tools/anim/biblioteca.py listar
python3 tools/anim/biblioteca.py hoja --cat HAB --estado borrador
python3 tools/anim/biblioteca.py aprobar HAB-021
python3 tools/anim/lote_poses_nuevas.py          # lote 1 de poses nuevas (borrador)
```

## Norma de Lomi (13/12): poses por partes de sus celdas

Desde el 13/12 toda pose nueva sale de partes de las celdas de Lomi (filas 5+): tronco y brazos de una celda y piernas de otra, unidas por la cintura (`trasplante.py`, spec `{'partes': True, 'arriba', 'piernas', 'agarre', ...}`). Los brazos solo se giran desde el hombro (RotSprite) y no se dibuja ningún brazo. Dentro de una animación se usan siempre las mismas piernas para que los pies no salten.

Recetas por familia: `recetas_partes.py` (espada a dos manos), `recetas_dagas.py`, `recetas_lanza.py`, `recetas_arco.py`, `recetas_hacha.py`, `recetas_escudo.py` y `recetas_magia.py`. Claves nuevas en las recetas: `arma2` (segunda arma), `capa2`, `arma2_id` (otra pieza, como el escudo), `tensa` (arco) y `cabeza_delante` (asta que cruza el cuerpo).

## Auditor independiente (14/12)

Supervisa la calidad de las animaciones sin producirlas ni aprobarlas: `tools/anim/auditor/` (procedimiento en
`PROCEDIMIENTO.md`) y agente `.claude/agents/auditor-animaciones.md`. Solo escribe en `produccion_anim/AUDITORIA/`.
```
python3 tools/anim/auditor/auditor.py            # medidas automáticas de todas las animaciones
python3 tools/anim/auditor/informe.py            # informe por tipo de error + hoja_problemas.png + galerías
python3 tools/anim/auditor/galeria.py --ids ESC-06 --unicos --escala 5 --por-anim --salida /tmp/aud
```
