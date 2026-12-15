#!/usr/bin/env python3
"""Genera escenas/mundo_01/terreno.svg: la forma del suelo con sus colisiones.

El perfil es una lista de puntos (x, y) del borde de arriba del suelo.
None marca un pozo (corte en el suelo). Cambiar el perfil y volver a correr.
Mundo 1 (de la siesta a la noche), según el dibujo:
inicio largo · pozo 1 · loma con tronco chico · pozo 2 · llano con tronco caído ·
charco con árbol · pared · loma con roca · noche (urutau) · pozo 3 · fin
"""
import os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LARGO, FONDO = 12800, 1500

PERFIL = [
    (0, 900), (600, 902), (1200, 896), (1800, 903), (2350, 900),           # 1. inicio largo (apertura)
    None,                                                                   # pozo 1 (80 px)
    (2430, 902), (2650, 900), (3000, 845), (3300, 790), (3600, 805),        # 2. loma
    (3950, 880), (4180, 905), (4280, 905),
    None,                                                                   # pozo 2 (80 px)
    (4360, 908), (5000, 910), (5620, 910),                                  # 3. llano con el tronco caído
    (5680, 940), (6620, 940), (6690, 910),                                  # 4. charco (fondo 940, agua 925)
    (7240, 910),
    (7244, 730), (7600, 722), (7800, 680), (8000, 612), (8300, 586), (8600, 590),   # 5. pared (180 px: se trepa saltando) y loma con la roca
    (9000, 700), (9400, 860), (9700, 900),
    (10300, 895), (10900, 903), (11200, 900),                               # 6. noche (urutau)
    None,                                                                   # pozo 3 (85 px)
    (11285, 902), (12000, 900), (12800, 900),                               # 7. fin
]
OBSTACULOS = [  # polígonos extra con colisión
    [(4150, 908), (4160, 878), (4200, 870), (4250, 872), (4268, 908)],     # tronco chico en el borde (se salta; chocarlo corriendo hace trastabillar)
    [(8222, 604), (8226, 560), (8230, 500), (8233, 462), (8240, 451), (8256, 445), (8290, 451), (8318, 441), (8350, 447), (8385, 438), (8418, 446), (8446, 443), (8461, 452), (8467, 470), (8471, 530), (8476, 604)],   # la roca: pared de los dos lados (130 px: se trepa de ida y de vuelta)
]


def tramos():
    actual = []
    for p in PERFIL:
        if p is None:
            yield actual
            actual = []
        else:
            actual.append(p)
    yield actual


def poly(puntos):
    return " ".join(f"{x},{y}" for x, y in puntos)


cuerpo = []
for t in tramos():
    cuerpo.append(f'<polygon data-colision="1" fill="#000" points="{poly(t + [(t[-1][0], FONDO), (t[0][0], FONDO)])}"/>')
for o in OBSTACULOS:
    cuerpo.append(f'<polygon data-colision="1" data-pasto="0" fill="#000" points="{poly(o)}"/>')
cuerpo.append(f'<polygon data-colision="1" data-pasto="0" fill="#000" points="{poly([(12750, 0), (12900, 0), (12900, FONDO), (12750, FONDO)])}"/>')

ruta = os.path.join(RAIZ, "escenas/mundo_01/terreno.svg")
with open(ruta, "w", encoding="utf-8") as f:
    f.write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{LARGO}" height="{FONDO}" viewBox="0 0 {LARGO} {FONDO}">\n'
            '<!-- Polígonos con data-colision="1": suelo pisable. data-pasto="0": sin borde de pasto. Coordenadas absolutas. -->\n'
            + "\n".join(cuerpo) + "\n</svg>\n")
print("ok", ruta)
