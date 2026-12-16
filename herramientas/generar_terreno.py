#!/usr/bin/env python3
"""Genera escenas/mundo_01/terreno.svg: la forma del suelo con sus colisiones.

El perfil es una lista de puntos (x, y) del borde de arriba del suelo.
None marca un pozo (corte en el suelo). Cambiar el perfil y volver a correr.
Mundo 1 (de la siesta a la noche), según el dibujo:
inicio largo · pozo 1 · loma con tronco chico · pozo 2 · llano con tronco caído ·
charco con árbol · pared · loma con roca · pozo 3 · pozo 4 · roca · loma y bajada
de la roca que rueda (árbol para escapar, pared alta: se sube parado en la roca) ·
pozo 5 · tronco gigante sobre el abismo (resbala si corrés) · abismo con liana ·
camino recto (el jaguar y el Jasy Jateré) · roca · atardecer · fin
"""
import os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LARGO, FONDO = 25000, 1500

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
    (10300, 895), (10900, 903), (11200, 900),                               # 6. llano
    None,                                                                   # pozo 3 (85 px)
    (11285, 902), (12000, 900), (12700, 902),                               # 7. tronco para saltar
    None,                                                                   # pozo 4 (90 px)
    (12790, 902), (13100, 880), (13600, 850),                               # 8. roca
    (13900, 800), (14300, 700), (14600, 690),                               # 9. loma: desde arriba rueda la roca
    (14700, 700), (15000, 860), (15200, 905), (15380, 905),                 # 10. bajada con un árbol
    (15384, 720), (15900, 716), (16100, 735), (16300, 760),                 # 11. pared (185): se trepa saltando
    None,                                                                   # pozo 5 (90 px)
    (16390, 770), (16600, 880), (16780, 885),
    None,                                                                   # 12. abismo con el tronco gigante (840 px)
    (17620, 885), (18000, 890), (18260, 895),
    None,                                                                   # 13. abismo con la liana (660 px): solo se cruza colgado
    (18920, 895), (19000, 900), (19600, 900), (20500, 903),                 # 14. camino recto: el jaguar
    None,                                                                   # pozo 6 (80 px)
    (20580, 903), (21400, 900), (22000, 900), (22880, 902),                 # 15. el Jasy Jateré; el árbol gigante que cae
    (22884, 600), (23300, 596), (23900, 605), (24500, 598), (24950, 600),   # 16. arriba de la pared (300): el árbol caído es la rampa; anochece
]
OBSTACULOS = [  # polígonos extra con colisión
    [(4150, 908), (4160, 878), (4200, 870), (4250, 872), (4268, 908)],     # tronco chico en el borde (se salta; chocarlo corriendo hace trastabillar)
    [(12330, 902), (12338, 872), (12370, 866), (12410, 869), (12422, 902)],  # tronco para saltar
    [(13276, 862), (13280, 800), (13284, 742), (13292, 732), (13320, 727), (13360, 733), (13400, 724), (13440, 731), (13452, 740), (13457, 790), (13462, 854)],   # roca (125 px)
    [(19880, 902), (19888, 874), (19930, 868), (19975, 872), (19986, 902)],  # tronco en el camino del jaguar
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


def enterrar(o, hondo=60):
    """Los puntos de abajo de un obstáculo bajan 60 px: queda metido en la tierra, nunca flota."""
    piso = max(y for _, y in o)
    return [(x, y + hondo if y >= piso - 12 else y) for x, y in o]


cuerpo = []
for t in tramos():
    cuerpo.append(f'<polygon data-colision="1" fill="#000" points="{poly(t + [(t[-1][0], FONDO), (t[0][0], FONDO)])}"/>')
for o in OBSTACULOS:
    cuerpo.append(f'<polygon data-colision="1" data-pasto="0" fill="#000" points="{poly(enterrar(o))}"/>')
# tronco gigante sobre el abismo: solo la colisión (el dibujo es la pieza tronco_caido); resbala si corrés
cuerpo.append(f'<polygon data-colision="1" data-pasto="0" data-dibujo="0" data-resbala="1" fill="#000" points="{poly([(16740, 886), (16800, 878), (17200, 872), (17600, 878), (17660, 886), (17660, 905), (16740, 905)])}"/>')
cuerpo.append(f'<polygon data-colision="1" data-pasto="0" fill="#000" points="{poly([(24950, 0), (25100, 0), (25100, FONDO), (24950, FONDO)])}"/>')

ruta = os.path.join(RAIZ, "escenas/mundo_01/terreno.svg")
with open(ruta, "w", encoding="utf-8") as f:
    f.write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{LARGO}" height="{FONDO}" viewBox="0 0 {LARGO} {FONDO}">\n'
            '<!-- Polígonos con data-colision="1": suelo pisable. data-pasto="0": sin borde de pasto. Coordenadas absolutas. -->\n'
            + "\n".join(cuerpo) + "\n</svg>\n")
print("ok", ruta)
