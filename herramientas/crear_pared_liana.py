#!/usr/bin/env python3
"""Lianas de ladera: la rama que sale del borde y las lianas que cuelgan de ella.

Todo sale del arte de Oscar: la rama, de vegetacion/arboles/trepar_3.png; las lianas, de
fuentes/vegetacion/lianas_12_oscar.png (3 de las que no son trenzadas). Las lianas nunca se
estiran: hay un dibujo por alto de pared, recortado arriba (la punta de abajo es la real).

Uso: python3 herramientas/crear_pared_liana.py
Crea vegetacion/lianas/rama_borde.png y pared_liana_<alto>.png, al doble del tamaño del juego
(en Godot, "alto" = la mitad del alto del dibujo). La pared queda a la derecha del dibujo.
"""
import math
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw

RAIZ = Path(__file__).resolve().parent.parent
DESTINO = RAIZ / "vegetacion/lianas"
K = 2                          # px del dibujo por px del juego
ALTOS = [210, 370, 390, 410, 550]   # altos de liana que se usan (px del juego)
ANCHO = 92                     # ancho de la tira de lianas (px del juego)
# (liana de la lámina, x del tallo en la tira, cuánto del alto baja, espejo)
LIANAS = [(9, 32, 0.90, True), (0, 45, 1.0, False), (3, 58, 0.80, False)]
VUELTAS = [(30, 9, 1.6, 4.5), (43, 5, 2.6, 5.5), (48, 11, 1.2, 3.5), (59, 7, 2.0, 4.5)]
PARED = 70                     # la cara de la pared, en la tira y en la rama (px del juego)


def tapado(img):
    """Cuánto negro hay en cada punto (0..255)."""
    r, g, b, a = img.convert("RGBA").split()
    luz = Image.merge("RGB", (r, g, b)).convert("L")
    return ImageChops.multiply(luz.point(lambda v: max(0, min(255, int((217 - v) * 2.5)))), a)


def negra(mascara):
    res = Image.new("RGBA", mascara.size, (0, 0, 0, 0))
    res.putalpha(mascara)
    return res


def columnas(m):
    """Dónde empieza y termina cada liana de la lámina."""
    px = m.load()
    hay = [any(px[x, y] > 60 for y in range(0, m.height, 2)) for x in range(m.width)]
    res, ini = [], None
    for x, h in enumerate(hay + [False]):
        if h and ini is None:
            ini = x
        elif not h and ini is not None:
            if x - ini > 15:
                res.append((ini, x))
            ini = None
    return res


def tallo_arriba(m):
    """El x del tallo en la primera parte de la liana."""
    franja = m.crop((0, 0, m.width, 12)).getbbox()
    return (franja[0] + franja[2]) / 2


def tira(lamina, segs, alto):
    res = Image.new("L", (ANCHO * K, alto * K), 0)
    for idx, x, baja, espejo in LIANAS:
        x0, x1 = segs[idx]
        m = lamina.crop((x0, 0, x1, lamina.height))
        m = m.crop((0, m.getbbox()[1], m.width, m.getbbox()[3]))
        if espejo:
            m = m.transpose(Image.FLIP_LEFT_RIGHT)
        pide = int(alto * baja * K)
        escala = max(0.85, pide / m.height)
        m = m.resize((int(m.width * escala), int(m.height * escala)), Image.LANCZOS)
        m = m.crop((0, m.height - pide, m.width, m.height))   # se recorta arriba: queda dentro de la rama
        capa = Image.new("L", res.size, 0)
        capa.paste(m, (int(x * K - tallo_arriba(m)), 0))
        res = ImageChops.lighter(res, capa)
    return res


def rama():
    """La rama, con las lianas enroscadas donde cuelga cada una: la unión no se ve."""
    m = tapado(Image.open(RAIZ / "vegetacion/arboles/trepar_3.png"))
    m = m.crop((458, 600, 853, 720)).transpose(Image.FLIP_LEFT_RIGHT)
    ImageDraw.Draw(m).rectangle((300, 0, m.width, 11), fill=0)   # un pedacito de otra rama
    m = m.crop(m.getbbox())
    e = 0.36 * K
    m = m.resize((int(m.width * e), int(m.height * e)), Image.LANCZOS)
    res = Image.new("L", (m.width, m.height + 60 * K), 0)
    res.paste(m, (0, 8 * K))
    return res


def enroscar(m, lamina, segs):
    """Vueltas de liana alrededor de la rama, y una punta suelta que cuelga cerca de su final."""
    grande = 4
    capa = Image.new("L", (m.width * grande, m.height * grande), 0)
    d = ImageDraw.Draw(capa)
    # x, inclinación, cuánto sobresale, grosor: ninguna vuelta igual a otra
    for x, inclina, sale, grueso in VUELTAS:
        cx = x * K
        _, y0, _, y1 = m.crop((int(cx), 0, int(cx) + 1, m.height)).getbbox()
        medio, radio = (y0 + y1) / 2, (y1 - y0) / 2 + sale * K
        vuelta = [((cx + math.cos(t) * 3.2 * K + math.sin(t) * inclina * K * 0.5) * grande,
                   (medio + math.sin(t) * radio) * grande) for t in [i * math.tau / 40 for i in range(42)]]
        d.polygon(vuelta, fill=255)
        d.line(vuelta, fill=255, width=int(grueso * K * grande), joint="curve")
    m = ImageChops.lighter(m, capa.resize(m.size, Image.LANCZOS))
    x0, x1 = segs[3]
    cola = lamina.crop((x0, 0, x1, lamina.height))
    cola = cola.crop((0, cola.getbbox()[3] - 190, cola.width, cola.getbbox()[3]))
    cola = cola.resize((cola.width // 2, 95), Image.LANCZOS)
    x = 17 * K
    y = m.crop((x, 0, x + 1, m.height)).getbbox()[1] + 4 * K
    capa = Image.new("L", m.size, 0)
    capa.paste(cola, (int(x - tallo_arriba(cola)), y))
    return ImageChops.lighter(m, capa)


def main():
    lamina = tapado(Image.open(RAIZ / "fuentes/vegetacion/lianas_12_oscar.png"))
    segs = columnas(lamina)
    print("lianas:", len(segs))
    for alto in ALTOS:
        negra(tira(lamina, segs, alto)).save(DESTINO / f"pared_liana_{alto}.png")
    m = enroscar(rama(), lamina, segs)
    negra(m).save(DESTINO / "rama_borde.png")
    print("rama:", m.size)


if __name__ == "__main__":
    main()
