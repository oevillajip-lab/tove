"""Corta las láminas de arte del Mundo 3 (fuentes/mundo3_arte/) y guarda cada pieza donde la
usa el juego. Cada lámina es una fila de piezas, de izquierda a derecha. Después deja todo
en silueta plena (rellena líneas internas).

Uso (desde la raíz):  python3 herramientas/importar_mundo3.py
"""
import json
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cortar_lamina import cortar          # noqa: E402
from importar_fauna import lienzo, guardar  # noqa: E402
from rellenar_lineas import rellenar, macizar  # noqa: E402

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FUENTE = os.path.join(RAIZ, "fuentes", "mundo3_arte")

# lámina: (cantidad, [destinos]) — un destino por pieza (ruta relativa a la raíz, sin .png)
PIEZAS = {
    "piedras": (6, ["objetos/piedras/piedra_%d" % i for i in range(1, 7)]),
    "bloque_cuna": (4, ["objetos/bloque/cuna", "objetos/bloque/sostenido", "objetos/bloque/cayendo",
                        "objetos/bloque/asentado"]),
    "rama_quiebra": (3, ["objetos/rama/entera", "objetos/rama/quebrada", "objetos/rama/caida"]),
    "lianas_rotas": (3, ["vegetacion/colgantes/liana_rota_1", "vegetacion/colgantes/liana_rota_2",
                         "vegetacion/colgantes/liana_rota_3"]),
    "raices": (3, ["vegetacion/colgantes/raices_1", "vegetacion/colgantes/raices_2", "vegetacion/colgantes/raices_3"]),
    "grava": (1, ["vegetacion/suelo/grava"]),
    "frutas": (4, ["objetos/frutas/racimo", "objetos/frutas/fruta_1", "objetos/frutas/fruta_2", "objetos/frutas/fruta_3"]),
}
# animaciones nuevas de animales que ya están en la biblioteca:
# lámina: (cantidad, animal, animación, fps, bucle, modo, [medida, animación de referencia])
ANIMS = {
    "harpia_picado": (3, "aguila", "picado", 6, False, "aire", ["ancho", "volar"]),
    "kai_sacudir": (2, "mono_capuchino", "sacudir", 6, True, "suelo", ["alto", "caminar"]),
    "caraya_aullar": (2, "mono", "aullar", 3, True, "suelo", ["alto", "sentado"]),
}


def png(a, ruta):
    img = np.zeros(a.shape + (2,), np.uint8)
    img[..., 1] = (np.clip(a, 0, 1) * 255).astype(np.uint8)
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    Image.fromarray(img, "LA").save(ruta)


def medida(animal, anim, cual):
    """Cuánto mide en el juego una animación que ya existe (su primer cuadro)."""
    d = os.path.join(RAIZ, "animales", animal, anim)
    cfg = json.load(open(os.path.join(d, "anim.json")))
    a = np.array(Image.open(os.path.join(d, "00.png")).convert("RGBA"))[..., 3] > 128
    ys, xs = np.nonzero(a)
    px = (xs.max() - xs.min()) if cual == "ancho" else (ys.max() - ys.min())
    return px * float(cfg.get("escala", 1.0))


def main():
    for lam, (n, destinos) in PIEZAS.items():
        piezas = cortar(os.path.join(FUENTE, lam + ".png"), 1, n)[0]
        for a, d in zip(piezas, destinos):
            ruta = os.path.join(RAIZ, d + ".png")
            png(a, ruta)
            macizar(ruta)
            rellenar(ruta, 12.0, 3)
        print("listo:", lam, len(piezas))
    for lam, (n, animal, anim, fps, bucle, modo, (cual, ref)) in ANIMS.items():
        poses = cortar(os.path.join(FUENTE, lam + ".png"), 1, n)[0]
        cuadros, ancla = lienzo(poses, modo)
        p0 = poses[0] > 0.5
        ys, xs = np.nonzero(p0)
        px = (xs.max() - xs.min()) if cual == "ancho" else (ys.max() - ys.min())
        escala = round(medida(animal, ref, cual) / px, 4)
        guardar(animal, anim, cuadros, {"fps": fps, "bucle": bucle, "ancla": ancla, "escala": escala})
        for f in os.listdir(os.path.join(RAIZ, "animales", animal, anim)):
            if f.endswith(".png"):
                ruta = os.path.join(RAIZ, "animales", animal, anim, f)
                macizar(ruta)
                rellenar(ruta, 14.0, 4)
        print("listo:", animal, anim, "escala", escala)


if __name__ == "__main__":
    main()
