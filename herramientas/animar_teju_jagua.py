#!/usr/bin/env python3
"""Animaciones del Teju Jagua: enorme, lento y pesado (pip install bpy numpy pillow).

El modelo sale de fuentes/3d/teju_jagua/teju_jagua_rig_tripo.fbx; el esqueleto y los pesos se arman acá
(teju_pesos.py) y los movimientos están en teju_poses.py. Las patas que pisan quedan clavadas al suelo: cada anim.json trae "avance" (px del dibujo que
recorre en toda la animación) y "pisadas" (en qué cuadros apoya una pata); el juego mueve el cuerpo con eso.
Todas empiezan y terminan en la misma postura (parado), así se encadenan sin saltos.

    python3 herramientas/animar_teju_jagua.py [animación ...] [--destino=carpeta]
"""
import json, math, sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).parent))
import teju_pesos as tp
from teju_poses import (APOYO, FASES, PASOS_GIRO, TIRON, afirmarse, caminar, dormir, empujar, girar, levantarse, mirar, parado,
                        rugir, soltar)

RAIZ = Path(__file__).resolve().parent.parent
K = 480            # px del dibujo por unidad del modelo (mide ~1 de largo)
FINO = 3           # se dibuja al triple y se achica: borde suave
ESCALA = 1.389     # con tam 2 en el juego: ~800 px de alto
METIDO = 24.0          # px que las cabezas se meten en la roca al empujar


# nombre: (función, cuadros, fps, bucle, avance en unidades del modelo, tirones)
ANIMS = {
    "dormir": (dormir, 16, 5, True, 0.0, 0.0),
    "levantarse": (levantarse, 50, 11, False, 0.0, 0.0),
    "mirar": (mirar, 30, 7, True, 0.0, 0.0),
    "rugir": (rugir, 46, 11, False, 0.0, 0.0),
    "caminar": (caminar, 34, 13, True, 0.105 / APOYO, 0.0),
    "afirmarse": (afirmarse, 10, 9, False, 0.0, 0.0),
    "empujar": (empujar, 32, 12, True, 0.077 / APOYO, TIRON),
    "soltar": (soltar, 12, 8, False, 0.0, 0.0),
    "girar": (girar, 50, 11, False, 0.0, 0.0),
}


def pisadas(nombre, n):
    if nombre in ("caminar", "empujar"):
        return sorted(int(round(f * n)) % n for f in FASES.values())
    if nombre == "girar":
        return [int(n * (j + 0.45 + 0.4 * m) / PASOS_GIRO) for j in range(PASOS_GIRO) for m in (0, 1)][:-1]
    if nombre == "levantarse":
        return [int(n * 0.62), int(n * 0.86)]
    return []


_malla = None


def cuadro(nombre, i):
    """La silueta del cuadro, en un lienzo grande con el suelo y el centro fijos."""
    global _malla
    if _malla is None:
        _malla = tp.Malla()
    f, n, _, bucle, _, _ = ANIMS[nombre]
    v = _malla.posar(f(i / (n if bucle else n - 1)))
    e = K * FINO
    xy = np.stack([tp.LIENZO[0] * e + v[:, 0] * e, tp.LIENZO[1] * e - v[:, 2] * e], 1)
    im = Image.new("L", (int(2 * tp.LIENZO[0] * e), int((tp.LIENZO[1] + 0.08) * e)), 0)
    d = ImageDraw.Draw(im)
    for t in _malla.caras:
        d.polygon([tuple(xy[a]) for a in t], fill=255, outline=255)
    return im.resize((im.width // FINO, im.height // FINO), Image.LANCZOS)


def _uno(a):
    return cuadro(*a)


def contacto(cuadro, ax, ay):
    """Hasta dónde llega adelante, contra el borde de la roca (roca_teju.gd: ANCHO, ALTO), fila por fila: las cabezas
    quedan METIDO px dentro de ella. En píxeles del cuadro, sin contar media roca. (ax, ay): el centro y el piso."""
    alfa = lambda im: np.array(im.convert("RGBA"))[:, :, 3] > 128
    e, cuerpo = ESCALA * 2.0, alfa(cuadro)             # 2.0: TejuJagua.TAM
    roca = alfa(Image.open("objetos/roca_teju.png").resize((296, 228)))
    dist = []
    for fila in range(228):
        k = round((fila - 228 + 12 - 46) / e + ay)      # la roca, 12 px enterrada; él, 46 (Animado.apoyo)
        if roca[fila].any() and 0 <= k < len(cuerpo) and cuerpo[k].any():
            dist.append(np.nonzero(roca[fila])[0].max() - 296 - (np.nonzero(cuerpo[k])[0].min() - ax) * e)
    return round((max(dist) - METIDO) / e, 1)


def main():
    destino = RAIZ / "mitos/teju_jagua"
    for a in sys.argv[1:]:
        if a.startswith("--destino="):
            destino = Path(a.split("=", 1)[1])
    pedidas = [a for a in sys.argv[1:] if not a.startswith("--")] or list(ANIMS)
    tp.Malla()
    with ProcessPoolExecutor() as ex:
        for nombre in pedidas:
            _, n, fps, bucle, largo, tiron = ANIMS[nombre]
            ims = list(ex.map(_uno, [(nombre, i) for i in range(n)]))
            cajas = np.array([m.getbbox() for m in ims])
            x0, y0, x1, y1 = cajas[:, 0].min() - 3, cajas[:, 1].min() - 3, cajas[:, 2].max() + 3, cajas[:, 3].max() + 3
            d = destino / nombre
            d.mkdir(parents=True, exist_ok=True)
            for viejo in d.glob("*.png"):
                viejo.unlink()
            for i, m in enumerate(ims):
                m = m.crop((x0, y0, x1, y1))
                Image.merge("LA", (Image.new("L", m.size, 0), m)).convert("RGBA").save(d / f"{i:02d}.png", optimize=True)
            datos = {"fps": fps, "bucle": bucle, "ancla": [int(tp.LIENZO[0] * K - x0), int(tp.LIENZO[1] * K - y0)], "escala": ESCALA}
            if largo:
                datos["avance"] = round(largo * K, 2)
                datos["tiron"] = tiron
            if nombre == "empujar":
                datos["frente"] = [contacto(m, int(tp.LIENZO[0] * K), int(tp.LIENZO[1] * K)) for m in ims]
            if pisadas(nombre, n):
                datos["pisadas"] = pisadas(nombre, n)
            (d / "anim.json").write_text(json.dumps(datos, indent="\t") + "\n")
            print(nombre, n, "cuadros de", x1 - x0, "x", y1 - y0)


if __name__ == "__main__":
    main()
