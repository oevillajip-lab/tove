#!/usr/bin/env python3
"""La malla 3D de Mbói Tu'ĩ lista para moverse en vivo en el juego (pip install bpy numpy).

El esqueleto que trae el FBX es de persona y no sirve para una serpiente. Acá cada punto se guarda respecto de su
columna (a qué altura del cuerpo está, cuánto se aparta y hacia qué lado), de la cabeza o del hombro. En el juego
(shaders/serpiente.gdshader y mboi_tui.gd) se le da la curva a la columna y la malla la sigue.

    xvfb-run -a python3 herramientas/preparar_mboi_tui.py /tmp/mboi.json
    godot --headless --path . --script res://herramientas/guardar_malla_mboi.gd -- /tmp/mboi.json
"""
import json
import sys
from pathlib import Path

import bpy
import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
import mandibula

FBX = Path(__file__).resolve().parent.parent / "fuentes/3d/mboi_tui/mboi_tui_rig_tripo.fbx"
TRIANGULOS = 0.28          # parte de la malla que se conserva: en silueta no se nota
# la columna en reposo, de la punta de la cola a la base del cráneo (x, z), a ojo; después se centra sola
COLUMNA = np.array([[-.487, .029], [-.42, .052], [-.327, .028], [-.249, .073], [-.183, .100], [-.065, .036], [.014, .058], [.106, .103],
                    [.22, .046], [.30, .040], [.36, .075], [.385, .135], [.375, .225], [.352, .305], [.325, .372]])
# del pico: bisagra, comisura, hueco entre las puntas y punta de abajo
PICO = np.array([[.3497, .4180], [.3661, .4148], [.4005, .3859], [.3927, .3690]])
CRANEO, HOMBRO = np.array([.325, .372]), np.array([.355, .295])


def suave(a, b, x):
    x = np.clip((x - a) / (b - a), 0, 1)
    return x * x * (3 - 2 * x)


def curva(p, n=400):
    """La misma línea, suavizada y con puntos parejos a lo largo."""
    for _ in range(3):
        q = np.empty((2 * len(p), 2))
        q[0], q[-1] = p[0], p[-1]
        q[1:-1:2], q[2:-1:2] = p[:-1] * .75 + p[1:] * .25, p[:-1] * .25 + p[1:] * .75
        p = q
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
    t = np.linspace(0, s[-1], n)
    return np.stack([np.interp(t, s, p[:, k]) for k in (0, 1)], 1), s[-1]


def medir(xz, linea):
    d = np.linalg.norm(xz[:, None] - linea[None], axis=2)
    i = d.argmin(1)
    tan = np.gradient(linea, axis=0)
    tan /= np.linalg.norm(tan, axis=1, keepdims=True)
    e = xz - linea[i]
    a = (e * tan[i]).sum(1)
    n = -e[:, 0] * tan[i, 1] + e[:, 1] * tan[i, 0]
    return i, a, n, tan


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=str(FBX))
    o = [q for q in bpy.data.objects if q.type == "MESH"][0]
    for m in list(o.modifiers):
        o.modifiers.remove(m)
    bpy.context.view_layer.objects.active = o
    w = o.modifiers.new("unir", "WELD")
    w.merge_threshold = 1e-4
    d = o.modifiers.new("menos", "DECIMATE")
    d.ratio = TRIANGULOS
    malla = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    malla.calc_loop_triangles()
    v = np.array([o.matrix_world @ p.co for p in malla.vertices])
    tri = np.array([t.vertices for t in malla.loop_triangles])
    x, y, z = v.T
    # los brazos salen a los costados; más arriba también se abren las plumas de la melena, que no son brazo
    desde = np.interp(z, [.26, .30, .34, .36], [.048, .068, .092, .098])
    brazo = suave(desde, desde + .016, np.abs(y)) * (x > .18) * (z > .12)
    xz = v[:, [0, 2]]
    linea, largo = curva(COLUMNA)
    for _ in range(3):                         # se centra en el cuerpo
        i, a, n, tan = medir(xz, linea)
        cuerpo = (brazo < .01) & (z < .34) & (np.abs(a) < .01)
        nudos = np.linspace(0, len(linea) - 1, 22).astype(int)
        p = []
        for k in nudos:
            q = n[cuerpo & (np.abs(i - k) < 12)]
            lomo = np.array([-tan[k, 1], tan[k, 0]])
            p.append(linea[k] + lomo * ((np.percentile(q, 3) + np.percentile(q, 85)) / 2 if len(q) > 8 and k < 360 else 0))
        linea, largo = curva(np.array(p))
    i, a, n, tan = medir(xz, linea)
    # cabeza: rígida, respecto del cráneo; brazos: rígidos, respecto del hombro
    cabeza = suave(.325, .385, z) * (x > .1) * (1 - brazo)
    kh = np.linalg.norm(linea - HOMBRO, axis=1).argmin()
    t = tan[kh]
    eh = xz - linea[kh]
    bra = np.stack([eh @ t, -eh[:, 0] * t[1] + eh[:, 1] * t[0]], 1)
    cab = xz - linea[-1]
    usa = brazo > .5
    rig = np.where(usa[:, None], bra, cab)
    pico = mandibula.peso(v, tri, cabeza > .5, *PICO)
    json.dump({"pico": pico.round(4).tolist(), "bisagra": (PICO[0] - linea[-1]).round(5).tolist(),
               "largo": float(largo), "hombro": kh / (len(linea) - 1), "caras": tri.ravel().tolist(),
               "cuerpo": np.stack([i / (len(linea) - 1), a, n, y], 1).round(5).ravel().tolist(),
               "rigido": np.stack([rig[:, 0], rig[:, 1], cabeza, brazo * usa], 1).round(5).ravel().tolist(),
               "reposo": np.degrees(np.arctan2(tan[::20, 1], tan[::20, 0])).round(1).tolist()}, open(sys.argv[1], "w"))
    print("puntos", len(v), "triángulos", len(tri), "largo", largo, "hombro", kh / 399)


main()
