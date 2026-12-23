"""Arma las animaciones de los animales a partir de las láminas de Oscar
(fuentes/animales/fauna_N.png: una fila por animal, 6 poses).
Cada animación es una carpeta animales/<animal>/<anim>/ con cuadros NN.png y anim.json.
No pisa las animaciones hechas con Blender (jaguar/caminar, tapir/caminar...).

Uso (desde la raíz):  python3 herramientas/importar_fauna.py [animal ...]   (sin nombres, todos)
"""
import json
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cortar_lamina import cortar  # noqa: E402

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PAD = 6

# animal: (lámina, fila, escala, alto en el juego, {anim: (poses, fps, bucle, modo)})
# escala: un número, o (medida, px en el juego, pose) para calcularla: ("ancho", 160, 1)
# modo: "suelo" (pies abajo, alineado por el hocico) o "aire" (centrado)
FAUNA = {
    "jaguar": ("fauna_1", 0, 0.527, None, {"agachado": ([0], 1, True, "suelo")}),
    "tucan": ("fauna_1", 1, 0.28, 55, {
        "posado": ([0, 1], 1.2, True, "suelo"), "despegar": ([2], 1, False, "aire"),
        "volar": ([3, 4, 5], 8, True, "aire")}),
    "carpincho": ("fauna_1", 2, 0.48, 78, {
        "sentado": ([0], 1, True, "suelo"), "caminar": ([1, 2, 3], 5, True, "suelo"),
        "correr": ([3, 4], 7, True, "suelo"), "nadar": ([5], 1, True, "suelo")}),
    "oso_hormiguero": ("fauna_1", 3, 0.56, 85, {
        "caminar": ([0, 1, 2], 4, True, "suelo"), "erguido": ([3, 4], 2, True, "suelo"),
        "correr": ([5, 2], 6, True, "suelo")}),
    "tapir": ("fauna_1", 4, 0.63, None, {"correr": ([4, 5], 6, True, "suelo")}),
    "coati": ("fauna_1", 5, 0.43, 60, {
        "caminar": ([0, 1, 2], 6, True, "suelo"), "correr": ([3, 5], 8, True, "suelo"),
        "saltar": ([4], 1, False, "suelo")}),
    "yacare": ("fauna_2", 0, 1.15, 60, {
        "quieto": ([0], 1, True, "suelo"), "caminar": ([1, 2, 3, 4], 5, True, "suelo"),
        "boca": ([5], 1, False, "suelo")}),
    "murcielago": ("fauna_2", 1, 0.38, 60, {
        "colgado": ([0], 1, True, "aire"), "volar": ([1, 2, 3, 4, 5], 12, True, "aire")}),
    "buho": ("fauna_2", 2, 0.46, 62, {
        "posado": ([0], 1, True, "suelo"), "volar": ([1, 2, 3, 4, 5], 9, True, "aire")}),
    "grulla": ("fauna_2", 3, 0.9, 140, {
        "parada": ([0], 1, True, "suelo"), "caminar": ([1, 2], 3, True, "suelo"),
        "despegar": ([3], 1, False, "aire"), "volar": ([4, 5], 4, True, "aire")}),
    "mono": ("fauna_2", 4, 0.53, 62, {
        "sentado": ([0], 1, True, "suelo"), "caminar": ([1, 2], 4, True, "suelo"),
        "agazapado": ([3], 1, False, "suelo"), "saltar": ([4, 5], 6, False, "aire")}),
    "mono_capuchino": ("fauna_3", 0, ("ancho", 95, 1), 60, {
        "sentado": ([0], 1, True, "suelo"), "caminar": ([1, 2], 4, True, "suelo"),
        "saltar": ([3, 4], 6, False, "aire"), "colgado": ([5], 1, True, "aire")}),
    "picaflor": ("fauna_3", 1, ("ancho", 34, 0), 26, {
        "volar": ([0, 1, 2, 5], 14, True, "aire"), "avanzar": ([3, 4], 10, True, "aire")}),
    "polilla": ("fauna_3", 2, ("ancho", 34, 0), 20, {
        "posada": ([0], 1, True, "aire"), "volar": ([1, 2, 3, 4, 5], 12, True, "aire")}),
    "grillo": ("fauna_3", 3, ("ancho", 30, 0), 14, {
        "quieto": ([0], 1, True, "suelo"), "caminar": ([1, 2, 5], 8, True, "suelo"),
        "saltar": ([3, 4], 6, False, "suelo")}),
    "rana": ("fauna_3", 4, ("ancho", 34, 0), 24, {
        "quieta": ([0, 5], 0.5, True, "suelo"), "saltar": ([1, 2, 3, 4], 10, False, "suelo")}),
    "sapo": ("fauna_3", 5, ("ancho", 44, 0), 28, {
        "quieto": ([0, 5], 0.4, True, "suelo"), "caminar": ([1, 2, 3, 4], 5, True, "suelo")}),
    "serpiente": ("fauna_3", 6, ("ancho", 170, 2), 30, {
        "enroscada": ([0], 1, True, "suelo"), "reptar": ([1, 2, 3, 4, 5], 6, True, "suelo")}),
    "aguila": ("fauna_4", 0, ("alto", 105, 0), 105, {
        "posada": ([0], 1, True, "suelo"), "despegar": ([1, 2], 6, False, "suelo"),
        "volar": ([3, 4, 5], 6, True, "aire")}),
    "alacran": ("fauna_4", 1, ("ancho", 42, 0), 26, {
        "caminar": ([0, 1, 2, 5], 8, True, "suelo"), "atacar": ([3, 4], 6, False, "suelo")}),
    "arana": ("fauna_4", 2, ("ancho", 44, 0), 24, {
        "caminar": ([0, 1, 2, 4, 5], 9, True, "suelo"), "amenaza": ([3], 1, False, "suelo")}),
    "cascabel": ("fauna_4", 3, ("ancho", 150, 0), 50, {
        "enroscada": ([0, 1, 2], 2, True, "suelo"), "atacar": ([3], 1, False, "suelo"),
        "reptar": ([4, 5], 4, True, "suelo")}),
    # peces: derecho, cola a un lado, derecho, cola al otro
    "pirana": ("peces_1", 2, ("ancho", 36, 0), 22, {
        "nadar": ([0, 5], 4, True, "aire"), "morder": ([0, 1, 2, 3, 4, 5], 12, False, "aire")}),
    "dorado": ("peces_2", 0, ("ancho", 95, 0), 38, {"nadar": ([0, 1, 5, 2], 6, True, "aire")}),
    "surubi": ("peces_2", 1, ("ancho", 135, 0), 52, {"nadar": ([0, 1, 5, 2], 4, True, "aire")}),
    "pacu": ("peces_2", 2, ("ancho", 66, 0), 38, {"nadar": ([0, 1, 5, 2], 5, True, "aire")}),
    "mojarra": ("peces_2", 3, ("ancho", 26, 0), 14, {"nadar": ([0, 1, 5, 2], 9, True, "aire")}),
}
def huye(lamina, fila, alto, fps, pose=0):
    return (lamina, fila, ("alto", alto, pose), alto, {"huir": ([0, 1, 2, 3, 4, 5], fps, True, "suelo")})


# La estampida del mundo 5: corridas de 6 cuadros, en proporción real (el niño mide 139 px).
HUIDA = {
    "tapir": huye("huida_grandes", 0, 116, 11), "oso_hormiguero": huye("huida_grandes", 1, 90, 11),
    "aguara_guasu": huye("huida_grandes", 2, 128, 12), "carpincho": huye("huida_grandes", 3, 76, 12),
    "coati": huye("huida_chicos", 0, 62, 13), "tatu": huye("huida_chicos", 1, 38, 15),
    "zorro": huye("huida_chicos", 2, 64, 13), "aguti": huye("huida_chicos", 3, 46, 14),
    "nandu": huye("huida_mas", 0, 152, 12), "tapiti": huye("huida_mas", 1, 38, 13),
    "lagarto": huye("huida_mas", 2, 40, 14),
}
DATOS = {   # animal.json de los que no existían
    "tucan": {"velocidad_caminar": 0, "velocidad_correr": 0, "nota": "posado en ramas; vuela de fondo"},
    "carpincho": {"velocidad_caminar": 60, "velocidad_correr": 300, "nota": "tranquilo; huye si hacés ruido"},
    "oso_hormiguero": {"velocidad_caminar": 55, "velocidad_correr": 260, "nota": "se para en dos patas si lo asustan"},
    "coati": {"velocidad_caminar": 90, "velocidad_correr": 380, "nota": "anda en grupo, cola parada"},
    "yacare": {"velocidad_caminar": 40, "velocidad_correr": 0, "nota": "en los charcos: acecha y muerde"},
    "murcielago": {"velocidad_caminar": 0, "velocidad_correr": 0, "nota": "colonias: atacan si no vas en sigilo"},
    "buho": {"velocidad_caminar": 0, "velocidad_correr": 0, "nota": "ñakurutú: avisa ululando y se va volando"},
    "grulla": {"velocidad_caminar": 40, "velocidad_correr": 0, "nota": "camina en los esteros y se va volando"},
    "mono": {"velocidad_caminar": 80, "velocidad_correr": 0, "nota": "carayá: en las copas y el suelo"},
    "mono_capuchino": {"velocidad_caminar": 90, "velocidad_correr": 0, "nota": "ka'i: trepa y se cuelga de la cola"},
    "picaflor": {"velocidad_caminar": 0, "velocidad_correr": 0, "nota": "mainumby: queda quieto en el aire junto a las flores"},
    "polilla": {"velocidad_caminar": 0, "velocidad_correr": 0, "nota": "vuela alrededor de la luz (fuego, luna)"},
    "grillo": {"velocidad_caminar": 30, "velocidad_correr": 0, "nota": "en el pasto; salta si te acercás"},
    "rana": {"velocidad_caminar": 0, "velocidad_correr": 0, "nota": "junto a los charcos; salta al agua"},
    "sapo": {"velocidad_caminar": 25, "velocidad_correr": 0, "nota": "kururu: lento, en el camino de noche"},
    "serpiente": {"velocidad_caminar": 70, "velocidad_correr": 0, "nota": "cruza el camino"},
    "aguila": {"velocidad_caminar": 0, "velocidad_correr": 0, "nota": "harpía: posada en una rama alta; se va volando"},
    "alacran": {"velocidad_caminar": 35, "velocidad_correr": 0, "nota": "pica si lo pisás"},
    "arana": {"velocidad_caminar": 45, "velocidad_correr": 0, "nota": "ñandu guasu: se levanta amenazando"},
    "pirana": {"velocidad_caminar": 60, "velocidad_correr": 260, "nota": "en cardumen; muerde"},
    "dorado": {"velocidad_caminar": 70, "velocidad_correr": 300, "nota": "solo o de a dos; rápido"},
    "surubi": {"velocidad_caminar": 35, "velocidad_correr": 160, "nota": "solo, lento, cerca del fondo"},
    "pacu": {"velocidad_caminar": 40, "velocidad_correr": 180, "nota": "de a pocos, a media agua"},
    "mojarra": {"velocidad_caminar": 50, "velocidad_correr": 260, "nota": "cardumen; se abre cuando pasa el niño"},
    "cascabel": {"velocidad_caminar": 40, "velocidad_correr": 0, "nota": "mbói chini: enroscada; ataca si pasás cerca"},
}


def lienzo(poses, modo):
    """Pone las poses en lienzos iguales: suelo = pies abajo y hocico a la derecha alineado."""
    w = max(p.shape[1] for p in poses) + 2 * PAD
    h = max(p.shape[0] for p in poses) + 2 * PAD
    cuadros = []
    for p in poses:
        c = np.zeros((h, w), np.float32)
        if modo == "suelo":
            x0, y0 = w - PAD - p.shape[1], h - PAD - p.shape[0]
        else:
            x0, y0 = (w - p.shape[1]) // 2, (h - p.shape[0]) // 2
        c[y0:y0 + p.shape[0], x0:x0 + p.shape[1]] = p
        cuadros.append(c)
    ancla = [int(w - PAD - poses[0].shape[1] * 0.5), h - PAD] if modo == "suelo" else [w // 2, h // 2]
    return cuadros, ancla


def guardar(animal, anim, cuadros, cfg):
    d = os.path.join(RAIZ, "animales", animal, anim)
    os.makedirs(d, exist_ok=True)
    for f in os.listdir(d):
        if f.endswith(".png") or f.endswith(".import"):
            os.remove(os.path.join(d, f))
    for i, c in enumerate(cuadros):
        img = np.zeros(c.shape + (2,), np.uint8)
        img[..., 1] = (np.clip(c, 0, 1) * 255).astype(np.uint8)
        Image.fromarray(img, "LA").save(os.path.join(d, "%02d.png" % i))
    with open(os.path.join(d, "anim.json"), "w") as f:
        json.dump(cfg, f, indent="\t")


def yacare_agua(poses, escala):
    """El yacaré en el charco: 'acecho' asoma solo el lomo y los ojos; 'morder' sale,
    abre la boca, cierra de golpe (cuadro 4) y se vuelve a hundir. Ancla = la superficie."""
    quieto, boca = poses[0], poses[5]
    asoma = [(quieto, 0.3), (quieto, 0.5), (boca, 0.78), (boca, 0.85), (quieto, 0.85), (quieto, 0.6), (quieto, 0.35)]
    w = max(quieto.shape[1], boca.shape[1]) + 2 * PAD
    h = max(quieto.shape[0], boca.shape[0]) * 2 + 2 * PAD
    agua = h // 2
    def poner(p, f):
        c = np.zeros((h, w), np.float32)
        y0 = int(agua - p.shape[0] * f)
        c[y0:y0 + p.shape[0], w - PAD - p.shape[1]:w - PAD] = p
        c[agua + 3:] = 0          # bajo el agua no hay nada: ni patas ni panza (el agua no tapa del todo)
        return c
    ancla = [int(w - PAD - quieto.shape[1] * 0.5), agua]
    guardar("yacare", "acecho", [poner(quieto, 0.3), poner(quieto, 0.33)],
            {"fps": 1.2, "bucle": True, "ancla": ancla, "escala": escala})
    guardar("yacare", "morder", [poner(p, f) for p, f in asoma],
            {"fps": 10, "bucle": False, "ancla": ancla, "escala": escala, "momento": 4,
             "duraciones": [1, 1, 1, 1.6, 1, 1, 1]})


def buho_ulular(pose, escala):
    """Infla el pecho y se estira al ulular (la misma pose, apenas aplastada y estirada)."""
    cuadros = []
    for sy in (1.0, 0.94, 1.07, 1.03, 1.0):
        sx = 1.0 / sy ** 0.5
        im = Image.fromarray((pose * 255).astype(np.uint8)).resize(
            (int(pose.shape[1] * sx), int(pose.shape[0] * sy)), Image.LANCZOS)
        cuadros.append(np.array(im).astype(np.float32) / 255.0)
    c, ancla = lienzo(cuadros, "suelo")
    guardar("buho", "ulular", c, {"fps": 6, "bucle": False, "ancla": ancla, "escala": escala})


def main():
    pedidos = sys.argv[1:] or list(FAUNA)
    tabla = FAUNA
    if pedidos[0] == "huida":            # python3 herramientas/importar_fauna.py huida [animal ...]
        tabla = HUIDA
        pedidos = pedidos[1:] or list(HUIDA)
    elegidos = {a: v for a, v in tabla.items() if a in pedidos}
    filas = {}   # cada lámina tiene tantas filas como la última fila que usa FAUNA
    for lam, fila, *_ in tabla.values():
        filas[lam] = max(filas.get(lam, 0), fila + 1)
    usadas = {v[0] for v in elegidos.values()}
    ruta = lambda k: next(r for r in (os.path.join(RAIZ, "fuentes", "animales", k + e) for e in (".png", ".jpg")) if os.path.exists(r))
    laminas = {k: cortar(ruta(k), n, 6) for k, n in filas.items() if k in usadas}
    for animal, (lam, fila, escala, alto, anims) in elegidos.items():
        poses = laminas[lam][fila]
        if isinstance(escala, tuple):   # (medida, px en el juego, pose de referencia)
            medida, px, ref = escala
            escala = round(px / poses[ref].shape[1 if medida == "ancho" else 0], 4)
        for anim, (idx, fps, bucle, modo) in anims.items():
            cuadros, ancla = lienzo([poses[i] for i in idx], modo)
            guardar(animal, anim, cuadros, {"fps": fps, "bucle": bucle, "ancla": ancla, "escala": escala})
        if animal == "yacare":
            yacare_agua(poses, escala)
        if animal == "buho":
            buho_ulular(poses[0], escala)
        if animal in DATOS and tabla is FAUNA:
            d = {"alto": alto, "hundir": 0.05 if animal == "buho" else 0.2}   # el búho, parado sobre una roca
            d.update(DATOS[animal])
            with open(os.path.join(RAIZ, "animales", animal, "animal.json"), "w") as f:
                json.dump(d, f, indent="\t")
        print("listo:", animal, list(anims))


if __name__ == "__main__":
    main()
