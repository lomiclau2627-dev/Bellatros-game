"""Construye el Editor de sprites (index.html) metiendo dentro las hojas del juego.
Hojas: héroe, cuerpo base y todos los efectos (assets/efectos/todos_efectos.png, creada con tools/limpiar_efectos.py).
Uso: python3 tools/editor_sprites/construir.py  ->  build/editor_sprites/index.html"""
import base64, json, os, re
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
def b64(p): return 'data:image/png;base64,' + base64.b64encode(open(os.path.join(R, p), 'rb').read()).decode()
hojas = [dict(id='heroe_poses', nombre='Héroe (poses del juego)', imagen='res://assets/sprites/heroe_poses.png', columnas=12, filas=12, src=b64('assets/sprites/heroe_poses.png')),
         dict(id='cuerpo_base', nombre='Cuerpo base', imagen='res://assets/sprites/cuerpo_base.png', columnas=12, filas=6, src=b64('assets/sprites/cuerpo_base.png'))]
cajas = json.load(open(os.path.join(R, 'tools/editor_sprites/todos_efectos_cajas.json')))
hojas.append(dict(id='todos_efectos', nombre='Todos los efectos (13 elementos)', tipo='libre', imagen='res://assets/efectos/todos_efectos.png',
                  src=b64('assets/efectos/todos_efectos.png'), secciones=cajas['secciones'], cajas=cajas['cajas']))
orig = {}
for f in os.listdir(os.path.join(R, 'animaciones')):
    if f.endswith('.json'):
        orig[f[:-5]] = json.load(open(os.path.join(R, 'animaciones', f)))['animaciones']
datos = 'const HOJAS=' + json.dumps(hojas, ensure_ascii=False).replace('<', '\\u003c') + ';\nconst ORIGINAL=' + json.dumps(orig, ensure_ascii=False).replace('<', '\\u003c') + ';\n'
plantilla = open(os.path.join(R, 'tools/editor_sprites/plantilla.html')).read()
os.makedirs(os.path.join(R, 'build/editor_sprites'), exist_ok=True)
open(os.path.join(R, 'build/editor_sprites/index.html'), 'w').write(plantilla.replace('/*DATOS*/', datos))
print('build/editor_sprites/index.html')
