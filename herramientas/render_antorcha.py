#!/usr/bin/env python3
"""Animaciones con la leña encendida (niño y Pombero) -> cuadros en silueta.

La leña se agrega acá: una raja de madera de la fogata, atravesando el puño
(de los nudillos del meñique a los del índice), pegado al hueso de la mano para
que siga todos los movimientos. En anim.json queda "punta": dónde está la punta
en cada cuadro, para poner ahí la llama (shader) en el juego.

Uso: python3 herramientas/render_antorcha.py [nino|pombero] [nombre ...]
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
import bpy
import numpy as np
import render_3d as R
from mathutils import Matrix, Vector
from PIL import Image, ImageFilter


def limpiar(im):
    """El modelo trae un hilo suelto (vértices estirados): se borra todo lo de menos de 3 px de ancho
    que no esté pegado al cuerpo."""
    a = Image.fromarray(im[:, :, 3])
    grueso = a.point(lambda v: 255 if v > 128 else 0).filter(ImageFilter.MinFilter(5)).filter(ImageFilter.MaxFilter(9))
    im = im.copy()
    im[:, :, 3] = np.minimum(im[:, :, 3], np.array(grueso))
    return im

LARGO = 0.42      # palo (m), con el modelo de ~1 m
RADIO = 0.014
CABEZA = 0.09     # parte envuelta de arriba

GRUPOS = {
    "nino": {
        "origen": "fuentes/3d/nino", "destino": "personajes/nino/animaciones",
        "alto": 1.0, "alto_juego": 139.0, "mano": "Left",
        "anims": {
            "antorcha_quieto": {"fbx": "Torch_Idle.fbx", "paso": 4, "fps": 7.5},
            "antorcha_caminar": {"fbx": "Torch_Walk.fbx", "paso": 1, "fps": 30},
            "antorcha_sigilo": {"fbx": "Torch_Crouch_Walk.fbx", "paso": 1, "fps": 30},
            "antorcha_correr": {"fbx": "Torch_Run.fbx", "paso": 1, "fps": 30},
            # el mismo salto del niño sin leña (Jump.fbx, los mismos cuadros), con la leña en la mano:
            # los saltos "de antorcha" de Mixamo son un brinco parado, rígido
            "antorcha_salto": {"fbx": "Jump.fbx", "cuadros": [3, 6, 9, 11, 14, 19], "fps": 10, "bucle": False, "ancla": "pies"},
            "antorcha_encender": {"fbx": "Torch_Light_From_Fire.fbx", "paso": 2, "fps": 15, "bucle": False},
            "antorcha_golpe": {"fbx": "Torch_Melee_Attack.fbx", "paso": 2, "fps": 20, "bucle": False},
            "antorcha_lanzar": {"fbx": "Torch_Throw_Up.fbx", "paso": 2, "fps": 20, "bucle": False},
        },
    },
    "pombero": {
        "origen": "fuentes/3d/pombero", "destino": "personajes/pombero",
        "alto": 0.94, "alto_juego": 150.0, "mano": "Left",
        "anims": {
            "caminar": {"fbx": "walking.fbx", "paso": 1, "fps": 30, "sin": True},   # primero: de pie, mide hacia dónde mira
            "levantarse": {"fbx": "standing_up.fbx", "paso": 3, "fps": 15, "bucle": False, "sin": True},
            "mostrar": {"fbx": "standing_torch.fbx", "paso": 3, "fps": 15, "bucle": False, "sin": True},
            "quieto": {"fbx": "standing_idle.fbx", "cuadros": list(range(1, 121, 3)), "fps": 10, "bucle": True, "sin": True},   # la pausa neutra entre movimientos   # solo el gesto, sin nada en la mano,
        },
    },
}


def antorcha(arm, lado, sc, f0):
    sc.frame_set(f0)
    a = R.hueso(arm, lado + "HandPinky1")
    b = R.hueso(arm, lado + "HandIndex1")
    eje = (b - a).normalized()
    centro = (R.hueso(arm, lado + "HandMiddle1") + R.hueso(arm, lado + "HandMiddle2")) / 2
    rot = Vector((0, 0, 1)).rotation_difference(eje).to_matrix().to_4x4()
    # una raja de leña: sección de 5 lados aplastada, un poco más angosta en la punta
    bpy.ops.mesh.primitive_cone_add(vertices=5, radius1=RADIO * 1.5, radius2=RADIO * 1.1, depth=LARGO)
    palo = bpy.context.active_object
    palo.scale = (1.25, 0.8, 1.0)
    bpy.ops.object.transform_apply(scale=True)
    palo.parent = arm
    palo.parent_type = "BONE"
    palo.parent_bone = "mixamorig:" + lado + "Hand"
    bpy.context.view_layer.update()
    palo.matrix_world = Matrix.Translation(centro + eje * LARGO * 0.32) @ rot
    return palo, eje


def render(grupo, nombre, cfg, tmp):
    g = GRUPOS[grupo]
    arm, sc, co = R.escena(os.path.join(g["origen"], cfg["fbx"]))
    if not R.FRENTE:
        R.FRENTE.append(R.adelante(arm, sc))
    der = R.camara(co, R.FRENTE[0])
    f0, f1 = map(int, arm.animation_data.action.frame_range)
    palo = None if cfg.get("sin") else antorcha(arm, g["mano"], sc, f0)[0]
    imgs, puntas = [], []
    cuadros = cfg["cuadros"] if "cuadros" in cfg else range(f0, f1 + 1, cfg["paso"])   # como render_3d: cuadros absolutos
    for i, f in enumerate(cuadros):
        sc.frame_set(f)
        if palo:
            m = palo.matrix_world
            puntas.append(R.a_pantalla(m @ Vector((0, 0, LARGO / 2)), der))
        sc.render.filepath = os.path.join(tmp, f"{i:03d}.png")
        bpy.ops.render.render(write_still=True)
        imgs.append(limpiar(np.array(Image.open(sc.render.filepath).convert("RGBA"))))
    ancla = R.a_pantalla(Vector((0, 0, 0)), der)
    if cfg.get("ancla") == "pies":
        base = ancla[1]
        for k, im in enumerate(imgs):
            ys = np.nonzero(im[:, :, 3].max(axis=1) > 20)[0]
            corre = int(base - ys.max() - 1)
            imgs[k] = np.roll(im, corre, axis=0)
            if puntas:
                puntas[k] = (puntas[k][0], puntas[k][1] + corre)
    R.guardar(nombre, cfg, imgs, ancla, g["destino"], (0, 0), [[0, 0]] * len(imgs))
    ruta = os.path.join(g["destino"], nombre, "anim.json")
    d = json.load(open(ruta))
    d["escala"] = round(g["alto_juego"] / (g["alto"] * R.PX_M), 4)
    d.pop("mano", None)
    if puntas:
        d["punta"] = [[round(p[0] - ancla[0]), round(p[1] - ancla[1])] for p in puntas]
    json.dump(d, open(ruta, "w"), indent="\t")


def main():
    grupo = sys.argv[1]
    pedidos = sys.argv[2:]
    tmp = "/tmp/render_antorcha"
    os.makedirs(tmp, exist_ok=True)
    for nombre, cfg in GRUPOS[grupo]["anims"].items():
        if not pedidos or nombre in pedidos:
            render(grupo, nombre, cfg, tmp)


if __name__ == "__main__":
    main()
