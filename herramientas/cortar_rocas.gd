extends SceneTree
## Corta la lámina de 12 rocas (3 filas x 4 columnas, negro sobre blanco) en PNG individuales
## con alfa limpio en objetos/piedras/ (roca_00.png .. roca_11.png).
## Uso: godot --headless --path . --script res://herramientas/cortar_rocas.gd

const FUENTE := "res://fuentes/objetos/rocas_12_oscar.png"
const DESTINO := "res://objetos/piedras/"


func _initialize() -> void:
	call_deferred("_cortar")


func _tinta(c: Color) -> float:
	if c.a < 0.02:
		return 0.0
	var lum := (c.r + c.g + c.b) / 3.0
	return clampf((1.0 - lum) * c.a * 1.15, 0.0, 1.0)


func _cortar() -> void:
	var img := Image.new()
	if img.load(ProjectSettings.globalize_path(FUENTE)) != OK:
		push_error("No se pudo abrir " + FUENTE)
		quit(1)
		return
	var W := img.get_width()
	var H := img.get_height()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DESTINO))
	var dir := DirAccess.open(DESTINO)
	if dir:
		for f in dir.get_files():
			if f.ends_with(".png") or f.ends_with(".png.import"):
				dir.remove(f)
	var idx := 0
	for fila in 3:
		var ya := int(H * fila / 3.0)
		var yb := int(H * (fila + 1) / 3.0)
		for col in 4:
			var xa := int(W * col / 4.0)
			var xb := int(W * (col + 1) / 4.0)
			var x0 := xb
			var x1 := xa
			var y0 := yb
			var y1 := ya
			for y in range(ya, yb):
				for x in range(xa, xb):
					if _tinta(img.get_pixel(x, y)) > 0.2:
						if x < x0: x0 = x
						if x > x1: x1 = x
						if y < y0: y0 = y
						if y > y1: y1 = y
			if x1 <= x0 or y1 <= y0:
				continue
			x0 = maxi(xa, x0 - 2)
			y0 = maxi(ya, y0 - 2)
			x1 = mini(xb - 1, x1 + 2)
			y1 = mini(yb - 1, y1 + 2)
			var rw := x1 - x0 + 1
			var rh := y1 - y0 + 1
			var out := Image.create(rw, rh, false, Image.FORMAT_RGBA8)
			for oy in rh:
				for ox in rw:
					var a := _tinta(img.get_pixel(x0 + ox, y0 + oy))
					if a > 0.02:
						out.set_pixel(ox, oy, Color(0.0, 0.0, 0.0, a))
			var nombre := "piedra_%d.png" % (idx + 1)
			out.save_png(ProjectSettings.globalize_path(DESTINO + nombre))
			print("  ", nombre, " ", rw, "x", rh)
			idx += 1
	print("Listo: ", idx, " rocas en ", DESTINO)
	quit(0)
