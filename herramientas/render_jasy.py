#!/usr/bin/env python3
"""El Jasy Jateré en 3D (Mixamo "With Skin") -> cuadros en silueta, con su vara.

La vara se agrega acá (no viene en el modelo):
  aparecer (Standing): horizontal, agarrada con la mano del otro lado (la que no se ve).
  caminar (Walk): agarrada del medio, casi horizontal, se mueve y gira con la mano.
  girar: media vuelta de verdad (gira el cuerpo en 3D, la cabeza primero) con dos pasitos, desde la última pose de aparecer.
  correr (Running): agarrada del medio, inclinada hacia adelante, sigue la mano.
  bendecir: se inclina con la mano en el pecho, levanta la vara al cielo y la tiende sobre el niño (posturas encadenadas).
Uso: xvfb-run -a python3 herramientas/render_jasy.py [nombres...]
"""
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy
import numpy as np
import render_3d as R
import render_posturas as P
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
    "bendecir": {"fbx": "Standing.fbx", "vara": "gesto", "paso": 1, "fps": 15, "bucle": False},
    "girar": {"fbx": "Standing.fbx", "vara": "giro", "paso": 1, "fps": 30, "bucle": False},
    "correr": {"fbx": "Running.fbx", "vara": "fija", "paso": 1, "fps": 30, "bucle": True},
}
W = "Walk.fbx"
RECTO = {"Spine": 90, "Spine1": 90, "Spine2": 90, "Neck": 85, "Head": 88, "UpLeg": -90, "Leg": -91}
QUIETO = {**RECTO, "RightArm": -78, "RightForeArm": -30, "LeftArm": -88, "LeftForeArm": -75}
REVERENCIA = {"Spine": 66, "Spine1": 58, "Spine2": 52, "Neck": 42, "Head": 40, "UpLeg": -72, "Leg": -112,
              "RightArm": -60, "RightForeArm": 5, "LeftArm": -70, "LeftForeArm": 70}
AL_CIELO = {"Spine": 93, "Spine1": 96, "Spine2": 99, "Neck": 104, "Head": 112, "UpLeg": -90, "Leg": -91,
            "RightArm": 72, "RightForeArm": 84, "LeftArm": -62, "LeftForeArm": -35}
TENDIDA = {"Spine": 86, "Spine1": 82, "Spine2": 78, "Neck": 76, "Head": 74, "LeftUpLeg": -72, "LeftLeg": -96, "RightUpLeg": -100, "RightLeg": -106,
           "RightArm": 28, "RightForeArm": 34, "LeftArm": -30, "LeftForeArm": 20}
# (segundo, postura, inclinación de la vara)
GESTO = [(0.0, QUIETO, 80), (0.6, REVERENCIA, 62), (1.0, REVERENCIA, 62), (1.7, AL_CIELO, 90), (2.3, AL_CIELO, 90),
         (2.8, TENDIDA, 38), (3.6, TENDIDA, 38), (4.2, QUIETO, 80)]

S = "Standing.fbx"
PASO_A = {"LeftUpLeg": -62, "LeftLeg": -112, "LeftFoot": -30, "RightUpLeg": -94, "RightLeg": -94}
PASO_B = {"RightUpLeg": -62, "RightLeg": -112, "RightFoot": -30, "LeftUpLeg": -94, "LeftLeg": -94}
# (segundo, postura, media vuelta: 0 a 1)
GIRO = [(0.0, {}, 0.0), (0.12, {}, 0.02), (0.36, PASO_A, 0.32), (0.56, {}, 0.58), (0.76, PASO_B, 0.86), (0.96, {}, 1.0)]


def agarre(arm, lado="Right"):   # donde se cierran los dedos: ahí pasa la vara
    return (R.hueso(arm, lado + "HandMiddle2") + R.hueso(arm, lado + "HandRing2")) / 2


def inclinada(frente, grados):
    d = (frente * math.cos(math.radians(grados)) + Vector((0, 0, 1)) * math.sin(math.radians(grados))).normalized()
    return Vector((0, 0, 1)).rotation_difference(d).to_matrix().to_4x4()


def girado(arm, quieto, eje, t, frente):
    """Gira el cuerpo sobre sus pies, con la cabeza un poco adelantada. Devuelve dónde va la vara."""
    sobre = lambda p, g: Matrix.Translation(p) @ Matrix.Rotation(math.pi * g, 4, "Z") @ Matrix.Translation(-p)
    vuelta = lambda s: float(np.interp(s, [k[0] for k in GIRO], [k[2] for k in GIRO]))
    k = vuelta(t)
    arm.matrix_world = sobre(eje, k) @ quieto
    bpy.context.view_layer.update()
    for h, parte in (("Neck", 0.4), ("Head", 0.6)):
        pb = arm.pose.bones["mixamorig:" + h]
        m = arm.matrix_world @ pb.matrix
        pb.matrix = arm.matrix_world.inverted() @ sobre(m.translation, (vuelta(t + 0.14) - k) * parte) @ m
        bpy.context.view_layer.update()
    return Matrix.Translation(agarre(arm, "Left")) @ Matrix.Rotation(math.pi * k, 4, "Z") @ inclinada(frente, 5 + 30 * k)


def render(nombre, cfg, tmp):
    if cfg["vara"] == "gesto":
        if not R.FRENTE:
            a, s, _ = R.escena(os.path.join(ORIGEN, cfg["fbx"]))
            R.FRENTE.append(R.adelante(a, s))
        arm, sc, co, _ = P.armar([(t, (W, 1, p)) for t, p, _ in GESTO], cfg["fps"], ORIGEN)
    elif cfg["vara"] == "giro":
        a, s, _ = R.escena(os.path.join(ORIGEN, S))
        fin = int(a.animation_data.action.frame_range[1]) - 1
        R.FRENTE[:] = [R.adelante(a, s)]
        arm, sc, co, _ = P.armar([(t, (S, fin, p)) for t, p, _ in GIRO], cfg["fps"], ORIGEN)
    else:
        arm, sc, co = R.escena(os.path.join(ORIGEN, cfg["fbx"]))
    if not R.FRENTE:
        R.FRENTE.append(R.adelante(arm, sc))
    frente = R.FRENTE[0]
    der = R.camara(co, frente)
    armada = {"gesto": GESTO, "giro": GIRO}.get(cfg["vara"])
    f0, f1 = (1, int(armada[-1][0] * cfg["fps"]) + 2) if armada else map(int, arm.animation_data.action.frame_range)
    sc.frame_set(f0)
    quieto, eje = arm.matrix_world.copy(), (R.hueso(arm, "LeftFoot") + R.hueso(arm, "RightFoot")) / 2 if armada else None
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
        elif cfg["vara"] == "gesto":
            g = float(np.interp((f - f0) / cfg["fps"], [k[0] for k in GESTO], [k[2] for k in GESTO]))
            v.matrix_world = Matrix.Translation(agarre(arm)) @ inclinada(frente, g)
        elif cfg["vara"] == "giro":
            v.matrix_world = girado(arm, quieto, eje, (f - f0) / cfg["fps"], frente)
        elif cfg["vara"] == "fija":
            v.matrix_world = Matrix.Translation(agarre(arm)) @ inclinada(frente, 35)
        sc.render.filepath = os.path.join(tmp, f"{i:03d}.png")
        bpy.ops.render.render(write_still=True)
        imgs.append(np.array(Image.open(sc.render.filepath).convert("RGBA")))
    ancla = R.a_pantalla(eje if cfg["vara"] == "giro" else Vector((0, 0, 0)), der)
    R.guardar(nombre, cfg, imgs, ancla, DESTINO, (0, 0), [[0, 0]] * len(imgs))
    ruta = os.path.join(DESTINO, nombre, "anim.json")
    d = json.load(open(ruta))
    if cfg["vara"] == "gesto":                      # el centro de los pies del primer cuadro
        im = np.array(Image.open(os.path.join(DESTINO, nombre, "00.png")))[:, :, 3] > 128
        piso = int(np.nonzero(im.any(1))[0].max())
        d["ancla"] = [int(np.nonzero(im[piso - 14:piso + 1].any(0))[0].mean()), piso]
    if cfg["vara"] == "giro":                       # el piso, bajo los pies
        d["ancla"][1] = int(np.nonzero(np.array(Image.open(os.path.join(DESTINO, nombre, "00.png")))[:, :, 3].max(1) > 128)[0].max())
    d["escala"] = round(ALTO_JUEGO / (ALTO * R.PX_M), 4)
    d.pop("mano", None)
    json.dump(d, open(ruta, "w"), indent="\t")


def main():
    tmp = "/tmp/render_jasy"
    os.makedirs(tmp, exist_ok=True)
    for nombre in sys.argv[1:] or ANIMS:
        render(nombre, ANIMS[nombre], tmp)


if __name__ == "__main__":
    main()
