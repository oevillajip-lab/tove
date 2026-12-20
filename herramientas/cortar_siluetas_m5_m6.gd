@tool
extends SceneTree
## Corta fuentes/objetos/siluetas_m5_m6.png en tres siluetas negras plenas con fondo transparente:
##   1. res://objetos/panal.png
##   2. res://objetos/tronco_chico.png
##   3. res://mitos/ao_ao/silueta.png


func _init() -> void:
	var src := Image.new()
	var err := src.load("res://fuentes/objetos/siluetas_m5_m6.png")
	if err != OK:
		push_error("No se pudo cargar fuentes/objetos/siluetas_m5_m6.png: %d" % err)
		quit(1)
		return
	src.convert(Image.FORMAT_RGBA8)
	var w := src.get_width()
	var h := src.get_height()
	# Convertir blanco a transparente y oscuro a negro pleno puro.
	var col_has_ink: Array[bool] = []
	col_has_ink.resize(w)
	for x in w:
		var any := false
		for y in h:
			var c := src.get_pixel(x, y)
			var lum := c.r * 0.299 + c.g * 0.587 + c.b * 0.114
			if lum < 0.85:
				var a := clampf((0.88 - lum) / 0.35, 0.0, 1.0)
				src.set_pixel(x, y, Color(0.0, 0.0, 0.0, a))
				if a > 0.35:
					any = true
			else:
				src.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
		col_has_ink[x] = any
	# Detectar segmentos horizontales contiguos con tinta.
	var segs: Array[Vector2i] = []
	var in_seg := false
	var seg_ini := 0
	for x in w:
		if col_has_ink[x] and not in_seg:
			in_seg = true
			seg_ini = x
		elif not col_has_ink[x] and in_seg:
			if x - seg_ini > 30:
				segs.append(Vector2i(seg_ini, x - 1))
			in_seg = false
	if in_seg and w - seg_ini > 30:
		segs.append(Vector2i(seg_ini, w - 1))
	if segs.size() != 3:
		push_error("Se esperaban 3 siluetas horizontales, se hallaron %d" % segs.size())
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://objetos"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://mitos/ao_ao"))
	var destinos := [
		"res://objetos/panal.png",
		"res://objetos/tronco_chico.png",
		"res://mitos/ao_ao/silueta.png",
	]
	for i in 3:
		var x0 := segs[i].x
		var x1 := segs[i].y
		var y0 := h - 1
		var y1 := 0
		for x in range(x0, x1 + 1):
			for y in h:
				if src.get_pixel(x, y).a > 0.2:
					y0 = mini(y0, y)
					y1 = maxi(y1, y)
		var pad := 6
		var rx := maxi(0, x0 - pad)
		var ry := maxi(0, y0 - pad)
		var rw := mini(w - rx, (x1 - x0 + 1) + pad * 2)
		var rh := mini(h - ry, (y1 - y0 + 1) + pad * 2)
		var sub := src.get_region(Rect2i(rx, ry, rw, rh))
		# Si es Ao Ao (índice 2), mirar hacia la derecha (la fuente mira a la izquierda).
		if i == 2:
			sub.flip_x()
		var serr := sub.save_png(destinos[i])
		print("Guardado %s (%dx%d) err=%d" % [destinos[i], rw, rh, serr])
	quit(0)
