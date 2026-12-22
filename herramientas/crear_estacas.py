"""Troncos quebrados en punta (objetos/estacas/0..5.png), sacados del árbol seco de Oscar: el mismo tronco, con sus
nudos, roto de través en astillas. Uso: python3 herramientas/crear_estacas.py"""
import os
import random

from PIL import Image, ImageChops, ImageDraw

ORIGEN, DESTINO = "vegetacion/frente/arbol_seco.png", "objetos/estacas"
os.makedirs(DESTINO, exist_ok=True)
madera = Image.open(ORIGEN).convert("RGBA").split()[3]
for i in range(6):
    r = random.Random(40 + i)
    alto, y0 = r.randint(300, 400), r.randint(560, 730)
    t = madera.crop((170, y0, 350, y0 + alto))
    if i % 2:
        t = t.transpose(Image.FLIP_LEFT_RIGHT)
    w, h = t.size
    m = Image.new("L", (w * 3, h * 3), 0)                     # la rotura: una punta larga y astillas más bajas
    punta = r.uniform(0.42, 0.6)
    izq, der = [], []
    for k in range(9):
        f = k / 8
        izq.append((punta - (punta - 0.05) * f ** 0.8 + r.uniform(-0.02, 0.02) * (0 < k < 8), 0.02 + 0.62 * f + (0.05 if k % 3 == 1 else 0)))
        der.append((punta + (0.95 - punta) * f ** 0.9 + r.uniform(-0.02, 0.02) * (0 < k < 8), 0.02 + 0.5 * f + (0.06 if k % 3 == 2 else 0)))
    borde = [(0.0, 1.0)] + izq[::-1] + der + [(1.0, 1.0)]
    d = ImageDraw.Draw(m)
    d.polygon([(x * w * 3, y * h * 3) for x, y in borde], fill=255)
    for s in range(2):                                         # astillas sueltas al costado
        x, y = r.uniform(0.3, 0.42) if s else r.uniform(0.6, 0.7), r.uniform(0.2, 0.32)
        d.polygon([(p * w * 3, q * h * 3) for p, q in ((x - 0.05, 0.75), (x + (0.03 if s else -0.02), y), (x + 0.06, 0.75))], fill=255)
    a = ImageChops.multiply(t, m.resize((w, h), Image.LANCZOS))
    im = Image.new("RGBA", (w, h), (0, 0, 0, 255))
    im.putalpha(a)
    im.crop(a.getbbox()).save(f"{DESTINO}/{i}.png")
