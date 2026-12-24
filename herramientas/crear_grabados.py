#!/usr/bin/env python3
"""Paneles de grabados rupestres del Paraguay para el fondo de las cuevas -> objetos/grabados/<n>.png

Réplicas dibujadas acá (no son fotos) de los signos inventariados en los abrigos del Cerro Guasu / Jasuka Venda, Amambay, el
cerro sagrado de los Paĩ Tavyterã: Lasheras y Fatás, «Itaguy Guasu» (ETF I, 6, 2013) y Fatás y Lasheras (ARKEOS 37, 2015).
Es el «estilo de pisadas», el mismo de Itá Letra (Guairá). En proporción a lo que hay de verdad: sobre todo pisadas de ñandú,
puntos y cúpulas, pisadas de ciervo, de jaguar y humanas, líneas paralelas; pocas ramas, y rara vez una figura humana.
El dibujo va más grande que el real, para que se lea en el teléfono. El alfa es la hondura del surco.

    python3 herramientas/crear_grabados.py
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SALE = Path(__file__).resolve().parent.parent / "objetos/grabados"
F = 4                                   # se dibuja 4 veces más grande
ANCHO, ALTO = 640, 270


class Panel:
    def __init__(self, semilla):
        self.r = np.random.default_rng(semilla)
        self.im = Image.new("L", (ANCHO * F, ALTO * F), 0)
        self.d = ImageDraw.Draw(self.im)
        self.ocupado = []

    def trazo(self, a, b, g, curva=0.0):
        """Una incisión: más ancha al medio, con las puntas finas y el pulso de la mano."""
        a, b = np.array(a, float), np.array(b, float)
        largo = np.linalg.norm(b - a)
        n = np.array([-(b - a)[1], (b - a)[0]]) / max(largo, 1e-6)
        k = max(6, int(largo / 2))
        temblor = np.interp(np.linspace(0, 1, k), np.linspace(0, 1, 5), self.r.normal(0, 0.035 * largo ** 0.7, 5))
        for i, t in enumerate(np.linspace(0, 1, k)):
            p = a + (b - a) * t + n * (curva * largo * math.sin(math.pi * t) + temblor[i])
            self.punto(p, g * (0.45 + 0.55 * math.sin(math.pi * min(1.0, 0.12 + t * 0.9))) / 2)

    def punto(self, p, radio, achata=1.0):
        x, y = p[0] * F, p[1] * F
        self.d.ellipse((x - radio * F, y - radio * F * achata, x + radio * F, y + radio * F * achata), fill=255)

    def ovalo(self, c, rx, ry, giro):
        t = np.linspace(0, 2 * math.pi, 26, endpoint=False)
        q = np.stack([rx * np.cos(t), ry * np.sin(t)], 1) * self.r.uniform(0.93, 1.07, (26, 1))
        self.d.polygon([tuple(v) for v in (q @ rot(giro).T + c) * F], fill=255)

    def libre(self, x, y, radio):
        if not (radio < x < ANCHO - radio and radio < y < ALTO - radio) or any(math.dist((x, y), o[:2]) < radio + o[2] for o in self.ocupado):
            return False
        self.ocupado.append((x, y, radio))
        return True


def rot(g):
    a = math.radians(g)
    return np.array([[math.cos(a), -math.sin(a)], [math.sin(a), math.cos(a)]])


def nandu(p, c, t, giro=None):
    """Tridígito: tres líneas que salen de un vértice, la del medio algo más larga; a veces con un punto."""
    giro = p.r.choice([0, 180]) + p.r.normal(0, 22) if giro is None else giro
    c = np.array(c, float)
    abre = p.r.uniform(34, 50)
    v = c + rot(giro) @ [0, t * 0.45]
    for a, l in ((-abre, 0.8), (0, 1.0), (abre, 0.8)):
        p.trazo(v, v + rot(giro + a) @ [0, -t * l], t * 0.13, 0.06 * np.sign(a))
    if p.r.random() < 0.35:
        p.punto(v, t * 0.10)


def rastro(p, a, b, t):
    """Pisadas seguidas de ñandú, enhebradas por la línea del medio."""
    a, b = np.array(a, float), np.array(b, float)
    n = max(2, int(np.linalg.norm(b - a) / (t * 1.15)))
    giro = math.degrees(math.atan2(*(b - a)[::-1])) + 90
    p.trazo(a, b, t * 0.12)
    for i in range(n):
        v = a + (b - a) * (i / n)
        for s in (-42, 42):
            p.trazo(v, v + rot(giro + s) @ [0, -t * 0.75], t * 0.13, 0.05 * np.sign(s))


def jaguar(p, c, t):
    """Una cúpula central y cuatro o cinco menores en arco; a veces la rodean del todo (roseta)."""
    n = p.r.choice([4, 4, 5, 7])
    c = np.array(c, float)
    p.ovalo(c, t * 0.27, t * 0.23, 0)
    todo = 360 / n if n == 7 else 44
    for i in range(n):
        q = c + rot((i - (n - 1) / 2) * todo) @ [0, -t * 0.47]
        p.ovalo(q, t * 0.115, t * 0.125, 0)


def humana(p, c, t, giro=None):
    """El rebaje del pie, más ancho adelante, y cinco puntos para los dedos."""
    giro = p.r.normal(0, 16) if giro is None else giro
    m = rot(giro)
    c = np.array(c, float)
    lado = p.r.choice([-1, 1])
    forma = [(-.13, .46), (.11, .46), (.16, .30), (.12, .06), (.20, -.20), (.17, -.32), (-.17, -.32), (-.21, -.18), (-.14, .08), (-.17, .30)]
    p.d.polygon([tuple((c + m @ (np.array(q) * t)) * F) for q in forma], fill=235)
    for i in range(5):
        p.punto(c + m @ np.array([lado * (-0.20 + i * 0.10) * t, (-0.43 - 0.03 * math.sin(i)) * t]), t * (0.062 - i * 0.006))


def ciervo(p, c, t, pares=None, giro=None):
    """Trazos cortos de a dos, casi pegados: uno solo o un rastro de varios pares."""
    pares = pares or p.r.integers(1, 6)
    m = rot(p.r.uniform(-25, 25) if giro is None else giro)
    for i in range(pares):
        q = np.array(c) + m @ [(i - (pares - 1) / 2) * t * 0.95, p.r.normal(0, 1.2)]
        for s in (-1, 1):
            p.trazo(q + m @ [-t * 0.32, s * t * 0.13], q + m @ [t * 0.32, s * t * 0.09], t * 0.17, 0.05 * s)


def puntos(p, c, t):
    for _ in range(p.r.integers(3, 11)):
        p.punto(np.array(c) + p.r.normal(0, t * 0.33, 2), p.r.uniform(1.8, 4.2) if p.r.random() < 0.8 else 7.0)


def paralelas(p, c, t):
    n = p.r.integers(5, 13)
    for i in range(n):
        x = c[0] + (i - n / 2) * t * 0.17
        y = c[1] + math.sin(i * 0.5) * 3
        p.trazo((x, y - t * p.r.uniform(0.3, 0.42)), (x + p.r.normal(0, 2), y + t * p.r.uniform(0.3, 0.42)), 4.2)


def rama(p, c, largo, giro, hojas=9):
    """Signo en espiga: para los tekoaruvicha, los sabios paĩ, hojas de tabaco."""
    m = rot(giro)
    c = np.array(c, float)
    p.trazo(c + m @ [-largo / 2, 0], c + m @ [largo / 2, 0], 5, 0.04)
    for i in range(hojas):
        x = -largo * 0.38 + i * largo * 0.82 / hojas
        l = largo * 0.24 * math.sin(math.pi * (0.2 + 0.7 * i / hojas))
        for s in (-1, 1):
            p.trazo(c + m @ [x, 0], c + m @ [x - l * 0.75, s * l], 3.8, 0.05 * s)


def cruzadas(p, c, t):
    if p.r.random() < 0.5:                       # enrejado
        for k in (-1, 0, 1):
            p.trazo((c[0] + k * t * .24, c[1] - t * .42), (c[0] + k * t * .24 + 3, c[1] + t * .42), 4)
            p.trazo((c[0] - t * .42, c[1] + k * t * .22), (c[0] + t * .42, c[1] + k * t * .22 - 3), 4)
    else:                                        # estrella
        for a in (8, 62, 118):
            q = rot(a) @ [t * 0.45, 0]
            p.trazo(np.array(c) - q, np.array(c) + q, 4.5)


def persona(p, c, t):
    """La figura humana de Itaguy Mirĩ: cabeza redonda con dos ojos, un trazo de cuerpo, manos de tridígito y falda."""
    x, y = c
    a = np.linspace(0, 2 * math.pi, 15)
    for u, v in zip(a, a[1:]):
        p.trazo((x + math.cos(u) * t * .085, y - t * .40 + math.sin(u) * t * .075), (x + math.cos(v) * t * .085, y - t * .40 + math.sin(v) * t * .075), 5)
    p.punto((x - t * .03, y - t * .405), 2.4)
    p.punto((x + t * .03, y - t * .405), 2.4)
    p.trazo((x, y - t * .32), (x + t * .01, y + t * .22), 5.5)
    p.trazo((x - t * .17, y - t * .13), (x + t * .17, y - t * .14), 5)
    for s in (-1, 1):
        nandu(p, (x + s * t * .17, y - t * .20), t * .15, 0)
        p.trazo((x, y + t * .14), (x + s * t * .15, y + t * .31), 5)
        p.trazo((x + s * t * .06, y + t * .31), (x + s * t * .07, y + t * .44), 5)
    p.trazo((x - t * .16, y + t * .31), (x + t * .16, y + t * .30), 5)


def llenar(p, cuantos):
    """Lo demás, disperso y en las proporciones del inventario."""
    for _ in range(80):                           # siempre alguna serie de paralelas
        c = (p.r.uniform(50, ANCHO - 50), p.r.uniform(50, ALTO - 50))
        if p.libre(*c, 40):
            paralelas(p, c, 54)
            break
    clases = [(nandu, .32, 30, 52), (puntos, .17, 26, 36), (ciervo, .17, 20, 26), (jaguar, .15, 32, 48), (paralelas, .08, 40, 56),
              (humana, .08, 44, 58), (cruzadas, .03, 40, 52)]
    peso = np.array([c[1] for c in clases])
    for _ in range(cuantos * 12):
        if len(p.ocupado) >= cuantos:
            break
        f, _, a, b = clases[p.r.choice(len(clases), p=peso / peso.sum())]
        t = p.r.uniform(a, b)
        c = (p.r.uniform(0, ANCHO), ALTO / 2 + p.r.normal(0, ALTO * 0.24))
        if p.libre(*c, t * (0.8 if f in (paralelas, ciervo) else 0.6)):
            f(p, c, t)


def panel_1(p):
    p.libre(330, 135, 92); persona(p, (330, 138), 235)
    p.libre(120, 90, 62); rastro(p, (60, 130), (185, 55), 34)
    for x, y in ((470, 90), (522, 130), (474, 168)):
        p.libre(x, y, 27); jaguar(p, (x, y), 46)


def panel_2(p):
    p.libre(200, 130, 100); rama(p, (200, 122), 215, -14, 10)
    p.libre(200, 215, 40); rama(p, (225, 212), 120, 8, 7)
    for x, y, g in ((420, 110, -14), (462, 96, 6), (505, 118, 20)):
        p.libre(x, y, 25); humana(p, (x, y), 64, g)


def panel_3(p):
    p.libre(150, 70, 60); p.libre(250, 60, 50); ciervo(p, (190, 66), 27, 8, -6)
    p.libre(480, 200, 60); rastro(p, (420, 225), (560, 170), 36)
    for i in range(9):                            # las cúpulas alineadas de Itaguy Mirĩ
        x, y = 90 + i * 34, 182 + math.sin(i * .8) * 6
        p.libre(x, y, 12); p.ovalo(np.array([x, y]), p.r.uniform(7, 11), p.r.uniform(6, 9), 0)
    p.libre(470, 80, 40); cruzadas(p, (470, 80), 66)


def panel_4(p):                                   # la entrada de los murciélagos: un jaguar que va para adentro
    for i in range(7):
        x, y = 70 + i * 82, 150 + (-1) ** i * 24 - i * 5
        p.libre(x, y, 36); jaguar(p, (x, y), 62)


def panel_5(p):                                   # gente caminando
    for i in range(6):
        x, y = 80 + i * 92, 120 + (-1) ** i * 30
        p.libre(x, y, 36); humana(p, (x, y), 78, 82 + 5 * (-1) ** i)


def panel_6(p):                                   # el rastro largo de un ñandú, entre series de rayas
    p.ocupado += [(200, 170, 62), (330, 140, 62), (450, 105, 62)]; rastro(p, (130, 195), (540, 80), 44)
    for x, y in ((90, 80), (560, 205)):
        p.libre(x, y, 48); paralelas(p, (x, y), 88)


def panel_7(p):                                   # tres figuras juntas
    for x, y, t in ((210, 145, 170), (325, 130, 215), (440, 148, 160)):
        p.ocupado += [(x, y - 45, 62), (x, y + 40, 60)]; persona(p, (x, y), t)


def panel_8(p):                                   # la entrada del Pombero: hojas de tabaco
    for x, y, l, g in ((150, 90, 170, 20), (320, 160, 210, -10), (500, 95, 170, 14)):
        p.libre(x, y, 74); rama(p, (x, y), l, g, 9)


def panel_9(p):                                   # cúpulas en ronda
    p.libre(320, 135, 112)
    for i in range(14):
        a = i * 2 * math.pi / 14
        p.ovalo(np.array([320 + 98 * math.cos(a), 135 + 92 * math.sin(a)]), p.r.uniform(9, 13), p.r.uniform(8, 12), 0)
    jaguar(p, (320, 140), 96)


def panel_10(p):                                  # ciervos cruzando
    for x, y, g in ((190, 70, 8), (330, 135, 8), (460, 205, 8)):
        p.ocupado += [(x - 40, y - 6, 42), (x + 20, y, 42), (x + 90, y + 8, 42)]; ciervo(p, (x + 20, y), 32, 6, g)
    p.libre(110, 190, 42); cruzadas(p, (110, 190), 74)
    p.libre(540, 70, 42); cruzadas(p, (540, 70), 74)


def panel_11(p):                                  # un jaguar tras el rastro de un ciervo
    for x, y in ((90, 170), (165, 130), (240, 165)):
        p.ocupado.append((x, y, 36)); jaguar(p, (x, y), 60)
    for x in (340, 430, 520):
        p.ocupado.append((x, 145 - (x - 340) * .1, 50))
    ciervo(p, (440, 135), 34, 7, -6)


def panel_12(p):                                  # estrellas y rejas
    for x, y in ((130, 90), (320, 150), (510, 95)):
        p.ocupado.append((x, y, 58)); cruzadas(p, (x, y), 104)
    p.ocupado.append((225, 210, 34)); humana(p, (225, 210), 62, 10)


def main():
    SALE.mkdir(parents=True, exist_ok=True)
    for i, f in enumerate((panel_1, panel_2, panel_3, panel_4, panel_5, panel_6, panel_7, panel_8, panel_9, panel_10, panel_11, panel_12)):
        p = Panel(40 + i)
        f(p)
        llenar(p, len(p.ocupado) + 44)
        m = np.asarray(p.im.filter(ImageFilter.GaussianBlur(F * 0.7)).resize((ANCHO, ALTO), Image.LANCZOS), float)
        grano = Image.fromarray((p.r.random((ALTO // 5, ANCHO // 5)) * 255).astype("uint8")).resize((ANCHO, ALTO), Image.BICUBIC)
        m *= 0.62 + 0.38 * np.asarray(grano, float) / 255          # gastado por el tiempo: unos surcos más hondos que otros
        Image.merge("LA", (Image.new("L", (ANCHO, ALTO), 255), Image.fromarray(m.clip(0, 255).astype("uint8")))).save(SALE / f"{i + 1}.png", optimize=True)


if __name__ == "__main__":
    main()
