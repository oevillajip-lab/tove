#!/usr/bin/env python3
"""Movimientos armados encadenando posturas reales del esqueleto (para lo que no hay en Mixamo).

Toma posturas de distintos FBX del niño y pasa de una a otra girando cada hueso; el dibujo sale
con la misma cámara y medida que render_3d.py.

Uso: xvfb-run -a python3 herramientas/render_posturas.py [destino] [nombres...]
"""
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(__file__))
import render_3d as R

NINO = os.path.join(os.path.dirname(__file__), "..", "fuentes", "3d", "nino")
F, D = "Fall_Flat.fbx", "Falling_Down.fbx"
TENDIDO, PARADO = (F, 77, {}), (D, 1, {})
CODOS = (F, 31, {"Arm": -75, "ForeArm": -35, "Hand": 0})
GATEANDO = (D, 1, {"Hips": 28, "Neck": 55, "Head": 70, "Arm": -88, "ForeArm": -80, "Hand": -10,
                   "UpLeg": -92, "Leg": 178, "Foot": 200})
RODILLA = (D, 1, {"Hips": 62, "Neck": 65, "Head": 75, "LeftUpLeg": -8, "LeftLeg": -92, "LeftFoot": -25,
                  "RightUpLeg": -100, "RightLeg": 178, "RightFoot": 200,
                  "LeftArm": -72, "LeftForeArm": -28, "RightArm": -80, "RightForeArm": -70})
IMPULSO = (D, 1, {"Hips": 58, "Neck": 65, "Head": 78, "LeftUpLeg": -35, "LeftLeg": -112, "LeftFoot": -25,
                  "RightUpLeg": -70, "RightLeg": -130, "RightFoot": -40,
                  "LeftArm": -80, "LeftForeArm": -45, "RightArm": -88, "RightForeArm": -70})
# nombre: (cuadros por segundo, [(segundo, postura), ...]). Postura: (fbx, cuadro, {hueso: grados})
# grados: hacia dónde apunta el hueso visto de costado (0 = adelante, 90 = arriba); sin Left/Right, los dos lados.
MOVIMIENTOS = {
    "levantarse": (20, [(0.0, TENDIDO), (0.3, TENDIDO), (0.95, CODOS), (1.2, CODOS), (1.8, GATEANDO), (2.05, GATEANDO),
                        (2.6, RODILLA), (2.85, RODILLA), (3.25, IMPULSO), (3.9, PARADO)]),
}


def apuntar(arm, frente, hueso, grados):
    """Gira el hueso (y lo que cuelga de él) hasta que apunte hacia ahí, en el plano de costado."""
    pb = arm.pose.bones["mixamorig:" + hueso]
    a = math.radians(grados)
    meta = arm.matrix_world.to_3x3().inverted() @ (frente * math.cos(a) + Vector((0, 0, 1)) * math.sin(a))
    ahora = pb.matrix.to_3x3() @ Vector((0, 1, 0))
    p = pb.matrix.translation.copy()
    pb.matrix = Matrix.Translation(p) @ ahora.rotation_difference(meta).to_matrix().to_4x4() @ Matrix.Translation(-p) @ pb.matrix
    bpy.context.view_layer.update()


def posar(arm, frente, angulos):
    for hueso in [h.name.split(":")[-1] for h in arm.pose.bones]:   # del padre a los hijos
        corto = hueso.replace("Left", "").replace("Right", "")
        g = angulos.get(hueso, angulos.get(corto))
        if g is not None:
            apuntar(arm, frente, hueso, g)


def armar(claves, fps, carpeta=NINO):
    """Una escena con el modelo de esa carpeta y la animación encadenada, cuadro por cuadro."""
    arm, sc, co = R.escena(os.path.join(carpeta, "Running.fbx"))
    posturas = []
    prestado = None
    for _, (fbx, cuadro, angulos) in claves:
        if fbx != prestado:
            R.prestada(arm, os.path.join(carpeta, fbx))
            prestado = fbx
        sc.frame_set(cuadro)
        accion, arm.animation_data.action = arm.animation_data.action, None   # si no, la animación pisa la postura
        posar(arm, R.FRENTE[0], angulos)
        posturas.append({h.name: h.matrix_basis.to_quaternion() for h in arm.pose.bones})
        arm.animation_data.action = accion
    arm.animation_data_clear()
    fin = int(claves[-1][0] * fps) + 1
    for i in range(1, fin + 1):
        t = (i - 1) / fps
        j = max(k for k in range(len(claves)) if claves[k][0] <= t)
        a, b = claves[j], claves[min(j + 1, len(claves) - 1)]
        s = 0.0 if b[0] == a[0] else min(1.0, (t - a[0]) / (b[0] - a[0]))
        s = s * s * (3 - 2 * s)
        for h in arm.pose.bones:
            h.location = (0, 0, 0)
            h.rotation_quaternion = posturas[j][h.name].slerp(posturas[min(j + 1, len(claves) - 1)][h.name], s)
            h.keyframe_insert("rotation_quaternion", frame=i)
    return arm, sc, co, fin


if __name__ == "__main__":
    destino = sys.argv[1] if len(sys.argv) > 1 else "personajes/nino/animaciones"
    R.escena(os.path.join(NINO, "Standing_W_Briefcase_Idle.fbx"))
    arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
    R.FRENTE.append(R.adelante(arm, bpy.context.scene))
    for nombre in sys.argv[2:] or MOVIMIENTOS:
        fps, claves = MOVIMIENTOS[nombre]
        arm, sc, co, fin = armar(claves, fps)
        R.escena = lambda _ruta: (arm, sc, co)
        tmp = "/tmp/render_posturas_" + nombre
        os.makedirs(tmp, exist_ok=True)
        R.renderizar(nombre, {"fbx": "", "cuadros": [1, fin, 2], "fps": fps / 2, "bucle": False, "ancla": "pies",
                              "sin_avance": True, "limpiar": 150}, NINO, destino, tmp)
