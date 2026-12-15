#!/usr/bin/env python3
"""Convierte el arte original de Gemini (carpeta fuentes/) en los archivos que usa el juego.

Cada imagen generada (hojas de animación, hojas de plantas, fondos) se separa,
se escala y se guarda en su carpeta final. Volver a correrlo regenera todo.

Uso:  python3 herramientas/preparar_arte.py
Requiere: pip install pillow numpy opencv-python-headless
"""
import json
import os
import numpy as np
import cv2
from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
F = lambda *p: os.path.join(RAIZ, "fuentes", *p)
ALTO_NINO = 280          # el niño de pie mide 280 px en los archivos (140 en pantalla)


# ------------------------------------------------------------- utilidades
def alfa(ruta):
    """Alfa de una imagen: la transparencia si la tiene, o lo oscuro si es sobre blanco."""
    im = np.asarray(Image.open(ruta).convert("LA")).astype(np.float32)
    lum, a = im[..., 0], im[..., 1]
    if a.min() < 10:
        al = a * (lum < 100)
    else:
        al = np.clip((255 - lum) * 1.2, 0, 255)
    al[al < 40] = 0
    return al


def separar(al, min_alto=100, unir=9, dist_fila=150):
    """Separa una hoja en piezas. Devuelve filas de piezas (y, x, recorte) ordenadas."""
    n, lab, st, _ = cv2.connectedComponentsWithStats(cv2.dilate((al > 0).astype(np.uint8), np.ones((unir, unir), np.uint8)))
    piezas = []
    for i in range(1, n):
        x, y, w, h, _ = st[i]
        if h < min_alto:
            continue
        piezas.append((y + h, x, (al * (lab == i))[y:y + h, x:x + w]))
    piezas.sort(key=lambda p: p[0])
    filas, actual = [], [piezas[0]]
    for p in piezas[1:]:
        if p[0] - actual[-1][0] > dist_fila:
            filas.append(actual)
            actual = [p]
        else:
            actual.append(p)
    filas.append(actual)
    return [[p[2] for p in sorted(f, key=lambda p: p[1])] for f in filas]


def guardar_png(ruta, al):
    """Guarda una silueta: negro con transparencia."""
    ruta = os.path.join(RAIZ, ruta)
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    img = np.zeros(al.shape + (2,), np.uint8)
    img[..., 1] = np.clip(al, 0, 255).astype(np.uint8)
    Image.fromarray(img, "LA").save(ruta)


def guardar_json(ruta, datos):
    ruta = os.path.join(RAIZ, ruta)
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    with open(ruta, "w", encoding="utf-8") as f:
        json.dump(datos, f, ensure_ascii=False, indent="\t")


def escalar(al, k):
    return cv2.resize(al, (max(1, round(al.shape[1] * k)), max(1, round(al.shape[0] * k))), interpolation=cv2.INTER_AREA)


def rellenar_huecos(al, max_frac=0.02):
    m = (al > 40).astype(np.uint8)
    inv = 1 - m
    n, lab, st, _ = cv2.connectedComponentsWithStats(inv, connectivity=4)
    h, w = m.shape
    for j in range(1, n):
        x, y, ww, hh, area = st[j]
        if x > 0 and y > 0 and x + ww < w and y + hh < h and area < w * h * max_frac:
            al[lab == j] = 255
    return al


def centro_cuerpo(al):
    sup = al[: al.shape[0] // 2]
    return float((sup.sum(0) * np.arange(sup.shape[1])).sum() / max(1.0, sup.sum()))


def animacion(carpeta, cuadros, k, fps, bucle, anclas=None, duraciones=None):
    """Guarda los cuadros de una animación en un lienzo común con el ancla en el mismo punto.
    anclas: (x, y) por cuadro en píxeles de la fuente; por defecto, centro del cuerpo y pies.
    duraciones: cuánto dura cada cuadro (1 = normal); sirve para sostener un gesto."""
    if anclas is None:  # recortar al contenido para que el ancla quede en los pies
        cuadros = [c[np.ix_(c.max(1) > 0, c.max(0) > 0)] for c in cuadros]
    esc = [escalar(c, k) for c in cuadros]
    if anclas is None:
        anclas = [(centro_cuerpo(e), e.shape[0]) for e in esc]
    else:
        anclas = [(ax * k, ay * k) for ax, ay in anclas]
    izq = max(a[0] for a in anclas) + 4
    der = max(e.shape[1] - a[0] for e, a in zip(esc, anclas)) + 4
    arr = max(a[1] for a in anclas) + 4
    aba = max(e.shape[0] - a[1] for e, a in zip(esc, anclas)) + 4
    W, H = int(izq + der), int(arr + aba)
    for i, (e, a) in enumerate(zip(esc, anclas)):
        lienzo = np.zeros((H, W), np.float32)
        x0, y0 = int(round(izq - a[0])), int(round(arr - a[1]))
        lienzo[y0:y0 + e.shape[0], x0:x0 + e.shape[1]] = e
        guardar_png(f"{carpeta}/{i:02d}.png", lienzo)
    datos = {"fps": fps, "bucle": bucle, "ancla": [int(izq), int(arr)], "escala": 0.5}
    if duraciones:
        datos["duraciones"] = duraciones
    guardar_json(f"{carpeta}/anim.json", datos)


# ------------------------------------------------------------- escena: fondo total y árboles
def fondo_total():
    imgs = [np.asarray(Image.open(F("escenas", f"fondo_total_{i}.jpg")).convert("L")).astype(np.float32) for i in (1, 2, 3)]
    ref = imgs[0]
    imgs = [imgs[0]] + [(x - x.mean()) / x.std() * ref.std() + ref.mean() for x in imgs[1:]]
    out, s = imgs[0], 600
    for im in imgs[1:]:
        w = np.linspace(0, 1, s)[None, :]
        out = np.concatenate([out[:, :-s], out[:, -s:] * (1 - w) + im[:, :s] * w, im[:, s:]], 1)
    im = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))
    im = im.resize((round(im.width * 1080 / im.height), 1080), Image.LANCZOS)
    ruta = os.path.join(RAIZ, "escenas/mundo_01/fondo_total.jpg")
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    im.save(ruta, quality=90)


def arboles():
    a1, a2 = alfa(F("escenas", "arboles_1.png")), alfa(F("escenas", "arboles_2.png"))
    union = np.zeros((a1.shape[0], a1.shape[1] + a2.shape[1] - 150), np.float32)
    union[:, :a1.shape[1]] = a1
    union[:, a1.shape[1] - 150:] = np.maximum(union[:, a1.shape[1] - 150:], a2)
    ys = np.where(union.max(1) > 0)[0]
    union = union[ys.min():ys.max() + 1]
    guardar_png("escenas/mundo_01/arboles.png", escalar(union, 780 / union.shape[0]))


# ------------------------------------------------------------- vegetación
NOMBRES_PLANTAS = ["helecho_arbol", "flores_umbela", "bromelia", "pasto_penacho", "planta_espigas", "palmito",
                   "enredadera", "hojas_corazon", "arbusto_espinoso", "orquideas", "juncos", "hojas_grandes",
                   "margaritas", "helecho_redondo", "cardo", "helecho_bajo", "pasto_1", "pasto_2", "pasto_3",
                   "helecho_1", "helecho_2", "costilla_adan", "hojas_elefante", "arbusto", "tacuara", "hierbas",
                   "ave_paraiso", "bromelia_2"]
NOMBRES_SUELO = ["raiz_grande", "raiz_chica", "tronco_caido", "tocon_roto", "tronco_hueco",
                 "ramas", "piedras", "roca_plana", "lianas", "tocon"]
NOMBRES_FRENTE = ["tronco_1", "tronco_2", "tronco_inclinado", "rama", "lianas", "hojas_colgando",
                  "arbusto", "mata_pasto", "helecho", "hojas_grandes", "tacuara", "matorral"]


def vegetacion():
    plantas = []
    for hoja in ("plantas_1.png", "plantas_2.png"):
        for fila in separar(alfa(F("vegetacion", hoja)), min_alto=120, unir=45, dist_fila=300):
            plantas += fila
    for nombre, p in zip(NOMBRES_PLANTAS, plantas):
        guardar_png(f"vegetacion/plantas/{nombre}.png", p)
    suelo = [p for f in separar(alfa(F("vegetacion", "suelo.png")), min_alto=60, unir=35, dist_fila=300) for p in f]
    for nombre, p in zip(NOMBRES_SUELO, suelo):
        guardar_png(f"vegetacion/suelo/{nombre}.png", rellenar_huecos(p))
    frente = []
    for hoja in ("frente_1.png", "frente_2.png"):
        for fila in separar(alfa(F("vegetacion", hoja)), min_alto=200, unir=25, dist_fila=300):
            frente += fila
    for nombre, p in zip(NOMBRES_FRENTE, frente):  # margen para que el desenfoque no se corte
        guardar_png(f"vegetacion/frente/{nombre}.png", np.pad(p, 40))
    tira = alfa(F("vegetacion", "pasto_tira.png"))
    ys = np.where(tira.max(1) > 0)[0]
    tira = tira[ys.min():]
    base = int(np.argmax([(r > 128).mean() > 0.97 for r in tira]))
    guardar_png("vegetacion/pasto/tira.png", tira)
    guardar_json("vegetacion/pasto/tira.json", {"base": base, "nota": "fila de la imagen donde empieza la parte sólida del suelo"})


# ------------------------------------------------------------- niño
def nino():
    neutro = separar(alfa(F("personajes", "nino_neutro.png")), min_alto=500)[0][0]
    k_base = ALTO_NINO / neutro.shape[0]
    animacion("personajes/nino/animaciones/quieto", [neutro], k_base, 1, True)
    caminar = separar(alfa(F("personajes", "nino_caminar.png")), min_alto=300)[0]
    animacion("personajes/nino/animaciones/caminar", caminar, ALTO_NINO / max(c.shape[0] for c in caminar), 9, True)
    correr = separar(alfa(F("personajes", "nino_correr.png")), min_alto=200)[0]
    alto = lambda c: np.ptp(np.where(c.max(1) > 0)[0]) + 1
    # alturas de referencia (proporción del niño de pie), medidas sobre las hojas de Gemini
    animacion("personajes/nino/animaciones/correr", correr, ALTO_NINO * 0.86 / max(alto(c) for c in correr), 14, True)
    sigilo = separar(alfa(F("personajes", "nino_sigilo.png")), min_alto=200)[0]
    animacion("personajes/nino/animaciones/sigilo", sigilo, ALTO_NINO * 0.84 / max(alto(c) for c in sigilo), 6, True)
    saltos = separar(alfa(F("personajes", "nino_saltos.png")), min_alto=200, unir=15, dist_fila=250)
    k_salto = ALTO_NINO * 0.68 / alto(saltos[0][0])     # agachado antes de saltar
    animacion("personajes/nino/animaciones/salto_quieto", saltos[0], k_salto, 10, False)
    animacion("personajes/nino/animaciones/salto_corriendo", saltos[1], k_salto, 10, False)

    # trepar: el niño en negro, la pared en gris; el ancla es la esquina de la pared
    def trepar(ruta):
        im = np.asarray(Image.open(ruta).convert("LA")).astype(np.float32)
        lum, a = im[..., 0], im[..., 1]
        opaco = a > 128 if a.min() < 10 else np.ones_like(lum, bool)
        nino_m = ((lum < 60) & opaco).astype(np.float32) * 255
        pared = ((lum > 90) & (lum < 170) & opaco).astype(np.uint8)
        n, lab, st, _ = cv2.connectedComponentsWithStats(pared)
        paredes = sorted([st[i] for i in range(1, n) if st[i][3] > 300 and st[i][2] > 80], key=lambda s: s[0])
        cuadros, anclas, prev = [], [], 0
        for x, y, w, h, _ in paredes:
            cuadros.append(nino_m[:, prev:x + w])
            anclas.append((x - prev, y))
            prev = x + w + 3
        return cuadros, anclas, paredes
    sub, anc, paredes = trepar(F("personajes", "nino_subir.png"))
    k_sub = ALTO_NINO / (np.ptp(np.where(sub[0].max(1) > 0)[0]) + 1)
    animacion("personajes/nino/animaciones/subir", sub[2:], k_sub, 8, False, anc[2:])
    baj, anc_b, paredes_b = trepar(F("personajes", "nino_bajar.png"))
    animacion("personajes/nino/animaciones/aterrizar", [baj[-1]], ALTO_NINO * 0.68 / alto(baj[-1]), 1, False)


# ------------------------------------------------------------- animales
ANIMALES = {"tapir": 105, "jaguar": 85, "venado": 135, "aguara_guasu": 105}
VELOCIDAD = {"tapir": [70, 0], "jaguar": [90, 520], "venado": [85, 0], "aguara_guasu": [100, 0]}


def animales():
    filas = separar(alfa(F("animales", "animales_1.png")), min_alto=100, unir=9, dist_fila=150)
    anchos = {}
    for nombre, cuadros in zip(ANIMALES, filas):
        k = ANIMALES[nombre] * 2 / max(c.shape[0] for c in cuadros)
        anchos[nombre] = (k, np.median([c.shape[1] for c in cuadros]))
        animacion(f"animales/{nombre}/caminar", cuadros, k, 8, True)
        guardar_json(f"animales/{nombre}/animal.json", {
            "alto": ANIMALES[nombre], "hundir": 0.28,
            "velocidad_caminar": VELOCIDAD[nombre][0], "velocidad_correr": VELOCIDAD[nombre][1]})
    correr = separar(alfa(F("animales", "jaguar_correr.png")), min_alto=80)[0]
    k_w, ancho_w = anchos["jaguar"]
    k = k_w * ancho_w * 1.1 / float(np.median([c.shape[1] for c in correr]))
    animacion("animales/jaguar/correr", correr, k, 14, True)


# ------------------------------------------------------------- hojas sueltas (caen y se levantan)
HOJAS_SOLAS = {33}   # hojas solas que la medida confunde con ramitos (la de cinco puntas)


def hojas():
    """Hojas y ramitas sueltas: caen en el frente desenfocado y saltan del pasto al correr o caer."""
    piezas = [p for f in separar(alfa(F("vegetacion", "hojas.png")), min_alto=40, unir=7, dist_fila=120) for p in f]
    tipos = {}
    for i, p in enumerate(piezas):   # margen para que el giro y el desenfoque no corten la hoja
        guardar_png(f"vegetacion/hojas/hoja_{i:02d}.png", np.pad(p, 30))
        tipos[f"hoja_{i:02d}"] = "sola" if solidez(p) > 0.6 or i in HOJAS_SOLAS else "ramito"
    guardar_json("vegetacion/hojas/hojas.json", {
        "nota": "sola: cae rápido y se balancea un poco. ramito: cae más rápido y casi derecho.",
        "tipos": tipos})


def solidez(al):
    """Cuánto llena la silueta su contorno: una hoja sola es maciza, un ramito tiene huecos."""
    m = (al > 100).astype(np.uint8)
    cont, _ = cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    casco = cv2.convexHull(np.vstack(cont))
    return float(m.sum()) / max(1.0, cv2.contourArea(casco))


# ------------------------------------------------------------- agua: salpicaduras y gotas
def bandas(al, hueco=40):
    """Franjas horizontales con contenido (cada fila de una hoja)."""
    filas = np.nonzero(al.max(1) > 0)[0]
    res, ini, prev = [], filas[0], filas[0]
    for r in filas[1:]:
        if r - prev > hueco:
            res.append((ini, prev + 1))
            ini = r
        prev = r
    return res + [(ini, prev + 1)]


def columnas(al, hueco):
    cols = np.nonzero(al.max(0) > 0)[0]
    res, ini, prev = [], cols[0], cols[0]
    for c in cols[1:]:
        if c - prev > hueco:
            res.append((ini, prev + 1))
            ini = c
        prev = c
    return res + [(ini, prev + 1)]


def agua():
    """Salpicaduras vistas de perfil; la línea del agua de la hoja se borra (el agua la dibuja el juego)."""
    al = alfa(F("efectos", "agua.png"))
    (g0, g1), (c0, c1), (d0, d1) = bandas(al)
    k = 0.59                                    # la salpicadura grande queda de ~90 px en pantalla
    for nombre, (y0, y1), fps in (("grande", (g0, g1), 12), ("chica", (c0, c1), 14)):
        franja = al[y0:y1].copy()
        linea = max(range(franja.shape[0]), key=lambda r: (franja[r] > 0).sum())
        franja[linea - 4:] = 0                  # sin la línea de base
        cuadros = [franja[:, a:b] for a, b in columnas(al[y0:y1], 25)]
        animacion(f"efectos/agua/{nombre}", cuadros, k, fps, False, [(c.shape[1] / 2, linea - 2) for c in cuadros])
    for i, (a, b) in enumerate(columnas(al[d0:d1], 60)):
        guardar_png(f"efectos/agua/gotas/gota_{i:02d}.png", np.pad(escalar(al[d0:d1, a:b], k), 6))


def pecari():
    caminar, correr, poses = separar(alfa(F("animales", "pecari.png")), min_alto=80, unir=9, dist_fila=150)
    k = 70 * 2 / max(c.shape[0] for c in caminar)
    animacion("animales/pecari/caminar", caminar, k, 9, True)
    animacion("animales/pecari/correr", correr, k, 14, True)
    for nombre, c in zip(("olfatear", "beber", "alerta", "grunir"), poses):
        animacion(f"animales/pecari/{nombre}", [c], k, 1, False)
    guardar_json("animales/pecari/animal.json", {"alto": 70, "hundir": 0.28, "velocidad_caminar": 70, "velocidad_correr": 460,
                                                 "nota": "anda en grupo: cada uno con tamaño y ritmo al azar"})


def arboles_trepar():
    """Árboles para trepar: la imagen y sus ramas (borde de arriba, para pararse o colgarse)."""
    for i, a in enumerate(separar(alfa(F("vegetacion", "arboles_trepar.png")), min_alto=200, unir=15, dist_fila=150)[0]):
        a = np.pad(a, 20)
        guardar_png(f"vegetacion/arboles/trepar_{i + 1}.png", a)
        guardar_json(f"vegetacion/arboles/trepar_{i + 1}.json", {"ramas": ramas(a), "nota": "borde de arriba de cada rama, en px de la imagen"})


def ramas(al):
    """Busca ramas casi horizontales a los costados del tronco: tramos finos de silueta
    que siguen de columna en columna. Devuelve polilíneas [[x, y], ...] del borde de arriba."""
    h, w = al.shape
    m = al > 110
    lleno = m[int(h * 0.3):int(h * 0.8)].mean(0)    # el tronco: las columnas más llenas de arriba a abajo
    t0 = t1 = int(np.argmax(lleno))
    while t0 > 0 and lleno[t0 - 1] > 0.5:
        t0 -= 1
    while t1 < w - 1 and lleno[t1 + 1] > 0.5:
        t1 += 1
    grosor_max = h * 0.06
    tramos = []
    for lado in (range(t0 - 6, 0, -1), range(t1 + 6, w)):
        abiertos = []
        for x in lado:
            col = m[int(h * 0.25):int(h * 0.78), x]   # más abajo son raíces
            runs, y = [], 0
            while y < len(col):
                if col[y]:
                    y0 = y
                    while y < len(col) and col[y]:
                        y += 1
                    if 5 <= y - y0 <= grosor_max:
                        runs.append(y0 + int(h * 0.25))
                y += 1
            nuevos = []
            for ytop in runs:
                previo = next((t for t in abiertos if abs(t[-1][1] - ytop) < 7), None)
                if previo is not None:
                    previo.append([x, ytop])
                    nuevos.append(previo)
                    abiertos.remove(previo)
                else:
                    nuevos.append([[x, ytop]])
            tramos += [t for t in abiertos if len(t) > w * 0.1]
            abiertos = nuevos
        tramos += [t for t in abiertos if len(t) > w * 0.1]
    return [sorted(t)[::8] + [sorted(t)[-1]] for t in tramos]


# ------------------------------------------------------------- personas (solo en la apertura)
# alto de pie en pantalla y nombre de cada pose quieta de la tercera fila (None = no se usa)
PERSONAS = {
    "hombre_machete": (200, ["quieto", "buscar", "llamar"]),
    "hombre_linterna": (190, ["quieto", None, "agachado"]),
    "hombre_viejo": (180, ["quieto", "senalar", "llamar"]),
}


AGACHADOS = [   # hombres_agachados.png: una fila por persona, alto en pantalla de la primera pose
    ("hombre_machete", 185, ["inclinarse", "cuclillas", "arrodillado"]),
    ("hombre_viejo", 172, ["inclinarse", "agachado", "arrodillado"]),
]


def punta_linterna(carpeta):
    """La linterna es lo que más sobresale hacia adelante (mira a la derecha) a la altura
    de la mano: guarda ese punto en anim.json como "punta" para que el haz salga de ahí."""
    al = np.asarray(Image.open(os.path.join(RAIZ, carpeta, "00.png")).convert("LA"))[..., 1]
    h = al.shape[0]
    zona = al[int(h * 0.25):] > 100
    xs = np.nonzero(zona.max(0))[0]
    x = int(xs[-1])
    ys = np.nonzero(zona[:, max(0, x - 3):x + 1].max(1))[0]
    ruta = os.path.join(RAIZ, carpeta, "anim.json")
    datos = json.load(open(ruta))
    datos["punta"] = [x - 2, int(ys.mean()) + int(h * 0.25)]
    guardar_json(f"{carpeta}/anim.json", datos)


def nino_caer():
    """Tropieza y cae boca abajo. Ancla en el pie de atrás: el cuerpo avanza al caer."""
    caer = separar(alfa(F("personajes", "nino_caer.png")), min_alto=60)[0]
    k = ALTO_NINO * 0.86 / caer[0].shape[0]

    def pie_atras(c):
        abajo = c[int(c.shape[0] * 0.8):]
        return float(np.nonzero(abajo.max(0) > 0)[0][0]), c.shape[0]

    animacion("personajes/nino/animaciones/caer", caer, k, 9, False, [pie_atras(c) for c in caer])


# nino_ramas.png: cada animación es una lista de piezas (x, y de la hoja) y la rama guía gris de su fila.
# El ancla de todos los cuadros es el punto de la rama donde se agarra o se apoya.
RAMAS = {
    "agarrarse": (46, [(307, 168), (947, 79), (1621, 64), (2283, 64)], 10, False),
    "colgado": (462, [(313, 479), (975, 479), (1553, 479), (2283, 479)], 5, True),
    "subir_rama": (910, [(251, 927), (767, 852), (1291, 828), (1805, 786), (2341, 753)], 8, False),
    "agachado_rama": (1357, [(767, 1185)], 1, False),
    "mirar_abajo": (1357, [(1292, 1209)], 1, False),
    "bajar_rama": (1357, [(1798, 1233)], 1, False),
}


def nino_ramas():
    al = alfa(F("personajes", "nino_ramas.png"))   # la rama guía es gris: alfa() la deja afuera
    n, lab, st, _ = cv2.connectedComponentsWithStats(cv2.dilate((al > 0).astype(np.uint8), np.ones((9, 9), np.uint8)))
    k = ALTO_NINO * 1.25 / 328                     # colgado con los brazos arriba mide 1,25 veces su altura

    def pieza(x, y):
        i = int(lab[y + 40, x + 40]) or next(j for j in range(1, n) if abs(st[j][0] - x) < 3 and abs(st[j][1] - y) < 3)
        x0, y0, w, h, _ = st[i]
        return (al * (lab == i))[y0:y0 + h, x0:x0 + w], x0, y0

    for nombre, (barra, piezas, fps, bucle) in RAMAS.items():
        cuadros, anclas = [], []
        for x, y in piezas:
            c, x0, y0 = pieza(x, y)
            cerca = c[max(0, barra - y0 - 20):max(0, barra - y0 + 20)]   # manos o pies sobre la rama
            cols = np.nonzero(cerca.max(0) > 0)[0] if cerca.size else []
            ax = float(np.mean(cols)) if len(cols) else centro_cuerpo(c)
            cuadros.append(c)
            anclas.append((ax, barra - y0))
        animacion(f"personajes/nino/animaciones/{nombre}", cuadros, k, fps, bucle, anclas)


def nino_aterrizar_fuerte():
    fuerte, trastabillar = separar(alfa(F("personajes", "nino_aterrizar_fuerte.png")), min_alto=100, unir=9, dist_fila=150)
    k = ALTO_NINO / trastabillar[4].shape[0]       # el quinto de la segunda fila está de pie
    animacion("personajes/nino/animaciones/aterrizar_fuerte", fuerte, k, 7, False)
    animacion("personajes/nino/animaciones/trastabillar", trastabillar, k, 10, False)


def personas():
    for nombre, (alto, poses) in PERSONAS.items():
        caminar, correr, quietos = separar(alfa(F("personajes", nombre + ".png")), min_alto=100, unir=9, dist_fila=150)
        k = alto * 2 / max(c.shape[0] for c in caminar)   # la hoja tiene una sola escala
        animacion(f"personajes/{nombre}/caminar", caminar, k, 9, True)
        animacion(f"personajes/{nombre}/correr", correr, k, 13, True)
        for pose, c in zip(poses, quietos):
            if pose:
                animacion(f"personajes/{nombre}/{pose}", [c], k, 1, False)
    for pose in ("quieto", "agachado"):   # de dónde sale la luz: la punta de la linterna
        punta_linterna(f"personajes/hombre_linterna/{pose}")
    filas = separar(alfa(F("personajes", "hombres_agachados.png")), min_alto=60, unir=9, dist_fila=150)
    for (nombre, alto, poses), fila in zip(AGACHADOS, filas):
        k = alto * 2 / fila[0].shape[0]
        for pose, c in zip(poses, fila):
            animacion(f"personajes/{nombre}/{pose}", [c], k, 1, False)


# ------------------------------------------------------------- urutau y su árbol seco
ALTO_URUTAU = 230   # en pantalla, posado (va en la capa del frente)


def urutau():
    canta = separar(alfa(F("animales", "urutau_canta.png")), min_alto=100, unir=9)[0]
    h0 = canta[0].shape[0]
    pie = int(h0 * 0.54)   # donde se agarra de la rama, medido desde arriba del cuadro quieto

    def ancla(c):  # x: centro del cuerpo (mitad de abajo, no lo mueve el pico); y: las patas
        abajo = c[c.shape[0] // 2:]
        x = float((abajo.sum(0) * np.arange(c.shape[1])).sum() / max(1.0, abajo.sum()))
        return x, c.shape[0] - (h0 - pie)

    k = ALTO_URUTAU * 2 / h0
    animacion("animales/urutau/posado", canta[:1], k, 1, False, [ancla(canta[0])])
    orden = [1, 2, 3, 4, 5, 6, 7, 0]
    animacion("animales/urutau/cantar", [canta[i] for i in orden], k, 12, False,
              [ancla(canta[i]) for i in orden], [1, 1, 1, 14, 1.4, 1.4, 1.8, 1])
    guardar_json("animales/urutau/animal.json", {"alto": ALTO_URUTAU, "hundir": 0, "velocidad_caminar": 0, "velocidad_correr": 0})


def arbol_seco():
    """Tronco fino y alto con ramas quebradas, para que algo se pose arriba (capa del frente)."""
    t = alfa(F("vegetacion", "frente_1.png"))
    tronco = [p for f in separar(t, min_alto=200, unir=25, dist_fila=300) for p in f][NOMBRES_FRENTE.index("tronco_2")]
    tronco = tronco[int(tronco.shape[0] * 0.05):int(tronco.shape[0] * 0.8)]
    alto = 980
    tronco = cv2.resize(tronco, (int(tronco.shape[1] * alto / tronco.shape[0] * 0.30), alto), interpolation=cv2.INTER_AREA)
    rng = np.random.default_rng(4)   # punta astillada, nunca un corte recto
    punta = [(0, 0)] + [(x, int(abs(np.sin(x * 0.2)) * 22 + rng.integers(0, 16))) for x in range(0, tronco.shape[1] + 1, 8)]
    cv2.fillPoly(tronco, [np.array(punta + [(tronco.shape[1], 0)], np.int32)], 0)
    m = 160
    lienzo = np.zeros((alto + m, tronco.shape[1] + 2 * m), np.float32)
    lienzo[m:, m:m + tronco.shape[1]] = tronco
    cols = np.nonzero(tronco[40] > 128)[0]
    cx = m + (cols[0] + cols[-1]) // 2
    for y0, dx, dy, g in ((80, -110, -120, 12), (120, 90, -80, 10), (400, 150, -150, 16), (450, -100, -60, 10)):
        p = [(cx, m + y0), (cx + dx // 2, m + y0 + dy // 2 - 12), (cx + dx, m + y0 + dy)]
        for i in range(2):
            cv2.line(lienzo, p[i], p[i + 1], 255, max(3, g - 6 * i), cv2.LINE_AA)
    guardar_png("vegetacion/frente/arbol_seco.png", lienzo)
    guardar_json("vegetacion/frente/arbol_seco.json", {"punta": [int(cx), m + 24]})


if __name__ == "__main__":
    fondo_total(); print("fondo total")
    arboles(); print("árboles")
    vegetacion(); print("vegetación")
    nino(); print("niño")
    animales(); print("animales")
    hojas(); print("hojas")
    agua(); print("agua")
    pecari(); print("pecarí")
    arboles_trepar(); print("árboles para trepar")
    nino_caer(); print("niño cae")
    nino_ramas(); print("niño en ramas")
    nino_aterrizar_fuerte(); print("niño aterriza fuerte")
    personas(); print("personas")
    urutau(); print("urutau")
    arbol_seco(); print("árbol seco")
