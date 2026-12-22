#!/usr/bin/env python3
"""El Yvy Póra en 3D (Mixamo "With Skin") -> cuadros en silueta: un ser de hojas que se levanta del matorral.

"levantarse" es Standing_To_Crouched al revés; volver a ser arbusto es la misma animación hacia atrás.
Al modelo se le quitan los hilos que se estiran entre la mano y la cadera al moverse.

Uso (pip install bpy; sin pantalla, con xvfb-run -a): python3 herramientas/render_yvy_pora.py [nombre ...]
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import json

import bpy
import numpy as np
import render_3d as R
from mathutils import Vector
from PIL import Image

ORIGEN, DESTINO = "fuentes/3d/yvy_pora", "mitos/yvy_pora"
R.PX_M, R.LADO = 260.0, 700
ALTO = 0.97                 # parado (m)
ALTO_JUEGO = 215.0          # más alto que el niño (139)
FRENTE = Vector((0, -1, 0))  # hacia dónde mira el modelo
ESTIRA = 3.2                # un triángulo que se estira más que esto es un hilo suelto

ANIMS = {
    "levantarse": {"fbx": "Standing_To_Crouched.fbx", "n": 16, "al_reves": True, "fps": 22, "bucle": False},
    "correr": {"fbx": "Zombie_Run.fbx", "n": 18, "fps": 26, "bucle": True},
    "caminar": {"fbx": "Walking.fbx", "n": 18, "fps": 18, "bucle": True},
    "atacar": {"fbx": "Zombie_Attack.fbx", "n": 22, "fps": 18, "bucle": False},
    "zarpazo": {"fbx": "Standing_Melee_Attack_Backhand.fbx", "n": 18, "fps": 18, "bucle": False},
}


def puntos(m):
    ev = m.evaluated_get(bpy.context.evaluated_depsgraph_get())
    v = np.empty(len(ev.data.vertices) * 3)
    ev.data.vertices.foreach_get("co", v)
    w = np.array(ev.matrix_world)
    return v.reshape(-1, 3) @ w[:3, :3].T + w[:3, 3]


def sin_hilos(m, sc, cuadros):
    """Saca los triángulos que en algún cuadro se estiran mucho más que en la pose del modelo."""
    import bmesh
    aristas = np.array([e.vertices[:] for e in m.data.edges])
    v0 = np.array([(m.matrix_world @ v.co)[:] for v in m.data.vertices])
    l0 = np.linalg.norm(v0[aristas[:, 0]] - v0[aristas[:, 1]], axis=1) + 0.004
    malas = np.zeros(len(aristas), bool)
    for f in cuadros:
        sc.frame_set(f)
        v = puntos(m)
        l = np.linalg.norm(v[aristas[:, 0]] - v[aristas[:, 1]], axis=1)
        malas |= (l > l0 * ESTIRA) & (l > 0.045)
    b = bmesh.new()
    b.from_mesh(m.data)
    b.edges.ensure_lookup_table()
    bmesh.ops.delete(b, geom=[b.edges[i] for i in np.nonzero(malas)[0]], context="EDGES")
    b.to_mesh(m.data)
    b.free()
    print("hilos sacados:", int(malas.sum()))


def render(nombre, cfg, tmp):
    arm, sc, co = R.escena(os.path.join(ORIGEN, cfg["fbx"]))
    m = max((o for o in bpy.data.objects if o.type == "MESH"), key=lambda o: len(o.data.vertices))
    frente = FRENTE
    f0, f1 = map(int, arm.animation_data.action.frame_range)
    n = cfg["n"]
    lista = [round(f0 + (f1 - f0) * i / (n if cfg["bucle"] else n - 1)) for i in range(n)]
    if cfg.get("al_reves"):
        lista = lista[::-1]
    sin_hilos(m, sc, lista[::2])
    R.camara(co, frente)
    quieta = co.location.copy()
    imgs = []
    for i, f in enumerate(lista):
        sc.frame_set(f)
        avance, bajo = R.hueso(arm, "Hips").dot(frente), puntos(m)[:, 2].min()
        co.location = quieta + frente * avance + Vector((0, 0, bajo))     # siempre apoyado
        sc.render.filepath = os.path.join(tmp, f"{i:03d}.png")
        bpy.ops.render.render(write_still=True)
        im = np.array(Image.open(sc.render.filepath).convert("RGBA"))
        im[:, :, :3] = 0
        imgs.append(im)
    R.guardar(nombre, cfg, imgs, R.a_pantalla(Vector((0, 0, 0)), frente), DESTINO, (0, 0), [[0, 0]] * n)
    ruta = os.path.join(DESTINO, nombre, "anim.json")
    d = json.load(open(ruta))
    d["escala"] = round(ALTO_JUEGO / (ALTO * R.PX_M), 4)
    d.pop("mano", None)
    json.dump(d, open(ruta, "w"), indent="\t")


def main():
    tmp = "/tmp/render_yvy_" + "_".join(sys.argv[1:] or ["todo"])
    os.makedirs(tmp, exist_ok=True)
    for nombre, cfg in ANIMS.items():
        if len(sys.argv) < 2 or nombre in sys.argv[1:]:
            render(nombre, cfg, tmp)


if __name__ == "__main__":
    main()
