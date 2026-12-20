extends SceneTree
## Convierte la imagen de Mbói Tu'ĩ a una silueta negra 100% plena (sello de tinta, cero detalles internos)
## en res://mitos/mboi_tui/silueta.png y genera escenas/mundo_05/mundo.tscn editable para Godot.
## Uso: godot --headless --path . --script res://herramientas/generar_mundo_05.gd

const SRC_MITO := "res://fuentes/mitos/mboi_tui_silueta.jpg"
const DST_MITO := "res://mitos/mboi_tui/silueta.png"
const DST_TSCN := "res://escenas/mundo_05/mundo.tscn"


func _initialize() -> void:
	call_deferred("_generar")


func _generar() -> void:
	_preparar_silueta_mito()
	_generar_escena()
	quit(0)


func _preparar_silueta_mito() -> void:
	var img := Image.new()
	if img.load(ProjectSettings.globalize_path(SRC_MITO)) != OK:
		push_error("No se pudo abrir " + SRC_MITO)
		return
	var W := img.get_width()
	var H := img.get_height()
	var x0 := W; var x1 := 0; var y0 := H; var y1 := 0
	for y in H:
		for x in W:
			var c := img.get_pixel(x, y)
			if (c.r + c.g + c.b) / 3.0 < 0.65:
				if x < x0: x0 = x
				if x > x1: x1 = x
				if y < y0: y0 = y
				if y > y1: y1 = y
	x0 = maxi(0, x0 - 4); y0 = maxi(0, y0 - 4)
	x1 = mini(W - 1, x1 + 4); y1 = mini(H - 1, y1 + 4)
	var rw := x1 - x0 + 1; var rh := y1 - y0 + 1
	var out := Image.create(rw, rh, false, Image.FORMAT_RGBA8)
	for oy in rh:
		for ox in rw:
			var c := img.get_pixel(x0 + ox, y0 + oy)
			var lum := (c.r + c.g + c.b) / 3.0
			var a := clampf((0.82 - lum) * 2.2, 0.0, 1.0)
			if a > 0.02:
				out.set_pixel(ox, oy, Color(0.0, 0.0, 0.0, a))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://mitos/mboi_tui"))
	out.save_png(ProjectSettings.globalize_path(DST_MITO))
	print("Silueta Mbói Tu'ĩ guardada: ", rw, "x", rh, " -> ", DST_MITO)


func _generar_escena() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://escenas/mundo_05"))
	var raiz := Node2D.new()
	raiz.name = "Mundo05"
	raiz.set_script(load("res://scripts/editor/mundo_editable.gd"))

	var g_suelo := Node2D.new(); g_suelo.name = "Suelo"; raiz.add_child(g_suelo); g_suelo.owner = raiz
	var g_arb := Node2D.new(); g_arb.name = "Arboles"; raiz.add_child(g_arb); g_arb.owner = raiz
	var g_pl := Node2D.new(); g_pl.name = "Plantas"; raiz.add_child(g_pl); g_pl.owner = raiz
	var g_lia := Node2D.new(); g_lia.name = "Lianas"; raiz.add_child(g_lia); g_lia.owner = raiz
	var g_pts := Node2D.new(); g_pts.name = "Puntos"; raiz.add_child(g_pts); g_pts.owner = raiz

	# --- 1) Suelos orgánicos (sin bordes rectos ni cuadrados) ---
	# Tramo E1-E3 (0..2260): entrada descendente suave hacia la bóveda
	_suelo(raiz, g_suelo, "Suelo_E1_E3", _franja([[ -300, -4600], [400, -4600], [1100, -4510], [1750, -4410], [2260, -4380]], -3200))
	# Tramo E3-E5 (2740..4160): isla entre la primera liana y el puente de tronco
	_suelo(raiz, g_suelo, "Suelo_E3_E5", _franja([[2740, -4380], [3200, -4365], [3750, -4355], [4160, -4350]], -3200))
	# Tramo E5-E10 (4580..10600): claro de pedrera, colonia de murciélagos y escalón del bloque con cuña
	_suelo(raiz, g_suelo, "Suelo_E5_E10", _franja([
		[4580, -4350], [5300, -4350], [6300, -4350], [7400, -4350], [8060, -4350],
		[8100, -4590], [8750, -4595], [9600, -4590], [10600, -4590]
	], -3200))
	# Tramo E11-E12: fondo del charco del yacaré (10600..11550)
	_suelo(raiz, g_suelo, "Suelo_Charco_E11", _franja([
		[10540, -4590], [10720, -4410], [11080, -4380], [11420, -4405], [11610, -4590]
	], -3200))
	# Tramo E12-E16 (11550..15000): orilla tras el yacaré + pared escalable en x=12900 hasta cornisa -5010
	_suelo(raiz, g_suelo, "Suelo_E12_E16", _franja([
		[11550, -4590], [12200, -4590], [12880, -4590],
		[12915, -5010], [13700, -5015], [14600, -5010], [15050, -5010]
	], -3200))
	# Tramo E16-E20 (15000..19100): cornisa del derrumbe + pendiente resbalosa hacia el abismo
	_suelo(raiz, g_suelo, "Suelo_E16_E20", _franja([
		[15000, -5010], [16000, -5010], [17050, -5010], [17750, -5010],
		[18250, -4820], [18750, -4640], [19120, -4520]
	], -3200))
	# Tramo E20-E21 (19680..21220): orilla de llegada al lago de Mbói Tu'ĩ
	_suelo(raiz, g_suelo, "Suelo_E20_E21", _franja([
		[19680, -4520], [20250, -4520], [20780, -4520], [21220, -4520]
	], -3200))
	# Tramo E22-E24: lecho profundo del lago de Mbói Tu'ĩ (21160..23160)
	_suelo(raiz, g_suelo, "Suelo_Lago_MboiTui", _franja([
		[21160, -4520], [21380, -4120], [22150, -4060], [22940, -4120], [23160, -4520]
	], -3200))
	# Tramo E24-E26 (23100..26000): orilla final tras cruzar sobre las rocas reveladas por Mbói Tu'ĩ
	_suelo(raiz, g_suelo, "Suelo_E24_E26", _franja([
		[23100, -4520], [23850, -4525], [24800, -4515], [26000, -4520]
	], -3200))

	# --- 2) Árboles reales de Oscar (vegetacion/arboles/), SIEMPRE con las raíces bien hundidas en el suelo ---
	var arboles_cfg := [
		[750, "res://vegetacion/arboles/trepar_1.png", 520.0, false],
		[1620, "res://vegetacion/arboles/a01_2.png", 540.0, true],
		[3980, "res://vegetacion/arboles/trepar_3.png", 520.0, false],   # sostiene el tronco recostado de E4-E5
		[6550, "res://vegetacion/arboles/a02_3.png", 560.0, true],
		[9150, "res://vegetacion/arboles/trepar_4.png", 530.0, false],
		[10480, "res://vegetacion/arboles/trepar_2.png", 550.0, false],
		[11850, "res://vegetacion/arboles/a05_2.png", 520.0, true],
		[14100, "res://vegetacion/arboles/trepar_5.png", 540.0, false],
		[20050, "res://vegetacion/arboles/a01_5.png", 550.0, false],
		[23550, "res://vegetacion/arboles/trepar_1.png", 560.0, true],
		[24650, "res://vegetacion/arboles/a02_5.png", 530.0, false],
		[25450, "res://vegetacion/arboles/trepar_3.png", 520.0, true],
	]
	for i in arboles_cfg.size():
		var a: Array = arboles_cfg[i]
		var ax := float(a[0])
		var alto := float(a[2])
		var y_base := _altura_suelo(g_suelo, ax)
		# Raíces bien metidas dentro de la base sólida (nunca flotando ni a la vista sobre tierra)
		_arbol(raiz, g_arb, "Arbol_E_%d" % i, Vector2(ax, y_base + maxf(alto * 0.14, 70.0)), a[1], alto, a[3])

	# --- 3) Lianas naturales ---
	_liana(raiz, g_lia, "Liana_E3", Vector2(2500, -5250), 860.0, true)
	_liana(raiz, g_lia, "Liana_E11_A", Vector2(10920, -5450), 860.0, true)
	_liana(raiz, g_lia, "Liana_E11_B", Vector2(11260, -5450), 860.0, true)
	_liana(raiz, g_lia, "Liana_E19", Vector2(19390, -5380), 850.0, true)

	# --- 4) Presas escalables en la pared de E13 (x = 12892, y = -4650 .. -4985) ---
	for k in 8:
		var py := -4655.0 - k * 46.0
		var tex := "res://objetos/piedras/piedra_%d.png" % ((k % 6) + 1)
		_planta(raiz, g_pl, "Presa_E13_%d" % k, Vector2(12894.0 + (k % 2) * 5.0, py), tex, 15.0, false, true)

	# --- 5) Puntos de control ---
	var controles := [
		[220, -4600], [4850, -4350], [9550, -4590],
		[14550, -5010], [20200, -4520], [23400, -4520]
	]
	for i in controles.size():
		_punto(raiz, g_pts, "Control_E_%d" % i, Vector2(controles[i][0], controles[i][1]))

	var pack := PackedScene.new()
	pack.pack(raiz)
	var err := ResourceSaver.save(pack, DST_TSCN)
	raiz.free()
	print("Mundo 5 guardado en ", DST_TSCN, " (err=", err, ")")


func _franja(arriba: Array, fondo_y: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(arriba[0][0]) + 505
	for i in arriba.size():
		var p := Vector2(float(arriba[i][0]), float(arriba[i][1]))
		pts.append(p)
		if i + 1 < arriba.size():
			var q := Vector2(float(arriba[i + 1][0]), float(arriba[i + 1][1]))
			var dist := p.distance_to(q)
			if dist > 220.0 and absf(q.x - p.x) > 120.0:
				var segs := int(dist / 160.0)
				for s in range(1, segs):
					var f := float(s) / float(segs)
					pts.append(p.lerp(q, f) + Vector2(0, rng.randf_range(-6.0, 6.0)))
	pts.append(Vector2(float(arriba[-1][0]), fondo_y))
	pts.append(Vector2(float(arriba[0][0]), fondo_y))
	return pts


func _suelo(raiz: Node, padre: Node, nombre: String, poly: PackedVector2Array) -> void:
	var n := Polygon2D.new()
	n.name = nombre
	n.set_script(load("res://scripts/editor/pieza_suelo.gd"))
	n.polygon = poly
	n.color = Color.BLACK
	padre.add_child(n)
	n.owner = raiz


## Mide la altura real más baja del suelo bajo el tronco (x ± 35 px) para hundir siempre las raíces.
func _altura_suelo(g_suelo: Node, x: float) -> float:
	var peor := -INF
	for dx in [-35.0, 0.0, 35.0]:
		var tx: float = x + float(dx)
		for child in g_suelo.get_children():
			if not (child is Polygon2D):
				continue
			var pts: PackedVector2Array = child.polygon
			for i in pts.size() - 2:
				var a := pts[i]
				var b := pts[i + 1]
				if (a.x <= tx and tx <= b.x) or (b.x <= tx and tx <= a.x):
					if absf(b.x - a.x) > 0.01:
						var f: float = (tx - a.x) / (b.x - a.x)
						peor = maxf(peor, lerpf(a.y, b.y, f))
	return peor if peor > -1e8 else -4500.0


func _arbol(raiz: Node, padre: Node, nombre: String, pos: Vector2, ruta: String, alto: float, espejo: bool) -> void:
	var s := Sprite2D.new()
	s.name = nombre
	s.set_script(load("res://scripts/editor/pieza_arbol.gd"))
	s.position = pos
	s.texture = load(ruta)
	s.set("alto", alto)
	s.flip_h = espejo
	padre.add_child(s)
	s.owner = raiz


func _planta(raiz: Node, padre: Node, nombre: String, pos: Vector2, ruta: String, alto: float, solido: bool, escalable: bool) -> void:
	var s := Sprite2D.new()
	s.name = nombre
	s.set_script(load("res://scripts/editor/pieza_planta.gd"))
	s.position = pos
	s.texture = load(ruta)
	s.set("alto", alto)
	s.set("solido", solido)
	s.set("escalable", escalable)
	s.set("viento", 0.0)
	s.z_index = 2
	padre.add_child(s)
	s.owner = raiz


func _liana(raiz: Node, padre: Node, nombre: String, pos: Vector2, largo: float, trepable: bool) -> void:
	var l := Node2D.new()
	l.name = nombre
	l.set_script(load("res://scripts/editor/pieza_liana.gd"))
	l.position = pos
	l.set("largo", largo)
	l.set("trepable", trepable)
	padre.add_child(l)
	l.owner = raiz


func _punto(raiz: Node, padre: Node, nombre: String, pos: Vector2) -> void:
	var p := Marker2D.new()
	p.name = nombre
	p.set_script(load("res://scripts/editor/pieza_punto.gd"))
	p.position = pos
	p.set("clase", "Control")
	padre.add_child(p)
	p.owner = raiz
