import sys, json, os
import numpy as np, cv2
from PIL import Image
src, dest, filas, alto_juego, ref_fila = sys.argv[1], sys.argv[2], sys.argv[3].split(','), float(sys.argv[4]), int(sys.argv[5])
FACT = [float(v) for v in sys.argv[6].split(',')] if len(sys.argv) > 6 else None
im = np.array(Image.open(src).convert('L'))
m = (im < int(os.environ.get("UMBRAL", "110"))).astype(np.uint8)
n, lab, st, cen = cv2.connectedComponentsWithStats(m, 8)
big = [i for i in range(1, n) if st[i, 4] > 1500]
small = [i for i in range(1, n) if 30 < st[i, 4] <= 1500]
# filas por y del centro
ys = sorted(cen[i][1] for i in big)
H = im.shape[0]; nf = len(filas)
def fila(y): return min(nf - 1, int(y / (H / nf)))
grupos = {r: [] for r in range(nf)}
for i in big: grupos[fila(cen[i][1])].append(i)
# piezas chicas (pedacitos sueltos) al grande más cercano
asig = {i: [i] for i in big}
for s in small:
    c = cen[s]; best = min(big, key=lambda b: (cen[b][0]-c[0])**2 + (cen[b][1]-c[1])**2)
    if np.hypot(*(cen[best] - c)) < 250: asig[best].append(s)
cuadros = {}
for r in range(nf):
    lst = sorted(grupos[r], key=lambda i: cen[i][0])
    print(filas[r], len(lst))
    out = []
    for i in lst:
        mk = np.isin(lab, asig[i]).astype(np.uint8)
        x, y, w, h = cv2.boundingRect(mk)
        crop = mk[y:y+h, x:x+w]
        dt = cv2.distanceTransform(np.pad(crop, 2), cv2.DIST_L2, 5).max()
        out.append(dict(crop=crop, x=x, y=y, w=w, h=h, grosor=dt))
    cuadros[filas[r]] = out
ref = np.median([c['grosor'] for c in cuadros[filas[ref_fila]]])
# escala de cada fila: grosor del cuerpo igual al de la fila de referencia (mediana por fila: no tiembla)
datos = {}
alto_ref = None
for r, nombre in enumerate(filas):
    cs = cuadros[nombre]
    f = FACT[r] if FACT else ref / np.median([c['grosor'] for c in cs])
    base = max(c['y'] + c['h'] for c in cs)      # línea de apoyo de la fila
    imgs = []
    for c in cs:
        w, h = max(1, round(c['w'] * f)), max(1, round(c['h'] * f))
        a = cv2.resize(c['crop'] * 255, (w, h), interpolation=cv2.INTER_AREA)
        imgs.append((a, c['x'] * f + w / 2.0 - c['x'] * f, (base - c['y'] - c['h']) * f, w, h))
    datos[nombre] = imgs
    if r == ref_fila: alto_ref = np.median([i[4] for i in imgs])
W = int(max(i[3] for v in datos.values() for i in v)) + 40
Hc = int(max(i[4] + i[2] for v in datos.values() for i in v)) + 40
ax, ay = W // 2, Hc - 20
escala = alto_juego / alto_ref
for nombre, imgs in datos.items():
    d = os.path.join(dest, nombre); os.makedirs(d, exist_ok=True)
    for f in os.listdir(d):
        if f.endswith('.png') or f.endswith('.import'): os.remove(os.path.join(d, f))
    for k, (a, _, sobre, w, h) in enumerate(imgs):
        can = np.zeros((Hc, W), np.uint8)
        x0 = int(ax - w / 2); y0 = int(ay - sobre - h)
        can[y0:y0+h, x0:x0+w] = np.maximum(can[y0:y0+h, x0:x0+w], a)
        rgba = np.zeros((Hc, W, 4), np.uint8); rgba[..., 3] = can
        Image.fromarray(rgba).save(os.path.join(d, '%02d.png' % k))
    cfg = {"fps": 8, "bucle": True, "ancla": [ax, ay], "escala": round(float(escala), 4)}
    p = os.path.join(d, 'anim.json')
    if os.path.exists(p):
        viejo = json.load(open(p)); viejo.update({"ancla": cfg["ancla"], "escala": cfg["escala"]}); cfg = viejo | {}
    json.dump(cfg, open(p, 'w'), indent='\t')
print('escala', escala, 'canvas', W, Hc)
