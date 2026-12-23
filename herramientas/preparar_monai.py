#!/usr/bin/env python3
"""La malla 3D de Moñái lista para moverse en vivo en el juego (pip install bpy numpy). El modelo viene enroscado: acá se
estira. Cada punto se guarda respecto de su columna en tres dimensiones; la cabeza, los cuernos y la lengua, respecto del
cráneo. Mismo formato que preparar_mboi_tui.py.

    xvfb-run -a python3 herramientas/preparar_monai.py /tmp/monai.json
    godot --headless --path . --script res://herramientas/guardar_malla_mboi.gd -- /tmp/monai.json monai
"""
import json
import sys
from pathlib import Path

import bpy
import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
import mandibula

FBX = Path(__file__).resolve().parent.parent / "fuentes/3d/monai/monai_tripo.fbx"
# la columna en reposo, de la punta de la cola al cráneo (x, y, z), a ojo; después se centra sola
COLUMNA = np.array([[.122, -.408, .01], [.05, -.342, .025], [-.033, -.325, .03], [-.142, -.225, .035], [-.067, -.142, .04], [.033, -.137, .045],
                    [.15, -.183, .05], [.267, -.205, .055], [.383, -.15, .055], [.413, -.05, .06], [.383, .042, .06], [.233, .042, .06],
                    [.067, .033, .065], [-.117, -.003, .07], [-.267, 0, .07], [-.383, .075, .07], [-.417, .183, .075], [-.35, .292, .08],
                    [-.233, .33, .085], [-.033, .295, .1], [.15, .3, .15], [.217, .303, .17], [.35, .267, .21], [.417, .158, .22], [.333, .068, .2],
                    [.183, .08, .16], [.05, .108, .12], [-.05, .118, .12], [-.12, .118, .2], [-.135, .118, .29], [-.07, .118, .42],
                    [.02, .118, .54], [.06, .118, .64], [.035, .118, .73], [-.03, .118, .785], [-.075, .118, .775]])
CRANEO = COLUMNA[-1]
# de la boca (x, z): bisagra, comisura, hueco entre las puntas y mentón
BOCA = np.array([[-.176, .716], [-.207, .693], [-.288, .655], [-.243, .632]])
N = 400
CUELLO = .845                              # de acá a la cabeza va la malla original
GRUESO = [.004, .024, .036, .051, .058, .066, .070, .071, .071, .070, .068]   # medio grueso, de la cola a la cabeza


def suavizar(p, veces):
    for _ in range(veces):
        p = np.vstack([p[:1], (p[:-2] + 2 * p[1:-1] + p[2:]) / 4, p[-1:]])
    return p


def parejos(p, n):
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
    t = np.linspace(0, s[-1], n)
    return np.stack([np.interp(t, s, p[:, k]) for k in range(3)], 1), s[-1]


def tangentes(p):
    t = np.gradient(p, axis=0)
    return t / np.linalg.norm(t, axis=1, keepdims=True)


def centrar(linea, v, cuanto):
    """Lleva cada punto de la columna al medio del anillo de piel que lo rodea. Devuelve también el radio de cada uno."""
    tan, res, radio = tangentes(linea), linea.copy(), np.full(len(linea), np.nan)
    for k, (q, t) in enumerate(zip(linea, tan)):
        e = v - q
        a = e @ t
        lado = np.linalg.norm(e - a[:, None] * t, axis=1)
        tope = np.interp(k / N, [0, .15, .4, 1], [.03, .06, .105, .105])
        cual = (np.abs(a) < .022) & (lado < tope)
        if cual.sum() < 8 or k > N - 6:
            continue
        u = np.cross(t, [.31, .52, .79])
        u /= np.linalg.norm(u)
        w = np.cross(t, u)
        ang = np.arctan2(e[cual] @ w, e[cual] @ u)
        medio = np.array([e[cual][np.abs(np.angle(np.exp(1j * (ang - g)))) < .45].mean(0) if (np.abs(np.angle(np.exp(1j * (ang - g)))) < .45).any()
                          else [np.nan] * 3 for g in np.linspace(-np.pi, np.pi, 12, endpoint=False)])
        c = np.nanmean(medio, 0)
        res[k] += (c - t * (c @ t)) * cuanto
        radio[k] = np.median(lado[cual])
    ok = ~np.isnan(radio)
    return res, np.interp(np.arange(len(linea)), np.arange(len(linea))[ok], radio[ok])


def sumar_tubo(tri, cuerpo, rig):
    """En el modelo las vueltas vienen pegadas unas con otras (la piel está fundida donde se tocan): del cuello para atrás
    el cuerpo se arma de nuevo, anillo por anillo, con los gruesos del original."""
    usados = np.unique(tri)
    nuevo = np.full(len(cuerpo), -1)
    nuevo[usados] = np.arange(len(usados))
    tri, cuerpo, rig = nuevo[tri], cuerpo[usados], rig[usados]
    anillos, lados = 170, 12
    s = np.linspace(0, CUELLO + .03, anillos)
    r = np.interp(s, np.linspace(0, 1, len(GRUESO)), GRUESO)
    g = np.arange(lados) * 2 * np.pi / lados
    lomo = np.cos(g)[None] * r[:, None]
    lomo[:, 0] += np.where(np.arange(anillos) % 3 == 0, .10, 0) * r      # las púas del lomo, apenas
    tubo = np.stack([np.repeat(s, lados), np.zeros(anillos * lados), lomo.ravel(), (np.sin(g)[None] * r[:, None]).ravel()], 1)
    i, k = np.meshgrid(np.arange(anillos - 1), np.arange(lados), indexing="ij")
    a, b = (i * lados + k).ravel(), (i * lados + (k + 1) % lados).ravel()
    caras = np.vstack([np.stack([a, b, a + lados], 1), np.stack([b, b + lados, a + lados], 1)]) + len(cuerpo)
    tri = np.vstack([tri, caras])
    return tri, np.ones(len(tri), bool), np.vstack([cuerpo, tubo]), np.vstack([rig, np.zeros((len(tubo), rig.shape[1]))])


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=str(FBX))
    o = [q for q in bpy.data.objects if q.type == "MESH"][0]
    for m in list(o.modifiers):
        o.modifiers.remove(m)
    bpy.context.view_layer.objects.active = o
    w = o.modifiers.new("unir", "WELD")
    w.merge_threshold = 1e-4
    malla = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    malla.calc_loop_triangles()
    v = np.array([o.matrix_world @ p.co for p in malla.vertices])
    tri = np.array([t.vertices for t in malla.loop_triangles])
    es_cabeza = (v[:, 0] < CRANEO[0]) & (v[:, 2] > .5) | (v[:, 2] > CRANEO[2] + .06)
    piel = v[~es_cabeza]
    linea, largo = parejos(suavizar(parejos(COLUMNA, 120)[0], 8), N)
    for _ in range(8):
        linea, radio = centrar(linea, piel, .5)
        linea, largo = parejos(suavizar(linea, 10), N)
    tan = tangentes(linea)
    costado = np.zeros_like(tan)
    c = np.cross([0, 0, 1], tan[0])
    for i, t in enumerate(tan):                # el costado viaja con la columna, sin torcerse
        c = c - t * (c @ t)
        c /= np.linalg.norm(c)
        costado[i] = c
    # al llegar al cráneo el costado tiene que ser el de la cabeza: lo que falte se reparte a lo largo
    t = tan[-1]
    y = np.array([0, -1.0, 0]) if t[0] < 0 else np.array([0, 1.0, 0])
    y = y - t * (y @ t)
    y /= np.linalg.norm(y)
    ang = np.arctan2(np.cross(costado[-1], y) @ t, costado[-1] @ y)
    k = np.linspace(0, 1, N)[:, None] * ang
    costado = costado * np.cos(k) + np.cross(tan, costado) * np.sin(k)
    lomo = np.cross(tan, costado)
    dist = np.linalg.norm(v[:, None] - linea[None], axis=2) / np.maximum(radio, .012)[None]
    i = dist.argmin(1)
    e = v - linea[i]
    cuerpo = np.stack([i / (N - 1), (e * tan[i]).sum(1), (e * lomo[i]).sum(1), (e * costado[i]).sum(1)], 1)
    q = v - CRANEO
    lejos = np.where(es_cabeza, np.clip(np.linalg.norm(q, axis=1) / .09, 0, 1), 0)
    cuerpo[:, 3] = np.where(lejos > .5, -q[:, 1], cuerpo[:, 3])
    boca = mandibula.peso(v, tri, es_cabeza & (v[:, 0] < -.09), *BOCA)
    rig = np.stack([-q[:, 0], q[:, 2], lejos, 0 * lejos, boca], 1)
    bien = (np.ptp(cuerpo[tri, 0], axis=1) < .05) & (cuerpo[tri, 0].min(1) > CUELLO)
    tri, bien, cuerpo, rig = sumar_tubo(tri[bien], cuerpo, rig)
    print("torsión", np.degrees(ang), "largo", largo, "triángulos sacados", (~bien).sum(), "radio", radio[::40].round(3))
    print("lomo en el cuello", lomo[330].round(2), "inclinación del cráneo", np.degrees(np.arctan2(t[2], -t[0])))
    json.dump({"largo": float(largo), "hombro": 1.0, "caras": tri[bien].ravel().tolist(), "cuerpo": cuerpo.round(5).ravel().tolist(),
               "rigido": rig[:, :4].round(5).ravel().tolist(), "pico": rig[:, 4].round(4).tolist(),
               "bisagra": [round(CRANEO[0] - BOCA[0, 0], 5), round(BOCA[0, 1] - CRANEO[2], 5)]}, open(sys.argv[1], "w"))
    print("puntos", len(cuerpo), "triángulos", bien.sum())


main()
