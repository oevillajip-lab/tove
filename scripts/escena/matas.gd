class_name Matas
extends RefCounted
## Siembra matas a lo largo de un suelo: grupos de 1 a 4 plantas de tamaños distintos,
## espejadas al azar (semilla fija: siempre igual), apoyadas en lo más bajo debajo de su
## ancho (nunca flotan). La usan la base lejana y la base del camino.
## cfg: {carpetas, sin, separacion: [min, max], alto: [min, max], semilla}
## altura: Callable(x) -> y del suelo, o NAN para no poner nada ahí (pozo, agua).


static func piezas(cfg: Dictionary) -> PackedStringArray:
	var res := PackedStringArray()
	for carpeta in cfg.get("carpetas", ["res://vegetacion/plantas"]):
		for f in Carga.archivos(carpeta, ".png"):
			if not cfg.get("sin", []).any(func(n): return n in f.get_file()):
				res.append(f)
	return res


static func sembrar(padre: Node2D, cfg: Dictionary, x0: float, x1: float, altura: Callable,
		material: Material, hundir := 0.08) -> void:
	var lista := piezas(cfg)
	if lista.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(cfg.get("semilla", 7))
	var sep: Array = cfg.get("separacion", [40, 140])
	var alto: Array = cfg.get("alto", [36, 190])
	var x := x0
	while x < x1:
		for k in rng.randi_range(1, 4):
			var tex := Carga.textura(lista[rng.randi() % lista.size()])
			var h := rng.randf_range(float(alto[0]), lerpf(float(alto[0]), float(alto[1]), 0.45))
			if rng.randf() < 0.4:
				h = rng.randf_range(lerpf(float(alto[0]), float(alto[1]), 0.45), float(alto[1]))
			var espejo := rng.randf() < 0.5
			var px := x + rng.randf_range(-50, 50)
			var w := tex.get_width() * h / tex.get_height() * 0.4
			var y := maxf(altura.call(px), maxf(altura.call(px - w), altura.call(px + w)))
			if is_nan(y) or is_nan(altura.call(px - w)) or is_nan(altura.call(px + w)):
				continue
			var s := Sprite2D.new()
			s.texture = tex
			s.scale = Vector2.ONE * h / tex.get_height()
			s.flip_h = espejo
			s.centered = false
			s.offset = Vector2(-tex.get_width() / 2.0, -tex.get_height())
			s.position = Vector2(px, y + 10.0 + h * hundir)
			s.material = material
			padre.add_child(s)
		x += rng.randf_range(float(sep[0]), float(sep[1]))
