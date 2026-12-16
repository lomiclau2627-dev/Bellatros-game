# Normas de poses y animaciones

Obligatorias para el área A (productor) y para el Auditor. Decisiones con fecha en [DECISIONS.md](DECISIONS.md).
Comandos del pipeline: `tools/anim/LEEME.md`. Checklist del auditor: `tools/anim/auditor/PROCEDIMIENTO.md`.

## 1. Flujo de un recurso (de la idea al juego)

1. **Poses clave**: Lomi las crea en el **Mezclador de poses** (o el productor las monta con
   `tools/anim/mezclador.py`, que lo repite píxel a píxel). Se usan como base las poses que Lomi guardó.
2. **Intermedios**: el productor genera 1-2 fotogramas entre clave y clave (receta en `produccion_anim/recetas/`).
3. **Producir y validar**: `producir.py` → `GENERATED/`; `validar.py` → `VALIDATED/` o `REJECTED/`.
4. **Auditor**: el productor le manda rutas, referencia y celdas de origen (mensaje entre hilos o sesión corta del
   agente `auditor-animaciones`). Veredicto APROBADA / CORREGIBLE / RECHAZADA / PENDIENTE en
   `produccion_anim/AUDITORIA/registro_revisiones.json`. **Máximo 2 rondas** (ver §6).
5. **Lomi**: solo ve lo APROBADO por el auditor, con una imagen comparativa y el veredicto citado.
6. **Juego**: `aprobar.py <ID>` (solo con el visto bueno expreso de Lomi) → `APPROVED/`, estado «aprobada» en
   `animaciones/armas/catalogo.json`. El juego solo usa «aprobada».

Los efectos de UI (no poses) no necesitan auditor.

## 2. Hoja de referencia
- Base y anatomía: `assets/sprites/heroe_poses.png` de Lomi, celdas de 72 px. Numeración de Lomi «fila.posición»
  contando desde arriba (fila 5 = celdas 48-59).
- **Filas 1-4 (celdas 0-47): no se usan para nada.**
- **Fila 11 (120-127)**: barridos generados por Claude; no son de Lomi.
- Celdas con aura o efectos (9.4 #99, 9.11 #106, 10.2 #109, 10.5 #112, 10.8 #115) y con rayas (7.3 #74, 7.5 #76):
  no se usan en poses; sí sirven como referencia de anatomía.
- 48-53 = caminar de 3/4 (no casan con la guardia de perfil); 54-59 = ciclo de **carrera**.
- Nunca se modifica la hoja original ni `produccion_anim/ORIGINAL/`.

## 3. Cómo se hace una pose nueva
- **Partes de celdas de Lomi**: cabeza, cada brazo, tronco y piernas de celdas distintas, unidas por la cintura.
  No se dibuja nada nuevo salvo permiso expreso.
- Giros ≤15° (más se rompe con RotSprite), sin colores nuevos, mismo grosor y largo.
- Si ninguna celda tiene la parte: preguntar a Lomi (sabe qué partes sirven). Solo con su permiso, dibujar un
  brazo de cero siguiendo sus píxeles (`trasplante.dibujar_brazo`).
- El cuerpo es siempre de la hoja; el arma es una capa aparte (lienzo 128x96, pies en 64,93), delante o detrás
  por fotograma.

## 4. Reglas anatómicas (las comprueba el auditor, siempre)
1. **Los brazos nacen del hombro**, nunca de la cara ni lejos del cuerpo; van cerca del tronco.
2. **Oclusión**: el brazo lejano va por encima del otro o no se ve; **nunca asoma por debajo**.
3. La cabeza va delante de los brazos cuando la referencia lo pide; mantener la cabeza original.
4. Postura, altura de manos, ángulo del tronco y objetos como en la referencia de Lomi.
5. Escudo: delante, entre el personaje y la amenaza, y **siempre tapa la mano**.
6. Arma guardada al correr: sin trozos sueltos (<5 px) separados del resto.
7. Estelas solo en el golpe, nunca en la anticipación ni en los bloqueos.
8. Comparar siempre con capturas del juego (con piel, pelo y ojos), no con la hoja blanca.

## 5. Superposición de silueta (obligatoria antes de aprobar)
El auditor superpone la **silueta completa** de la pose sobre la imagen de referencia de Lomi y comprueba las
reglas de §4 punto por punto. Sin esa comparación visual completa no se aprueba (norma del 15/12, tras la
guardia de dagas v9 aprobada mal).

## 6. Límites de los intermedios y de las rondas
- Por intermedio: giro ≤15°, desplazamiento ≤2 px, pies de apoyo fijos, cabeza ±2 px; 1-2 intermedios entre claves.
- Tras una pisada, las piernas quedan fijas mientras el tronco golpea.
- Una animación no cambia de vista (perfil, frente, espaldas) a mitad.
- **Máximo 2 rondas de auditoría por entrega.** Si a la 3.ª no está aprobada, se para y se pregunta a Lomi con
  una sola imagen comparativa.

## 7. Nombres
- **Animaciones** (catálogo): `FAM-NN[-2M]`. Familias ESP, ESC, DAG, HAC, LAN, ARC, MAG. Acciones: 01 guardia,
  02 caminar, 03-05 ataques, 06 bloqueo, 07 correr. El id nunca se reutiliza.
- **Poses de Lomi** (Mezclador): `P` + arma + acción + número. Armas: D dagas, EE espada y escudo, H hacha,
  MT magia de tierra. Acciones: B base, GA golpe arriba, G golpe. Ej.: PDB, PEEGA1, PHG2, PMTA5.
  Sin aclarar todavía: los prefijos de PA1, PAG2, PEEGE1-5 y PGA1.
- **Biblioteca de poses** (`produccion_anim/biblioteca/`): GUA, MOV, ATQ, DEF, SAL, DAN, REC, HAB + número.

## 8. Entregas
- Una carpeta por entrega en los archivos del proyecto: `belatross/animaciones/<familia>_vN/` (GIF lento, GIF en
  juego, tira). Solo se mira la versión actual y la referencia, una vez; las anteriores no se vuelven a abrir.
- Al aprobarse, se actualiza CURRENT_STATUS §3.
