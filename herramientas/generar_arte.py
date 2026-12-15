#!/usr/bin/env python3
"""Genera el arte provisorio (SVG) del prototipo de Tové.

Todo lo que genera se puede reemplazar a mano por otro SVG con el mismo
nombre. Ver README.md para las reglas de cada capa.

Uso:  python3 herramientas/generar_arte.py
"""
import math
import os
import random

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ALTO = 1080
LARGO = 8000


def guardar(ruta, ancho, alto, cuerpo):
    ruta = os.path.join(RAIZ, ruta)
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    with open(ruta, "w", encoding="utf-8") as f:
        f.write(
            f'<svg xmlns="http://www.w3.org/2000/svg" width="{ancho}" height="{alto}" '
            f'viewBox="0 0 {ancho} {alto}">\n{cuerpo}\n</svg>\n'
        )
    print("ok", ruta)


def pts(lista):
    return " ".join(f"{x:.0f},{y:.0f}" for x, y in lista)


# ---------------------------------------------------------------- elementos
def tronco(x, base, alto, ancho, color, r, curva=0.0):
    """Tronco levemente curvo con raíces."""
    izq, der = [], []
    pasos = 12
    for i in range(pasos + 1):
        t = i / pasos
        y = base - alto * t
        dx = math.sin(t * math.pi) * curva + r.uniform(-2, 2)
        w = ancho * (1 - 0.35 * t)
        izq.append((x + dx - w / 2, y))
        der.append((x + dx + w / 2, y))
    raices = []
    for lado in (-1, 1):
        rx = x + lado * ancho * 0.5
        raices.append(
            f'<polygon fill="{color}" points="{pts([(rx, base - ancho * 0.9), (rx + lado * ancho * 1.1, base + 4), (rx - lado * ancho * 0.3, base + 4)])}"/>'
        )
    return f'<polygon fill="{color}" points="{pts(izq + der[::-1])}"/>' + "".join(raices)


def copa(x, y, radio, color, r, n=7):
    s = ""
    for _ in range(n):
        cx = x + r.uniform(-radio, radio)
        cy = y + r.uniform(-radio * 0.5, radio * 0.4)
        rr = radio * r.uniform(0.45, 0.8)
        s += f'<ellipse fill="{color}" cx="{cx:.0f}" cy="{cy:.0f}" rx="{rr:.0f}" ry="{rr * 0.7:.0f}"/>'
    return s


def pindo(x, base, alto, color, r):
    """Palmera pindó: tronco fino y hojas largas que caen."""
    s = f'<path d="M{x},{base} Q{x + 18},{base - alto * 0.5} {x + 6},{base - alto}" stroke="{color}" stroke-width="16" fill="none"/>'
    tx, ty = x + 6, base - alto
    for i in range(9):
        ang = -math.pi / 2 + (i - 4) * 0.42 + r.uniform(-0.1, 0.1)
        largo = r.uniform(150, 230)
        ex = tx + math.cos(ang) * largo
        ey = ty + math.sin(ang) * largo * 0.55 + largo * 0.45
        mx = tx + math.cos(ang) * largo * 0.55
        my = ty + math.sin(ang) * largo * 0.6 - 20
        s += f'<path d="M{tx:.0f},{ty:.0f} Q{mx:.0f},{my:.0f} {ex:.0f},{ey:.0f}" stroke="{color}" stroke-width="9" fill="none" stroke-linecap="round"/>'
    return s


def liana(x, y0, y1, color, ancho, r):
    cx = x + r.uniform(-60, 60)
    return f'<path d="M{x},{y0} Q{cx:.0f},{(y0 + y1) / 2:.0f} {x + r.uniform(-30, 30):.0f},{y1}" stroke="{color}" stroke-width="{ancho}" fill="none" stroke-linecap="round"/>'


def pasto(x0, x1, y_de, color, r, alto=(14, 34)):
    s = ""
    x = x0
    while x < x1:
        y = y_de(x)
        h = r.uniform(*alto)
        s += f'<polygon fill="{color}" points="{pts([(x - 5, y + 3), (x + r.uniform(-6, 6), y - h), (x + 5, y + 3)])}"/>'
        x += r.uniform(6, 16)
    return s


# ---------------------------------------------------------------- terreno
# Perfil del suelo del tramo 1: lista de (x, y) del borde superior.
# Los pozos cortan el suelo en varios polígonos con colisión.
def perfil_suelo(x):
    y = 900
    y -= 25 * math.sin(x / 520)
    if 2950 <= x <= 3450:  # raíces elevadas
        y -= 105
    if 3700 <= x <= 4300:  # hondonada
        y += 70 * math.sin((x - 3700) / 600 * math.pi)
    if 6000 <= x <= 7200:  # loma
        y -= 150 * math.sin((x - 6000) / 1200 * math.pi)
    return y


POZOS = [(2200, 2400), (5200, 5430)]


def tramos_de_suelo():
    cortes = [0]
    for a, b in POZOS:
        cortes += [a, b]
    cortes.append(LARGO)
    for i in range(0, len(cortes), 2):
        yield cortes[i], cortes[i + 1]


def poligono_suelo(a, b):
    borde = []
    x = a
    while x < b:
        borde.append((x, perfil_suelo(x)))
        # escalón vertical en las raíces
        if x < 2950 <= x + 20 or x < 3450 <= x + 20:
            borde.append((x + 20, perfil_suelo(x)))
        x += 20
    borde.append((b, perfil_suelo(b)))
    return borde + [(b, ALTO + 40), (a, ALTO + 40)]


# ---------------------------------------------------------------- capas
def capa_fondo_lejano():
    r = random.Random(1)
    ancho = 3500
    s = (
        '<defs><linearGradient id="cielo" x1="0" y1="0" x2="0" y2="1">'
        '<stop offset="0" stop-color="#b8b8b8"/><stop offset="0.55" stop-color="#9c9c9c"/>'
        '<stop offset="1" stop-color="#7a7a7a"/></linearGradient>'
        '<radialGradient id="luz" cx="0.5" cy="0.3" r="0.5">'
        '<stop offset="0" stop-color="#ffffff" stop-opacity="0.35"/>'
        '<stop offset="1" stop-color="#ffffff" stop-opacity="0"/></radialGradient></defs>'
        f'<rect width="{ancho}" height="{ALTO}" fill="url(#cielo)"/>'
    )
    for cx in (600, 1900, 3000):
        s += f'<ellipse cx="{cx}" cy="250" rx="700" ry="450" fill="url(#luz)"/>'
    x = 0
    while x < ancho:
        alto = r.uniform(500, 800)
        s += tronco(x, 960, alto, r.uniform(18, 34), "#8a8a8a", r, r.uniform(-20, 20))
        s += copa(x, 960 - alto, r.uniform(90, 150), "#8f8f8f", r)
        x += r.uniform(110, 220)
    s += f'<rect y="900" width="{ancho}" height="{ALTO - 900}" fill="#7e7e7e"/>'
    return ancho, s


def capa_fondo_medio():
    r = random.Random(2)
    ancho = 5400
    s = ""
    x = 60
    while x < ancho:
        if r.random() < 0.3:
            s += pindo(x, 980, r.uniform(380, 520), "#454545", r)
        else:
            alto = r.uniform(650, 1000)
            s += tronco(x, 990, alto, r.uniform(40, 70), "#3c3c3c", r, r.uniform(-40, 40))
            if r.random() < 0.6:
                s += liana(x + r.uniform(-30, 30), 0, r.uniform(300, 700), "#3c3c3c", 5, r)
        x += r.uniform(200, 380)
    s += pasto(0, ancho, lambda _x: 985, "#3c3c3c", r, (20, 60))
    s += f'<rect y="985" width="{ancho}" height="{ALTO - 985}" fill="#3c3c3c"/>'
    return ancho, s


def capa_carril():
    r = random.Random(3)
    s = "<!-- Polígonos con data-colision=\"1\" son suelo pisable. Coordenadas absolutas, sin transform. -->\n"
    for a, b in tramos_de_suelo():
        s += f'<polygon data-colision="1" fill="#000000" points="{pts(poligono_suelo(a, b))}"/>\n'
    # tronco caído (se salta)
    tronco_caido = [(1380, 900 - 25 * math.sin(1380 / 520) + 4), (1395, 840), (1470, 830),
                    (1560, 838), (1572, 900 - 25 * math.sin(1572 / 520) + 4)]
    s += f'<polygon data-colision="1" fill="#000000" points="{pts(tronco_caido)}"/>\n'
    # pared final (fin del tramo)
    s += f'<polygon data-colision="1" fill="#000000" points="{pts([(7900, 0), (8000, 0), (8000, ALTO), (7900, ALTO)])}"/>\n'
    # decoración sin colisión
    for a, b in tramos_de_suelo():
        s += pasto(a + 5, b - 5, perfil_suelo, "#000000", r)
    for x in range(300, LARGO - 200, 420):
        if any(a - 60 < x < b + 60 for a, b in POZOS):
            continue
        s += liana(x + r.uniform(-80, 80), -10, r.uniform(150, 420), "#000000", 4, r)
    # raíces que cuelgan al borde de los pozos
    for a, b in POZOS:
        for bx in (a, b):
            y = perfil_suelo(bx)
            for _ in range(4):
                dx = r.uniform(-14, 14)
                s += f'<path d="M{bx + dx:.0f},{y + 10:.0f} q{r.uniform(-20, 20):.0f},40 {r.uniform(-10, 10):.0f},{r.uniform(60, 120):.0f}" stroke="#000" stroke-width="3" fill="none"/>'
    return LARGO, s


def capa_primer_plano():
    r = random.Random(4)
    ancho = 10200
    s = ""
    x = 0
    while x < ancho:
        # hojas que cuelgan arriba
        s += copa(x, r.uniform(-40, 30), r.uniform(120, 220), "#000000", r, 9)
        # pasto alto abajo
        s += pasto(x - 150, x + 150, lambda _x: ALTO + 10, "#000000", r, (60, 190))
        if r.random() < 0.18:
            s += tronco(x + 200, ALTO + 40, ALTO + 200, r.uniform(110, 170), "#000000", r, r.uniform(-30, 30))
        x += r.uniform(380, 700)
    return ancho, s


# ---------------------------------------------------------------- siluetas
def siluetas():
    # Urutau posado en un tocón: cabeza grande, cuerpo erguido
    guardar("siluetas/urutau.svg", 160, 300,
            '<rect x="55" y="170" width="50" height="130" fill="#000"/>'
            '<ellipse cx="80" cy="120" rx="34" ry="62" fill="#000"/>'
            '<circle cx="80" cy="58" r="30" fill="#000"/>'
            '<polygon points="96,52 118,58 96,64" fill="#000"/>'
            '<polygon points="66,170 80,215 94,170" fill="#000"/>')
    # Serpiente: cuerpo ondulado
    d = "M0,60 " + " ".join(f"Q{40 + i * 80},{10 if i % 2 == 0 else 110} {80 + i * 80},60" for i in range(6))
    guardar("siluetas/serpiente.svg", 560, 120,
            f'<path d="{d}" stroke="#000" stroke-width="22" fill="none" stroke-linecap="round"/>'
            '<ellipse cx="548" cy="58" rx="22" ry="15" fill="#000"/>')
    # Persona lamentándose: encorvada, manos en la cara
    guardar("siluetas/persona.svg", 200, 420,
            '<ellipse cx="108" cy="70" rx="28" ry="32" fill="#000"/>'
            '<path d="M70,110 Q100,90 135,105 L150,250 Q100,265 55,250 Z" fill="#000"/>'
            '<path d="M80,120 Q60,90 95,72" stroke="#000" stroke-width="16" fill="none" stroke-linecap="round"/>'
            '<path d="M130,120 Q140,90 118,72" stroke="#000" stroke-width="16" fill="none" stroke-linecap="round"/>'
            '<path d="M55,245 L45,420 L90,420 L100,255 Z" fill="#000"/>'
            '<path d="M110,255 L115,420 L160,420 L150,245 Z" fill="#000"/>')
    # Jasy Jatere: pequeño, con bastón dorado (color de acento)
    guardar("siluetas/jasy_jatere.svg", 160, 300,
            '<circle cx="70" cy="60" r="26" fill="#000"/>'
            '<path d="M50,58 Q70,20 92,58 L100,40 L84,30 Z" fill="#000"/>'
            '<path d="M45,90 Q70,80 95,90 L100,200 L40,200 Z" fill="#000"/>'
            '<path d="M48,200 L44,290 L66,290 L68,200 Z M74,200 L78,290 L100,290 L94,200 Z" fill="#000"/>'
            '<path d="M95,105 L118,140" stroke="#000" stroke-width="12" stroke-linecap="round"/>'
            '<line x1="122" y1="40" x2="122" y2="292" stroke="#d4a017" stroke-width="7" stroke-linecap="round"/>'
            '<circle cx="122" cy="40" r="11" fill="#f2c94c"/>')


# ---------------------------------------------------------------- niño
def nino():
    # Cabeza con sombrero pirí. Pivote: base del cuello (22, 40)
    guardar("personajes/nino/cabeza.svg", 48, 46,
            '<rect x="17" y="30" width="10" height="14" fill="#000"/>'
            '<circle cx="23" cy="24" r="14" fill="#000"/>'
            '<ellipse cx="23" cy="14" rx="23" ry="4" fill="#000"/>'
            '<path d="M12,14 Q14,1 23,1 Q32,1 34,14 Z" fill="#000"/>')
    # Torso con camisa holgada. Pivote: cadera (17, 52)
    guardar("personajes/nino/torso.svg", 36, 56,
            '<path d="M8,2 Q18,-1 28,2 L34,52 Q18,56 2,52 Z" fill="#000"/>')
    # Brazo. Pivote: hombro (5, 4)
    guardar("personajes/nino/brazo.svg", 12, 44,
            '<path d="M5,0 L9,2 L8,36 L3,36 L1,2 Z" fill="#000"/><circle cx="5.5" cy="38" r="5" fill="#000"/>')
    # Pierna con short y pie. Pivote: cadera (7, 4)
    guardar("personajes/nino/pierna.svg", 22, 54,
            '<path d="M1,0 L13,0 L13,18 L10,18 L10,48 L4,48 L4,18 L1,18 Z" fill="#000"/>'
            '<path d="M3,46 L19,48 L19,53 L3,53 Z" fill="#000"/>')


def objetos():
    # Vela del velorio: cuerpo negro, llama en color cálido (acento)
    guardar("objetos/vela.svg", 30, 90,
            '<rect x="8" y="28" width="14" height="58" fill="#000"/>'
            '<rect x="4" y="82" width="22" height="8" fill="#000"/>'
            '<path d="M15,4 Q24,18 15,26 Q6,18 15,4 Z" fill="#ffb347"/>'
            '<path d="M15,12 Q19,19 15,24 Q11,19 15,12 Z" fill="#fff3c4"/>')


def icono():
    guardar("icon.svg", 256, 256,
            '<rect width="256" height="256" fill="#8a8a8a"/>'
            '<circle cx="128" cy="96" r="40" fill="#000"/>'
            '<ellipse cx="128" cy="70" rx="72" ry="12" fill="#000"/>'
            '<path d="M92,70 Q96,28 128,28 Q160,28 164,70 Z" fill="#000"/>'
            '<path d="M96,140 Q128,130 160,140 L172,256 L84,256 Z" fill="#000"/>')


if __name__ == "__main__":
    for nombre, fn in (("fondo_lejano", capa_fondo_lejano), ("fondo_medio", capa_fondo_medio),
                       ("carril", capa_carril), ("primer_plano", capa_primer_plano)):
        ancho, cuerpo = fn()
        guardar(f"tramos/tramo_01/{nombre}.svg", ancho, ALTO, cuerpo)
    siluetas()
    nino()
    objetos()
    icono()
