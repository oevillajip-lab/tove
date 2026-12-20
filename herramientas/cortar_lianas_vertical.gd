extends SceneTree
## Corta una lámina con lianas verticales (negro sobre blanco o transparente) en piezas
## horizontales para Line2D (vegetacion/lianas/) y guarda el perfil exacto del tallo
## en piezas.json para que las manos del niño toquen siempre el tallo negro real.
## Nota de Oscar (20/12): las 3 variantes trenzadas anchas en ochos (índices 2, 6 y 8)
## se excluyen de lianas colgantes (quedan en fuentes/ para usarlas acostadas sobre el monte).
## Uso: godot --headless --path . --script res://herramientas/cortar_lianas_vertical.gd

const FUENTE := "res://fuentes/vegetacion/lianas_12_oscar.png"
const DESTINO := "res://vegetacion/lianas/"
const EXCLUIR_COLGANTES := [2, 6, 8]
const BANDA := 300
const GROSOR_OBJ := 16.0
const MUESTRAS := 16
const ZONA_EMPALME := 32      # px alrededor de cada corte donde el tallo se alinea al centro sin escalón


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

	var dir := DirAccess.open(DESTINO)
	if dir:
		for f in dir.get_files():
			if (f.ends_with(".png") or f.ends_with(".png.import")) and (f.begins_with("tramo_") or f.begins_with("fin_") or f.begins_with("ini_")):
				dir.remove(f)

	var info := {"banda": BANDA, "grosor": GROSOR_OBJ, "piezas": [], "perfiles": {}}
	var usadas := 0
	for k in cols.size():
		if k in EXCLUIR_COLGANTES:
			print("  Liana %d: excluida de colgantes (trenzada ancha)" % k)
			continue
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
		var extras: PackedFloat32Array = datos.extras
		var ref_x: float = datos.ref_x
		var grosor: float = maxf(datos.grosor, 6.0)
		var escala := clampf(GROSOR_OBJ / grosor, 0.45, 1.2)
		var alto_liana := y1 - y0 + 1
		var c1 := _mejor_corte(y0, int(y0 + alto_liana * 0.16), int(y0 + alto_liana * 0.30), centros, extras, ref_x)
		var c2 := _mejor_corte(y0, int(y0 + alto_liana * 0.68), int(y0 + alto_liana * 0.82), centros, extras, ref_x)

		var recortes := [
			["ini_%d.png" % usadas, y0, c1, false, true],
			["tramo_%d_00.png" % usadas, c1, c2, true, true],
			["fin_%d.png" % usadas, c2, y1 + 1, true, false],
		]
		for rec in recortes:
			var nombre: String = rec[0]
			var ra: int = rec[1]
			var rb: int = rec[2]
			var alinear_ini: bool = rec[3]
			var alinear_fin: bool = rec[4]
			var res := _generar_pieza(img, x0, x1, ra, rb, y0, centros, ref_x, escala, alinear_ini, alinear_fin)
			var out_img: Image = res.img
			out_img.save_png(ProjectSettings.globalize_path(DESTINO + nombre))
			info.piezas.append([nombre, out_img.get_width()])
			info.perfiles[nombre] = res.perfil
		print("  Liana %d -> variante %d: c1=%d c2=%d grosor=%.1f esc=%.2f" % [k, usadas, c1, c2, grosor, escala])
		usadas += 1

	var f := FileAccess.open(ProjectSettings.globalize_path(DESTINO + "piezas.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(info, "\t"))
	f.close()
	print("Listo: ", usadas, " variantes (", info.piezas.size(), " piezas) en ", DESTINO)
	quit(0)


func _mejor_corte(y0: int, ya: int, yb: int, centros: PackedFloat32Array, extras: PackedFloat32Array, ref_x: float) -> int:
	var mejor_y := (ya + yb) / 2
	var mejor_costo := 1e9
	for y in range(ya, yb + 1):
		var i := clampi(y - y0, 0, centros.size() - 1)
		var costo := extras[i] * 2.5 + absf(centros[i] - ref_x) * 1.5
		if costo < mejor_costo:
			mejor_costo = costo
			mejor_y = y
	return mejor_y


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


func _analizar_tallo(img: Image, x0: int, x1: int, y0: int, y1: int) -> Dictionary:
	var n := y1 - y0 + 1
	var centros := PackedFloat32Array()
	var extras := PackedFloat32Array()
	centros.resize(n)
	extras.resize(n)
	var grosores: Array[float] = []
	var todos_c: Array[float] = []
	var medio_col := (x0 + x1) * 0.5
	for i in n:
		var y := y0 + i
		var corridas: Array = []
		var ini := -1
		var tinta_total := 0
		for x in range(x0, x1 + 2):
			var v := x <= x1 and _es_tinta(img.get_pixel(x, y))
			if v:
				tinta_total += 1
			if v and ini < 0:
				ini = x
			elif not v and ini >= 0:
				corridas.append([ini, x - 1, x - ini])
				ini = -1
		if corridas.is_empty():
			centros[i] = medio_col
			extras[i] = 99.0
			continue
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
		extras[i] = float(tinta_total - int(mejor[2]))
		todos_c.append(cx_m)
		if i > n * 0.1 and i < n * 0.85:
			grosores.append(float(mejor[2]))
	todos_c.sort()
	grosores.sort()
	var ref_x: float = todos_c[todos_c.size() / 2] if not todos_c.is_empty() else medio_col
	var g: float = grosores[grosores.size() / 2] if not grosores.is_empty() else GROSOR_OBJ
	var suave := PackedFloat32Array()
	suave.resize(n)
	for i in n:
		var s := 0.0
		var cnt := 0
		for j in range(maxi(0, i - 6), mini(n, i + 7)):
			s += centros[j]
			cnt += 1
		suave[i] = s / maxf(1, cnt)
	return {"centros": suave, "extras": extras, "ref_x": ref_x, "grosor": g}


## Genera una tira horizontal W x BANDA alineando suavemente los extremos de corte al centro
## para que la unión entre inicio, tramos repetidos y punta sea completamente invisible.
func _generar_pieza(img: Image, x0: int, x1: int, ra: int, rb: int, y0: int, centros: PackedFloat32Array,
		ref_x: float, escala: float, alinear_ini: bool, alinear_fin: bool) -> Dictionary:
	var largo_orig := rb - ra
	var w_out := maxi(16, int(round(largo_orig * escala)))
	var out := Image.create(w_out, BANDA, false, Image.FORMAT_RGBA8)
	var half := BANDA * 0.5
	var off_a := centros[clampi(ra - y0, 0, centros.size() - 1)] - ref_x
	var off_b := centros[clampi(rb - 1 - y0, 0, centros.size() - 1)] - ref_x
	var shifts := PackedFloat32Array()
	shifts.resize(w_out)
	for ox in w_out:
		var sy := ra + int(float(ox) / escala)
		if sy >= rb:
			sy = rb - 1
		var shift := 0.0
		if alinear_ini and ox < ZONA_EMPALME:
			var t := float(ox) / float(ZONA_EMPALME)
			shift += off_a * 0.5 * (1.0 + cos(t * PI))
		if alinear_fin and (w_out - 1 - ox) < ZONA_EMPALME:
			var t := float(w_out - 1 - ox) / float(ZONA_EMPALME)
			shift += off_b * 0.5 * (1.0 + cos(t * PI))
		shifts[ox] = shift
		for oy in BANDA:
			var sx := int(round(ref_x + shift + (half - oy) / escala))
			if sx < x0 or sx > x1:
				continue
			var a := _tinta(img.get_pixel(sx, sy))
			if a > 0.02:
				out.set_pixel(ox, oy, Color(0.0, 0.0, 0.0, a))
	var perfil: Array = []
	for m in MUESTRAS:
		var f := float(m) / float(MUESTRAS - 1)
		var ox := clampi(int(round(f * (w_out - 1))), 0, w_out - 1)
		var idx := clampi(ra - y0 + int(round(f * (largo_orig - 1))), 0, centros.size() - 1)
		var off := (centros[idx] - ref_x - shifts[ox]) * escala
		perfil.append(snappedf(off, 0.1))
	return {"img": out, "perfil": perfil}
