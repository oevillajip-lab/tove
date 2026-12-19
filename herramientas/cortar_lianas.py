import numpy as np, cv2, sys, os, json
from PIL import Image
im = np.array(Image.open(sys.argv[1]).convert('L')); dest = sys.argv[2]
m = (im < 128).astype(np.uint8)
H, W = m.shape
# filas: bandas horizontales con tinta
prof = m.sum(1) > 3
bandas = []; y = 0
while y < H:
    if prof[y]:
        y0 = y
        while y < H and prof[y]: y += 1
        if y - y0 > 40: bandas.append((y0, y))
    y += 1
print('filas', len(bandas), bandas)
BANDA = 300           # alto de cada tira (px de la lámina), con el tallo al medio
piezas = {}
CENTROS = {}
for r, (y0, y1) in enumerate(bandas):
    sub = m[y0:y1]
    cols = np.where(sub.sum(0) > 0)[0]; x0, x1 = cols[0], cols[-1]
    # el tallo: en cada columna, la corrida negra más larga
    centro = np.full(W, np.nan); grosor = np.zeros(W); tinta = sub.sum(0)
    for x in range(x0, x1 + 1):
        c = sub[:, x]; mejor = (0, 0); ini = None
        for yy in range(len(c) + 1):
            v = c[yy] if yy < len(c) else 0
            if v and ini is None: ini = yy
            if not v and ini is not None:
                if yy - ini > mejor[1] - mejor[0]: mejor = (ini, yy)
                ini = None
        if mejor[1] > mejor[0]:
            centro[x] = (mejor[0] + mejor[1]) / 2 + y0; grosor[x] = mejor[1] - mejor[0]
    g = np.nanmedian(grosor[x0:x1 + 1][grosor[x0:x1 + 1] > 0])
    ref = np.nanmedian(centro[x0:x1 + 1])
    # cortes limpios: solo el tallo en la columna (y en las vecinas), a la altura de referencia
    limpio = [x for x in range(x0 + 5, x1 - 5)
              if abs(tinta[x] - grosor[x]) < 3 and abs(grosor[x] - g) < 0.35 * g and abs(centro[x] - ref) < 7
              and all(abs(tinta[x + d] - grosor[x + d]) < 3 for d in (-3, 3))]
    print(r, 'x', x0, x1, 'grosor', g, 'cortes', len(limpio))
    # cuánto sobra fuera del tallo en cada columna (para cortar donde menos hojas hay, si no hay corte limpio)
    extra = {x: (tinta[x] - grosor[x]) + (0 if np.isnan(centro[x]) or abs(centro[x] - ref) < 10 else 50) + abs(grosor[x] - g)
             for x in range(x0, x1 + 1)}
    piezas[r] = dict(x0=x0, x1=x1, ref=ref, g=g, cortes=limpio, extra=extra)
    CENTROS[r] = {x: centro[x] for x in range(x0, x1 + 1)}
G = np.median([p['g'] for p in piezas.values()])
def recorte(r, a, b):
    p = piezas[r]; f = G / p['g']                     # todas con el mismo grosor de tallo
    ca = CENTROS[r][a] if a in CENTROS[r] else p['ref']; cb = CENTROS[r][b - 1] if (b - 1) in CENTROS[r] else p['ref']
    c = int(round((ca + cb) / 2)) if not np.isnan(ca + cb) else int(round(p['ref']))
    alto = int(BANDA / f) // 2 * 2
    t = m[max(0, c - alto // 2):c + alto // 2, a:b] * 255
    t = np.pad(t, ((0, alto - t.shape[0]), (0, 0)))
    # solo lo que está pegado al tallo (afuera queda lo de las filas vecinas)
    n_, lab_, st_, _ = cv2.connectedComponentsWithStats((t > 0).astype(np.uint8), 8)
    medio = lab_[alto // 2 - 6:alto // 2 + 6, :]
    vivos = set(np.unique(medio)) - {0}
    t = np.where(np.isin(lab_, list(vivos)), t, 0).astype(np.uint8)
    t = cv2.resize(t, (max(1, round((b - a) * f)), BANDA), interpolation=cv2.INTER_AREA)
    rgba = np.zeros(t.shape + (4,), np.uint8); rgba[..., 3] = t
    return Image.fromarray(rgba)
os.makedirs(dest, exist_ok=True)
info = {"banda": BANDA, "grosor": float(G), "piezas": []}
def agrupar(cortes, minimo):
    # cortes separados al menos `minimo` px
    out = []
    for x in cortes:
        if not out or x - out[-1] >= minimo: out.append(x)
    return out
n = len(bandas)
# inicio: de la punta izquierda de la fila 0 al primer corte pasada la rama (>= 500 px)
c0 = [x for x in piezas[0]['cortes'] if x > piezas[0]['x0'] + 500]
recorte(0, piezas[0]['x0'], c0[0]).save(f'{dest}/inicio.png'); info['piezas'].append(['inicio.png', Image.open(f'{dest}/inicio.png').width])
# fin: del último corte (>= 450 px antes de la punta) a la punta derecha de la última fila
cf = [x for x in piezas[n - 1]['cortes'] if x < piezas[n - 1]['x1'] - 450]
recorte(n - 1, cf[-1], piezas[n - 1]['x1'] + 1).save(f'{dest}/fin.png'); info['piezas'].append(['fin.png', Image.open(f'{dest}/fin.png').width])
# tramos de ~400..700 px de cada fila (cada fila es un tipo de liana: tramo_<fila>_<k>), cortados en la
# columna con menos hojas fuera del tallo (en lo posible un corte limpio)
k = 0
for r in range(n):
    p = piezas[r]
    a = c0[0] if r == 0 else p['x0'] + 10
    # la punta de cada tipo: sus últimos ~250 px (fin_<fila>), así la liana es de un tipo hasta abajo
    fin = min(range(p['x1'] - 350, p['x1'] - 200), key=lambda x: p['extra'].get(x, 999))
    punta = np.array(recorte(r, fin, p['x1'] + 1))
    L = 90                                     # se afina hasta terminar en punta (nunca un corte recto)
    for i in range(L):
        x = punta.shape[1] - L + i
        if x < 0: continue
        rad = (G / 2 + 2) * (1 - i / L) ** 0.7
        col = punta[:, x, 3]
        yy = np.arange(len(col)); c = BANDA / 2
        col[np.abs(yy - c) > rad + (1 - i / L) * 40] = 0
    Image.fromarray(punta).save(f'{dest}/fin_{r}.png'); info['piezas'].append([f'fin_{r}.png', Image.open(f'{dest}/fin_{r}.png').width])
    a = min(range(a, a + 120), key=lambda x: p['extra'].get(x, 999))
    j = 0
    while a + 400 <= fin:
        b = min(range(a + 400, min(a + 700, fin) + 1), key=lambda x: p['extra'].get(x, 999))
        nom = f'tramo_{r}_{j:02d}.png'
        recorte(r, a, b).save(f'{dest}/{nom}'); info['piezas'].append([nom, Image.open(f'{dest}/{nom}').width])
        j += 1; k += 1; a = b
    print('fila', r, 'tramos', j)
json.dump(info, open(f'{dest}/piezas.json', 'w'), indent='\t')
print('tramos', k)
