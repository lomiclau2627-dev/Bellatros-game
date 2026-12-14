# Auditoría de animaciones de Belatross

Fecha: 2026-12-14 · Base revisada: commit `09bff44` · Auditor independiente del productor: no ha modificado ninguna animación ni ningún estado del juego.

Método: medidas automáticas (`tools/anim/auditor/auditor.py`) + revisión visual de cada fotograma ampliado frente a las celdas de Lomi (`revision_manual.json`). Imagen: `hoja_problemas.png`; galerías completas por familia en `galeria/`.

## Estado de cada animación

| animación | nombre | estado en el juego | auditoría | error principal |
|---|---|---|---|---|
| ESC-01 | Guardia con espada y escudo | validada | **RECHAZADA** | En la guardia el escudo está a la espalda (detrás del hombro trasero), no entre el personaje y la amenaza |
| ESC-06 | Bloqueo con el escudo | validada | **RECHAZADA** | El escudo salta de la espalda al frente en un solo fotograma (se teletransporta), y vuelve igual en f8 |
| ARC-03 | Tensar y disparar | aprobada | **CORREGIBLE** | La cuerda tensada llega al pecho o a la cara pero la mano trasera no está en ella |
| ARC-04 | Disparo rápido | aprobada | **CORREGIBLE** | En el disparo no se ven ni la cuerda ni la flecha, y la mano trasera no aparece |
| DAG-03 | Tajo cruzado | aprobada | **CORREGIBLE** | La daga delantera gira 115° de golpe entre f1 y f2 sin estela (se teletransporta) |
| DAG-06 | Bloqueo cruzado | aprobada | **CORREGIBLE** | El cuerpo pasa en un fotograma de perfil con piernas abiertas a casi de frente con piernas juntas: cambio de perspectiva y salto de pies |
| ESC-03 | Tajo con espada y escudo | validada | **CORREGIBLE** | El escudo se queda a la espalda durante todo el tajo; en un ataque con escudo, este sigue cubriendo el frente |
| ESC-05 | Estocada con escudo | validada | **CORREGIBLE** | Estocada con el escudo detrás de la espalda: el personaje ataca sin cubrirse |
| ESP-01-2M | Guardia a dos manos | aprobada | **CORREGIBLE** | Al girar los brazos de la 107 (-42°) el cuerpo pierde un 12-15% de área: el brazo cercano queda más fino que en la hoja y se pierde el hombro trasero |
| ESP-03 | Corte horizontal | aprobada | **CORREGIBLE** | Variante a una mano hecha con el método antiguo (brazo redibujado sobre la 98 con poses.py), un método que Lomi rechazó el 13/12 |
| ESP-03-2M | Corte horizontal a dos manos | aprobada | **CORREGIBLE** | La espada pasa de la guardia baja a estar sobre la cabeza en un fotograma (salto de unos 150°) |
| ESP-04-2M | Corte vertical a dos manos | aprobada | **CORREGIBLE** | Estela en la anticipación (f1) |
| ESP-05-2M | Estocada a dos manos | aprobada | **CORREGIBLE** | La estela recta de la estocada pasa por delante de la cara |
| ESP-06-2M | Bloqueo a dos manos | aprobada | **CORREGIBLE** | El bloqueo dibuja una estela de golpe grande: un bloqueo frena, no barre |
| HAC-03 | Tajo horizontal con hacha | aprobada | **CORREGIBLE** | Mismas poses y ritmo que la espada (15 f a 24 fps): el hacha no transmite peso (falta una anticipación más larga y un arrastre tras el impacto) |
| HAC-04 | Hachazo de arriba abajo | aprobada | **CORREGIBLE** | Copia de la espada: sin peso propio del hacha |
| HAC-06 | Bloqueo con el asta | aprobada | **CORREGIBLE** | Bloquea con el hacha vertical como si fuera una espada y con estela de golpe; un bloqueo con el asta la pone atravesada delante del cuerpo |
| LAN-01 | Guardia con lanza | aprobada | **CORREGIBLE** | El asta cruza la cara a la altura de la boca; sujeta con las manos a la altura del pecho pasaría bajo la barbilla |
| LAN-03 | Estocada larga | aprobada | **CORREGIBLE** | La estela sale por detrás del regatón, a la espalda: parece una segunda punta |
| MAG-01 | Guardia mágica | validada | **PENDIENTE** | — |
| MAG-03 | Lanzar con una mano | validada | **PENDIENTE** | — |
| MAG-04 | Lanzar con las dos manos | validada | **PENDIENTE** | — |
| MAG-05 | Invocar en alto | validada | **PENDIENTE** | — |
| MAG-06 | Escudo mágico | validada | **PENDIENTE** | 'Escudo mágico' sin barrera visible: el efecto no tiene origen ni forma de escudo |
| ARC-01 | Guardia con arco | aprobada | **APROBADA** | — |
| DAG-01 | Guardia con dagas | aprobada | **APROBADA** | — |
| DAG-04 | Puñalada | aprobada | **APROBADA** | — |
| DAG-05 | Golpe descendente | aprobada | **APROBADA** | — |
| HAC-01 | Guardia con hacha | aprobada | **APROBADA** | — |
| LAN-04 | Golpe alto con la lanza | aprobada | **APROBADA** | — |
| LAN-06 | Bloqueo con el asta | aprobada | **APROBADA** | — |

Resumen: RECHAZADA 2, CORREGIBLE 17, PENDIENTE 5, APROBADA 7

## Errores por tipo

### Anatomía

- **ESC-03** f4-f6 (aviso): Brazo dibujado de cero (permitido por Lomi): grosor y contorno correctos, pero el puño de la celda 60 queda más grande y cuadrado que los puños de la 87.
- **ESP-01-2M** f0-f8 (media): Al girar los brazos de la 107 (-42°) el cuerpo pierde un 12-15% de área: el brazo cercano queda más fino que en la hoja y se pierde el hombro trasero.
- ESP-01-2M  (auto, media): pose 1148: el cuerpo tiene -12% de área frente a su celda 107 (miembros alargados, engordados o recortados)
- ESP-01-2M  (auto, media): pose 1149: el cuerpo tiene -15% de área frente a su celda 107 (miembros alargados, engordados o recortados)
- **ESP-03** f1-f14 (media): Variante a una mano hecha con el método antiguo (brazo redibujado sobre la 98 con poses.py), un método que Lomi rechazó el 13/12. No respeta la norma de poses por partes.
- ESP-03  (auto, media): pose 1000: brazo redibujado con el método antiguo (poses.py), que Lomi rechazó el 13/12; rehacer por partes de sus celdas
- ESP-03  (auto, media): pose 1001: brazo redibujado con el método antiguo (poses.py), que Lomi rechazó el 13/12; rehacer por partes de sus celdas
- ESP-03  (auto, media): pose 1002: brazo redibujado con el método antiguo (poses.py), que Lomi rechazó el 13/12; rehacer por partes de sus celdas
- ESP-03  (auto, media): pose 1003: brazo redibujado con el método antiguo (poses.py), que Lomi rechazó el 13/12; rehacer por partes de sus celdas
- ESP-03  (auto, media): pose 1004: brazo redibujado con el método antiguo (poses.py), que Lomi rechazó el 13/12; rehacer por partes de sus celdas
- ESP-03  (auto, media): pose 1005: brazo redibujado con el método antiguo (poses.py), que Lomi rechazó el 13/12; rehacer por partes de sus celdas
- ESP-03  (auto, media): pose 1006: brazo redibujado con el método antiguo (poses.py), que Lomi rechazó el 13/12; rehacer por partes de sus celdas
- **ESP-03-2M** f0-f14 (media): Hereda la pose 1148 (brazos adelgazados).
- ESP-03-2M  (auto, media): pose 1148: el cuerpo tiene -12% de área frente a su celda 107 (miembros alargados, engordados o recortados)
- **ESP-04-2M** f0-f13 (media): Hereda la pose 1148.
- ESP-04-2M  (auto, media): pose 1148: el cuerpo tiene -12% de área frente a su celda 107 (miembros alargados, engordados o recortados)
- ESP-05-2M  (auto, media): pose 1148: el cuerpo tiene -12% de área frente a su celda 107 (miembros alargados, engordados o recortados)
- ESP-06-2M  (auto, media): pose 1148: el cuerpo tiene -12% de área frente a su celda 107 (miembros alargados, engordados o recortados)

### Estilo

- **ESC-06** f2-f7 (media): Costura visible en la cintura (empalme tronco 107 + piernas 98): línea de contorno que corta el vientre.

### Biomecánica

- **ARC-03** f2-f6 (media): La cuerda tensada llega al pecho o a la cara pero la mano trasera no está en ella.
- **LAN-03** f4-f5 (media): En la estocada solo se ve la mano delantera; la trasera no agarra el asta.

### Lógica de combate

- **ARC-03** f2-f6 (media): La flecha solo tiene la punta: falta el astil entre la cuerda y el arco.
- **ARC-03** f7-f10 (aviso): Tras soltar no se ve la cuerda.
- **ARC-04** f4-f6 (media): En el disparo no se ven ni la cuerda ni la flecha, y la mano trasera no aparece.
- **DAG-01** f0-f8 (aviso): La daga trasera apunta hacia atrás y abajo: protege poco, pero es una guardia válida.
- **DAG-06** f2-f7 (aviso): Hojas hacia el suelo (lo pidió Lomi): protegen las piernas pero no el pecho ni la cabeza.
- **ESC-01** f0-f8 (grave): En la guardia el escudo está a la espalda (detrás del hombro trasero), no entre el personaje y la amenaza. Una guardia de espada y escudo pone el escudo delante del cuerpo.
- ESC-01 f0-f8 (auto, grave): el escudo queda a la espalda del personaje (no está entre él y la amenaza)
- **ESC-03** f0-f10 (media): El escudo se queda a la espalda durante todo el tajo; en un ataque con escudo, este sigue cubriendo el frente.
- **ESC-03** f2 (media): Estela de golpe en la anticipación (f2): se lee como un segundo ataque.
- ESC-03 f2 (auto, media): estela de golpe fuera de la ventana de impacto (en la anticipación o la recuperación se lee como un ataque)
- ESC-03 f0-f10 (auto, media): el escudo queda a la espalda del personaje (no está entre él y la amenaza)
- **ESC-05** f0-f8 (media): Estocada con el escudo detrás de la espalda: el personaje ataca sin cubrirse.
- ESC-05 f0-f8 (auto, media): el escudo queda a la espalda del personaje (no está entre él y la amenaza)
- **ESC-06** f2-f7 (grave): La espada está pintada por delante del escudo y en el mismo puño: queda entre el escudo y el enemigo y no está recogida para contraatacar.
- **ESC-06** f2-f7 (media): El escudo queda a la altura del vientre, de canto: la cabeza y el pecho quedan descubiertos.
- ESC-06 f0-f8 (auto, media): el escudo queda a la espalda del personaje (no está entre él y la amenaza)
- **ESP-03** f1-f10 (media): Estela en la anticipación (f1) y en la recuperación (f10).
- ESP-03 f1-f10 (auto, media): estela de golpe fuera de la ventana de impacto (en la anticipación o la recuperación se lee como un ataque)
- **ESP-03-2M** f1-f2 (media): La estela grande aparece al armar el golpe (f1-f2), no en el tajo: parece que golpea hacia atrás.
- ESP-03-2M f1-f9 (auto, media): estela de golpe fuera de la ventana de impacto (en la anticipación o la recuperación se lee como un ataque)
- **ESP-04-2M** f1 (media): Estela en la anticipación (f1).
- ESP-04-2M f1 (auto, media): estela de golpe fuera de la ventana de impacto (en la anticipación o la recuperación se lee como un ataque)
- **ESP-06-2M** f2 (media): El bloqueo dibuja una estela de golpe grande: un bloqueo frena, no barre.
- ESP-06-2M f2 (auto, media): el bloqueo dibuja estela de golpe: un bloqueo no barre, frena
- **HAC-03** f0-f14 (media): Mismas poses y ritmo que la espada (15 f a 24 fps): el hacha no transmite peso (falta una anticipación más larga y un arrastre tras el impacto).
- **HAC-03** f1-f2 (media): Estela al armar el golpe.
- HAC-03 f1-f9 (auto, media): estela de golpe fuera de la ventana de impacto (en la anticipación o la recuperación se lee como un ataque)
- **HAC-04** f0-f13 (media): Copia de la espada: sin peso propio del hacha.
- **HAC-04** f1 (media): Estela en la anticipación.
- HAC-04 f1 (auto, media): estela de golpe fuera de la ventana de impacto (en la anticipación o la recuperación se lee como un ataque)
- **HAC-06** f2-f7 (media): Bloquea con el hacha vertical como si fuera una espada y con estela de golpe; un bloqueo con el asta la pone atravesada delante del cuerpo.
- HAC-06 f2 (auto, media): el bloqueo dibuja estela de golpe: un bloqueo no barre, frena
- **LAN-03** f4-f5 (media): La estela sale por detrás del regatón, a la espalda: parece una segunda punta.
- **MAG-01**  (aviso): Lomi dará otras instrucciones para la magia.
- **MAG-05** f2-f6 (aviso): 'Invocar en alto' con un solo brazo y un orbe pequeño: poca intención.
- **MAG-06** f2-f6 (media): 'Escudo mágico' sin barrera visible: el efecto no tiene origen ni forma de escudo.

### Perspectiva y oclusión

- **DAG-06** f1-f2 (media): El cuerpo pasa en un fotograma de perfil con piernas abiertas a casi de frente con piernas juntas: cambio de perspectiva y salto de pies.
- **ESC-01** f0 (media): El escudo se pinta 'delante' en la capa, pero está en el lado de la espalda: está delante en el dibujo, no delante del cuerpo respecto al enemigo.
- **ESC-05** f4-f7 (media): La estela recta de la estocada tapa la cara (empieza dentro de la cabeza, no en las manos).
- **ESP-05-2M** f5-f7 (media): La estela recta de la estocada pasa por delante de la cara.
- **ESP-05-2M** f1-f5 (aviso): La espada cambia de plano (delante/detrás) sin girar entre f1-f2 y f4-f5.
- **ESP-06-2M** f2-f7 (media): La guarnición queda justo delante de la cara: el personaje se tapa los ojos.
- **LAN-01** f0-f8 (media): El asta cruza la cara a la altura de la boca; sujeta con las manos a la altura del pecho pasaría bajo la barbilla.
- **LAN-03** f0-f8 (aviso): El asta tapa la cara en todos los fotogramas.

### Continuidad

- **DAG-03** f1-f2 (media): La daga delantera gira 115° de golpe entre f1 y f2 sin estela (se teletransporta).
- DAG-03 f1-f2 (auto, media): el arma gira 115° de golpe entre f1 y f2 sin estela (se teletransporta)
- **ESC-06** f1-f2 (grave): El escudo salta de la espalda al frente en un solo fotograma (se teletransporta), y vuelve igual en f8.
- **ESP-03-2M** f0-f1 (media): La espada pasa de la guardia baja a estar sobre la cabeza en un fotograma (salto de unos 150°).
- **LAN-04** f4-f5 (aviso): Cambio de silueta fuerte en el golpe (es el impacto; aceptable).

### Integridad

- Sin errores detectados.

## Cómo corregir (propuesta, sin aplicar)

- **ARC-03**: Puño trasero en el vértice de la cuerda y flecha completa.
- **ARC-04**: Como ARC-03.
- **DAG-03**: Un intermedio o empezar la estela en f2.
- **DAG-06**: Mantener las piernas de la guardia (98) y cruzar solo los brazos.
- **ESC-01**: Pose por partes con el brazo trasero adelantado (tronco de 107 o 116, cuyo brazo lejano cruza el pecho) para llevar el escudo a x≥45 de la celda; espada recogida a la altura del hombro trasero.
- **ESC-03**: Escudo adelantado (como en ESC-01 corregida) y quitar la estela del f2.
- **ESC-05**: Escudo delante; recortar la estela para que nazca en el puño.
- **ESC-06**: Escudo delante desde la guardia (sin salto), subido hasta cubrir pecho y barbilla, espada detrás del escudo recogida a la altura del hombro trasero; limpiar la costura de la cintura.
- **ESP-01-2M**: Repasar a mano el antebrazo girado para recuperar el grosor de 5 px y el contorno del hombro.
- **ESP-03**: Rehacer por partes si se mantiene la variante a una mano; si no se usa, dejarla fuera del juego.
- **ESP-03-2M**: Intermedio de subida sin estela; estela solo en f5-f8.
- **ESP-04-2M**: Quitar la estela del f1.
- **ESP-05-2M**: Que la estela nazca en el puño y quede detrás de la cabeza.
- **ESP-06-2M**: Sin estela; hoja vertical algo adelantada (o diagonal) con las manos a la altura del pecho.
- **HAC-03**: Alargar la anticipación 2-3 fotogramas, mantener el impacto y añadir arrastre del torso.
- **HAC-04**: Como HAC-03.
- **HAC-06**: Asta horizontal o diagonal delante del pecho, sin estela.
- **LAN-01**: Bajar el asta 3-4 px o subir los puños.
- **LAN-03**: Estela delante de la punta o a lo largo del asta; mano trasera en el asta.

## Sistema permanente de auditoría (propuesta)

1. Puerta obligatoria: nada pasa de `VALIDATED/` a la tarjeta de aprobación de Lomi sin un informe del auditor en estado APROBADA (o con los errores aceptados por Lomi por escrito).
2. Dos capas: medidas automáticas (`auditor.py`, repetibles y sin falsos «aprobado») + revisión visual fotograma a fotograma frente a las celdas de Lomi (`revision_manual.json`).
3. Reglas de combate por familia en el checklist (escudo delante, estela solo en el impacto, nada de estela en bloqueos, cuerda y flecha del arco, peso del hacha) que crecen con cada arma nueva.
4. Bucle con el productor: el auditor pide correcciones concretas por fotograma y revisa de nuevo; no aprueba por presión ni por tiempo invertido.
5. Correcciones solo con permiso de Lomi, en copias versionadas (`AUDITORIA/correcciones/<ID>/vN/`), primero por partes de sus celdas y si no, píxel a píxel con sus píxeles.
6. Re-auditoría de todo lo aprobado cuando cambie una norma (como la de poses por partes del 13/12).

Procedimiento completo: `tools/anim/auditor/PROCEDIMIENTO.md`.
