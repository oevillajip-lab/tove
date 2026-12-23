#!/usr/bin/env python3
"""Animaciones con la leña encendida (niño y Pombero) -> cuadros en silueta.

La leña se agrega acá: una raja de madera de la fogata, atravesando el puño
(de los nudillos del meñique a los del índice), pegado al hueso de la mano para
que siga todos los movimientos. En anim.json queda "punta": dónde está la punta
en cada cuadro, para poner ahí la llama (shader) en el juego.
Las del Pombero que terminan en "_lena" son sus movimientos de siempre con el brazo sosteniéndola.

Uso: python3 herramientas/render_antorcha.py [nino|pombero] [nombre ...]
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
from PIL import Image, ImageFilter


def limpiar(im):
    """El modelo trae un hilo suelto (vértices estirados): se borra todo lo de menos de 3 px de ancho
    que no esté pegado al cuerpo."""
    a = Image.fromarray(im[:, :, 3])
    grueso = a.point(lambda v: 255 if v > 128 else 0).filter(ImageFilter.MinFilter(5)).filter(ImageFilter.MaxFilter(9))
    im = im.copy()
    im[:, :, 3] = np.minimum(im[:, :, 3], np.array(grueso))
    return im

ESTIRA = {"Arm": -42.0, "ForeArm": 6.0, "Hand": 26.0}   # grados: el Pombero estira el brazo e inclina la leña hacia adelante
LARGO = 0.42      # palo (m), con el modelo de ~1 m
RADIO = 0.014
CABEZA = 0.09     # parte envuelta de arriba

SUYA = {}
SENTIDO = -1.0    # el giro que va hacia adelante y abajo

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
            "antorcha_encender": {"fbx": "Torch_Light_From_Fire.fbx", "paso": 2, "fps": 15, "bucle": False, "libre": 42},
            # sacudirla: el cuerpo sigue en lo suyo (parado o corriendo) y el brazo la revolea; "agita": sacudidas por vuelta
            "antorcha_agitar": {"fbx": "Torch_Idle.fbx", "cuadros": list(range(1, 11)), "fps": 30, "agita": 1, "tronco": 9.0},
            "antorcha_agitar_correr": {"fbx": "Torch_Run.fbx", "paso": 1, "fps": 30, "agita": 2, "tronco": 3.0},
            # el brazo que tira es el derecho: la leña va en esa mano y sale de ella al estirarlo
            "antorcha_lanzar": {"fbx": "Torch_Throw_Up.fbx", "cuadros": list(range(7, 50, 2)), "fps": 20, "bucle": False, "mano": "Right", "palo_hasta": 25, "momento": 9,
                                "orden": [0, 2, 4, 6, 7, 8, 9, 10, 11, 13, 15, 18, 21], "libre": 11},
            # se agacha con la mano vacía, la cierra sobre la leña acostada en el suelo y se levanta con ella
            "antorcha_recoger": {"fbx": "Unarmed_Grab_Torch_From_Floor.fbx", "cuadros": list(range(13, 107, 3)), "fps": 24, "bucle": False,
                                 "palo_desde": 46, "acostada": 85, "momento": 11, "libre": 12,
                                 "orden": [1, 3, 5, 7, 8, 9, 10, 11, 14, 17, 19, 20, 21, 22, 23, 25, 27]},
        },
    },
    "pombero": {
        "origen": "fuentes/3d/pombero", "destino": "personajes/pombero",
        "alto": 0.94, "alto_juego": 150.0, "mano": "Left",
        "anims": {
            "caminar": {"fbx": "walking.fbx", "paso": 1, "fps": 30, "sin": True},   # primero: de pie, mide hacia dónde mira
            "levantarse": {"fbx": "standing_up.fbx", "paso": 3, "fps": 15, "bucle": False, "sin": True},
            "mostrar": {"fbx": "standing_torch.fbx", "paso": 3, "fps": 15, "bucle": False, "sin": True},
            "quieto": {"fbx": "standing_idle.fbx", "cuadros": list(range(1, 121, 3)), "fps": 10, "bucle": True, "sin": True},   # la pausa neutra entre movimientos
            # los mismos con la leña en la mano (la cueva del mundo 5): el brazo sale de su propio gesto con antorcha
            "caminar_lena": {"fbx": "walking.fbx", "paso": 1, "fps": 30, "brazo": True, "avance": 170.2},
            "quieto_lena": {"fbx": "standing_idle.fbx", "cuadros": list(range(1, 121, 3)), "fps": 10, "brazo": True},
            "girar_lena": {"fbx": "left_turn.fbx", "paso": 2, "fps": 14, "bucle": False, "brazo": True},
            "mostrar_lena": {"fbx": "standing_torch.fbx", "paso": 3, "fps": 15, "bucle": False, "brazo": True, "suelta": 24},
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


def acostar(arm, palo, lado, der, f, desde, hasta):
    """Recién tomada, la leña está como estaba en el suelo (a lo largo, la punta hacia adelante); al levantarla toma de a poco
    la posición de la mano."""
    k = min(1.0, max(0.0, (f - desde) / (hasta - desde)))
    k = k * k * (3 - 2 * k)
    palo.matrix_basis = SUYA[palo.name]
    bpy.context.view_layer.update()
    mano = (R.hueso(arm, lado + "HandMiddle1") + R.hueso(arm, lado + "HandMiddle2")) / 2
    m = palo.matrix_world.copy()
    eje = (m.to_3x3() @ Vector((0, 0, 1))).normalized()
    plano = (der + Vector((0, 0, 0.12))).normalized()
    nuevo = plano.lerp(eje, k).normalized()
    giro = eje.rotation_difference(nuevo).to_matrix().to_4x4()
    palo.matrix_world = Matrix.Translation(mano) @ giro @ Matrix.Translation(-mano) @ m
    bpy.context.view_layer.update()


def rumbo(arm):
    """Hacia dónde mira el cuerpo (vertical, por la línea de las caderas)."""
    v = R.hueso(arm, "LeftUpLeg") - R.hueso(arm, "RightUpLeg")
    return Matrix.Rotation(math.atan2(v.y, v.x), 3, "Z").to_quaternion()


def brazo_de(ruta, lado):
    """Cómo tiene el brazo en el primer cuadro de ese movimiento, del hombro a los dedos y respecto del cuerpo;
    más estirado, para que la llama no le quede contra el sombrero."""
    arm, sc, _ = R.escena(ruta)
    sc.frame_set(int(arm.animation_data.action.frame_range[0]))
    a_cuerpo = rumbo(arm).inverted() @ arm.matrix_world.to_quaternion()
    estira = lambda n: Matrix.Rotation(math.radians(ESTIRA["Hand" if "Hand" in n else n.split(lado)[1]] if "Shoulder" not in n else 0.0), 3, "X").to_quaternion()
    return {b.name: estira(b.name) @ a_cuerpo @ b.matrix.to_quaternion() for b in arm.pose.bones
            if b.name.startswith("mixamorig:" + lado) and not any(p in b.name for p in ("Leg", "Foot", "Toe"))}


def sostener(arm, sc, cuadros, brazo, suelta=0):
    """Le pone ese brazo en todos los cuadros: no se balancea, acompaña al tronco y gira con él.
    suelta: en cuántos cuadros vuelve de a poco al suyo (0 = nunca)."""
    for f in cuadros:
        sc.frame_set(f)
        k = max(0.0, 1.0 - (f - cuadros[0]) / suelta) if suelta else 1.0
        if k == 0.0:
            break
        gira = arm.matrix_world.to_quaternion().inverted() @ rumbo(arm)
        suyo = {n: arm.pose.bones[n].matrix.to_quaternion() for n in brazo}
        for b in arm.pose.bones:                     # vienen ordenados del hombro a los dedos
            if b.name in brazo:
                giro = suyo[b.name].slerp(gira @ brazo[b.name], k * k * (3 - 2 * k))
                b.matrix = Matrix.LocRotScale(b.matrix.to_translation(), giro, b.matrix.to_scale())
                bpy.context.view_layer.update()
                b.keyframe_insert("rotation_quaternion" if b.rotation_mode == "QUATERNION" else "rotation_euler", frame=f)


def agitar(arm, sc, cuadros, lado, der, vueltas, tronco):
    """Revolea la leña de atrás y arriba hacia adelante y abajo: el hombro manda, el codo y la muñeca lo siguen."""
    eje = der.cross(Vector((0, 0, 1))).normalized()              # hacia la cámara: gira en el plano que se ve
    n = len(cuadros)
    for i, f in enumerate(cuadros):
        sc.frame_set(f)
        for hueso, centro, amplio, atras in [("Spine1", tronco * 0.6, tronco, 0.0), (lado + "Arm", 12.0, 38.0, 0.06),
                                             (lado + "ForeArm", -8.0, 24.0, 0.12), (lado + "Hand", 6.0, 30.0, 0.18)]:
            b = arm.pose.bones["mixamorig:" + hueso]
            giro = centro + amplio * math.sin(2 * math.pi * (vueltas * i / n - atras))
            mundo = arm.matrix_world @ b.matrix
            q = Matrix.Rotation(math.radians(SENTIDO * giro), 4, eje)
            p = mundo.to_translation()
            b.matrix = arm.matrix_world.inverted() @ Matrix.Translation(p) @ q @ Matrix.Translation(-p) @ mundo
            bpy.context.view_layer.update()
            b.keyframe_insert("rotation_quaternion" if b.rotation_mode == "QUATERNION" else "rotation_euler", frame=f)


def render(grupo, nombre, cfg, tmp):
    g = GRUPOS[grupo]
    brazo = brazo_de(os.path.join(g["origen"], "standing_torch.fbx"), g["mano"]) if cfg.get("brazo") else None
    arm, sc, co = R.escena(os.path.join(g["origen"], cfg["fbx"]))
    if not R.FRENTE:
        R.FRENTE.append(R.adelante(arm, sc))
    der = R.camara(co, R.FRENTE[0])
    f0, f1 = map(int, arm.animation_data.action.frame_range)
    cuadros = cfg["cuadros"] if "cuadros" in cfg else range(f0, f1 + 1, cfg["paso"])   # como render_3d: cuadros absolutos
    if brazo:
        sostener(arm, sc, cuadros, brazo, cfg.get("suelta", 0))
    lado = cfg.get("mano", g["mano"])
    palo = None if cfg.get("sin") else antorcha(arm, lado, sc, f0)[0]
    if "agita" in cfg:
        agitar(arm, sc, list(cuadros), lado, der, cfg["agita"], cfg["tronco"])
    if palo and "acostada" in cfg:
        SUYA[palo.name] = palo.matrix_basis.copy()
    imgs, puntas, colas = [], [], []
    for i, f in enumerate(cuadros):
        sc.frame_set(f)
        if palo:
            palo.hide_render = not cfg.get("palo_desde", -1) <= f <= cfg.get("palo_hasta", 10 ** 6)
            if "acostada" in cfg:
                acostar(arm, palo, lado, der, f, cfg["palo_desde"], cfg["acostada"])
            m = palo.matrix_world
            colas.append(R.a_pantalla(m @ Vector((0, 0, -LARGO / 2)), der))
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
    if "avance" in cfg:              # px del dibujo que pisan los pies por vuelta: así no patina
        d["avance"] = cfg["avance"]
    if puntas:
        if "momento" in cfg:         # cuadro en que la leña cambia de lugar, y dónde está su otra punta
            d["momento"] = cfg["momento"]
            d["cola"] = [round(colas[cfg["momento"]][0] - ancla[0]), round(colas[cfg["momento"]][1] - ancla[1])]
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
