"""Los movimientos del Teju Jagua: cada función devuelve la postura en el momento t (0 a 1). Ver animar_teju_jagua.py."""
import math

import numpy as np

APOYO = 0.77       # parte del paso en que cada pata está en el suelo (más de 3/4: siempre hay tres apoyadas)
FASES = {"H+": 0.0, "F+": 0.25, "H-": 0.5, "F-": 0.75}   # atrás, adelante del mismo lado, y el otro lado
TAU = 2 * math.pi
CALLADA = 0.15         # bocas: 0 cerradas, 0.5 como vinieron modeladas, 1 rugiendo
JADEA = [2, 3, 1, 3, 2, 1, 2]       # cada cabeza jadea a su ritmo


def suave(x):
    x = min(1.0, max(0.0, x))
    return x * x * (3 - 2 * x)


def vaiven(t, fase):
    """Vaivén que vale 0 en t = 0 y t = 1."""
    return math.sin(TAU * t + fase) - math.sin(fase)


def parado():
    return {"cadera": 0.0, "pecho": 0.0, "lado": 0.0, "rolido": 0.0, "giro": 0.0, "adelante": 0.0,
            "cuellos": np.zeros((7, 3)), "ladeo": np.zeros(7), "bocas": np.full(7, CALLADA), "cola": np.zeros(5), "cola_lado": np.zeros(5),
            "patas": {n: pata(-FASES[n], 0.105, 0.0) for n in FASES}, "vuelta": {n: 0.0 for n in FASES}}


def jadear(s, t, cuanto):
    for k in range(7):
        s["bocas"][k] = CALLADA + cuanto * (0.7 + 0.1 * (k % 4)) * math.sin(math.pi * JADEA[k] * t) ** 2


def pata(p, largo, alza, impulso=0.0):
    """Dónde está la pata en la fase p del paso: (x, alto, inclinación). Apoyada, va para atrás con el suelo."""
    p %= 1.0
    if p <= APOYO:
        u = p / APOYO
        talon = suave((u - 0.82) / 0.18) * (1.0 if alza else 0.0)
        return (largo * (u - 0.5), 0.012 * talon, -14.0 * talon)
    u = (p - APOYO) / (1.0 - APOYO)
    return (largo * (0.5 - suave(u)), 0.012 * (1 - suave(u * 3)) + alza * math.sin(math.pi * u) ** 1.3,
            -14.0 * (1 - suave(u * 2.2)) - 16.0 * math.sin(math.pi * u) * (1 - u) + 8.0 * math.sin(math.pi * u) * u)


def golpe(p):
    """El cuerpo cede cuando la pata recibe el peso y se recupera despacio."""
    p %= 1.0
    return suave(p / 0.09) * (1 - suave((p - 0.09) / 0.34))


def caminar(t, largo=0.105, alza=0.042, hondo=0.013):
    s = parado()
    for n, f in FASES.items():
        s["patas"][n] = pata(t - f, largo, alza)
    base_c = golpe(-0.0) + golpe(-0.5)
    base_p = golpe(-0.25) + golpe(-0.75)
    s["cadera"] = -hondo * (golpe(t) + golpe(t - 0.5) - base_c)
    s["pecho"] = -hondo * 1.15 * (golpe(t - 0.25) + golpe(t - 0.75) - base_p)
    s["lado"] = 0.010 * vaiven(t, 0.9)
    s["rolido"] = 2.4 * vaiven(t, 0.4)
    for k in range(7):          # las cabezas acompañan el peso, un poco después que el pecho
        a = golpe(t - 0.33 - 0.015 * k) + golpe(t - 0.83 - 0.015 * k) - golpe(-0.33 - 0.015 * k) - golpe(-0.83 - 0.015 * k)
        s["cuellos"][k] = [-3.2 * a, -2.2 * a, 2.6 * a + 1.5 * vaiven(t, k * 1.7)]
        s["ladeo"][k] = 3.0 * vaiven(t, k * 2.1)
    for i in range(5):
        s["cola_lado"][i] = 5.0 * vaiven(t, -0.7 * i)
        s["cola"][i] = 2.0 * vaiven(2 * t, -0.8 * i)
    jadear(s, t, 0.28)
    return s


def mirar(t):
    """Respira hondo y lo mira: cada cabeza a su tiempo."""
    s = parado()
    s["pecho"] = 0.007 * (0.5 - 0.5 * math.cos(TAU * t))
    s["cadera"] = 0.003 * (0.5 - 0.5 * math.cos(TAU * t))
    for k in range(7):
        s["cuellos"][k] = [2.2 * vaiven(t, k * 1.9), 2.6 * vaiven(t, k * 1.9 - 0.8), 3.5 * vaiven(t, k * 1.9 - 1.7)]
        s["ladeo"][k] = 5.0 * vaiven(t, k * 2.6)
    jadear(s, t, 0.34)
    for i in range(5):
        s["cola_lado"][i] = 4.0 * vaiven(t, -0.7 * i)
    return s


def rugir(t):
    """Toma aire, estira los cuellos y ruge: empieza la cabeza de arriba y las otras la siguen."""
    s = parado()
    aire = suave(t / 0.16) * (1 - suave((t - 0.16) / 0.12))
    s["pecho"] = 0.012 * aire - 0.010 * suave((t - 0.18) / 0.12) * (1 - suave((t - 0.72) / 0.24))
    for turno, k in enumerate((4, 2, 1, 5, 0, 3, 6)):
        d = 0.028 * turno
        a = suave((t - 0.15 - d) / 0.11) * (1 - suave((t - 0.62 - d) / 0.17))
        s["bocas"][k] = CALLADA * (1 - aire) + (0.95 - CALLADA) * a - 0.07 * a * (1 + math.sin(TAU * (9 * t + k * 0.37)))
        s["cuellos"][k] = [-4.0 * aire + 5.0 * a, -5.0 * aire + 6.0 * a, 9.0 * a + 1.2 * a * math.sin(TAU * (7 * t + k * 0.3))]
        s["ladeo"][k] = 4.0 * a * math.sin(TAU * t + k * 2.1)
    for i in range(5):
        s["cola_lado"][i] = 6.0 * math.sin(math.pi * t) * math.sin(TAU * t - 0.8 * i)
    return s


# cuánto baja cada cuello (grados por tramo) echado: hocicos en el pasto, y las dos de atrás sobre el lomo
ECHADO = np.array([[-34, -10, 6], [-56, -14, 14], [-80, -16, 22], [-56, -14, 14], [-104, -20, 30], [112, 26, 78], [84, 16, 62]], float)


def echar(s, c, cabezas):
    """c: 1 echado con la panza en el suelo .. 0 parado; cabezas: lo mismo, por cuello."""
    s["cadera"] -= 0.088 * c[0]
    s["pecho"] -= 0.092 * c[1]
    for k in range(7):
        s["cuellos"][k] += ECHADO[k] * cabezas[k]
    return s


def dormir(t):
    """Echado: solo respira. Parece una loma."""
    s = echar(parado(), (1, 1), [1] * 7)
    r = 0.5 - 0.5 * math.cos(TAU * t)
    s["pecho"] += 0.010 * r
    s["cadera"] += 0.005 * r
    s["cuellos"][:, 0] += 1.2 * r
    s["bocas"][:] = 0.04 + 0.10 * r
    return s


def levantarse(t):
    """Despierta de a una las cabezas, levanta el pecho con esfuerzo, después la cadera, y se asienta."""
    pecho = suave((t - 0.34) / 0.30)
    cadera = suave((t - 0.58) / 0.27)
    asienta = math.sin(math.pi * suave((t - 0.84) / 0.16)) * 0.011
    cab = [1 - 0.45 * suave((t - 0.04 * k) / 0.22) - 0.55 * suave((t - 0.40 - 0.035 * k) / 0.32) for k in (6, 3, 1, 4, 0, 2, 5)]
    s = echar(parado(), (1 - cadera, 1 - pecho), cab)
    s["pecho"] -= asienta
    s["cadera"] -= asienta * 0.7
    s["rolido"] = 4.0 * math.sin(math.pi * suave((t - 0.3) / 0.5)) * math.sin(TAU * 1.0 * t)
    for k in range(7):
        s["ladeo"][k] = 9.0 * math.sin(math.pi * t) * math.sin(TAU * t + k * 2.2)
    s["bocas"][:] = 0.04 + (CALLADA - 0.04) * suave(t)
    for k, cuando, cuanto in ((4, 0.24, 0.85), (1, 0.44, 0.7), (6, 0.36, 0.4), (0, 0.70, 0.45)):      # bostezan
        s["bocas"][k] += cuanto * math.sin(math.pi * min(1.0, max(0.0, (t - cuando) / 0.26))) ** 1.5
    for i in range(5):
        s["cola_lado"][i] = 8.0 * math.sin(math.pi * t) * math.sin(TAU * t - 0.8 * i)
    return s


# empujando: las tres cabezas de abajo contra la roca, las otras miran al niño
CONTRA = np.array([[-16, -6, 10], [-30, -14, 12], [-10, -4, 4], [-30, -14, 12], [-6, -4, 2], [-4, -2, 2], [-4, -2, 2]], float)


def apoyar(s, c):
    s["pecho"] -= 0.026 * c
    s["cadera"] -= 0.006 * c
    s["adelante"] -= 0.022 * c
    s["cuellos"] += CONTRA * c
    return s


def afirmarse(t):
    return apoyar(parado(), suave(t))


def soltar(t):
    s = apoyar(parado(), 1 - suave(t))
    for k in range(7):
        s["ladeo"][k] = 4.0 * math.sin(math.pi * t) * math.sin(k * 2.0)
        s["bocas"][k] = CALLADA + 0.5 * math.sin(math.pi * t) ** 2      # suelta el aire
    return s


TIRON = 0.85       # empuja a tirones: casi se frena entre uno y otro


def avance(t, tiron):
    """Parte del recorrido hecha en t (0..1): con `tiron` avanza a impulsos, dos por paso."""
    return t - tiron * math.sin(2 * TAU * t) / (2 * TAU)


def empujar(t):
    s = apoyar(caminar(avance(t, TIRON), 0.077, 0.028, 0.008), 1.0)
    f = 0.5 - 0.5 * math.cos(2 * TAU * t)       # el esfuerzo de cada tirón
    s["pecho"] -= 0.009 * f
    s["adelante"] -= 0.010 * f
    s["cuellos"][:, 0] -= 3.0 * f
    s["bocas"][:] = CALLADA + 0.45 * max(0.0, -math.sin(2 * TAU * t))      # resoplan después de cada tirón
    s["bocas"][[0, 1, 3]] = CALLADA                                        # estas aprietan contra la roca
    return s


PASOS_GIRO = 6


def girar(t):
    """Media vuelta en el lugar, a pasos: nunca se da vuelta como una lámina."""
    s = parado()
    s["giro"] = 180.0 * suave(0.04 + 0.92 * t) if 0 < t < 1 else 180.0 * t
    orden = {"F+": 0.0, "H-": 0.25, "F-": 0.5, "H+": 0.75}
    for n, o in orden.items():
        u = t * PASOS_GIRO - o * 0.8
        hechos, resto = math.floor(u), u - math.floor(u)
        total = 0.0
        for j in range(PASOS_GIRO):
            total += suave((u - j) / 0.45)
        # cada paso alcanza lo que el cuerpo ya giró
        meta = lambda j: 180.0 * suave(min(1.0, max(0.0, (j + o * 0.8 + 0.5) / PASOS_GIRO))) if j < PASOS_GIRO else 180.0
        j = min(PASOS_GIRO - 1, max(-1, hechos))
        antes = 0.0 if j <= 0 else meta(j - 1)
        ahora = 180.0 if j >= PASOS_GIRO - 1 else (0.0 if j < 0 else meta(j))
        a = suave(resto / 0.45) if 0 <= u < PASOS_GIRO else 1.0
        if t >= 1.0:
            antes = ahora = 180.0
        s["vuelta"][n] = antes + (ahora - antes) * a
        alto = 0.034 * math.sin(math.pi * min(1.0, resto / 0.45)) if 0 <= u < PASOS_GIRO and t < 1 else 0.0
        x, _, _ = s["patas"][n]
        s["patas"][n] = (x, alto, -200.0 * alto)
    m = math.sin(math.pi * t)
    b = m * abs(math.sin(math.pi * t * PASOS_GIRO))
    s["pecho"] = -0.010 * b
    s["cadera"] = -0.008 * m * abs(math.cos(math.pi * t * PASOS_GIRO))
    for k in range(7):          # las cabezas van primero, la cola barre después
        s["ladeo"][k] = 14.0 * m
        s["cuellos"][k] = [-2.5 * b, -1.5 * b, 2.0 * b]
    s["cola_lado"][:] = -9.0 * math.sin(math.pi * suave(t))
    jadear(s, t, 0.25)
    return s
