"""La malla del Teju Jagua con esqueleto propio: lomo, cola, siete cuellos y cuatro patas que alcanzan el suelo.

Mira hacia -x, el suelo está en z = 0 y mide ~1 de largo. Lo usa animar_teju_jagua.py.
"""
import heapq
import math
from pathlib import Path

import numpy as np

import mandibula

FBX = Path(__file__).resolve().parent.parent / "fuentes/3d/teju_jagua/teju_jagua_rig_tripo.fbx"
LIENZO = (0.68, 0.68)      # del borde al centro del cuerpo, y del borde de arriba al suelo
CADERA = np.array([0.06, 0.0, 0.15])
PECHO = np.array([-0.17, 0.0, 0.18])
COLA = np.array([[0.13, 0, 0.14], [0.21, -0.01, 0.106], [0.29, -0.03, 0.065], [0.36, -0.056, 0.048], [0.43, -0.10, 0.04]])
# (base, medio, nuca, hocico) de cada cuello
CUELLOS = np.array([
    [[-0.20, 0.02, 0.22], [-0.27, 0.02, 0.26], [-0.36, 0.02, 0.26], [-0.47, 0.02, 0.21]],
    [[-0.20, 0.05, 0.27], [-0.28, 0.09, 0.30], [-0.36, 0.12, 0.34], [-0.48, 0.16, 0.33]],
    [[-0.19, 0.05, 0.29], [-0.25, 0.09, 0.34], [-0.31, 0.12, 0.41], [-0.42, 0.14, 0.47]],
    [[-0.20, -0.03, 0.27], [-0.27, -0.05, 0.31], [-0.33, -0.08, 0.35], [-0.44, -0.12, 0.36]],
    [[-0.19, 0.02, 0.30], [-0.23, 0.03, 0.37], [-0.24, 0.04, 0.46], [-0.33, 0.04, 0.53]],
    [[-0.18, -0.02, 0.29], [-0.21, -0.02, 0.35], [-0.20, -0.04, 0.44], [-0.12, -0.09, 0.50]],
    [[-0.18, -0.04, 0.27], [-0.20, -0.07, 0.31], [-0.19, -0.11, 0.35], [-0.12, -0.17, 0.35]]])
# (bisagra, comisura, hueco entre los dientes) de cada boca, de costado
BOCAS = np.array([
    [[-0.4201, 0.2145], [-0.4354, 0.2018], [-0.4566, 0.1853]],
    [[-0.4235, 0.3253], [-0.4466, 0.3149], [-0.4658, 0.3033]],
    [[-0.3684, 0.4498], [-0.3915, 0.4436], [-0.4165, 0.4367]],
    [[-0.3803, 0.3429], [-0.4026, 0.3359], [-0.4207, 0.3198]],
    [[-0.2723, 0.5043], [-0.2946, 0.4978], [-0.3262, 0.4924]],
    [[-0.1807, 0.4619], [-0.1588, 0.4561], [-0.1250, 0.4515]],
    [[-0.1836, 0.3358], [-0.1632, 0.3269], [-0.1316, 0.3188]]])
CIERRA, ABRE = 17.0, 20.0      # grados: vino modelado con la boca abierta; cerrada las junta y rugiendo abre más
# (arriba, codo o rodilla, tobillo)
PATAS = {
    "F+": np.array([[-0.205, 0.105, 0.165], [-0.198, 0.128, 0.110], [-0.236, 0.124, 0.052]]),
    "F-": np.array([[-0.190, -0.070, 0.163], [-0.165, -0.082, 0.110], [-0.195, -0.086, 0.052]]),
    "H+": np.array([[0.063, 0.079, 0.145], [0.044, 0.101, 0.091], [0.078, 0.109, 0.046]]),
    "H-": np.array([[0.056, -0.048, 0.145], [0.044, -0.067, 0.087], [0.081, -0.071, 0.046]])}


def suave(a, b, x):
    x = np.clip((x - a) / (b - a), 0, 1)
    return x * x * (3 - 2 * x)


def rot(eje, grados):
    a = math.radians(grados)
    c, s = math.cos(a), math.sin(a)
    m = np.eye(4)
    m[:3, :3] = {"x": [[1, 0, 0], [0, c, -s], [0, s, c]], "y": [[c, 0, s], [0, 1, 0], [-s, 0, c]], "z": [[c, -s, 0], [s, c, 0], [0, 0, 1]]}[eje]
    return m


def mover(v):
    m = np.eye(4)
    m[:3, 3] = v
    return m


def en(punto, m):
    return mover(punto) @ m @ mover(-np.asarray(punto))


def entre(a, b):
    """El giro más corto que lleva la dirección a a la b."""
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    v, c = np.cross(a, b), float(np.dot(a, b))
    k = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    m = np.eye(4)
    m[:3, :3] = np.eye(3) + k + k @ k / (1 + c + 1e-9)
    return m


def tramo(p, a, b):
    """Distancia de cada punto al tramo a-b, y a qué altura del tramo."""
    d = b - a
    u = np.clip((p - a) @ d / (d @ d), 0, 1)
    return np.linalg.norm(p - (a + u[:, None] * d), axis=1), u


def leer():
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=str(FBX))
    m = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
    m.data.calc_loop_triangles()
    return np.array([m.matrix_world @ v.co for v in m.data.vertices]), np.array([t.vertices for t in m.data.loop_triangles])


class Malla:
    # huesos: 0 cadera, 1 pecho, 2-6 cola, 7-27 cuellos (7 x 3), 28-39 patas (4 x muslo, canilla, pie), 40-46 mandíbulas
    _guardada = None

    def __init__(self):
        if Malla._guardada is None:      # los procesos hijos la heredan ya leída
            Malla._guardada = leer()
        self.v, self.caras = Malla._guardada
        self.pesos = self._pesar()
        self.h = np.concatenate([self.v, np.ones((len(self.v), 1))], 1)

    def _pesar(self):
        v = self.v
        x, y, z = v.T
        w = np.zeros((len(v), 47))
        w[:, 0] = suave(-0.17, 0.04, x)
        w[:, 1] = 1 - w[:, 0]
        for i in range(5):                                   # la cola toma el peso de a tramos
            k = suave(COLA[i][0] - 0.035, COLA[i][0] + 0.035, x)
            w[:, :2 + i] *= (1 - k)[:, None]
            w[:, 2 + i] = k
        dist, largo = [], []
        for c in CUELLOS:
            ds = [tramo(v, c[j], c[j + 1]) for j in range(3)]
            d = np.stack([q[0] for q in ds])
            cual = d.argmin(0)
            dist.append(d.min(0))
            largo.append(cual + np.stack([q[1] for q in ds])[cual, np.arange(len(v))])
        dist, largo = np.array(dist), np.array(largo)
        cual = self._cabeza_de_cada_uno()
        s = largo[cual, np.arange(len(v))]
        cuello = (x < -0.05) & (s > 0)
        k0, k1, k2 = suave(0.05, 0.8, s) * cuello, suave(0.75, 1.35, s), suave(1.75, 2.15, s)
        w *= (1 - k0)[:, None]
        for j, q in enumerate((k0 * (1 - k1), k0 * k1 * (1 - k2), k0 * k1 * k2)):
            w[np.arange(len(v)), 7 + 3 * cual + j] += q
        for k, b in enumerate(BOCAS):
            q = mandibula.peso(v, self.caras, w[:, 9 + 3 * k] > 0.5, *b) * w[:, 9 + 3 * k]
            w[:, 40 + k] = q
            w[:, 9 + 3 * k] -= q
        for i, (n, (a, b, c)) in enumerate(PATAS.items()):
            lado = 1 if n[1] == "+" else -1
            dentro = suave(0.035, 0.065, y * lado) if n[0] == "F" else suave(0.02, 0.05, y * lado)
            x0, x1 = (-0.42, -0.10) if n[0] == "F" else (-0.03, 0.15)
            k = (1 - suave(0.095, 0.165, z)) * dentro * ((x > x0) & (x < x1))
            k = np.maximum(k, ((z < 0.055) & (x > x0) & (x < x1) & (y * lado > 0)) * 1.0)
            bajo = 1 - suave(b[2] - 0.018, b[2] + 0.018, z)
            pie = 1 - suave(c[2] - 0.012, c[2] + 0.012, z)
            w *= (1 - k)[:, None]
            w[:, 28 + 3 * i] = k * (1 - bajo)
            w[:, 29 + 3 * i] = k * bajo * (1 - pie)
            w[:, 30 + 3 * i] = k * bajo * pie
        return w / w.sum(1, keepdims=True)

    def _cabeza_de_cada_uno(self):
        """A qué cabeza se llega antes caminando por la piel desde cada hocico (así no se mezclan las orejas)."""
        _, uno = np.unique(np.round(self.v, 5), axis=0, return_inverse=True)
        uno = uno.ravel()
        vecinos = {}
        for t in self.caras:
            for a, b in ((0, 1), (1, 2), (2, 0)):
                largo = float(np.linalg.norm(self.v[t[a]] - self.v[t[b]]))
                vecinos.setdefault(uno[t[a]], []).append((uno[t[b]], largo))
                vecinos.setdefault(uno[t[b]], []).append((uno[t[a]], largo))
        cola, listo = [], {}
        for k, c in enumerate(CUELLOS):
            cola.append((0.0, int(uno[np.linalg.norm(self.v - c[3], axis=1).argmin()]), k))
        heapq.heapify(cola)
        while cola:
            d, a, k = heapq.heappop(cola)
            if a in listo:
                continue
            listo[a] = k
            for b, largo in vecinos.get(a, []):
                if b not in listo:
                    heapq.heappush(cola, (d + largo, int(b), k))
        cual = np.array([listo.get(a, -1) for a in uno])
        for i in np.nonzero(cual < 0)[0]:                    # pedazos sueltos (dientes): la del punto más cercano
            cual[i] = cual[np.where(cual >= 0, np.linalg.norm(self.v - self.v[i], axis=1), 9.0).argmin()]
        return cual

    def posar(self, s):
        """La malla en la postura s (ver animar_teju_jagua.parado)."""
        m = np.zeros((47, 4, 4))
        cad = CADERA + [s["adelante"], s["lado"], s["cadera"]]
        pec = PECHO + [s["adelante"], s["lado"] * 0.8, s["pecho"]]
        inclina = entre(PECHO - CADERA, pec - cad)
        rolido = rot("x", s["rolido"])
        m[0] = mover(cad) @ inclina @ rolido @ mover(-CADERA)
        m[1] = mover(pec) @ inclina @ rolido @ mover(-PECHO)
        padre = m[0]
        for i in range(5):
            fin = COLA[i + 1] if i < 4 else np.array([0.49, -0.15, 0.03])
            a, b = ((padre @ np.append(q, 1))[:3] for q in (COLA[i], fin))
            baja = fin[2] + (s["cadera"] * (0.75, 0.4, 0.1, 0, 0)[i]) + s["cola"][i] * 0.002   # la cola descansa en el suelo
            tiene, quiere = (math.asin(np.clip((h - a[2]) / np.linalg.norm(b - a), -0.9, 0.9)) for h in (b[2], max(0.026, baja)))
            padre = mover(a) @ rot("y", math.degrees(tiene - quiere)) @ mover(-a) @ padre @ en(COLA[i], rot("z", s["cola_lado"][i]))
            m[2 + i] = padre
        for k, c in enumerate(CUELLOS):
            sentido = 1 if c[3][0] < c[2][0] else -1          # dos cabezas miran para atrás
            padre = m[1] @ en(c[0], rot("z", s["ladeo"][k]))
            for j in range(3):
                g = s["cuellos"][k][j] * (sentido if j == 2 else 1)
                padre = padre @ en(c[j], rot("y", g) @ rot("z", s["ladeo"][k] * 0.4))
                m[7 + 3 * k + j] = padre
            m[40 + k] = padre @ en([BOCAS[k][0][0], 0, BOCAS[k][0][1]], rot("y", -sentido * (s["bocas"][k] * (CIERRA + ABRE) - CIERRA)))
        vuelta = rot("z", s["giro"])
        for i, (n, (a, b, c)) in enumerate(PATAS.items()):
            px, alto, incl = s["patas"][n]
            centro = c.copy()
            centro[0] = (-0.216 if n[0] == "F" else 0.075) + (0.0)
            propio = rot("z", s["vuelta"][n] - s["giro"])     # el pie queda donde pisó aunque el cuerpo gire
            meta = (propio @ np.append(centro + [px, 0, alto], 1))[:3]
            pie = mover(meta) @ propio @ rot("y", incl) @ mover(-c)
            tronco = m[1] if n[0] == "F" else m[0]
            arriba = (tronco @ np.append(a, 1))[:3]
            l1, l2 = np.linalg.norm(b - a), np.linalg.norm(c - b)
            d = meta - arriba
            r = np.linalg.norm(d)
            estira = max(1.0, r / ((l1 + l2) * 0.985))
            l1, l2 = l1 * estira, l2 * estira
            u = d / r
            polo = np.array([1.0 if n[0] == "F" else -1.0, 0.25 if n[1] == "+" else -0.25, 0.1])
            polo -= u * (polo @ u)
            polo /= np.linalg.norm(polo)
            h = (l1 * l1 - l2 * l2 + r * r) / (2 * r)
            codo = arriba + u * h + polo * math.sqrt(max(0.0, l1 * l1 - h * h))
            m[28 + 3 * i] = mover(arriba) @ entre(b - a, codo - arriba) @ mover(-a)
            m[29 + 3 * i] = mover(codo) @ entre(c - b, meta - codo) @ mover(-b)
            m[30 + 3 * i] = pie
        m = np.einsum("ij,njk->nik", vuelta, m)
        return np.einsum("vb,bij,vj->vi", self.pesos, m, self.h, optimize=True)[:, :3]
