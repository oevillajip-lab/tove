#!/usr/bin/env python3
"""Corta las láminas de deforestación de Oscar (fuentes/deforestacion/*.jpg) en vegetacion/tala/<pieza>.png: negro
macizo con alfa, base abajo. Las lomas salen sin las puntas rectas de los costados, para empalmarlas.
Uso: python3 herramientas/cortar_deforestacion.py"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, os.path.dirname(__file__))
from cortar_lamina import alfa_de

DE, A = "fuentes/deforestacion/", "vegetacion/tala/"
# pieza: celda (x0, y0, x1, y1) en la lámina; nada de otra pieza cae adentro
LAMINAS = {
    "gigantes_1.jpg": {"caido_raices_1": (40, 20, 1020, 400), "quebrado_1": (1040, 40, 1960, 400), "tocon_ancho_1": (40, 400, 1020, 775),
                       "tocon_rajado": (1140, 400, 1860, 775), "quebrado_2": (40, 780, 1020, 1110), "pila_1": (1030, 780, 1960, 1110)},
    "gigantes_2.jpg": {"caido_raices_2": (40, 20, 1000, 395), "caido_copa": (1030, 20, 1960, 380), "tocon_ancho_2": (100, 420, 940, 770),
                       "tocon_alto": (1180, 378, 1790, 770), "quebrado_3": (40, 780, 1000, 1100), "pila_2": (1040, 780, 1960, 1100)},
    "samuu_palmeras.jpg": {"samuu_seco": (80, 40, 640, 710), "palmera_quebrada": (660, 70, 930, 710), "samuu_caido": (980, 60, 1900, 480),
                           "palmera_caida": (990, 540, 1920, 760), "samuu_quebrado": (80, 730, 960, 1100), "pila_palmeras": (990, 830, 1920, 1090)},
    "lomas_taladas.jpg": {"loma_1": (126, 30, 1874, 306), "loma_2": (126, 340, 1874, 535), "loma_3": (126, 560, 1874, 846), "loma_4": (126, 960, 1874, 1073)},
}


def limpiar(alfa):
    """Sin motas sueltas ni huecos de una rayita; el borde, suave (la lámina viene dentada)."""
    lleno = alfa > 0.5
    marcas, n = ndimage.label(lleno, np.ones((3, 3)))
    medida = ndimage.sum(lleno, marcas, range(1, n + 1))
    lleno = np.isin(marcas, 1 + np.nonzero(medida > medida.max() * 0.004)[0])
    huecos, n = ndimage.label(~lleno)
    medida = ndimage.sum(~lleno, huecos, range(1, n + 1))
    lleno |= np.isin(huecos, 1 + np.nonzero(medida < 25)[0])
    suave = ndimage.gaussian_filter(lleno.astype(np.float32), 1.1)
    return np.clip((suave - 0.3) / 0.4, 0, 1)


if __name__ == "__main__":
    os.makedirs(A, exist_ok=True)
    for lamina, piezas in LAMINAS.items():
        alfa = alfa_de(DE + lamina)
        for nombre, (x0, y0, x1, y1) in piezas.items():
            celda = alfa[y0:y1, x0:x1]
            pieza = np.clip(celda * 1.4, 0, 1) if nombre.startswith("loma") else limpiar(np.pad(celda, 4))
            hay = pieza > 0.1
            ys, xs = np.nonzero(hay.any(1))[0], np.nonzero(hay.any(0))[0]
            pieza = pieza[ys[0]:ys[-1] + 1, xs[0]:xs[-1] + 1]
            rgba = np.zeros(pieza.shape + (4,), np.uint8)
            rgba[..., 3] = (pieza * 255).astype(np.uint8)
            Image.fromarray(rgba).save(f"{A}{nombre}.png")
            print(nombre, rgba.shape[1], "x", rgba.shape[0])
