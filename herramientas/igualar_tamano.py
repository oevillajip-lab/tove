#!/usr/bin/env python3
"""Iguala el tamaño de un personaje en todas sus animaciones.

Cada hoja de Gemini viene dibujada a otra escala: el niño colgado salía más
grande y saltando más chico. Acá se mide la cabeza (el círculo más grande que
entra en la parte más alta del cuerpo) en cada cuadro y se ajusta la "escala"
de cada anim.json para que la cabeza mida siempre lo mismo que en la
animación de referencia.

Uso: python3 herramientas/igualar_tamano.py personajes/nino [referencia=quieto] [escala_base=0.5]
"""
import glob
import json
import os
import sys

import cv2
import numpy as np
from PIL import Image


def radio_cabeza(png):
    alfa = (np.array(Image.open(png).convert("RGBA"))[:, :, 3] > 128).astype(np.uint8)
    d = cv2.distanceTransform(alfa, cv2.DIST_L2, 5)
    picos = (d == cv2.dilate(d, np.ones((9, 9)))) & (d > 0.7 * d.max())
    ys, xs = np.nonzero(picos)
    i = np.argmin(ys)          # el pico grande más alto: la cabeza (los brazos son finos)
    return float(d[ys[i], xs[i]])


def medir(carpeta):
    radios = {}
    for dir_anim in sorted(glob.glob(os.path.join(carpeta, "*/"))):
        cuadros = sorted(glob.glob(dir_anim + "*.png"))
        if cuadros:
            radios[os.path.basename(dir_anim[:-1])] = float(np.median([radio_cabeza(c) for c in cuadros]))
    return radios


def main():
    raiz = sys.argv[1]
    ref = sys.argv[2] if len(sys.argv) > 2 else "quieto"
    base = float(sys.argv[3]) if len(sys.argv) > 3 else 0.5
    carpeta = os.path.join(raiz, "animaciones") if os.path.isdir(os.path.join(raiz, "animaciones")) else raiz
    radios = medir(carpeta)
    objetivo = radios[ref]
    for nombre, r in radios.items():
        ruta = os.path.join(carpeta, nombre, "anim.json")
        cfg = json.load(open(ruta)) if os.path.exists(ruta) else {}
        cfg["escala"] = round(base * objetivo / r, 4)
        with open(ruta, "w") as f:
            json.dump(cfg, f, indent="\t")
        print(f"{nombre:18s} cabeza {r:5.1f}  escala {cfg['escala']}")


if __name__ == "__main__":
    main()
