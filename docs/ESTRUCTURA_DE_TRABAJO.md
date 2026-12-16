# Estructura de trabajo de Belatross

Norma permanente (Lomi, 14/12/2026). Todo hilo de Claude, agente y Pull Request la cumple.

## 1. Separación absoluta en dos áreas

| | A. Recursos visuales y contenido gráfico | B. Sistemas, funciones y mecánicas |
|---|---|---|
| Hace | sprites y personajes, animaciones, poses y spritesheets, edición y corrección de imágenes, importar y ordenar gráficos, armas/armaduras/efectos visuales, validación de anatomía, estilo, proporciones y coherencia, preparar recursos para el juego | programación de sistemas, combate, movimiento, Meditar/núcleos/afinidades, habilidades y progresión, inventario y equipo, IA enemiga, interacciones/misiones/diálogos, UI y menús funcionales, guardado/carga, cualquier función jugable |
| No hace | no implementa mecánicas que usen los recursos | no crea ni modifica recursos gráficos; usa los existentes o provisionales |
| Carpetas propias | `assets/sprites/`, `assets/efectos/`, `assets/meditar/*.png`, `referencias/`, `produccion_anim/`, `tools/anim/`, `tools/editor_sprites/`, `tools/creador_personajes/`, `tools/*_propios.py`, `tools/recortar_elementos.py`, `tools/limpiar_efectos.py`, `tools/preparar_meditar.py`, `animaciones/*.json` (datos de animación) | `scripts/`, `escenas/`, `npcs/`, `project.godot`, `export_presets.cfg`, `tools/prueba_*.gd/.tscn` (pruebas de sistemas), shaders de lógica de UI |
| Entrega | recurso + metadatos según la interfaz (§3) | código que lee esa interfaz |

Zonas compartidas: `animaciones/armas/catalogo.json` lo **genera** el área A (`tools/anim/exportar.py`) y lo
**lee** el área B (`scripts/armas_anim.gd`). Nadie lo edita a mano. `README.md` y `docs/` son de Coordinación.

## 2. Las 7 responsabilidades (hilos)

| # | Hilo | Área | Responsable de | No toca |
|---|---|---|---|---|
| 1 | Coordinación general | — | prioridades, planificación, abrir/renombrar hilos, orden de fusión de PR, esta norma | código ni gráficos |
| 2 | Recursos visuales y animaciones | A | producir, editar, importar y validar gráficos y animaciones; registrar entregas | mecánicas |
| 3 | Auditor de animaciones | A (independiente) | revisar anatomía, biomecánica, perspectiva, estilo; estados APROBADA/CORREGIBLE/RECHAZADA/PENDIENTE | no produce ni aprueba para el juego (eso es de Lomi) |
| 4 | Sistemas y mecánicas | B | combate, movimiento, equipo, inventario, IA enemiga, misiones, UI, guardado | sprites |
| 5 | Meditar y núcleos | B (subsistema) | lógica de Meditar, núcleos y afinidades | sus gráficos los pide al hilo 2 |
| 6 | Habilidades con IA y entrenamiento | B (subsistema) | Iluminación, composición de habilidades por IA, entrenamiento | efectos visuales nuevos (los pide al 2) |
| 7 | Futuras fases | — | planificar y, al ejecutar, abrir trabajo en A o B por separado | mezclar áreas |

Un subsistema puede tener hilo propio, pero siempre dentro de un área. No se duplican responsabilidades.

Agentes del repositorio: `.claude/agents/recursos-visuales.md` (hilo 2), `.claude/agents/sistemas-mecanicas.md`
(hilos 4, 5, 6), `.claude/agents/auditor-animaciones.md` (hilo 3).

## 3. Interfaz de intercambio entre áreas

El área A entrega; el área B consume. El contrato es de datos, nunca de código compartido.

### 3.1 Animación
Formato vigente (no cambiar sin acuerdo de ambas áreas): una entrada en `animaciones/armas/catalogo.json`
→ `animaciones.<nombre>` o, para otras animaciones, un JSON en `animaciones/` con los mismos campos:

```json
{
  "id": "ESP-03",                 // identificador estable, nunca se reutiliza
  "nombre": "Corte horizontal",
  "familia": "espada", "accion": "ataque_1",   // qué acción del sistema la usa
  "fps": 12, "bucle": false,
  "cuerpo": [98, 99, 100],        // fotogramas (celdas de la hoja)
  "capas": ["detras", "delante", "delante"],
  "impacto": [2],                 // fotogramas con daño / parada
  "cancelable_desde": 2,
  "desplazamiento_real_px": {"1": 3},
  "hitbox": {"2": [10, -40, 40, 30]},
  "efectos": [{"f": 2, "tipo": "estela"}],
  "lienzo": [128, 96], "pie": [64, 93], "volteable": true,
  "estado": "aprobada",           // borrador | validada | aprobada | rechazada | provisional
  "hojas_arma": {"espada_corta": "res://assets/sprites/armas/..."}
}
```
Duración = nº de fotogramas / `fps`. El juego solo usa `aprobada` (las pruebas pueden usar `validada`).

### 3.2 Sprite de objeto (arma, armadura, prenda)
`datos/<tipo>/<id>.json` (o el de `produccion_anim/datos/armas/`) con: `id`, `tipo`, `png` (ruta `res://`),
`tamano`, `ancla`/`empunadura` (px), `capa` (delante/detrás o índice), `familia`, `estado`. El sistema de equipo
solo referencia el `id`.

### 3.3 Efecto visual
`animaciones/<elemento>_<efecto>.json` con `id`, `png`, `fotogramas`, `fps`, `bucle`, `origen` (px). La lógica
(daño, área) vive en `scripts/`, no en el JSON del efecto.

## 4. Recursos provisionales y recursos que faltan

- El sistema debe funcionar sin el recurso definitivo: usa un **provisional** (forma simple, recolor, celda
  existente o el recurso más parecido ya aprobado) marcado `"estado": "provisional"`.
- El área B **no dibuja** el recurso que falta: lo apunta en [`docs/REGISTRO_RECURSOS.md`](REGISTRO_RECURSOS.md)
  (sección «Faltan») con id, uso, especificación y quién lo pide, y avisa a Coordinación.
- El área A lo produce en su propio PR, cambia la fila a «Entregado» y el área B sustituye el provisional
  por id (sin tocar el gráfico).
- Prohibido modificar recursos originales (hojas de Lomi, `produccion_anim/ORIGINAL/`) para resolver un problema
  de código.

## 5. Pull Requests

1 PR = 1 responsabilidad. Nunca mezclar recursos gráficos y mecánicas en el mismo PR salvo necesidad técnica
**documentada en el propio PR** (sección «Excepción»). Plantilla obligatoria: `.github/pull_request_template.md`
(responsabilidad, área, objetivo, archivos, validación, dependencias).

Etiquetas de título: `[visual]`, `[sistemas]`, `[docs]`, `[coordinación]`.

Reglas obligatorias:
1. No crear sprites en un PR de mecánicas.
2. No implementar mecánicas en un PR de recursos gráficos.
3. No modificar recursos originales para arreglar código.
4. No inventar gráficos si se pueden pedir al área visual.
5. No duplicar responsabilidades entre hilos.
6. No mezclar trabajos independientes por comodidad.
7. Mantener interfaces y formatos claros (§3).
8. Conservar la compatibilidad con recursos y sistemas existentes.
9. No cerrar PR ni borrar trabajo sin revisar su contenido.

## 6. Estado de los PR existentes (14/12/2026)

Ver [`docs/CLASIFICACION_PR.md`](CLASIFICACION_PR.md): clasificación de los PR 1-13, dependencias, orden de
fusión recomendado y cómo separar los mixtos a partir de ahora.
Después se abrieron PR 15 (Meditar Fase 1 completa, base PR 11) y PR 16 (`[visual]` fondo de Meditar, base PR 15):
la cadena tiene dos ramas desde el PR 11. Estado al día: [`docs/CURRENT_STATUS.md`](CURRENT_STATUS.md).

## 7. Límites de los hilos (Lomi, 16/12/2026)

Regla central: **un hilo = una entrega, y se cierra al aprobarse.** Lo permanente vive en el repositorio
(`docs/`), no en el chat. Motivo: cada paso de un hilo relee todo su contexto; un hilo largo cuesta por arrastrar
su historia, no por lo que produce.

1. **Un hilo por entrega**: una animación o familia de arma, o una tarea de sistemas. Si el objetivo cambia, se
   abre otro hilo.
2. **Relevo a ~100.000 tokens** de contexto o tras 2 entregas: el hilo se cierra y el siguiente empieza con un
   resumen de 10-20 líneas, no con la historia.
3. **No reabrir hilos largos tras horas** (la caché caduca a la hora y se reescribe todo el contexto): se abre uno
   nuevo con el resumen.
4. **Máximo 2 rondas de auditoría por entrega.** A la 3.ª sin aprobar, se para y se pregunta a Lomi con una sola
   imagen comparativa.
5. **Imágenes vistas una vez**: solo la versión actual y la referencia. Las versiones viejas no se vuelven a abrir.
6. **El Auditor trabaja en sesiones cortas**: una sesión nueva del agente `auditor-animaciones` por revisión; su
   criterio está en [`ANIMATION_STANDARDS.md`](ANIMATION_STANDARDS.md) y `tools/anim/auditor/PROCEDIMIENTO.md`,
   no en la memoria del chat.
7. **Informe final de 5 líneas** al cerrar un hilo (qué se hizo, dónde está, PR, qué falta, siguiente paso), que se
   vuelca en [`CURRENT_STATUS.md`](CURRENT_STATUS.md) y, si hay decisiones nuevas, en [`DECISIONS.md`](DECISIONS.md).
8. **Nunca en el chat**: historial de versiones, listas de archivos, decisiones antiguas ya superadas.

Qué lee cada pieza al empezar:

| Pieza | Vida | Lee | Entrega |
|---|---|---|---|
| Coordinación (chat del proyecto) | permanente | `CURRENT_STATUS.md`, `TASKS.md` | encargos de 5-10 líneas |
| Hilo de entrega visual | horas, una entrega | `ANIMATION_STANDARDS.md`, su fila de CURRENT_STATUS §3, referencia de Lomi | GIF + tira + veredicto del auditor |
| Auditor (agente) | una sesión por revisión | `ANIMATION_STANDARDS.md` + la entrega | veredicto en `registro_revisiones.json` |
| Hilo de sistemas | una tarea | `ARCHITECTURE.md` + archivos afectados | PR pequeño con pruebas |
| Hilo de integración | puntual | `CLASIFICACION_PR.md` | `main` actualizado |

### Plantilla de encargo (para abrir un hilo)
```
Objetivo: <una entrega concreta>
Área: A visual | B sistemas | docs
Lee: <documentos y archivos>
Referencia: <imagen o pose de Lomi, si aplica>
Rama base: <rama>
Terminado cuando: <criterio comprobable>
No toca: <lo que queda fuera>
Avisa a: <hilo que depende de esto>
```

