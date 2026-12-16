# Decisiones definitivas de Lomi

Una línea por decisión, con fecha (2026). Si una decisión sustituye a otra, se tacha la antigua y se enlaza.
Las reglas de animación detalladas están en [ANIMATION_STANDARDS.md](ANIMATION_STANDARDS.md); aquí solo la decisión.

## Proyecto y trabajo
- 04/12 Rehacer Belatross en Godot 4, vista lateral de plataformas, estilo chibi-anime con diseños propios.
- 05/12 Nunca usar sprites de juegos comerciales; solo inspiración de estilo.
- 14/12 Separación absoluta entre recursos visuales (A) y sistemas (B); nunca en el mismo PR ([ESTRUCTURA_DE_TRABAJO.md](ESTRUCTURA_DE_TRABAJO.md)).
- 14/12 El productor de animaciones no enseña nada sin veredicto del Auditor; se comunican entre hilos.
- 15/12 Norma de calidad «nunca más»: el Auditor superpone la silueta completa sobre la referencia antes de aprobar.
- 15/12 Las poses nuevas se generan con el Mezclador de poses y pasan por el Auditor.
- 15/12 Método: Lomi crea las poses clave en el Mezclador; Claude hace los intermedios.
- 16/12 Aprobado todo el plan de optimización (hilos cortos, documentación en el repo, fusionar la cadena de PR).

## Juego
- 05/12 Menú con solo Mapa, Inventario, Meditar y Ajustes; la clave de IA va en Ajustes.
- 05/12 «Forja» pasa a llamarse «Iluminación» y está dentro de Meditar.
- 05/12 Técnicas por dirección: neutra proyectil, arriba cortina, abajo oleada, lado embestida; mismo daño base.
- 05/12 Antes de jugar: personalización (tono de piel) y ruleta de afinidad; el elemento afín da +50 % de XP.
- 05/12 Primer nivel: ciudadela nevada de Lomi con suelo de adoquines y nieve.
- 05/12 No cambiar el diseño del personaje base de Lomi.
- 06/12 15 elementos en la ruleta con pesos base 4, alterado 2,5, fusión 2, especial 1.
- 06/12 Cada elemento con su propia esencia, sin recolorear otro.
- 06/12 Controles: tocar ataque = combo 1; abajo + ataque = combo 2.
- 06/12 Diseño RPG aprobado: mapa por regiones con zonas cortas, 3 puntos libres por nivel, armas espada/dagas/lanza/martillo/arco/guanteletes, ropa visible en capas.
- 10/12 Afinidades: agua→curación, viento→sonido, tierra→metal; ruleta del núcleo negro 75/17/7/1.
- 10/12 El núcleo físico tiene tope en la 7.ª estrella y cuesta tanto como el núcleo blanco.
- 11/12 Crear o modificar habilidades cuesta PM o PF; la Estamina solo la gastan las físicas.
- 14/12 Evolucionar = pasar de un color al siguiente sin fundido; oscuro/medio/claro se pasan solos con un % de mejoras.
- 14/12 Fondo de Meditar en bucle y estrellas de constelación aprobados.
- 16/12 La presentación de Meditar muestra el núcleo y las estrellas actuales del personaje (al empezar, negro y 1 estrella).
- 16/12 Meditar Fase 1 dada por buena.

## Arte y animación
- 13/12 Solo se usan celdas desde la fila 5 de `heroe_poses.png` (celda 48+).
- 13/12 El combate con espada es a dos manos; ESP-03 (una mano) queda como variante.
- 13/12 Brazos dibujados a mano rechazados (lote 1 y `poses.py`): poses nuevas = partes de otras celdas de Lomi.
- 14/12 Al moverse, el arma va guardada (espalda o cinto) o en la mano en movimiento, nunca en guardia.
- 14/12 Espada y escudo: escudo delante y siempre tapando la mano, espada detrás, cabeza delante de los brazos.
- 14/12 Se permite dibujar un brazo de cero siguiendo los píxeles de Lomi cuando ninguna celda sirve.
- 14/12 Brazos desde el hombro, pegados al cuerpo; el brazo lejano va por encima o no se ve.
- 14/12 Magia (salvo tierra) no aprobada: Lomi dará instrucciones nuevas.
- 15/12 Dagas: vale la v13; DAG-04 se queda en v13 aunque el auditor aprobó la v14.
- 15/12 Magia de tierra: el segundo pisotón es un paso (la pierna de atrás pasa delante y pisa).
- 15/12 Correr con cada arma usa las celdas 54-59 con el arma guardada.
- 15/12 Nombres de poses: P + arma + acción + número (PDB, PEEGA1…).
- 14/12 Vestimenta: pantalón (cinturón+pantalón), pechera (top+pecho), botas, guantes, casco (casco+accesorio) y un accesorio extra.
