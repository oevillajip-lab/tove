"""Corta los árboles de las láminas de flora (fuentes/flora-v2/ChatGPT/A*.png y P*.png: 4 filas x 3,
dos especies por lámina, la primera arriba) en vegetacion/arboles/<ID>_<variante>.png (negro macizo
con alfa, base abajo). Cada uno lleva su <pieza>.json con las ramas vacías: se marcan al usarlo para
trepar (si no alcanzan, lianas, piedras o troncos para llegar).
Uso: python3 herramientas/cortar_flora_arboles.py"""
import glob, json, os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(__file__))
from cortar_lamina import cortar

DEST = "vegetacion/arboles"
for ruta in sorted(glob.glob("fuentes/flora-v2/ChatGPT/[AP]*.png")):
    a, b = os.path.basename(ruta)[:-4].split("-")
    filas = cortar(ruta, 4, 3)
    for f, fila in enumerate(filas):
        especie = a if f < 2 else b
        for c, alfa in enumerate(fila):
            v = (f % 2) * 3 + c + 1
            rgba = np.zeros(alfa.shape + (4,), np.uint8)
            rgba[..., 3] = (np.clip(alfa * 1.4, 0, 1) * 255).astype(np.uint8)   # macizo: sin grises
            nom = f"{DEST}/{especie.lower()}_{v}"
            Image.fromarray(rgba).save(nom + ".png")
            if not os.path.exists(nom + ".json"):
                json.dump({"nota": "ramas sin marcar: [[x, y], ...] por rama, en px del dibujo", "ramas": []},
                          open(nom + ".json", "w"), indent="\t")
    print(ruta, [len(r) for r in filas])
