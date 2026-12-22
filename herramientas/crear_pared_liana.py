#!/usr/bin/env python3
"""Lianas de ladera: la rama que sale del borde y las lianas que cuelgan de ella.

Todo sale del arte de Oscar: cada rama, de un árbol de vegetacion/arboles; las lianas, de
fuentes/vegetacion/lianas_12_oscar.png (3 de las que no son trenzadas). Hay seis juegos distintos
(JUEGOS, a..f): dentro de un mundo no se repite ninguno. Las lianas nunca se
estiran: hay un dibujo por alto de pared, recortado arriba (la punta de abajo es la real).

Uso: python3 herramientas/crear_pared_liana.py
Crea vegetacion/lianas/rama_borde_<juego>.png y pared_liana_<juego>_<alto>.png, al doble del tamaño del juego
(en Godot, "alto" = la mitad del alto del dibujo). La pared queda a la derecha del dibujo.
"""
import math
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw

RAIZ = Path(__file__).resolve().parent.parent
DESTINO = RAIZ / "vegetacion/lianas"
K = 2                          # px del dibujo por px del juego
ANCHO = 92                     # ancho de la tira de lianas (px del juego)
# altos: los que se usan (px del juego). Un alto nuevo se agrega acá.
# rama: árbol, recorte, espejo (la punta queda a la izquierda), tamaño, borrar (pedazos de otra rama)
# lianas: (cuál de la lámina, x del tallo en la tira, cuánto del alto baja, espejo)
# vueltas: (x, inclinación, cuánto sobresale, grosor); punta: (cuál, x) de la liana suelta en la rama
JUEGOS = {
    "a": {"altos": [210], "rama": ("trepar_3", (458, 600, 853, 720), True, 0.36, (300, 0, 395, 11)),
          "lianas": [(9, 32, 0.90, True), (0, 45, 1.0, False), (3, 58, 0.80, False)],
          "vueltas": [(30, 9, 1.6, 4.5), (43, 5, 2.6, 5.5), (48, 11, 1.2, 3.5), (59, 7, 2.0, 4.5)], "punta": (3, 17)},
    "b": {"altos": [200, 410], "rama": ("trepar_3", (38, 415, 330, 522), False, 0.46, None),
          "lianas": [(11, 30, 1.0, False), (7, 46, 0.86, True), (1, 61, 0.94, False)],
          "vueltas": [(28, 6, 2.2, 5.0), (34, 12, 1.0, 3.2), (47, 8, 1.8, 4.6), (60, 4, 2.4, 5.2)], "punta": (9, 12)},
    "c": {"altos": [550], "rama": ("trepar_1", (88, 390, 335, 480), False, 0.54, None),
          "lianas": [(5, 34, 0.93, False), (11, 49, 1.0, True), (3, 61, 0.84, True)],
          "vueltas": [(32, 5, 2.8, 5.8), (45, 10, 1.4, 3.6), (50, 7, 2.0, 4.8), (62, 12, 1.2, 3.4)], "punta": (11, 14)},
    "d": {"altos": [370], "rama": ("trepar_2", (490, 440, 756, 560), True, 0.50, None),
          "lianas": [(7, 31, 1.0, False), (4, 51, 0.88, False), (0, 62, 0.95, True)],
          "vueltas": [(29, 10, 1.8, 4.4), (37, 6, 1.2, 3.2), (52, 9, 2.4, 5.4), (63, 5, 1.6, 4.2)], "punta": (3, 9)},
    "e": {"altos": [320, 390], "rama": ("trepar_2", (24, 596, 345, 690), False, 0.42, None),
          "lianas": [(3, 30, 0.88, True), (5, 44, 1.0, True), (1, 60, 0.80, True)],
          "vueltas": [(27, 12, 1.4, 3.8), (42, 7, 2.6, 5.6), (55, 4, 1.4, 3.6), (61, 9, 2.0, 4.6)], "punta": (1, 16)},
    "f": {"altos": [200, 390], "rama": ("trepar_1", (26, 680, 330, 770), False, 0.44, None),
          "lianas": [(0, 32, 0.92, True), (9, 47, 1.0, False), (4, 60, 0.82, True)],
          "vueltas": [(33, 8, 2.0, 4.8), (46, 11, 1.2, 3.4), (50, 5, 2.4, 5.2), (62, 7, 1.6, 4.4)], "punta": (7, 20)},
}
LIENZO = (264, 196)            # px del dibujo de la rama: igual en todas, se cambian sin moverlas
CUELGAN = 45                   # el medio de las lianas, en la rama (px del juego)
MEDIO = 22                     # del borde de arriba del dibujo al medio de la rama (px del juego)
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


def tira(lamina, segs, lianas, alto):
    res = Image.new("L", (ANCHO * K, alto * K), 0)
    for idx, x, baja, espejo in lianas:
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


def rama(arbol, recorte, espejo, tamano, borrar):
    """La rama, con la punta a la izquierda y siempre a la misma altura donde cuelgan las lianas."""
    m = tapado(Image.open(RAIZ / f"vegetacion/arboles/{arbol}.png")).crop(recorte)
    if espejo:
        m = m.transpose(Image.FLIP_LEFT_RIGHT)
    if borrar:
        ImageDraw.Draw(m).rectangle(borrar, fill=0)
    m = m.crop(m.getbbox())
    e = tamano * K
    m = m.resize((int(m.width * e), int(m.height * e)), Image.LANCZOS)
    res = Image.new("L", LIENZO, 0)
    y0, y1 = grosor(m, CUELGAN * K)
    res.paste(m, (0, max(0, MEDIO * K - (y0 + y1) // 2)))
    return res


def grosor(m, x):
    """De dónde a dónde va la rama en esa columna (la de arriba, si abajo sale una ramita)."""
    col = [v > 60 for v in m.crop((x, 0, x + 1, m.height)).tobytes()]
    y0 = col.index(True)
    return y0, y0 + (col[y0:] + [False]).index(False)


def enroscar(m, lamina, segs, vueltas, punta):
    """Vueltas de liana alrededor de la rama, y una punta suelta que cuelga cerca de su final."""
    grande = 4
    capa = Image.new("L", (m.width * grande, m.height * grande), 0)
    d = ImageDraw.Draw(capa)
    # x, inclinación, cuánto sobresale, grosor: ninguna vuelta igual a otra
    for x, inclina, sale, grueso in vueltas:
        cx = x * K
        y0, y1 = grosor(m, int(cx))
        medio, radio = (y0 + y1) / 2, (y1 - y0) / 2 + sale * K
        vuelta = [((cx + math.cos(t) * 3.2 * K + math.sin(t) * inclina * K * 0.5) * grande,
                   (medio + math.sin(t) * radio) * grande) for t in [i * math.tau / 40 for i in range(42)]]
        d.polygon(vuelta, fill=255)
        d.line(vuelta, fill=255, width=int(grueso * K * grande), joint="curve")
    m = ImageChops.lighter(m, capa.resize(m.size, Image.LANCZOS))
    x0, x1 = segs[punta[0]]
    cola = lamina.crop((x0, 0, x1, lamina.height))
    cola = cola.crop((0, cola.getbbox()[3] - 190, cola.width, cola.getbbox()[3]))
    cola = cola.resize((cola.width // 2, 95), Image.LANCZOS)
    x = punta[1] * K
    y = m.crop((x, 0, x + 1, m.height)).getbbox()[1] + 4 * K
    capa = Image.new("L", m.size, 0)
    capa.paste(cola, (int(x - tallo_arriba(cola)), y))
    return ImageChops.lighter(m, capa)


def main():
    lamina = tapado(Image.open(RAIZ / "fuentes/vegetacion/lianas_12_oscar.png"))
    segs = columnas(lamina)
    print("lianas:", len(segs))
    for letra, j in JUEGOS.items():
        for alto in j["altos"]:
            negra(tira(lamina, segs, j["lianas"], alto)).save(DESTINO / f"pared_liana_{letra}_{alto}.png")
        m = enroscar(rama(*j["rama"]), lamina, segs, j["vueltas"], j["punta"])
        negra(m).save(DESTINO / f"rama_borde_{letra}.png")


if __name__ == "__main__":
    main()
