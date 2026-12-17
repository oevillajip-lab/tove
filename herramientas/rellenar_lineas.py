"""Deja las siluetas plenas: rellena las líneas internas de detalle (grietas de rocas,
anillos de tocones, cortes de troncos, ojos dibujados) sin tocar los huecos naturales
grandes (entre ramas, hojas o patas). Un hueco cerrado cuenta como "línea" si es angosto.

Con --cerrar=R también cierra las grietas que llegan al borde (cierre morfológico de radio R):
solo para cuerpos macizos (rocas, tocones, troncos), no para ramas o raíces.

Con --macizar las partes grises o semitransparentes (hojas fantasma, trazos claros) pasan
a negro pleno o desaparecen (corte en la mitad del alfa); solo el borde exterior queda suave.

Uso:  python3 herramientas/rellenar_lineas.py [--ancho=N] [--cerrar=R] [--macizar] archivo_o_carpeta ...
"""
import glob
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage


def macizar(ruta):
    """Alfa en dos valores (lleno o vacío) con el borde apenas suavizado; color negro."""
    im = Image.open(ruta)
    if im.mode not in ("LA", "RGBA"):
        return 0
    a = np.array(im)
    lleno = a[..., -1] >= 128
    suave = ndimage.gaussian_filter(lleno.astype(np.float32), 0.7)
    nuevo = np.where(lleno, np.maximum(suave, 0.5), suave * (suave > 0.25))
    cambio = int((np.abs(nuevo * 255 - a[..., -1]) > 60).sum())
    a[..., -1] = (np.clip(nuevo, 0, 1) * 255).astype(np.uint8)
    a[..., :-1] = 0
    Image.fromarray(a, im.mode).save(ruta)
    return cambio


def rellenar(ruta, ancho, cerrar=0):
    im = Image.open(ruta)
    modo = im.mode
    if modo not in ("LA", "RGBA"):
        return 0
    a = np.array(im)
    alfa = a[..., -1]
    tinta = alfa > 100
    if cerrar:
        y, x = np.ogrid[-cerrar:cerrar + 1, -cerrar:cerrar + 1]
        disco = x * x + y * y <= cerrar * cerrar
        cerrado = ndimage.binary_closing(np.pad(tinta, cerrar + 2), disco)[cerrar + 2:-cerrar - 2, cerrar + 2:-cerrar - 2]
        tinta = tinta | cerrado
    huecos = ndimage.binary_fill_holes(tinta) & ~tinta
    lab, n = ndimage.label(huecos)
    extra = tinta & (alfa <= 100)          # lo que cerró el cierre
    if n == 0 and not extra.any():
        return 0
    dt = ndimage.distance_transform_edt(huecos)
    anchos = ndimage.maximum(dt, lab, range(1, n + 1)) * 2
    lineas = np.isin(lab, [i + 1 for i, w in enumerate(anchos) if w <= ancho]) | extra
    if not lineas.any():
        return 0
    lineas = ndimage.binary_dilation(lineas, iterations=2) & ndimage.binary_fill_holes(tinta)
    a[..., -1] = np.where(lineas, 255, alfa)
    a[..., 0] = np.where(lineas, 0, a[..., 0])   # negro
    if modo == "RGBA":
        a[..., 1] = np.where(lineas, 0, a[..., 1])
        a[..., 2] = np.where(lineas, 0, a[..., 2])
    Image.fromarray(a, modo).save(ruta)
    return int(sum(1 for w in anchos if w <= ancho)) + int(extra.any())


if __name__ == "__main__":
    ancho = 10.0
    cerrar = 0
    maciza = False
    rutas = []
    for x in sys.argv[1:]:
        if x.startswith("--ancho="):
            ancho = float(x.split("=")[1])
        elif x == "--macizar":
            maciza = True
        elif x.startswith("--cerrar="):
            cerrar = int(x.split("=")[1])
        elif os.path.isdir(x):
            rutas += sorted(glob.glob(os.path.join(x, "**", "*.png"), recursive=True))
        else:
            rutas.append(x)
    for r in rutas:
        if maciza:
            m = macizar(r)
            if m > 50:
                print(m, "px grises resueltos:", r)
        k = rellenar(r, ancho, cerrar)
        if k:
            print(k, "líneas rellenas:", r)
