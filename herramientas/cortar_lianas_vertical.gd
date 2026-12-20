extends SceneTree
## Corta una lámina con lianas verticales (negro sobre blanco o transparente) en piezas
## horizontales para Line2D (vegetacion/lianas/) y guarda el perfil exacto del tallo
## en piezas.json para que las manos del niño toquen siempre el tallo negro real.
## Uso: godot --headless --path . --script res://herramientas/cortar_lianas_vertical.gd

const FUENTE := "res://fuentes/vegetacion/lianas_12_oscar.png"
const DESTINO := "res://vegetacion/lianas/"
const BANDA := 300
const GROSOR_OBJ := 20.0
const MUESTRAS := 16


func _initialize() -> void:
	call_deferred("_cortar")


func _es_tinta(c: Color) -> bool:
	return c.a > 0.25 and (c.r + c.g + c.b) / 3.0 < 0.65


func _tinta(c: Color) -> float:
	if c.a < 0.02:
		return 0.0
	var lum := (c.r + c.g + c.b) / 3.0
	return clampf((1.0 - lum) * c.a * 1.15, 0.0, 1.0)


func _cortar() -> void:
	var img := Image.new()
	var err := img.load(ProjectSettings.globalize_path(FUENTE))
	if err != OK:
		push_error("No se pudo abrir " + FUENTE)
		quit(1)
		return
	var W := img.get_width()
	var H := img.get_height()
	print("Lámina: ", W, "x", H)

	# Detectar las columnas de cada liana
	var cols: Array = []
	var x := 0
	while x < W:
		if _col_tiene_tinta(img, x, H):
			var x0 := x
			while x < W and _col_tiene_tinta(img, x, H):
				x += 1
			if x - x0 > 15:
				cols.append([x0, x - 1])
		x += 1
	print("Lianas detectadas: ", cols.size())

	# Limpiar piezas viejas de variantes (dejando inicio.png y fin.png si existen)
	var dir := DirAccess.open(DESTINO)
	if dir:
		for f in dir.get_files():
			if f.ends_with(".png") and (f.begins_with("tramo_") or f.begins_with("fin_") or f.begins_with("ini_")):
				dir.remove(f)

	var info := {"banda": BANDA, "grosor": GROSOR_OBJ, "piezas": [], "perfiles": {}}
	for k in cols.size():
		var x0: int = cols[k][0]
		var x1: int = cols[k][1]
		var y0 := 0
		while y0 < H and not _fila_tiene_tinta(img, x0, x1, y0):
			y0 += 1
		var y1 := H - 1
		while y1 > y0 and not _fila_tiene_tinta(img, x0, x1, y1):
			y1 -= 1
		var datos := _analizar_tallo(img, x0, x1, y0, y1)
		var centros: PackedFloat32Array = datos.centros
		var ref_x: float = datos.ref_x
		var grosor: float = maxf(datos.grosor, 6.0)
		var escala := clampf(GROSOR_OBJ / grosor, 0.45, 1.35)
		var alto_liana := y1 - y0 + 1
		var c1 := y0 + int(alto_liana * 0.22)
		var c2 := y0 + int(alto_liana * 0.74)

		var recortes := [
			["ini_%d.png" % k, y0, c1],
			["tramo_%d_00.png" % k, c1, c2],
			["fin_%d.png" % k, c2, y1 + 1],
		]
		for rec in recortes:
			var nombre: String = rec[0]
			var ra: int = rec[1]
			var rb: int = rec[2]
			var res := _generar_pieza(img, x0, x1, ra, rb, y0, centros, ref_x, escala)
			var out_img: Image = res.img
			out_img.save_png(ProjectSettings.globalize_path(DESTINO + nombre))
			info.piezas.append([nombre, out_img.get_width()])
			info.perfiles[nombre] = res.perfil
		print("  Liana %d: x=%d..%d y=%d..%d grosor=%.1f esc=%.2f" % [k, x0, x1, y0, y1, grosor, escala])

	var f := FileAccess.open(ProjectSettings.globalize_path(DESTINO + "piezas.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(info, "\t"))
	f.close()
	print("Listo: ", info.piezas.size(), " piezas guardadas en ", DESTINO)
	quit(0)


func _col_tiene_tinta(img: Image, x: int, H: int) -> bool:
	for y in range(0, H, 4):
		if _es_tinta(img.get_pixel(x, y)):
			return true
	return false


func _fila_tiene_tinta(img: Image, x0: int, x1: int, y: int) -> bool:
	for x in range(x0, x1 + 1, 2):
		if _es_tinta(img.get_pixel(x, y)):
			return true
	return false


## Encuentra el centro del tallo principal en cada fila y su grosor mediano.
func _analizar_tallo(img: Image, x0: int, x1: int, y0: int, y1: int) -> Dictionary:
	var n := y1 - y0 + 1
	var centros := PackedFloat32Array()
	centros.resize(n)
	var grosores: Array[float] = []
	var todos_c: Array[float] = []
	var medio_col := (x0 + x1) * 0.5
	for i in n:
		var y := y0 + i
		var corridas: Array = []
		var ini := -1
		for x in range(x0, x1 + 2):
			var v := x <= x1 and _es_tinta(img.get_pixel(x, y))
			if v and ini < 0:
				ini = x
			elif not v and ini >= 0:
				corridas.append([ini, x - 1, x - ini])
				ini = -1
		if corridas.is_empty():
			centros[i] = medio_col
			continue
		# Elegir la corrida más cercana al centro de la liana ponderada por grosor
		var mejor: Array = corridas[0]
		var mejor_score := -1e9
		for c in corridas:
			var cx: float = (c[0] + c[1]) * 0.5
			var score: float = float(c[2]) * 1.4 - absf(cx - medio_col) * 0.6
			if score > mejor_score:
				mejor_score = score
				mejor = c
		var cx_m: float = (mejor[0] + mejor[1]) * 0.5
		centros[i] = cx_m
		todos_c.append(cx_m)
		if i > n * 0.1 and i < n * 0.85:
			grosores.append(float(mejor[2]))
	todos_c.sort()
	grosores.sort()
	var ref_x: float = todos_c[todos_c.size() / 2] if not todos_c.is_empty() else medio_col
	var g: float = grosores[grosores.size() / 2] if not grosores.is_empty() else GROSOR_OBJ
	# Suavizar apenas los centros para evitar saltos por hojitas pegadas al tallo
	var suave := PackedFloat32Array()
	suave.resize(n)
	for i in n:
		var s := 0.0
		var cnt := 0
		for j in range(maxi(0, i - 6), mini(n, i + 7)):
			s += centros[j]
			cnt += 1
		suave[i] = s / maxf(1, cnt)
	return {"centros": suave, "ref_x": ref_x, "grosor": g}


## Genera una tira horizontal W x BANDA (negro con alfa limpio) y su perfil de desplazamiento del tallo.
func _generar_pieza(img: Image, x0: int, x1: int, ra: int, rb: int, y0: int, centros: PackedFloat32Array, ref_x: float, escala: float) -> Dictionary:
	var largo_orig := rb - ra
	var w_out := maxi(16, int(round(largo_orig * escala)))
	var out := Image.create(w_out, BANDA, false, Image.FORMAT_RGBA8)
	var half := BANDA * 0.5
	for ox in w_out:
		var sy := ra + int(float(ox) / escala)
		if sy >= rb:
			sy = rb - 1
		for oy in BANDA:
			# oy=0 -> lado izquierdo de la liana (+X en vertical); oy=BANDA-1 -> lado derecho (-X en vertical)
			var sx := int(round(ref_x + (half - oy) / escala))
			if sx < x0 or sx > x1:
				continue
			var a := _tinta(img.get_pixel(sx, sy))
			if a > 0.02:
				out.set_pixel(ox, oy, Color(0.0, 0.0, 0.0, a))
	# Muestrear el desplazamiento real del tallo (en px de la banda respecto al centro, + = hacia oy=0 = +X)
	var perfil: Array = []
	for m in MUESTRAS:
		var f := float(m) / float(MUESTRAS - 1)
		var idx := clampi(ra - y0 + int(round(f * (largo_orig - 1))), 0, centros.size() - 1)
		var off := (centros[idx] - ref_x) * escala
		perfil.append(snappedf(off, 0.1))
	return {"img": out, "perfil": perfil}
