import json, base64, io, sys, os, collections
from PIL import Image, ImageDraw
src, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
docs = []
for line in open(src, encoding='utf-8'):
    line = line.strip()
    i = line.find('{"id"') if '{"id"' in line else line.find('{')
    try: d = json.loads(line[line.index('{'):])
    except Exception:
        continue
    if 'data' in d: docs.append(d)
docs.sort(key=lambda d: d['data'].get('t', 0))
cnt = collections.Counter(d['data'].get('nombre', '') for d in docs)
seen = collections.Counter(); items = []
for d in docs:
    v = d['data']; n = ''.join(ch for ch in str(v.get('nombre', 'pose')) if ch.isalnum() or ch in '_-') or 'pose'
    seen[n] += 1
    nom = n if cnt[v.get('nombre')] == 1 else f"{n}_v{seen[n]}"
    png = v.get('png', '')
    if not png.startswith('data:image/png;base64,'): continue
    im = Image.open(io.BytesIO(base64.b64decode(png.split(',', 1)[1]))).convert('RGBA')
    assert im.size == (72, 72)
    im.save(f'{out}/{nom}.png'); im.resize((288, 288), Image.NEAREST).save(f'{out}/{nom}_x4.png')
    rec = json.loads(v['receta']); rec['id_mezclador'] = d['id']; rec['guardada'] = d.get('updatedAt')
    json.dump(rec, open(f'{out}/{nom}.json', 'w'), ensure_ascii=False, indent=1)
    items.append((nom, im))
W = 6; z = 3
sh = Image.new('RGBA', (W * 72 * z, ((len(items) + W - 1) // W) * (72 * z + 18)), (215, 218, 226, 255))
dr = ImageDraw.Draw(sh)
for k, (nom, im) in enumerate(items):
    r, c = divmod(k, W); x, y = c * 72 * z, r * (72 * z + 18)
    sh.alpha_composite(im.resize((72 * z, 72 * z), Image.NEAREST), (x, y + 18)); dr.text((x + 4, y + 3), nom, fill=(20, 20, 30, 255))
sh.save(f'{out}/indice.png')
print(len(items), [n for n, _ in items])
