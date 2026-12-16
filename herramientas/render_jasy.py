#!/usr/bin/env python3
"""El Jasy Jateré en 3D (Mixamo "With Skin") -> cuadros en silueta, con su vara.

La vara se agrega acá (no viene en el modelo):
  aparecer (Standing): horizontal, agarrada con la mano del otro lado (la que no se ve).
  caminar (Walk): agarrada del medio, casi horizontal, se mueve y gira con la mano.
  correr (Running): agarrada del medio, inclinada hacia adelante, sigue la mano.
Uso: python3 herramientas/render_jasy.py
"""
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy
import numpy as np
import render_3d as R
from mathutils import Matrix, Vector
from PIL import Image

ORIGEN = "fuentes/3d/jasy"
DESTINO = "personajes/jasy_jatere"
ALTO = 0.82          # alto del modelo parado (m)
ALTO_JUEGO = 115.0   # alto en el juego (px): un poco más chico que el niño
LARGO = ALTO * 0.8   # la vara
ANIMS = {
    "aparecer": {"fbx": "Standing.fbx", "vara": "otra", "paso": 2, "fps": 15, "bucle": False},
    "caminar": {"fbx": "Walk.fbx", "vara": "mano", "paso": 2, "fps": 15, "bucle": True},
    "correr": {"fbx": "Running.fbx", "vara": "fija", "paso": 1, "fps": 30, "bucle": True},
}


def agarre(arm, lado="Right"):   # donde se cierran los dedos: ahí pasa la vara
    return (R.hueso(arm, lado + "HandMiddle2") + R.hueso(arm, lado + "HandRing2")) / 2


def inclinada(frente, grados):
    d = (frente * math.cos(math.radians(grados)) + Vector((0, 0, 1)) * math.sin(math.radians(grados))).normalized()
    return Vector((0, 0, 1)).rotation_difference(d).to_matrix().to_4x4()


def render(nombre, cfg, tmp):
    arm, sc, co = R.escena(os.path.join(ORIGEN, cfg["fbx"]))
    if not R.FRENTE:
        R.FRENTE.append(R.adelante(arm, sc))
    frente = R.FRENTE[0]
    der = R.camara(co, frente)
    f0, f1 = map(int, arm.animation_data.action.frame_range)
    bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=ALTO * 0.012, depth=LARGO)
    v = bpy.context.active_object
    if cfg["vara"] == "mano":
        sc.frame_set(f0)
        v.parent = arm
        v.parent_type = "BONE"
        v.parent_bone = "mixamorig:RightHand"
        bpy.context.view_layer.update()
        v.matrix_world = Matrix.Translation(agarre(arm)) @ inclinada(frente, 12)
    imgs = []
    for i, f in enumerate(range(f0, f1, cfg["paso"])):
        sc.frame_set(f)
        if cfg["vara"] == "otra":
            v.matrix_world = Matrix.Translation(agarre(arm, "Left")) @ inclinada(frente, 5)
        elif cfg["vara"] == "fija":
            v.matrix_world = Matrix.Translation(agarre(arm)) @ inclinada(frente, 35)
        sc.render.filepath = os.path.join(tmp, f"{i:03d}.png")
        bpy.ops.render.render(write_still=True)
        imgs.append(np.array(Image.open(sc.render.filepath).convert("RGBA")))
    ancla = R.a_pantalla(Vector((0, 0, 0)), der)
    R.guardar(nombre, cfg, imgs, ancla, DESTINO, (0, 0), [[0, 0]] * len(imgs))
    ruta = os.path.join(DESTINO, nombre, "anim.json")
    d = json.load(open(ruta))
    d["escala"] = round(ALTO_JUEGO / (ALTO * R.PX_M), 4)
    d.pop("mano", None)
    json.dump(d, open(ruta, "w"), indent="\t")


def main():
    tmp = "/tmp/render_jasy"
    os.makedirs(tmp, exist_ok=True)
    for nombre, cfg in ANIMS.items():
        render(nombre, cfg, tmp)


if __name__ == "__main__":
    main()
