#!/usr/bin/env python3
"""Animaciones de Mixamo (FBX "With Skin") -> cuadros en silueta para el juego.

Cada FBX trae el personaje ya moviéndose: acá solo se le saca una foto de
costado por cuadro, negra y plana (sin luces), siempre con la misma cámara,
así el personaje mide lo mismo en todas las animaciones.

Uso (necesita bpy: pip install bpy):
    python3 herramientas/render_3d.py fuentes/3d/nino/animaciones.json personajes/nino/animaciones [nombres...]

animaciones.json: {"<nombre>": {"fbx", "cuadros": [desde, hasta, paso] o [lista],
                   "fps", "bucle", "ancla": "suelo" | "pies" | "manos" | "cadera", "momento"}}
  suelo: el piso de la escena queda fijo (correr, quieto, caer).
  pies:  cada cuadro se apoya por su punto más bajo (saltos: la altura la da el juego).
  manos: el ancla es donde están las manos en el primer cuadro (colgarse, trepar).
  cadera: el ancla es la cadera del primer cuadro (nadar: el agua lo sostiene, no el piso).
"en_lugar": true saca el avance hacia arriba (trepar una liana: la altura la da el juego).
"sin_avance": true saca el avance hacia adelante (Mixamo sin "In Place"): la cámara sigue a la cadera.
"echar_atras": [grados, a, b, c, d] recuesta el tronco: entra de a a b, sale de c a d (cuadros).
"""
import json
import os
import shutil
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image
from scipy.ndimage import label

PX_M = 240.0          # píxeles por metro en el dibujo
LADO = 600            # tamaño del render (se recorta después)
ALTO_JUEGO = 139.0    # alto del niño parado en el juego (px)
ALTO_MODELO = 1.0     # alto del modelo parado, con el pelo (m)


def escena(fbx):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=fbx)
    arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "FLAT"
    sc.display.shading.color_type = "SINGLE"
    sc.display.shading.single_color = (0, 0, 0)
    sc.display.render_aa = "8"
    sc.render.film_transparent = True
    sc.render.resolution_x = sc.render.resolution_y = LADO
    cam = bpy.data.cameras.new("c")
    cam.type = "ORTHO"
    cam.ortho_scale = LADO / PX_M
    co = bpy.data.objects.new("cam", cam)
    sc.collection.objects.link(co)
    sc.camera = co
    return arm, sc, co


def hueso(arm, n):
    return arm.matrix_world @ arm.pose.bones["mixamorig:" + n].head


def adelante(arm, sc):
    """Hacia dónde mira, por los pies (talón -> punta) en el primer cuadro."""
    sc.frame_set(int(arm.animation_data.action.frame_range[0]))
    v = Vector((0, 0, 0))
    for lado in ("Left", "Right"):
        v += hueso(arm, lado + "ToeBase") - hueso(arm, lado + "Foot")
    v.z = 0
    return v.normalized()


def camara(co, frente):
    # de costado, con el personaje mirando a la derecha de la pantalla
    d = Vector((0, 0, 1)).cross(frente)        # hacia donde mira la cámara
    co.location = Vector((0, 0, 0.6)) - d * 5
    co.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    return frente


def a_pantalla(p, derecha):
    return (LADO / 2 + p.dot(derecha) * PX_M, LADO / 2 - (p.z - 0.6) * PX_M)


def echar_atras(arm, frente, f, cfg):
    """Recuesta la espalda hacia atrás en el cuadro f; la cabeza compensa y sigue mirando adelante."""
    grados, a, b, c, d = cfg
    k = min(1.0, max(0.0, (f - a) / (b - a)), max(0.0, (d - f) / (d - c)))
    if k <= 0:
        return
    k = k * k * (3 - 2 * k)
    eje = arm.matrix_world.to_3x3().inverted() @ Vector((0, 0, 1)).cross(frente)
    partes = [("Spine", -1 / 3), ("Spine1", -1 / 3), ("Spine2", -1 / 3), ("Neck", 0.2), ("Head", 0.2)]
    for nombre, parte in partes:
        pb = arm.pose.bones["mixamorig:" + nombre]
        p = pb.head.copy()
        giro = Matrix.Rotation(np.radians(grados) * k * parte, 4, eje)
        pb.matrix = Matrix.Translation(p) @ giro @ Matrix.Translation(-p) @ pb.matrix
        bpy.context.view_layer.update()
        campo = "rotation_quaternion" if pb.rotation_mode == "QUATERNION" else "rotation_euler"
        pb.keyframe_insert(campo, frame=f)      # el render vuelve a leer la animación


FRENTE = []   # el personaje mira igual en todas: se mide una vez, en la primera (parado)


def renderizar(nombre, cfg, origen, destino, tmp):
    arm, sc, co = escena(os.path.join(origen, cfg["fbx"]))
    if not FRENTE:
        FRENTE.append(adelante(arm, sc))
    derecha = camara(co, FRENTE[0])
    f0, f1 = map(int, arm.animation_data.action.frame_range)
    c = cfg.get("cuadros", [f0, f1, 1])
    lista = c if len(c) != 3 or c[2] > c[1] else list(range(c[0], c[1] + 1, c[2]))
    sc.frame_set(lista[0])
    manos = (hueso(arm, "LeftHand") + hueso(arm, "RightHand")) / 2
    cadera = hueso(arm, "Hips")
    imgs, mano, subida = [], [], []
    quieta = co.location.copy()
    for i, f in enumerate(lista):
        sc.frame_set(f)
        if "echar_atras" in cfg:
            echar_atras(arm, derecha, f, cfg["echar_atras"])
        subida.append(hueso(arm, "Hips").z)
        avance = hueso(arm, "Hips").dot(derecha) if cfg.get("sin_avance") else 0.0
        co.location = quieta + derecha * avance
        m = a_pantalla(hueso(arm, "RightHand"), derecha)   # la mano del lado de la cámara
        mano.append((m[0] - avance * PX_M, m[1]))
        sc.render.filepath = os.path.join(tmp, f"{i:03d}.png")
        bpy.ops.render.render(write_still=True)
        imgs.append(np.array(Image.open(sc.render.filepath).convert("RGBA")))
    pies_fin = hueso(arm, "Hips")
    pies_fin.z = min(hueso(arm, l + t).z for l in ("Left", "Right") for t in ("Foot", "ToeBase"))
    ancla = {"suelo": a_pantalla(Vector((0, 0, 0)), derecha),
             "cadera": a_pantalla(cadera, derecha),
             "manos": a_pantalla(manos, derecha)}.get(cfg.get("ancla", "suelo"))
    if cfg.get("ancla") == "pies":          # cada cuadro apoyado en su punto más bajo
        base = ancla_y = a_pantalla(Vector((0, 0, 0)), derecha)[1]
        for k, im in enumerate(imgs):
            ys = np.nonzero(im[:, :, 3].max(axis=1) > 20)[0]
            corre = int(base - ys.max() - 1)
            imgs[k] = np.roll(im, corre, axis=0)
            mano[k] = (mano[k][0], mano[k][1] + corre)
        ancla = (LADO / 2, ancla_y)
    if cfg.get("en_lugar"):                  # la cadera queda a la altura del primer cuadro
        for k, im in enumerate(imgs):
            corre = int(round((subida[k] - subida[0]) * PX_M))
            imgs[k] = np.roll(im, corre, axis=0)
            mano[k] = (mano[k][0], mano[k][1] + corre)
    fin = a_pantalla(pies_fin, derecha)    # dónde quedan los pies al terminar (trepar)
    manos = [[round(m[0] - ancla[0]), round(m[1] - ancla[1])] for m in mano]
    guardar(nombre, cfg, imgs, ancla, destino, (fin[0] - ancla[0], fin[1] - ancla[1]), manos,
            [round((s - subida[0]) * PX_M, 1) for s in subida])


def prestada(arm, ruta):
    """El movimiento de otro FBX de Mixamo (mismos huesos). Cada modelo descansa en otra postura: se copia cuánto
    giró cada hueso desde la suya, en el espacio del mundo. Devuelve los cuadros que tiene."""
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=ruta)
    otros = [o for o in bpy.data.objects if o not in antes]
    otro = [o for o in otros if o.type == "ARMATURE"][0]
    corto = lambda b: b.name.split(":")[-1]
    giro = lambda o, m: (o.matrix_world @ m).to_quaternion()
    a, b = (int(v) for v in otro.animation_data.action.frame_range)
    giros = {}
    for f in range(a, b + 1):
        bpy.context.scene.frame_set(f)
        giros[f] = {corto(h): giro(otro, h.matrix) @ giro(otro, h.bone.matrix_local).inverted() for h in otro.pose.bones}
    for o in otros:
        bpy.data.objects.remove(o, do_unlink=True)
    arm.animation_data_clear()
    mundo = arm.matrix_world.to_quaternion().inverted()
    for f, g in giros.items():
        pose = {}                                            # del padre a los hijos (así vienen ordenados)
        for h in arm.pose.bones:
            h.rotation_mode = "QUATERNION"
            h.location = (0, 0, 0)
            quieto = h.bone.matrix_local.to_quaternion()
            base = quieto
            if h.parent:
                base = pose[h.parent.name] @ h.parent.bone.matrix_local.to_quaternion().inverted() @ quieto
            pose[h.name] = mundo @ g[corto(h)] @ giro(arm, h.bone.matrix_local) if corto(h) in g else base
            h.rotation_quaternion = base.inverted() @ pose[h.name]
            h.keyframe_insert("rotation_quaternion", frame=f)
    return a, b


def guardar(nombre, cfg, imgs, ancla, destino, fin, manos, subida=None):
    if "limpiar" in cfg:   # borra hilos sueltos del modelo (casi transparentes): "limpiar": 64
        for im in imgs:
            im[im[:, :, 3] < cfg["limpiar"], 3] = 0
            partes, n = label(im[:, :, 3] > 0)
            for k in range(1, n + 1):            # y las motitas sueltas
                if (partes == k).sum() < 40:
                    im[partes == k, 3] = 0
    alfa = np.max([im[:, :, 3] for im in imgs], axis=0)
    ys, xs = np.nonzero(alfa > 10)
    x0, y0 = max(0, xs.min() - 4), max(0, ys.min() - 4)
    x1, y1 = min(LADO, xs.max() + 5), min(LADO, ys.max() + 5)
    carpeta = os.path.join(destino, nombre)
    shutil.rmtree(carpeta, ignore_errors=True)
    os.makedirs(carpeta)
    for i, im in enumerate(imgs):
        Image.fromarray(im[y0:y1, x0:x1]).save(os.path.join(carpeta, f"{i:02d}.png"))
    datos = {"fps": cfg.get("fps", 30), "bucle": cfg.get("bucle", True),
             "ancla": [round(ancla[0] - x0), round(ancla[1] - y0)],
             "escala": round(ALTO_JUEGO / (ALTO_MODELO * PX_M), 4)}
    if "momento" in cfg:
        datos["momento"] = cfg["momento"]   # el cuadro en que agarra, suelta o lanza
    for k in ("orden", "libre"):           # el gesto ágil: qué cuadros usa, sin las pausas; y desde cuál ya puede salir corriendo
        if k in cfg:
            datos[k] = cfg[k]
    datos["mano"] = manos          # dónde está la mano en cada cuadro (para llevar objetos)
    if cfg.get("en_lugar"):        # trepando: las manos quedan siempre en el ancla (sobre la liana)
        datos["mano"] = [[0, 0]] * len(imgs)
        if cfg.get("sube"):        # cuánto subió la cadera en cada cuadro (px del dibujo): el juego lo sigue y las manos no patinan
            datos["sube"] = subida
    if cfg.get("ancla") == "manos":
        datos["fin"] = [round(fin[0]), round(fin[1])]
    with open(os.path.join(carpeta, "anim.json"), "w") as f:
        json.dump(datos, f, indent="\t")
    print(f"## {nombre}: {len(imgs)} cuadros, {x1 - x0}x{y1 - y0}")


def main():
    lista, destino, solo = sys.argv[1], sys.argv[2], sys.argv[3:]
    origen = os.path.dirname(lista)
    tmp = "/tmp/render_3d_" + "_".join(solo[:3])   # varias a la vez no se pisan
    os.makedirs(tmp, exist_ok=True)
    todas = json.load(open(lista))
    if solo:   # solo algunas: el frente igual se mide en la primera de la lista (la cámara no cambia)
        arm, sc, _ = escena(os.path.join(origen, next(iter(todas.values()))["fbx"]))
        FRENTE.append(adelante(arm, sc))
    for nombre, cfg in todas.items():
        if not solo or nombre in solo:
            renderizar(nombre, cfg, origen, destino, tmp)


if __name__ == "__main__":
    main()
