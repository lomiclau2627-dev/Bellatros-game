"""Construye el Creador de NPC (build/creador_npc/index.html) metiendo dentro la hoja del héroe, los ojos,
los peinados (assets/sprites/pelos/), la ropa (assets/sprites/equipo/), las secuencias de animaciones/heroe_poses.json
y los NPC fijos de npcs/npcs.json.
Uso: python3 tools/creador_npc/construir.py"""
import base64, json, os
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
def b64(p): return 'data:image/png;base64,' + base64.b64encode(open(os.path.join(R, p), 'rb').read()).decode()
pelos = ['corto', 'largo', 'coleta', 'punta', 'mono']
fijos = json.load(open(os.path.join(R, 'npcs/npcs.json'))).get('npcs', [])
datos = {
    'cuerpo': b64('assets/sprites/heroe_poses.png'),
    'ojos': b64('assets/sprites/ojos.png'),
    'pelos': {p: b64('assets/sprites/pelos/%s.png' % p) for p in pelos},
    'equipo': {p: b64('assets/sprites/equipo/%s.png' % p) for p in ['capucha', 'yelmo', 'torso', 'piernas', 'pies']},
    'anims': json.load(open(os.path.join(R, 'animaciones/heroe_poses.json')))['animaciones'],
    'fijos': [f for f in fijos if isinstance(f, dict)],
}
js = 'const DATOS=' + json.dumps(datos, ensure_ascii=False).replace('<', '\\u003c') + ';'
plantilla = open(os.path.join(R, 'tools/creador_npc/plantilla.html')).read()
os.makedirs(os.path.join(R, 'build/creador_npc'), exist_ok=True)
open(os.path.join(R, 'build/creador_npc/index.html'), 'w').write(plantilla.replace('/*DATOS*/', js))
print('build/creador_npc/index.html')
