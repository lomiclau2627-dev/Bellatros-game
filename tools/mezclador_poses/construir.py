# Construye index.html del Mezclador de poses: app.html + datos (data_embebida.js) + «Asociar piezas».
# Uso: python3 -I construir.py   (en esta carpeta). Los PNG del vestuario no se tocan: el artefacto los sirve aparte.
import os
d = os.path.dirname(os.path.abspath(__file__))
r = lambda n: open(os.path.join(d, n), encoding='utf-8').read()
aso = r('asociar.js').replace('/*CREADOR_RENDER*/', r('creador_render.js'))
html = r('app.html').replace('/*DATA*/', r('data_embebida.js'), 1).replace('/*ASOCIAR*/', aso, 1)
assert '/*DATA*/' not in html and '/*ASOCIAR*/' not in html
open(os.path.join(d, 'index.html'), 'w', encoding='utf-8').write(html)
print('index.html', len(html))
