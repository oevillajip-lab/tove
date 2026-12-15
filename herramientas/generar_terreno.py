#!/usr/bin/env python3
"""Genera escenas/mundo_01/terreno.svg: la forma del suelo con sus colisiones.

El perfil es una lista de puntos (x, y) del borde de arriba del suelo.
None marca un pozo (corte en el suelo). Cambiar el perfil y volver a correr.
"""
import os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LARGO, FONDO = 8000, 1500

PERFIL = [
    (0, 880), (500, 880),                      # 1. huida: arranca arriba
    (1300, 975), (1650, 975), (2050, 950), (2100, 950),   # bajada
    None,                                      # pozo
    (2300, 960), (2560, 960),
    (2600, 1005), (3600, 1005),                # 2. caída y silencio: escalón abajo
    (4100, 945), (4450, 945),                  # 3. claro: subida suave
    (4452, 700), (5000, 700),                  # pared para trepar (245 px)
    (5002, 905), (5400, 905), (6200, 905),     # bajada por el borde (205 px)
    (6750, 965), (7350, 965),                  # 4. mata alta (sigilo)
    (7800, 890), (8000, 880),                  # 5. hacia la tarde
]
OBSTACULOS = [  # polígonos extra con colisión: tronco caído
    [(1730, 979), (1745, 945), (1810, 938), (1880, 944), (1895, 979)],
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
cuerpo.append(f'<polygon data-colision="1" data-pasto="0" fill="#000" points="{poly([(7950, 0), (8100, 0), (8100, FONDO), (7950, FONDO)])}"/>')

ruta = os.path.join(RAIZ, "escenas/mundo_01/terreno.svg")
with open(ruta, "w", encoding="utf-8") as f:
    f.write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{LARGO}" height="{FONDO}" viewBox="0 0 {LARGO} {FONDO}">\n'
            '<!-- Polígonos con data-colision="1": suelo pisable. data-pasto="0": sin borde de pasto. Coordenadas absolutas. -->\n'
            + "\n".join(cuerpo) + "\n</svg>\n")
print("ok", ruta)
