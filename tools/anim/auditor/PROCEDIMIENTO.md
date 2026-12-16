# Procedimiento de auditoría de animaciones (Belatross)

El auditor es **independiente** del productor (`producir.py`, `validar.py`, recetas). No confía en su
validación: vuelve a medir desde los fotogramas y mira cada uno a ojo frente a la hoja de Lomi.
Definición del agente: `.claude/agents/auditor-animaciones.md`.

## Flujo para cada animación nueva o corregida

Norma de Lomi (14/12): el productor envía al auditor cada pose o animación ANTES de enseñársela a Lomi;
solo le llega lo APROBADO por el auditor, con su veredicto.

1. **Recibir**: `produccion_anim/GENERATED/<ID>/<arma>/` (fotogramas, `capa_arma.png`, `meta.json`).
2. **Medir**: `python3 tools/anim/auditor/auditor.py --ids <ID>`.
3. **Mirar**: `python3 tools/anim/auditor/galeria.py --ids <ID> --unicos --escala 5 --por-anim --salida /tmp/aud`
   y revisar cada fotograma con las celdas de Lomi al lado (98, 107, 87, 116, 113, 60…).
4. **Si hay imagen de referencia de Lomi**: compararla a la misma escala y con la silueta superpuesta
   (brazos, altura de manos, distancia al cuerpo, inclinación del tronco), no solo los puntos corregidos.
   Nunca aprobar por haber cumplido la lista de correcciones.
5. **Anotar** en `produccion_anim/AUDITORIA/revision_manual.json`: estado, errores (categoría, gravedad,
   fotogramas, texto) y cómo corregir.
6. **Informe**: `python3 tools/anim/auditor/informe.py` → `informe_auditoria.md`, `hoja_problemas.png`,
   `galeria/`, `estados.json`.
7. **Pedir correcciones concretas** al productor (qué fotograma, qué parte, por qué).
8. **Volver a revisar** la versión corregida desde el paso 2.
9. **Registrar** cada ronda en `produccion_anim/AUDITORIA/registro_revisiones.json` (versión, commit, estado, motivos).
10. **Autorizar** solo si queda APROBADA. La aprobación final para el juego sigue siendo de Lomi
   (`aprobar.py`); el auditor no la da ni la quita por su cuenta.

## Checklist (las 7 comprobaciones)

| categoría | qué se mira | automático | a ojo |
|---|---|---|---|
| Integridad | tamaño 128×96, nº de fotogramas, alfa 0/255, fotogramas vacíos | sí | — |
| Anatomía | celdas de la fila 5+ (sin auras 9.4, 9.11, 10.2, 10.5, 10.8 ni rayas 7.3, 7.5; fila 11 no es de Lomi), área del cuerpo frente a su celda (±12 %), brazos del grosor/largo de Lomi, codo y puño, hombro de origen | parcial | sí |
| Estilo | solo los 6 tonos de Lomi en el cuerpo, contorno de 1 px, sin costuras en la cintura | parcial | sí |
| Biomecánica | brazos que nacen del HOMBRO, nunca de la cara ni por delante de ella (Lomi 14/12); brazos cerca del cuerpo salvo en golpes; codos posibles, manos que agarran de verdad, equilibrio, piernas que sostienen | — | sí |
| Combate | escudo delante del cuerpo, arma lista para contraatacar, estela solo en el impacto, nada de estela en un bloqueo, peso del arma, cuerda y flecha del arco | parcial | sí |
| Perspectiva | el brazo lejano va por encima del cercano o no se ve; nunca asoma por debajo (Lomi 14/12); qué va delante/detrás en cada fotograma, arma o estela sobre la cara, cambios de plano justificados | parcial | sí |
| Continuidad | pies que no saltan, silueta sin cortes bruscos, arma que no gira >100° sin estela, anticipación-impacto-recuperación | sí | sí |

## Estados

- **APROBADA**: cumple todo.
- **CORREGIBLE**: errores que se arreglan sin rehacer la pose (estela, capa, unos píxeles, un intermedio).
- **RECHAZADA**: hay que reconstruir poses (error grave de anatomía, de lógica de combate o de continuidad).
- **PENDIENTE**: falta información (por ejemplo, la magia espera instrucciones de Lomi).

Gravedad de cada error: `grave` (bloquea), `media` (corregible), `aviso` (revisar, no bloquea).
Sin revisión visual, el informe nunca pone APROBADA.

## Reglas de conservación

- Nunca se sobrescriben los originales (`assets/sprites/heroe_poses.png`, `produccion_anim/ORIGINAL/`).
- No se modifican animaciones aprobadas sin permiso de Lomi; las correcciones se hacen en copias
  (`produccion_anim/AUDITORIA/correcciones/<ID>/vN/`) y se registran en `revision_manual.json`.
- No se integra nada pendiente de revisión. No se borra ninguna referencia.

## Corrección (cuando Lomi lo autorice)

- Primero la vía de Lomi: poses por partes de sus celdas (fila 5+), brazos con sus píxeles (`trasplante.py`).
- Si girar no basta: reconstrucción píxel a píxel con Python + Pillow siguiendo su perfil de brazo
  (grosor 5→4, contorno, tonos) y sus puños, como `trasplante.dibujar_brazo`.
- Nada de generación automática deficiente si la edición directa da mejor resultado.
- Herramientas instaladas: Python 3, Pillow, NumPy. LibreSprite (gratis) o Aseprite (de pago) son opcionales
  para retocar a mano; no se instalan sin permiso.

## Umbrales (en `auditor.py`, diccionario `U`)

`area_rel` 0,12 · `salto_pie` 3 px · `giro_max` 100° · `cara_px` 6 px · `escudo_detras_x` 32 (x de la celda).
