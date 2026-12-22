"""Separa los cuatro árboles gigantes de Oscar (fuentes/arboles/gigantes_oscar.jpg), que en la lámina se tocan,
en vegetacion/arboles/<nombre>.png: negro macizo con alfa, base abajo, al doble de tamaño y con el borde limpio.
Las ramas del .json quedan vacías: se marcan al usar cada árbol para trepar.
Uso: python3 herramientas/cortar_arboles_gigantes.py"""
import json
import os

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

LAMINA, DEST = "fuentes/arboles/gigantes_oscar.jpg", "vegetacion/arboles"
# el corte: por dónde se tocan las ramas de un árbol con las del vecino
ENTRE_GIGANTE_Y_SAMUU = [(1076, 1500), (1076, 860), (1100, 838), (1130, 829), (1150, 803), (1165, 795), (1205, 793), (1225, 798),
                         (1250, 798), (1263, 785), (1273, 765), (1290, 752), (1335, 748), (1358, 741), (1358, 730), (1340, 730), (1328, 715), (1335, 690)]
ENTRE_GIGANTE_Y_LAPACHO = [(1335, 690), (1345, 672), (1440, 671), (1440, 650), (1418, 632), (1412, 614), (1398, 605), (1398, 588),
                           (1418, 580), (1418, 495), (1375, 490), (1375, 471), (1345, 468), (1335, 456), (1300, 455), (1285, 440), (1285, 0)]
ENTRE_SAMUU_Y_LAPACHO = [(1335, 690), (1372, 709), (1400, 702), (1450, 716), (1500, 715), (1512, 740), (1516, 775), (1536, 798),
                         (1538, 810), (1546, 850), (1556, 872), (1585, 888), (1580, 1040), (1510, 1200), (1510, 1500)]
ZONAS = {   # None: ya está suelto en la lámina (se toma la figura que pasa por ese punto)
    "gigante_guapoy": ((400, 1150), None),
    "gigante_ramas": ((800, 1150), [(0, 0), (0, 1500)] + ENTRE_GIGANTE_Y_SAMUU + ENTRE_GIGANTE_Y_LAPACHO[1:]),
    "gigante_samuu": ((1340, 1150), ENTRE_GIGANTE_Y_SAMUU + ENTRE_SAMUU_Y_LAPACHO[1:]),
    "gigante_inclinado": ((1735, 1200), ENTRE_GIGANTE_Y_LAPACHO[::-1] + ENTRE_SAMUU_Y_LAPACHO[1:] + [(2000, 1500), (2000, 0)]),
}


def main():
    gris = np.array(Image.open(LAMINA).convert("L")).astype(np.float32)
    tinta = gris < 150            # las ramas grises del fondo también quedan negras: silueta plena
    for nombre, (punto, zona) in ZONAS.items():
        m = tinta.copy()
        if zona:
            z = Image.new("1", gris.shape[::-1])
            ImageDraw.Draw(z).polygon(zona, fill=1)
            m &= np.array(z)
        lab, _ = ndimage.label(m, np.ones((3, 3)))
        m = lab == lab[punto[1], punto[0]]
        alfa = np.where(ndimage.binary_dilation(m, iterations=2), np.clip((235 - gris) / 170, 0, 1), 0)
        alfa[(gris < 110) & m] = 1
        if zona:
            alfa *= ndimage.binary_dilation(np.array(z), iterations=1)
        ys, xs = np.nonzero(m)
        alfa = alfa[ys.min() - 3:ys.max() + 4, xs.min() - 3:xs.max() + 4]
        g = Image.fromarray((alfa * 255).astype(np.uint8)).resize((alfa.shape[1] * 2, alfa.shape[0] * 2), Image.BICUBIC)
        a = np.clip((np.array(g).astype(np.float32) - 128) * 2.2 + 128, 0, 255).astype(np.uint8)
        rgba = np.zeros(a.shape + (4,), np.uint8)
        rgba[..., 3] = a
        Image.fromarray(rgba).save(f"{DEST}/{nombre}.png", optimize=True)
        if not os.path.exists(f"{DEST}/{nombre}.json"):
            json.dump({"nota": "ramas sin marcar: [[x, y], ...] por rama, en px del dibujo", "ramas": []},
                      open(f"{DEST}/{nombre}.json", "w"), indent="\t")
        print(nombre, a.shape[1], "x", a.shape[0])


if __name__ == "__main__":
    main()
