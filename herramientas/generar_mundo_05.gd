extends SceneTree
## Convierte la imagen de Mbói Tu'ĩ a silueta negra plena en res://mitos/mboi_tui/silueta.png
## y genera escenas/mundo_05/mundo.tscn editable para Godot con los 6 tramos naturales.
## Uso: godot --headless --path . --script res://herramientas/generar_mundo_05.gd

const SRC_MITO := "res://fuentes/mitos/mboi_tui_silueta.jpg"
const DST_MITO := "res://mitos/mboi_tui/silueta.png"
const DST_TSCN := "res://escenas/mundo_05/mundo.tscn"


const OCULTO := 1000.0  # lianas colgantes: cuánto sube el amarre por encima del cuadro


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

	# --- 1) Suelos orgánicos (6 tramos naturales, sin cortes rectos artificiales) ---
	# Tramo 1 (E1-E3): entrada al estero hasta primera liana
	_suelo(raiz, g_suelo, "Suelo_E1_E3", _franja([[-300, -4600], [400, -4600], [1100, -4510], [1750, -4410], [2260, -4380]], -3200))
	# Isla E3-E5: hasta tronco recostado contra árbol trepable
	_suelo(raiz, g_suelo, "Suelo_E3_E5", _franja([[2740, -4380], [3200, -4365], [3750, -4355], [4160, -4350]], -3200))
	# Tramo 2 (E5-E10): claro de pedrera, alero, panal + tapir + escalón alto (-4590) y colonia en sigilo
	_suelo(raiz, g_suelo, "Suelo_E5_E10", _franja([
		[4580, -4350], [5300, -4350], [6000, -4350], [6730, -4350],
		[6780, -4590], [7400, -4592], [8500, -4590], [9450, -4590]
	], -3200))
	# Tramo 3 (E10-E11): charco del yacaré (9450..10350)
	_suelo(raiz, g_suelo, "Suelo_Charco_Yacare", _franja([
		[9410, -4590], [9580, -4410], [9900, -4380], [10220, -4405], [10390, -4590]
	], -3200))
	# Orilla E11-E14 + pared escalable en x=11500 hasta cornisa -5010
	_suelo(raiz, g_suelo, "Suelo_E11_E14", _franja([
		[10350, -4590], [10950, -4590], [11480, -4590],
		[11515, -5010], [12400, -5015], [13400, -5010], [14220, -5010]
	], -3200))
	# Tramo 4 (E14-E16): pendiente resbalosa real hacia el abismo (resbala=true)
	_suelo(raiz, g_suelo, "Suelo_Pendiente_E15", _franja([
		[14180, -5010], [14620, -4820], [15020, -4640], [15360, -4520]
	], -3200), true)
	# Tramo 5 (E16-E19): llegada tras liana + claro de pedrera + charco de pirañas (17120..18380)
	_suelo(raiz, g_suelo, "Suelo_E16_E17", _franja([
		[15940, -4520], [16450, -4520], [17150, -4520]
	], -3200))
	_suelo(raiz, g_suelo, "Suelo_Charco_Piranas", _franja([
		[17110, -4520], [17320, -4180], [17750, -4140], [18180, -4180], [18390, -4520]
	], -3200))
	_suelo(raiz, g_suelo, "Suelo_E19_E21", _franja([
		[18350, -4520], [19150, -4525], [20050, -4520], [20810, -4520]
	], -3200))
	# Tramo 6 (E21-E24): lecho profundo del lago de Mbói Tu'ĩ (20780..23140)
	_suelo(raiz, g_suelo, "Suelo_Lago_MboiTui", _franja([
		[20760, -4520], [21020, -4120], [21950, -4060], [22900, -4120], [23160, -4520]
	], -3200))
	# Orilla final tras cruzar sobre Mbói Tu'ĩ (23100..26000)
	_suelo(raiz, g_suelo, "Suelo_E24_E26", _franja([
		[23100, -4520], [23850, -4525], [24800, -4515], [26000, -4520]
	], -3200))

	# --- 2) Árboles reales de Oscar (vegetacion/arboles/), SIEMPRE con raíces hundidas en el suelo ---
	var arboles_cfg := [
		[750, "res://vegetacion/arboles/trepar_1.png", 520.0, false],
		[1620, "res://vegetacion/arboles/a01_2.png", 540.0, true],
		[3980, "res://vegetacion/arboles/trepar_3.png", 520.0, false],   # sostiene tronco recostado E4-E5
		[5680, "res://vegetacion/arboles/a02_3.png", 560.0, false],      # copa/alero natural para refugiarse de las avispas
		[7120, "res://vegetacion/arboles/trepar_4.png", 530.0, false],
		[9180, "res://vegetacion/arboles/trepar_2.png", 550.0, false],
		[10680, "res://vegetacion/arboles/a05_2.png", 520.0, true],
		[12850, "res://vegetacion/arboles/trepar_5.png", 540.0, false],
		[16180, "res://vegetacion/arboles/a01_5.png", 550.0, false],
		[19500, "res://vegetacion/arboles/trepar_2.png", 540.0, true],
		[23550, "res://vegetacion/arboles/trepar_1.png", 560.0, true],
		[24650, "res://vegetacion/arboles/a02_5.png", 530.0, false],
		[25450, "res://vegetacion/arboles/trepar_3.png", 520.0, true],
	]
	for i in arboles_cfg.size():
		var a: Array = arboles_cfg[i]
		var ax := float(a[0])
		var alto := float(a[2])
		var y_base := _altura_suelo(g_suelo, ax)
		_arbol(raiz, g_arb, "Arbol_E_%d" % i, Vector2(ax, y_base + maxf(alto * 0.14, 70.0)), a[1], alto, a[3])

	# --- 3) Lianas naturales ---
	_liana(raiz, g_lia, "Liana_E3", Vector2(2500, -5250), 860.0, true)
	_liana(raiz, g_lia, "Liana_E10_A", Vector2(9740, -5450), 860.0, true)
	_liana(raiz, g_lia, "Liana_E10_B", Vector2(10080, -5450), 860.0, true)
	_liana(raiz, g_lia, "Liana_E16", Vector2(15640, -5380), 850.0, true)

	# --- 4) Tapiz de lianas escalables bien visibles en la pared de E12 (x = 11472, y = -5010 .. -4590) ---
	for k in 2:
		var s := Sprite2D.new()
		s.name = "LianaPared_E12_%d" % k
		s.set_script(load("res://scripts/editor/pieza_planta.gd"))
		s.position = Vector2(11487.0, -5010.0 + 210.0 * float(k + 1))
		s.texture = load("res://vegetacion/frente/lianas.png")
		s.set("alto", 280.0)
		s.set("ancho", 70.0)
		s.set("solido", false)
		s.set("escalable", true)
		s.set("viento", 0.0)
		s.z_index = 4
		g_pl.add_child(s)
		s.owner = raiz

	# --- 5) Puntos de control ---
	var controles := [
		[220, -4600], [4850, -4350], [7050, -4590],
		[11900, -5010], [16250, -4520], [20250, -4520], [23400, -4520]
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


func _suelo(raiz: Node, padre: Node, nombre: String, poly: PackedVector2Array, resbala: bool = false) -> void:
	var n := Polygon2D.new()
	n.name = nombre
	n.set_script(load("res://scripts/editor/pieza_suelo.gd"))
	n.polygon = poly
	n.color = Color.BLACK
	n.set("resbala", resbala)
	padre.add_child(n)
	n.owner = raiz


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
	l.position = pos - Vector2(0, OCULTO)  # amarre fuera de cuadro: nunca se ve dónde termina
	l.set("largo", largo + OCULTO)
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
