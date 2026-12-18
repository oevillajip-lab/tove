import numpy as np, json, os, sys, shutil
from PIL import Image
src = np.array(Image.open(sys.argv[1]).convert('L'))
cajas = json.load(open('/tmp/t/yac2/cajas.json'))
neg = (src < 110)
destino = sys.argv[2]
W, H, BASE = 320, 230, 200
w5 = np.mean([c[3] - c[2] for c in cajas[4]])
s = 210.0 / w5
def recorte(c, k=None):
    k = k or s
    y0, y1, x0, x1 = c
    m = neg[y0:y1, x0:x1].astype(np.uint8) * 255
    img = Image.fromarray(m).resize((max(1, int((x1 - x0) * k)), max(1, int((y1 - y0) * k))), Image.LANCZOS)
    return np.array(img)
# línea del agua: el vientre del acecho (mediana del borde de abajo por columna, sin las patas)
a = recorte(cajas[4][0])
fondos = [np.nonzero(a[:, x] > 128)[0].max() for x in range(a.shape[1]) if (a[:, x] > 128).any()]
vientre = int(np.percentile(fondos, 35))
agua = BASE - (a.shape[0] - vientre) + 3
print('escala', s, 'agua', agua)
def guardar(nombre, cs, cfg, k=None):
    d = os.path.join(destino, nombre)
    shutil.rmtree(d, ignore_errors=True); os.makedirs(d)
    for i, c in enumerate(cs):
        r = recorte(c, k)
        lienzo = np.zeros((H, W), np.uint8)
        h, w = r.shape
        x = (W - w) // 2; y = BASE - h
        lienzo[max(0, y):y + h, x:x + w] = r[max(0, -y):, :]
        lienzo[agua:, :] = 0                       # lo que está bajo el agua no se ve (patas, panza)
        rgba = np.zeros((H, W, 4), np.uint8); rgba[..., 3] = np.where(lienzo > 110, 255, 0)
        Image.fromarray(rgba).save(os.path.join(d, f'{i:02d}.png'))
    cfg.update({"ancla": [W // 2, agua], "escala": 1.1})
    json.dump(cfg, open(os.path.join(d, 'anim.json'), 'w'), indent='\t')
guardar('nadar', cajas[0], {"fps": 8, "bucle": True}, 210.0 / np.mean([c[3] - c[2] for c in cajas[0]]))
guardar('girar', cajas[1], {"fps": 10, "bucle": False})
guardar('morder', cajas[2] + cajas[3], {"fps": 12, "bucle": False, "momento": 7})
guardar('acecho', cajas[4], {"fps": 3, "bucle": True})
