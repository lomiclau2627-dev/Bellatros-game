import json, base64, io
import numpy as np
from PIL import Image
from seg import H, cell, segment
cells = [n for n in range(48, 144) if cell(n)[..., 3].any()]
lab = {}
for n in cells:
    l, _ = segment(cell(n)); f = l.reshape(-1)
    out = []; i = 0
    while i < len(f):
        j = i
        while j < len(f) and f[j] == f[i]: j += 1
        out.append(f"{f[i]}{j-i:x}"); i = j
    lab[n] = ','.join(out)
im = Image.fromarray(H[288:864]); b = io.BytesIO(); im.save(b, 'PNG', optimize=True)
js = 'const SHEET="data:image/png;base64,' + base64.b64encode(b.getvalue()).decode() + '";\nconst CELLS=' + json.dumps(cells) + ';\nconst AUTO=' + json.dumps({str(k): v for k, v in lab.items()}) + ';\n'
open('data.js', 'w').write(js)
print(len(cells), len(js))
