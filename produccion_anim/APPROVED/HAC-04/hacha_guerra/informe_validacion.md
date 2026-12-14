# Informe de validación — HAC-04 (hacha_guerra)

Fecha: 2026-12-13T22:23:05Z · Estado: **validada** · Intentos: 1

| prueba | resultado | detalle |
|---|---|---|
| hoja_completa.png: se abre | ✅ |  |
| capa_arma.png: se abre | ✅ |  |
| hoja_completa.png: RGBA 8 bit | ✅ | RGBA |
| hoja_completa.png: dimensiones | ✅ | (1024, 192) (esperado (1024, 192)) |
| hoja_completa.png: tamaño de textura <= 4096 | ✅ | (1024, 192) |
| hoja_completa.png: transparencia binaria | ✅ | alfas [0, 255] |
| capa_arma.png: RGBA 8 bit | ✅ | RGBA |
| capa_arma.png: dimensiones | ✅ | (1024, 192) (esperado (1024, 192)) |
| capa_arma.png: tamaño de textura <= 4096 | ✅ | (1024, 192) |
| capa_arma.png: transparencia binaria | ✅ | alfas [0, 255] |
| nombres de archivo para Godot | ✅ |  |
| fps y fotogramas | ✅ |  |
| ventana de impacto dentro de la animación | ✅ |  |
| cancelable después del impacto | ✅ |  |
| poses nuevas: cuerpo de Lomi intacto fuera del brazo y anatomía dentro de rango | ✅ |  |
| fotogramas no vacíos ni rotos | ✅ | vacíos: [] |
| colores dentro de la paleta (cuerpo y arma) | ✅ |  |
| silueta y anatomía intactas (cuerpo = celda original) | ✅ |  |
| arma en la mano y sin estirarse | ✅ |  |
| el arma cabe entera en el lienzo (no se corta) | ✅ |  |
| las dos manos caben en el mango (>= 6 px) | ✅ | mango de 24 px |
| pies estables entre fotogramas (sin saltos injustificados) | ✅ |  |
| el arma no salta sin estela que lo justifique | ✅ |  |
| parecido de silueta entre fotogramas (IoU, informativo) | ✅ | mín 0.384, media 0.719 |
| hitbox en todos los fotogramas de impacto | ✅ |  |
| el impacto llega hacia delante | ✅ |  |
| volteo horizontal permitido | ✅ | arma simétrica: la izquierda es la misma hoja volteada |

Las métricas no sustituyen la revisión visual: la animación pasa a APPROVED solo cuando Lomi la aprueba.
