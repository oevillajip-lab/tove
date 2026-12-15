#!/usr/bin/env python3
"""Rellena las rendijas transparentes dentro de una silueta.

Gemini separa a veces un objeto del cuerpo (el machete de la pierna) con un
contorno claro; al recortarlo queda una rendija transparente que dibuja el borde
del objeto. Esto cierra solo las rendijas finas (más angostas que `ancho` px):
los huecos grandes, como entre las piernas, quedan como están.

Uso: python3 herramientas/rellenar_huecos.py personajes/hombre_machete [ancho=5]
"""
import glob
import os
import sys

import cv2
import numpy as np
from PIL import Image


def rellenar(png, ancho):
    im = np.array(Image.open(png).convert("RGBA"))
    a = im[:, :, 3].copy()
    lleno = (a > 128).astype(np.uint8)
    k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (ancho, ancho))
    cerrado = cv2.morphologyEx(lleno, cv2.MORPH_CLOSE, k)
    adentro = cv2.erode(cerrado, np.ones((3, 3), np.uint8))   # sin tocar el borde de afuera
    rendija = (adentro > 0) & (a < 255)
    nuevo = np.where(rendija, 255, a).astype(np.uint8)
    if (nuevo != a).sum() == 0:
        return 0
    im[:, :, 3] = nuevo
    im[:, :, :3] = np.where(nuevo[:, :, None] > a[:, :, None], 0, im[:, :, :3])   # relleno negro
    Image.fromarray(im).save(png)
    return int((nuevo > a).sum())


if __name__ == "__main__":
    carpeta = sys.argv[1]
    ancho = int(sys.argv[2]) if len(sys.argv) > 2 else 5
    for png in sorted(glob.glob(os.path.join(carpeta, "**", "*.png"), recursive=True)):
        print(png, rellenar(png, ancho))
