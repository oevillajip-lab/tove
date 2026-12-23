"""Le agrega mandíbula a un modelo que vino con la boca abierta y sin hueso ahí (Teju Jagua, Mbói Tu'ĩ, Moñái).

Se marca a ojo, vista de costado (x, z): la bisagra, la comisura y un punto del hueco entre los dientes de adelante.
Delante de la comisura cada punto es de arriba o de abajo según a qué punta (hocico o mentón) se llega antes caminando
por la piel: así ningún diente se estira. Detrás, la piel se va estirando de a poco hacia la bisagra y la garganta.
"""
import heapq

import numpy as np


def suave(a, b, x):
    x = np.clip((x - a) / (b - a), 0, 1)
    return x * x * (3 - 2 * x)


def _caminando(v, caras, desde):
    """Distancia por la piel desde un punto; lo que está suelto toma la del punto más cercano."""
    _, uno = np.unique(np.round(v, 5), axis=0, return_inverse=True)
    uno = uno.ravel()
    vecinos = {}
    for a, b in np.concatenate([caras[:, [0, 1]], caras[:, [1, 2]], caras[:, [2, 0]]]):
        largo = float(np.linalg.norm(v[a] - v[b]))
        vecinos.setdefault(uno[a], []).append((uno[b], largo))
        vecinos.setdefault(uno[b], []).append((uno[a], largo))
    lejos = np.full(uno.max() + 1, np.inf)
    lejos[uno[desde]] = 0.0
    cola = [(0.0, int(uno[desde]))]
    while cola:
        d, a = heapq.heappop(cola)
        if d > lejos[a]:
            continue
        for b, largo in vecinos.get(a, []):
            if d + largo < lejos[b]:
                lejos[b] = d + largo
                heapq.heappush(cola, (d + largo, int(b)))
    return lejos[uno]


def peso(v, caras, de_la_cabeza, bisagra, comisura, frente, menton=None):
    """Cuánto le pertenece cada punto a la mandíbula (0 a 1). de_la_cabeza: qué puntos mirar; menton: su punta, si no es lo más
    saliente de abajo (el pico curvo de un loro baja más que ella)."""
    todos = np.nonzero(de_la_cabeza)[0]
    nuevo = np.full(len(v), -1)
    nuevo[todos] = np.arange(len(todos))
    caras = nuevo[caras[de_la_cabeza[caras].all(1)]]
    p = v[todos]
    xz = p[:, [0, 2]]
    h, c, f = (np.asarray(q, float) for q in (bisagra, comisura, frente))
    lado = np.sign(f[0] - h[0])                          # hacia dónde mira
    u = (f - c) / np.linalg.norm(f - c)
    abajo = np.array([u[1], -u[0]]) * lado               # perpendicular a la línea de la boca, hacia abajo
    e = xz - c
    bajo, adelante = e @ abajo, e @ u
    largo = np.linalg.norm(f - h)
    arriba_si, abajo_si = bajo < -0.12 * largo, bajo > 0.12 * largo
    hocico, abajo_de_todo = (int(np.where(q, adelante, -np.inf).argmax()) for q in (arriba_si, abajo_si))
    punta = abajo_de_todo if menton is None else int(np.linalg.norm(xz - menton, axis=1).argmin())
    d_arriba, d_abajo = _caminando(p, caras, hocico), _caminando(p, caras, punta)
    for i in np.nonzero(np.isinf(d_arriba) | np.isinf(d_abajo))[0]:      # dientes sueltos
        j = np.where(np.isfinite(d_arriba) & np.isfinite(d_abajo), np.linalg.norm(p - p[i], axis=1), np.inf).argmin()
        d_arriba[i], d_abajo[i] = d_arriba[j], d_abajo[j]
    corte = (d_abajo < d_arriba) * 1.0
    blando = suave(-0.12 * largo, 0.12 * largo, bajo)
    k = blando + (corte - blando) * suave(0.0, 0.10 * largo, adelante)
    r = xz - h
    k = k * suave(0.0, np.linalg.norm(c - h) * 0.9, np.linalg.norm(r, axis=1))
    angulo = np.degrees(np.arctan2(u[1], u[0] * lado) - np.arctan2(r[:, 1], r[:, 0] * lado))   # bajo la línea de la boca
    angulo = (angulo + 180) % 360 - 180
    todo = np.zeros(len(v))
    todo[todos] = k * (1 - suave(32.0, 78.0, np.abs(angulo)))
    return todo
