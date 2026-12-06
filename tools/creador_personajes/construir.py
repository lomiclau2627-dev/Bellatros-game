"""Construye el Creador de personajes (build/creador_personajes/index.html) metiendo dentro la hoja del
héroe, los peinados (assets/sprites/pelos/), la ropa propia (assets/sprites/equipo/) y las secuencias de animaciones/heroe_poses.json.
Uso: python3 tools/creador_personajes/construir.py"""
import base64, json, os
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
def b64(p): return 'data:image/png;base64,' + base64.b64encode(open(os.path.join(R, p), 'rb').read()).decode()
pelos = ['corto', 'largo', 'coleta', 'punta', 'mono']
datos = {
    'cuerpo': b64('assets/sprites/heroe_poses.png'),
    'ojos': b64('assets/sprites/ojos.png'),
    'pelos': {p: b64('assets/sprites/pelos/%s.png' % p) for p in pelos},
    'equipo': {p: b64('assets/sprites/equipo/%s.png' % p) for p in ['capucha', 'yelmo', 'torso', 'piernas', 'pies']},
    'anims': json.load(open(os.path.join(R, 'animaciones/heroe_poses.json')))['animaciones'],
}
js = 'const DATOS=' + json.dumps(datos, ensure_ascii=False).replace('<', '\\u003c') + ';'
plantilla = open(os.path.join(R, 'tools/creador_personajes/plantilla.html')).read()
os.makedirs(os.path.join(R, 'build/creador_personajes'), exist_ok=True)
open(os.path.join(R, 'build/creador_personajes/index.html'), 'w').write(plantilla.replace('/*DATOS*/', js))
print('build/creador_personajes/index.html')
