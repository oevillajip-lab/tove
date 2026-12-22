#!/usr/bin/env python3
"""El Kurupí en 3D (Mixamo "With Skin") -> cuadros en silueta, con su lanza.

La lanza (palo, punta de piedra y plumas) se agrega acá, como la leña del niño: sigue la mano izquierda en cada
cuadro. En "lanza" va su inclinación (grados: 0 apunta adelante, 90 arriba) por cuadro del FBX.
Al modelo se le quita la liana suelta: en los saltos se estiraba hacia adelante y en silueta se leía mal.

Uso (pip install bpy; sin pantalla, con xvfb-run -a): python3 herramientas/render_kurupi.py [nombre ...]
"pies": altura fija de los pies, para cuando lo más bajo es una mano.
anim.json: "punta" (la punta de la lanza en cada cuadro) y "momento" (el cuadro del lanzazo).
"""
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy
import numpy as np
import render_3d as R
from mathutils import Vector
from PIL import Image, ImageDraw

ORIGEN, DESTINO = "fuentes/3d/kurupi", "mitos/kurupi"
R.PX_M, R.LADO = 300.0, 900
FRENTE = Vector((0, -1, 0))     # hacia dónde corre
ALTO = 0.80                     # parado, encorvado (m)
ALTO_JUEGO = 230.0              # un adulto al lado del niño (139)
LARGO, AGARRE = 0.78, 0.36      # la lanza (m), y a qué parte del palo, desde atrás, va la mano
FINO = 3

ANIMS = {
    "levantarse": {"fbx": "Stand.fbx", "pies": -0.02, "cuadros": range(14, 95, 3), "fps": 10, "bucle": False, "lanza": [(14, 10), (28, 14), (46, 82), (94, 84)]},
    "correr": {"fbx": "Standard_Run.fbx", "cuadros": range(1, 23), "fps": 30, "bucle": True, "lanza": [(1, 10), (12, 18), (23, 10)]},
    "caminar": {"fbx": "Stand.fbx", "de": "fuentes/3d/pombero/walking.fbx", "n": 22, "fps": 15, "bucle": True, "lanza": [(0, 80), (999, 80)]},
    "salto_corriendo": {"fbx": "Running_Jump.fbx", "cuadros": range(1, 28, 2), "fps": 15, "bucle": False, "lanza": [(1, 10), (9, 34), (18, 12), (28, 10)]},
    "salto_quieto": {"fbx": "Jumping.fbx", "cuadros": range(1, 59, 3), "fps": 10, "bucle": False, "lanza": [(1, 82), (9, 40), (20, 60), (42, 35), (58, 82)]},
    "lanzazo": {"fbx": "Standing_Torch_Melee_Attack_03.fbx", # clava, sostiene y se endereza: se saltea la parte agachada (28 a 47), donde la lanza se perdía entre las piernas
                "cuadros": [*range(1, 25, 2), 25, 26, 26, 26, 26, 26, 27, *range(49, 107, 2)], "fps": 15, "bucle": False, "momento": 12,
                "lanza": [(1, 82), (13, 12), (21, -4), (25, -30), (27, -22), (49, -12), (55, 55), (64, 82), (106, 82)]},
}


def entre(claves, f):
    for (a, x), (b, y) in zip(claves, claves[1:]):
        if f <= b:
            k = max(0.0, (f - a) / (b - a))
            return x + (y - x) * k * k * (3 - 2 * k)
    return claves[-1][1]


def sin_liana():
    """La liana suelta quedó pegada a un dedo: se saca todo lo que ese dedo arrastra, aunque sea un poco
    (si no, queda una punta estirada saliendo de la cadera)."""
    m = [o for o in bpy.data.objects if o.type == "MESH"][0]
    v0 = min(m.data.vertices, key=lambda v: v.co.x)          # la hoja más salida es de la liana
    g = max(v0.groups, key=lambda k: k.weight).group
    print("liana pegada a", m.vertex_groups[g].name)
    fuera = {v.index for v in m.data.vertices if any(k.group == g and k.weight > 0.01 for k in v.groups)}
    import bmesh
    b = bmesh.new()
    b.from_mesh(m.data)
    b.verts.ensure_lookup_table()
    bmesh.ops.delete(b, geom=[b.verts[i] for i in fuera], context="VERTS")
    b.to_mesh(m.data)
    b.free()
    return m


def piso(m):
    """El punto más bajo del cuerpo en este cuadro."""
    ev = m.evaluated_get(bpy.context.evaluated_depsgraph_get())
    v = np.empty(len(ev.data.vertices) * 3)
    ev.data.vertices.foreach_get("co", v)
    w = np.array(ev.matrix_world)
    return float((v.reshape(-1, 3) @ w[2, :3] + w[2, 3]).min())


def lanza(im, mano, grados, vuelo):
    """Palo apenas torcido, punta de piedra y plumas que cuelgan y quedan atrás con el movimiento."""
    a = math.radians(grados)
    eje, lado = np.array([math.cos(a), -math.sin(a)]), np.array([math.sin(a), math.cos(a)])
    suelo = R.LADO / 2 + 0.6 * R.PX_M                         # la cola nunca entra en el piso: la mano corre por el palo
    mano = (mano[0], min(mano[1], suelo - 0.02 * R.PX_M))
    cola = mano[1] + math.sin(a) * LARGO * AGARRE * R.PX_M
    if a > 0.05 and cola > suelo:
        mano = np.array(mano) + eje * (cola - suelo) / math.sin(a)
    m = lambda d, l=0.0: tuple((np.array(mano) + (eje * d + lado * l) * R.PX_M) * FINO)
    capa = Image.new("L", (R.LADO * FINO, R.LADO * FINO), 0)
    d = ImageDraw.Draw(capa)
    atras, punta = -LARGO * AGARRE, LARGO * (1 - AGARRE)
    pasos = np.linspace(atras, punta - 0.10, 14)
    tuerce = [0.006 * math.sin(p * 9.0) + 0.003 * math.sin(p * 23.0) for p in pasos]
    grueso = [0.0085 + 0.0025 * (p - atras) / LARGO for p in pasos]
    d.polygon([m(p, t - g) for p, t, g in zip(pasos, tuerce, grueso)] + [m(p, t + g) for p, t, g in reversed(list(zip(pasos, tuerce, grueso)))], fill=255)
    b = punta - 0.125                                        # piedra tallada: ancha abajo, filo irregular
    d.polygon([m(b, 0.012), m(b + 0.022, 0.030), m(b + 0.055, 0.026), m(b + 0.075, 0.019), m(punta, 0.0),
               m(b + 0.080, -0.020), m(b + 0.050, -0.027), m(b + 0.020, -0.031), m(b, -0.012)], fill=255)
    for i in range(4):                                       # la atadura
        c = np.array(m(b - 0.008 * i, tuerce[-1]))
        d.ellipse([*(c - 0.015 * R.PX_M * FINO), *(c + 0.015 * R.PX_M * FINO)], fill=255)
    for i, (donde, largo, abre) in enumerate([(0.030, 0.150, -0.34), (0.040, 0.175, -0.10), (0.052, 0.140, 0.14), (0.070, 0.115, 0.36)]):
        base = np.array(m(b - donde, 0.008))
        cae = np.array([-vuelo[0], 1.0 - vuelo[1]])          # el peso, y lo que se atrasa al moverse
        cae = cae / np.linalg.norm(cae)
        g = math.atan2(cae[1], cae[0]) + abre
        u, w = np.array([math.cos(g), math.sin(g)]), np.array([-math.sin(g), math.cos(g)])
        l = largo * R.PX_M * FINO
        borde = [(0, 0.012), (0.25, 0.05), (0.55, 0.095), (0.82, 0.085), (1.0, 0.0)]
        curva = lambda t: w * l * 0.10 * t * t * (1 if i % 2 else -1)
        izq = [tuple(base + u * l * t + w * l * k + curva(t)) for t, k in borde]
        der = [tuple(base + u * l * t - w * l * k * 0.8 + curva(t)) for t, k in borde]
        d.polygon(izq + der[::-1], fill=255)
    capa = np.array(capa.resize((R.LADO, R.LADO), Image.LANCZOS))
    im[:, :, 3] = np.maximum(im[:, :, 3], capa)
    im[:, :, :3] = 0
    return m(punta)[0] / FINO, m(punta)[1] / FINO


def render(nombre, cfg, tmp):
    arm, sc, co = R.escena(os.path.join(ORIGEN, cfg["fbx"]))
    if "de" in cfg:
        a, b = R.prestada(arm, cfg["de"])
        cfg["cuadros"] = [round(a + (b - a) * i / cfg["n"]) for i in range(cfg["n"])]
    malla = sin_liana()
    R.camara(co, FRENTE)
    quieta = co.location.copy()
    datos = []
    for i, f in enumerate(cfg["cuadros"]):
        sc.frame_set(f)
        avance, bajo = R.hueso(arm, "Hips").dot(FRENTE), cfg.get("pies", piso(malla))
        co.location = quieta + FRENTE * avance + Vector((0, 0, bajo))     # siempre apoyado: la altura la da el juego
        sc.render.filepath = os.path.join(tmp, f"{i:03d}.png")
        bpy.ops.render.render(write_still=True)
        x, y = R.a_pantalla((R.hueso(arm, "LeftHandMiddle1") + R.hueso(arm, "LeftHandMiddle2")) / 2, FRENTE)
        im = np.array(Image.open(sc.render.filepath).convert("RGBA"))
        im[round(R.LADO / 2 + 0.6 * R.PX_M) + 3:, :, 3] = 0    # agachado hunde las manos en el pasto: abajo no se dibuja
        datos.append((im, (x - avance * R.PX_M, y + bajo * R.PX_M), f, avance, bajo))
    imgs, puntas, vuelo = [], [], np.zeros(2)
    n = len(datos)
    vueltas = 2 if cfg["bucle"] else 1                      # en bucle, las plumas ya vienen en movimiento
    for k in range(n * vueltas):
        im, mano, f, _, _ = datos[k % n]
        antes = datos[(k - 1) % n][1] if cfg["bucle"] or k else mano
        empuje = (np.array(mano) - np.array(antes)) / (R.PX_M * 0.035)
        if nombre in ("correr", "salto_corriendo"):
            empuje = empuje + [1.6, 0.0]                    # el aire de la carrera
        vuelo = vuelo * 0.55 + empuje * 0.45
        if k >= n * (vueltas - 1):
            puntas.append(lanza(im, mano, entre(cfg["lanza"], f), vuelo))
            imgs.append(im)
    ancla = R.a_pantalla(Vector((0, 0, 0)), FRENTE)
    R.guardar(nombre, cfg, imgs, ancla, DESTINO, (0, 0), [[0, 0]] * n)
    ruta = os.path.join(DESTINO, nombre, "anim.json")
    d = json.load(open(ruta))
    d["escala"] = round(ALTO_JUEGO / (ALTO * R.PX_M), 4)
    d.pop("mano", None)
    d["punta"] = [[round(p[0] - ancla[0]), round(p[1] - ancla[1])] for p in puntas]
    json.dump(d, open(ruta, "w"), indent="\t")


def main():
    tmp = "/tmp/render_kurupi_" + "_".join(sys.argv[1:] or ["todo"])
    os.makedirs(tmp, exist_ok=True)
    for nombre, cfg in ANIMS.items():
        if len(sys.argv) < 2 or nombre in sys.argv[1:]:
            render(nombre, cfg, tmp)


if __name__ == "__main__":
    main()
