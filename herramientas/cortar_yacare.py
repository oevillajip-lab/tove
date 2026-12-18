import numpy as np, json, os, sys
from PIL import Image
from scipy import ndimage
im = np.array(Image.open(sys.argv[1]).convert('L'))
H, W = im.shape
neg = im < 110
lab, n = ndimage.label(neg)
objs = ndimage.find_objects(lab)
comps = []
for i, sl in enumerate(objs):
    h = sl[0].stop - sl[0].start; w = sl[1].stop - sl[1].start
    area = (lab[sl] == i + 1).sum()
    if area > 1500:   # cuerpos (las letras son chicas)
        comps.append((sl[0].start, sl[0].stop, sl[1].start, sl[1].stop, i + 1))
# filas por centro y
comps.sort(key=lambda c: (c[0] + c[1]) / 2)
filas = []
for c in comps:
    cy = (c[0] + c[1]) / 2
    if filas and abs(cy - filas[-1]['cy']) < 120:
        filas[-1]['c'].append(c); filas[-1]['cy'] = (filas[-1]['cy'] + cy) / 2
    else:
        filas.append({'cy': cy, 'c': [c]})
print([len(f['c']) for f in filas])
json.dump([[list(map(int, c[:4])) for c in sorted(f['c'], key=lambda c: c[2])] for f in filas], open('/tmp/t/yac2/cajas.json', 'w'))
