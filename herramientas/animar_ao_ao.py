#!/usr/bin/env python3
"""Movimientos del Ao Ao: jabalí enorme con cuernos de carnero (pip install bpy numpy pillow).

El modelo y sus pesos salen de fuentes/3d/ao_ao/ao_ao_tripo.fbx (sin animaciones); los movimientos se arman acá: el lomo,
el cuello y las patas se doblan de costado, y cada pata alcanza el punto donde pisa. anim.json trae "avance" (px del dibujo
que recorre por vuelta, así no patina) y "golpe" (el cuadro en que pega o pisa fuerte).

    python3 herramientas/animar_ao_ao.py [animación ...] [--destino=carpeta]
"""
import json, math, sys, tempfile
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

import mandibula

RAIZ = Path(__file__).resolve().parent.parent
K = 420                 # px del dibujo por unidad del modelo (mide 1 de largo)
FINO = 3
ALTO = 232.0            # px que mide en el juego, con los cuernos
ESCALA = round(ALTO / (0.63 * K), 4)
LIENZO = (1.0, 1.15)
TAU = 2 * math.pi
CACHE = Path(tempfile.gettempdir()) / "ao_ao_malla.npz"

LOMO = ["tripo::1_Left_Limb_0", "tripo::Spine_0", "tripo::Spine_1", "tripo::Spine_2", "tripo::Head_0"]
CUELLO = ["tripo::Head_1", "tripo::Head_2", "tripo::Head_3", "tripo::Head_4", "tripo::Head_5"]
MANDIBULA = "bone_29"      # vino con toda la cara: acá se le deja solo la mandíbula
# de costado: bisagra, comisura, hueco entre el colmillo y el hocico, mentón
BOCA = np.array([[.353, .386], [.381, .379], [.440, .347], [.4217, .297]])
CIERRA = 16.0              # grados: vino con la boca abierta. "boca" se cuenta desde cerrada; 38, abierta del todo
COLA = ["bone_30", "bone_31"]
# cada pata: (huesos, cuántos de arriba quedan fijos al cuerpo, hacia dónde dobla)
PATAS = {
    "A-": (["bone_14", "bone_15", "bone_16", "bone_17", "bone_18"], 1, 1),
    "A+": (["bone_19", "bone_20", "bone_21", "bone_22", "bone_23"], 1, 1),
    "T-": (["tripo::0_Right_Limb_0", "tripo::0_Right_Limb_1", "tripo::0_Right_Limb_2", "tripo::0_Right_Limb_3"], 0, -1),
    "T+": (["bone_5", "tripo::0_Left_Limb_0", "tripo::0_Left_Limb_1", "tripo::0_Left_Limb_2"], 0, -1),
}
PISA = {"A-": 0.10, "A+": 0.165, "T-": -0.35, "T+": -0.275}     # x donde apoya cada una, parado


def leer_malla():
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=str(RAIZ / "fuentes/3d/ao_ao/ao_ao_tripo.fbx"))
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    me = next(o for o in bpy.data.objects if o.type == "MESH")
    nombres = [b.name for b in arm.data.bones]
    cabeza = np.array([arm.matrix_world @ b.head_local for b in arm.data.bones])
    punta = np.array([arm.matrix_world @ b.tail_local for b in arm.data.bones])
    v = np.array([me.matrix_world @ p.co for p in me.data.vertices])
    w = np.zeros((len(v), len(nombres)))
    grupo = {g.index: nombres.index(g.name) for g in me.vertex_groups}
    for p in me.data.vertices:
        for g in p.groups:
            w[p.index, grupo[g.group]] = g.weight
    w /= np.maximum(w.sum(1, keepdims=True), 1e-9)
    me.data.calc_loop_triangles()
    caras = np.array([t.vertices[:] for t in me.data.loop_triangles])
    np.savez(CACHE, nombres=nombres, cabeza=cabeza, punta=punta, v=v, w=w, caras=caras)


def suave(x):
    x = min(1.0, max(0.0, x))
    return x * x * (3 - 2 * x)


def tramo(t, a, b):
    return suave((t - a) / (b - a))


def claves(t, puntos):
    """Valor entre claves [(t, valor), ...], suave."""
    for (a, va), (b, vb) in zip(puntos, puntos[1:]):
        if t <= b:
            return va + (vb - va) * suave((t - a) / (b - a)) if t > a else va
    return puntos[-1][1]


def rot(g):
    a = math.radians(g)
    return np.array([[math.cos(a), -math.sin(a)], [math.sin(a), math.cos(a)]])


def ang(v):
    return math.degrees(math.atan2(v[1], v[0]))


def parado():
    """x, z: del cuerpo. inclina: cabecea entero. curva: arquea el lomo. cuello, cabeza, boca, cola: grados.
    patas: (dx, alto, inclinación de la pezuña) desde donde apoya parado. yaw: gira de verdad, en 3D."""
    return {"x": 0.0, "z": 0.0, "inclina": 0.0, "curva": 0.0, "cuello": 0.0, "cabeza": 0.0, "boca": 0.0, "cola": 0.0,
            "yaw": 0.0, "patas": {n: (0.0, 0.0, 0.0) for n in PATAS}}


class Malla:
    def __init__(self):
        if not CACHE.exists():
            leer_malla()
        d = np.load(CACHE)
        self.i = {n: k for k, n in enumerate(d["nombres"])}
        self.h, self.p = d["cabeza"][:, [0, 2]], d["punta"][:, [0, 2]]
        self.v, self.w, self.caras = d["v"], d["w"], d["caras"]
        m, craneo = self.i[MANDIBULA], self.i[CUELLO[3]]
        cara = self.w[:, m] + self.w[:, craneo] + self.w[:, self.i[CUELLO[4]]]
        q = mandibula.peso(self.v, self.caras, cara > 0.5, *BOCA) * self.w[:, m]
        self.w[:, craneo] += self.w[:, m] - q
        self.w[:, m], self.h[m] = q, BOCA[0]

    def posar(self, s):
        n = len(self.i)
        g, o = np.zeros(n), np.zeros((n, 2))            # giro y lugar nuevo de cada hueso
        c = np.array([s["x"], s["z"]])
        o[:] = self.h + c
        ix = [self.i[b] for b in LOMO]
        giros = [s["inclina"] + s["curva"] * k for k in (1.0, 0.6, 0.0, -0.6, -1.0)]
        for k, b in enumerate(ix):
            g[b] = giros[k]
        medio = ix[2]
        o[medio] = self.h[medio] + c
        for a, b in ((ix[2], ix[3]), (ix[3], ix[4])):
            o[b] = o[a] + rot(g[a]) @ (self.h[b] - self.h[a])
        for a, b in ((ix[2], ix[1]), (ix[1], ix[0])):
            o[b] = o[a] + rot(g[b]) @ (self.h[b] - self.h[a])
        raiz = self.i["tripo::Root"]
        g[raiz], o[raiz] = s["inclina"], o[medio] + rot(s["inclina"]) @ (self.h[raiz] - self.h[medio])
        antes = ix[4]
        for k, nombre in enumerate(CUELLO):
            b = self.i[nombre]
            g[b] = giros[4] + s["cuello"] * min(1.0, (k + 1) / 3) + (s["cabeza"] if k >= 3 else 0.0)
            o[b] = o[antes] + rot(g[antes]) @ (self.h[b] - self.h[antes])
            antes = b
        m, craneo = self.i[MANDIBULA], self.i[CUELLO[3]]
        g[m], o[m] = g[craneo] - s["boca"] + CIERRA, o[craneo] + rot(g[craneo]) @ (self.h[m] - self.h[craneo])
        antes = ix[0]
        for k, nombre in enumerate(COLA):
            b = self.i[nombre]
            g[b] = giros[0] - s["cola"] * (k + 1)
            o[b] = o[antes] + rot(g[antes]) @ (self.h[b] - self.h[antes])
            antes = b
        for nombre, (huesos, fijos, dobla) in PATAS.items():
            self._pata(s, nombre, [self.i[b] for b in huesos], fijos, dobla, g, o, ix[4] if fijos else ix[0])
        xz = np.zeros((len(self.v), 2))
        q = self.v[:, [0, 2]]
        for b in range(n):
            usa = self.w[:, b] > 0
            xz[usa] += self.w[usa, b:b + 1] * ((q[usa] - self.h[b]) @ rot(g[b]).T + o[b])
        a = math.radians(s["yaw"])
        return np.stack([xz[:, 0] * math.cos(a) - self.v[:, 1] * math.sin(a), xz[:, 1]], 1)

    def _pata(self, s, nombre, b, fijos, dobla, g, o, cuerpo):
        dx, alto, inclina = s["patas"][nombre]
        pie = b[-1]                                      # la pezuña: rígida, apoya en z = 0
        punta = np.array([self.p[pie][0], 0.0])
        base = [b[-2], b[-1]] if fijos else [b[-1]]      # menudillo y pezuña van juntos
        # la pezuña del dibujo original puede estar inclinada: se la endereza primero
        propia = ang(self.p[pie] - self.h[base[0]]) + 90.0
        gira = -propia * 0.8 + inclina
        apoyo = np.array([PISA[nombre] + dx, alto])
        tobillo = apoyo + rot(gira) @ (self.h[base[0]] - punta)
        for k in base:
            g[k] = gira
            o[k] = tobillo + rot(gira) @ (self.h[k] - self.h[base[0]])
        o[b[0]] = o[cuerpo] + rot(g[cuerpo]) @ (self.h[b[0]] - self.h[cuerpo])
        if fijos:                                        # el brazo acompaña un poco a la pata
            g[b[0]] = g[cuerpo] + max(-32.0, min(32.0, dx * 95.0 + alto * 120.0))
            o[b[1]] = o[b[0]] + rot(g[b[0]]) @ (self.h[b[1]] - self.h[b[0]])
            a, m = b[1], b[2]
        else:
            a, m = b[0], b[1]
            if len(b) == 4:                              # la caña de atrás: entre el corvejón y la pezuña
                cana = b[2]
                propio = ang(self.h[pie] - self.h[cana])
                quiere = -90.0 + max(-55.0, min(20.0, inclina * 0.9 + dx * 40.0 - alto * 190.0))
                g[cana] = quiere - propio
                o[cana] = tobillo - rot(g[cana]) @ (self.h[pie] - self.h[cana])
                base = [cana]
                tobillo = o[cana]
        l1 = np.linalg.norm(self.h[m] - self.h[a])
        l2 = np.linalg.norm(self.h[base[0]] - self.h[m])
        d = tobillo - o[a]
        largo = min(np.linalg.norm(d), (l1 + l2) * 0.999)
        cosa = max(-1.0, min(1.0, (l1 * l1 + largo * largo - l2 * l2) / (2 * l1 * largo)))
        ga = ang(d) + dobla * -math.degrees(math.acos(cosa))
        g[a] = ga - ang(self.h[m] - self.h[a])
        o[m] = o[a] + rot(ga) @ np.array([l1, 0.0])
        g[m] = ang(tobillo - o[m]) - ang(self.h[base[0]] - self.h[m])


def paso(p, largo, apoyo, alza):
    """La pata en la fase p: apoyada va para atrás con el suelo; en el aire se recoge y vuelve adelante."""
    p %= 1.0
    if p <= apoyo:
        u = p / apoyo
        return (largo * (0.5 - u), 0.02 * suave((u - 0.8) / 0.2), -26.0 * suave((u - 0.65) / 0.35))
    u = (p - apoyo) / (1 - apoyo)
    return (largo * (suave(u) - 0.5), 0.02 * (1 - u) + alza * math.sin(math.pi * u) ** 1.2,
            -26.0 * (1 - suave(u * 2.5)) - 48.0 * math.sin(math.pi * u) * (1 - u * 0.8))


def correr(t):
    """Galope pesado: atrás, atrás, adelante, adelante, y un instante en el aire."""
    s = parado()
    for n, f in {"T-": 0.0, "T+": 0.13, "A-": 0.42, "A+": 0.56}.items():
        dx, z, i = paso(t - f, 0.33, 0.36, 0.13 if n[0] == "A" else 0.10)
        s["patas"][n] = (dx + (0.03 if n[0] == "A" else 0.05), z, i)
    c = math.cos(TAU * (t - 0.08))
    s["curva"] = -9.0 * c                                 # junta y estira el lomo
    s["inclina"] = 6.0 * math.sin(TAU * (t + 0.02))
    s["z"] = -0.015 + 0.028 * math.cos(TAU * (t - 0.98))
    s["cuello"] = -16.0 - 8.0 * math.sin(TAU * (t - 0.1))
    s["cabeza"] = -6.0 + 5.0 * math.sin(TAU * (t - 0.25))
    s["boca"] = 15.0 + 12.0 * math.sin(TAU * (t - 0.2))      # jadea con cada galope
    s["cola"] = -28.0 + 14.0 * math.sin(TAU * (t - 0.3))
    return s


PASO = 0.30                                              # lo que pisa cada pata caminando


def caminar(t):
    s = parado()
    for n, f in {"T-": 0.0, "A-": 0.25, "T+": 0.5, "A+": 0.75}.items():
        dx, z, i = paso(t - f, PASO, 0.64, 0.085)
        s["patas"][n] = (dx + (0.0 if n[0] == "A" else 0.03), z, i)
    s["z"] = -0.008 + 0.007 * math.cos(2 * TAU * t)
    s["inclina"] = 1.6 * math.sin(2 * TAU * (t + 0.1))
    s["cuello"] = -9.0 + 4.0 * math.sin(2 * TAU * (t - 0.1))
    s["cabeza"] = 2.5 * math.sin(2 * TAU * (t - 0.2))
    s["cola"] = 12.0 * math.sin(TAU * t)
    s["boca"] = 8.0 + 6.0 * math.sin(2 * TAU * t)
    return s


def quieto(t):
    s = parado()
    r = 0.5 - 0.5 * math.cos(TAU * t)
    s["z"] = -0.004 * r
    s["curva"] = -1.4 * r
    s["cuello"] = -6.0 + 3.5 * math.sin(TAU * t)
    s["cabeza"] = 3.0 * math.sin(TAU * t - 1.0)
    s["cola"] = 16.0 * math.sin(2 * TAU * t)
    s["boca"] = 3.0 + 8.0 * r
    return s


def escarbar(t):
    """Gesto de toro: baja la cabeza, patea la tierra para atrás tres veces, la sacude y resopla."""
    s = parado()
    baja = tramo(t, 0, 0.14) * (1 - tramo(t, 0.9, 1))
    s["cuello"] = -6.0 - 21.0 * baja
    s["cabeza"] = -7.0 * baja
    s["inclina"] = -5.0 * baja
    s["z"] = -0.02 * baja
    s["x"] = -0.025 * baja
    u = (t - 0.14) / 0.56
    if 0 < u < 1:
        k = (u * 3) % 1.0
        x = claves(k, [(0, 0.0), (0.34, 0.13), (0.45, 0.14), (0.72, -0.15), (1.0, 0.0)])
        z = claves(k, [(0, 0.0), (0.26, 0.11), (0.45, 0.012), (0.66, 0.0), (0.82, 0.06), (1.0, 0.0)])
        s["patas"]["A+"] = (x, z, -30.0 * math.sin(math.pi * k))
        s["z"] -= 0.008 * math.sin(math.pi * k)
    m = tramo(t, 0.68, 0.74) * (1 - tramo(t, 0.88, 0.94))
    s["cuello"] += 15.0 * m * math.sin(TAU * 3.2 * t)
    s["cabeza"] += 22.0 * m * math.sin(TAU * 3.2 * t - 0.9)
    s["boca"] = 8.0 * baja + 28.0 * m                      # ruge sacudiendo la cabeza
    s["cola"] = 30.0 * math.sin(TAU * 4 * t) * math.sin(math.pi * t)
    return s


def embestir(t):
    """Retrocede cargando el peso, se lanza con los cuernos y pega (cuadro "golpe"); rebota y se repone."""
    s = parado()
    s["x"] = claves(t, [(0, 0), (0.34, -0.17), (0.40, -0.17), (0.56, 0.20), (0.66, 0.13), (1, 0)])
    s["z"] = claves(t, [(0, 0), (0.34, -0.055), (0.56, 0.0), (0.64, -0.03), (1, 0)])
    s["cuello"] = claves(t, [(0, -6), (0.3, -31), (0.52, -33), (0.60, -18), (0.75, -28), (1, -6)])
    s["cabeza"] = claves(t, [(0, 0), (0.3, -17), (0.54, -22), (0.62, -8), (1, 0)])
    s["inclina"] = claves(t, [(0, 0), (0.34, 5), (0.5, -8), (0.58, -3), (1, 0)])
    s["curva"] = claves(t, [(0, 0), (0.34, 7), (0.54, -8), (0.62, 6), (1, 0)])
    s["boca"] = claves(t, [(0, 3), (0.3, 12), (0.50, 38), (0.57, 0), (0.68, 0), (0.80, 18), (1, 3)])      # se lanza abierta y muerde
    s["cola"] = claves(t, [(0, 0), (0.5, -40), (1, 0)])
    for n, atras in {"A-": 0.0, "A+": 0.05, "T-": 0.03, "T+": 0.08}.items():
        dx = claves(t, [(0, 0), (0.12 + atras, 0), (0.30 + atras, -0.12), (0.44, -0.12), (0.55, 0.13), (0.72 + atras, 0.13), (0.88 + atras, 0), (1, 0)])
        z = 0.05 * math.sin(math.pi * tramo(t, 0.12 + atras, 0.30 + atras)) + (0.08 if n[0] == "A" else 0.03) * math.sin(math.pi * tramo(t, 0.44, 0.55)) \
            + 0.04 * math.sin(math.pi * tramo(t, 0.72 + atras, 0.88 + atras))
        s["patas"][n] = (dx, z, -140.0 * z)
    return s


def saltar(t):
    s = parado()
    aire = tramo(t, 0.16, 0.34) * (1 - tramo(t, 0.72, 0.9))
    s["inclina"] = claves(t, [(0, 0), (0.18, 17), (0.45, 9), (0.75, -16), (0.9, -7), (1, 0)])
    s["curva"] = claves(t, [(0, -8), (0.25, 9), (0.55, -9), (0.85, -4), (1, -8)])
    s["cuello"] = claves(t, [(0, -14), (0.3, -8), (0.7, 6), (1, -14)])
    s["cola"] = -36.0 * aire
    s["boca"] = 32.0 * aire
    for n, d in {"A-": 0.0, "A+": 0.05}.items():
        s["patas"][n] = (claves(t, [(0, 0), (0.25 + d, 0.07), (0.5, 0.10), (0.78, 0.22), (1, 0.02)]), claves(t, [(0, 0), (0.28 + d, 0.20), (0.55, 0.17), (0.82, 0.02), (1, 0)]),
                         claves(t, [(0, 0), (0.3, -75), (0.6, -45), (0.82, 5), (1, 0)]))
    for n, d in {"T-": 0.0, "T+": 0.05}.items():
        s["patas"][n] = (claves(t, [(0, 0), (0.25 + d, -0.16), (0.5, -0.17), (0.8, 0.02), (1, 0.05)]), claves(t, [(0, 0), (0.2, 0.0), (0.42 + d, 0.10), (0.7, 0.16), (1, 0)]),
                         claves(t, [(0, 0), (0.3, -50), (0.6, -40), (1, 0)]))
    return s


def mirar_arriba(t):
    """Al pie del pindó: levanta el hocico, huele el aire y mira al niño."""
    s = parado()
    r = 0.5 - 0.5 * math.cos(TAU * t)
    s["inclina"] = 4.0 + 1.0 * r
    s["cuello"] = 24.0 + 5.0 * math.sin(TAU * t)
    s["cabeza"] = 20.0 + 5.0 * math.sin(2 * TAU * t)
    s["boca"] = 4.0 + 32.0 * max(0.0, math.sin(2 * TAU * t)) ** 1.5      # le gruñe dos veces
    s["cola"] = 18.0 * math.sin(2 * TAU * t)
    return s


def oler(t):
    """El hocico al ras del suelo, de acá para allá."""
    s = parado()
    s["inclina"] = -6.0
    s["z"] = -0.03
    s["cuello"] = -44.0 + 5.0 * math.sin(TAU * t)
    s["cabeza"] = -8.0 + 6.0 * math.sin(3 * TAU * t)
    s["cola"] = 14.0 * math.sin(2 * TAU * t)
    return s


def girar(t):
    """Media vuelta de verdad, a pasitos: termina mirando para el otro lado."""
    s = parado()
    s["yaw"] = 180.0 * suave(t)
    for k, n in enumerate(("A-", "T+", "A+", "T-")):
        z = 0.055 * math.sin(math.pi * ((t * 3 - k * 0.25) % 1.0)) * math.sin(math.pi * t)
        s["patas"][n] = (0.0, z, -200.0 * z)
    s["cuello"] = -6.0 - 12.0 * math.sin(math.pi * t)
    s["z"] = -0.01 * math.sin(math.pi * t)
    return s


def encabritarse(t):
    """Impaciente: se levanta de manos, patalea en el aire, cae zapateando y sacude la cabeza."""
    s = parado()
    alza = claves(t, [(0, 0), (0.10, -0.25), (0.30, 1), (0.46, 0.92), (0.56, 0), (1, 0)])
    s["inclina"] = 27.0 * alza
    s["z"] = 0.10 * max(0.0, alza) - 0.03 * math.sin(math.pi * tramo(t, 0.54, 0.7))
    s["x"] = -0.05 * alza
    s["curva"] = -5.0 * alza
    s["cuello"] = -8.0 + 14.0 * alza
    s["boca"] = 38.0 * max(0.0, alza)
    s["cola"] = 34.0 * math.sin(TAU * 3 * t)
    for n, f in {"A-": 0.0, "A+": 0.5}.items():
        k = max(0.0, alza)
        s["patas"][n] = (0.05 * k + 0.07 * k * math.sin(TAU * (t * 6 + f)), 0.36 * k + 0.05 * k * math.cos(TAU * (t * 6 + f)), -70.0 * k)
    for n in ("T-", "T+"):
        s["patas"][n] = (0.07 * max(0.0, alza), 0.0, 0.0)
    m = tramo(t, 0.6, 0.68) * (1 - tramo(t, 0.88, 1))
    s["cuello"] += -10.0 * m + 14.0 * m * math.sin(TAU * 4 * t)
    s["cabeza"] = 22.0 * m * math.sin(TAU * 4 * t - 0.9)
    return s


def devorar(t):
    """Encima de lo que cazó: la cabeza abajo, muerde y tironea para atrás."""
    s = parado()
    tira = max(0.0, math.sin(TAU * t)) ** 0.7
    s["inclina"] = -9.0 + 5.0 * tira
    s["x"] = -0.06 * tira
    s["z"] = -0.045
    s["cuello"] = -40.0 + 15.0 * tira
    s["cabeza"] = -12.0 + 9.0 * math.sin(3 * TAU * t)
    s["boca"] = 32.0 * (1 - tira)
    s["curva"] = 5.0 * tira
    s["cola"] = 26.0 * math.sin(2 * TAU * t)
    return s


# nombre: (función, cuadros, fps, bucle, avance en unidades, cuadro del golpe)
ANIMS = {
    "quieto": (quieto, 20, 10, True, 0, None),
    "caminar": (caminar, 20, 20, True, PASO / 0.64, None),
    "correr": (correr, 16, 26, True, 0.33 / 0.36, None),
    "escarbar": (escarbar, 44, 20, False, 0, None),
    "embestir": (embestir, 26, 22, False, 0, 14),
    "saltar": (saltar, 16, 20, False, 0, None),
    "mirar_arriba": (mirar_arriba, 24, 10, True, 0, None),
    "oler": (oler, 24, 14, True, 0, None),
    "encabritarse": (encabritarse, 34, 20, False, 0, None),
    "devorar": (devorar, 20, 16, True, 0, None),
    "girar": (girar, 16, 20, False, 0, None),
}
_malla = None


def cuadro(a):
    global _malla
    nombre, i = a
    if _malla is None:
        _malla = Malla()
    f, n, _, bucle, _, _ = ANIMS[nombre]
    v = _malla.posar(f(i / (n if bucle else n - 1)))
    e = K * FINO
    xy = np.stack([(LIENZO[0] + v[:, 0]) * e, (LIENZO[1] - v[:, 1]) * e], 1)
    im = Image.new("L", (int(2 * LIENZO[0] * e), int((LIENZO[1] + 0.12) * e)), 0)
    d = ImageDraw.Draw(im)
    for t in _malla.caras:
        d.polygon([tuple(xy[k]) for k in t], fill=255, outline=255)
    return im.resize((im.width // FINO, im.height // FINO), Image.LANCZOS)


def main():
    destino = RAIZ / "mitos/ao_ao"
    for a in sys.argv[1:]:
        if a.startswith("--destino="):
            destino = Path(a.split("=", 1)[1])
    leer_malla()
    with ProcessPoolExecutor() as ex:
        for nombre in [a for a in sys.argv[1:] if not a.startswith("--")] or list(ANIMS):
            _, n, fps, bucle, largo, golpe = ANIMS[nombre]
            ims = list(ex.map(cuadro, [(nombre, i) for i in range(n)]))
            cajas = np.array([m.getbbox() for m in ims])
            x0, y0, x1, y1 = cajas[:, 0].min() - 3, cajas[:, 1].min() - 3, cajas[:, 2].max() + 3, cajas[:, 3].max() + 3
            d = destino / nombre
            d.mkdir(parents=True, exist_ok=True)
            for viejo in d.glob("*.png*"):
                viejo.unlink()
            for i, m in enumerate(ims):
                m = m.crop((x0, y0, x1, y1))
                Image.merge("LA", (Image.new("L", m.size, 0), m)).save(d / f"{i:02d}.png", optimize=True)
            datos = {"fps": fps, "bucle": bucle, "ancla": [int(LIENZO[0] * K - x0), int(LIENZO[1] * K - y0)], "escala": ESCALA}
            if largo:
                datos["avance"] = round(largo * K, 1)
            if golpe:
                datos["golpe"] = golpe
            (d / "anim.json").write_text(json.dumps(datos, indent="\t") + "\n")
            print(nombre, n, "cuadros de", x1 - x0, "x", y1 - y0)


if __name__ == "__main__":
    main()
