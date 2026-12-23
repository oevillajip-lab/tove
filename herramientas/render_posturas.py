#!/usr/bin/env python3
"""Movimientos armados encadenando posturas reales del esqueleto (para lo que no hay en Mixamo).

Toma posturas (fbx, cuadro, {hueso: grados}) y pasa de una a otra girando cada hueso. Lo usa render_jasy.py.
grados: hacia dónde apunta el hueso visto de costado (0 = adelante, 90 = arriba); sin Left/Right, los dos lados.
"""
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(__file__))
import render_3d as R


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


def armar(claves, fps, carpeta):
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
