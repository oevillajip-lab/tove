extends SceneTree
## Crea res://vegetacion/lianas/pared_liana.png combinando 3 lianas reales de Oscar
## (de fuentes/vegetacion/lianas_12_oscar.png, excluyendo las 3 trenzadas [2, 6, 8])
## en una sola tira vertical orgánica y continua (sin bordes rectos ni cortes).

func _init() -> void:
	call_deferred("_hacer")


func _hacer() -> void:
	var src := Image.new()
	if src.load(ProjectSettings.globalize_path("res://fuentes/vegetacion/lianas_12_oscar.png")) != OK:
		push_error("No se pudo abrir lianas_12_oscar.png")
		quit(1)
		return
	src.convert(Image.FORMAT_RGBA8)
	var w := src.get_width()
	var h := src.get_height()
	# Detectar las 12 columnas de lianas
	var col_ink: Array[bool] = []
	col_ink.resize(w)
	for x in w:
		var any := false
		for y in h:
			var c := src.get_pixel(x, y)
			if (c.r + c.g + c.b) / 3.0 < 0.75 and c.a > 0.2:
				any = true
				break
		col_ink[x] = any
	var segs: Array[Vector2i] = []
	var in_s := false
	var s0 := 0
	for x in w:
		if col_ink[x] and not in_s:
			in_s = true
			s0 = x
		elif not col_ink[x] and in_s:
			if x - s0 > 15:
				segs.append(Vector2i(s0, x - 1))
			in_s = false
	if in_s and w - s0 > 15:
		segs.append(Vector2i(s0, w - 1))

	# Componer 3 lianas finas naturales (índices 0, 3, 9) cayendo juntas en una sola pieza continua
	var out_w := 140
	var out_h := 880
	var out := Image.create(out_w, out_h, false, Image.FORMAT_RGBA8)
	var elegidas := [[0, 14, 0, 1.0], [3, 44, 35, 0.94], [9, 76, 15, 0.88]]
	for e in elegidas:
		var idx: int = e[0]
		if idx >= segs.size():
			continue
		var sx0 := segs[idx].x
		var sx1 := segs[idx].y
		var sw := sx1 - sx0 + 1
		var sub := src.get_region(Rect2i(sx0, 0, sw, h))
		# Convertir blanco a transparente, negro pleno puro
		for yy in h:
			for xx in sw:
				var c := sub.get_pixel(xx, yy)
				var lum := (c.r + c.g + c.b) / 3.0
				var a := clampf((0.85 - lum) * 2.5, 0.0, 1.0) * c.a
				sub.set_pixel(xx, yy, Color(0.0, 0.0, 0.0, a))
		var nh := int(round((out_h - int(e[2])) * float(e[3])))
		var nw := maxi(16, int(round(float(sw) * float(nh) / float(h))))
		sub.resize(nw, nh, Image.INTERPOLATE_LANCZOS)
		var ox: int = int(e[1])
		var oy: int = int(e[2])
		for yy in nh:
			for xx in nw:
				var dx := ox + xx
				var dy := oy + yy
				if dx >= 0 and dx < out_w and dy >= 0 and dy < out_h:
					var sc := sub.get_pixel(xx, yy)
					if sc.a > 0.05:
						var dc := out.get_pixel(dx, dy)
						out.set_pixel(dx, dy, Color(0.0, 0.0, 0.0, maxf(dc.a, sc.a)))

	var dst := ProjectSettings.globalize_path("res://vegetacion/lianas/pared_liana.png")
	out.save_png(dst)
	print("Guardado pared_liana.png (%dx%d)" % [out_w, out_h])
	quit(0)
