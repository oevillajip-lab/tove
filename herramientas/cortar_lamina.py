"""Corta una lámina de siluetas negras sobre fondo blanco (o con alfa) en celdas de
filas x columnas, buscando los huecos entre figuras (no corta a medida fija).
Cada pieza sale con alfa suave: la figura más grande de la celda y lo que está pegado."""
import numpy as np
from PIL import Image
from scipy import ndimage


def _bandas(perfil, n, minimo=3):
    """Las n bandas con tinta, separadas por los huecos más anchos."""
    hay = perfil > minimo
    tramos, ini = [], None
    for i, v in enumerate(hay):
        if v and ini is None:
            ini = i
        elif not v and ini is not None:
            tramos.append([ini, i])
            ini = None
    if ini is not None:
        tramos.append([ini, len(hay)])
    while len(tramos) > n:   # juntar los tramos separados por el hueco más chico
        huecos = [tramos[i + 1][0] - tramos[i][1] for i in range(len(tramos) - 1)]
        k = int(np.argmin(huecos))
        tramos[k] = [tramos[k][0], tramos[k + 1][1]]
        del tramos[k + 1]
    return tramos


def alfa_de(ruta):
    im = Image.open(ruta)
    if im.mode == "RGBA" and np.array(im)[..., 3].min() < 250:
        return np.array(im)[..., 3].astype(np.float32) / 255.0
    g = np.array(im.convert("L")).astype(np.float32)
    return np.clip((240 - g) / (240 - 30), 0, 1)


def cortar(ruta, filas, cols):
    """Lista de filas; cada fila, lista de piezas (matrices de alfa 0..1 recortadas)."""
    alfa = alfa_de(ruta)
    tinta = alfa > 0.5
    res = []
    for y0, y1 in _bandas(tinta.sum(1), filas):
        piezas = []
        for x0, x1 in _bandas(tinta[y0:y1].sum(0), cols, 0):
            m = tinta[y0:y1, x0:x1]
            lab, n = ndimage.label(ndimage.binary_dilation(m, iterations=2))
            tam = ndimage.sum(m, lab, range(1, n + 1))
            grande = lab == (int(np.argmax(tam)) + 1)
            a = alfa[y0:y1, x0:x1] * ndimage.binary_dilation(grande, iterations=2)
            ys, xs = np.nonzero(a > 0.02)
            piezas.append(a[ys.min():ys.max() + 1, xs.min():xs.max() + 1])
        res.append(piezas)
    return res
