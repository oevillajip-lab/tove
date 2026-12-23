"""Corta los árboles de las láminas de flora (fuentes/flora-v2/ChatGPT/A*.png y P*.png: 4 filas x 3,
dos especies por lámina, la primera arriba) en vegetacion/arboles/<ID>_<variante>.png (negro macizo
con alfa, base abajo). Cada uno lleva su <pieza>.json con las ramas vacías: se marcan al usarlo para
trepar (si no alcanzan, lianas, piedras o troncos para llegar).
Los arbustos y matorrales (B*.png, M*.png) van a vegetacion/flora/<ID>/<variante>.png: una carpeta por
especie, para las matas del camino de su mundo (escena.json, matas_camino.carpetas).
Los pindó (PINDO) salen a vegetacion/arboles/pindo_<1..3>.png.
Uso: python3 herramientas/cortar_flora_arboles.py"""
import glob, json, os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(__file__))
from cortar_lamina import cortar

DEST = "vegetacion/arboles"
PINDO = "fuentes/vegetacion/pindo_3_oscar.jpg"     # tres pindó de Oscar en una fila -> pindo_1..3 (tronco para trepar)


def sin_ramas(nom):
    if not os.path.exists(nom + ".json"):
        json.dump({"nota": "ramas sin marcar: [[x, y], ...] por rama, en px del dibujo", "ramas": []},
                  open(nom + ".json", "w"), indent="\t")


def guardar(alfa, nom):
    rgba = np.zeros(alfa.shape + (4,), np.uint8)
    rgba[..., 3] = (np.clip(alfa * 1.4, 0, 1) * 255).astype(np.uint8)   # macizo: sin grises
    Image.fromarray(rgba).save(nom + ".png")


for ruta in sorted(glob.glob("fuentes/flora-v2/ChatGPT/[BM]*.png")):
    a, b = os.path.basename(ruta)[:-4].split("-")
    for f, fila in enumerate(cortar(ruta, 4, 3)):
        carpeta = f"vegetacion/flora/{(a if f < 2 else b).lower()}"
        os.makedirs(carpeta, exist_ok=True)
        for c, alfa in enumerate(fila):
            guardar(alfa, f"{carpeta}/{(f % 2) * 3 + c + 1}")
    print(ruta)

for c, alfa in enumerate(cortar(PINDO, 1, 3)[0]):
    guardar(alfa, f"{DEST}/pindo_{c + 1}")
    sin_ramas(f"{DEST}/pindo_{c + 1}")

for ruta in sorted(glob.glob("fuentes/flora-v2/ChatGPT/[AP]*.png")):
    a, b = os.path.basename(ruta)[:-4].split("-")
    filas = cortar(ruta, 4, 3)
    for f, fila in enumerate(filas):
        especie = a if f < 2 else b
        for c, alfa in enumerate(fila):
            v = (f % 2) * 3 + c + 1
            nom = f"{DEST}/{especie.lower()}_{v}"
            guardar(alfa, nom)
            sin_ramas(nom)
    print(ruta, [len(r) for r in filas])
