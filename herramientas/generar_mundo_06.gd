extends SceneTree
## Genera escenas/mundo_06/mundo.tscn (Mundo 6: Ao Ao · El árbol que resiste).
## Uso: godot --headless --path . --script res://herramientas/generar_mundo_06.gd

const DST_TSCN := "res://escenas/mundo_06/mundo.tscn"


const OCULTO := 1000.0  # lianas colgantes: cuánto sube el amarre por encima del cuadro


func _initialize() -> void:
	call_deferred("_generar")


func _generar() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://escenas/mundo_06"))
	var raiz := Node2D.new()
	raiz.name = "Mundo06"
	raiz.set_script(load("res://scripts/editor/mundo_editable.gd"))

	var g_suelo := Node2D.new(); g_suelo.name = "Suelo"; raiz.add_child(g_suelo); g_suelo.owner = raiz
	var g_arb := Node2D.new(); g_arb.name = "Arboles"; raiz.add_child(g_arb); g_arb.owner = raiz
	var g_pl := Node2D.new(); g_pl.name = "Plantas"; raiz.add_child(g_pl); g_pl.owner = raiz
	var g_lia := Node2D.new(); g_lia.name = "Lianas"; raiz.add_child(g_lia); g_lia.owner = raiz
	var g_pts := Node2D.new(); g_pts.name = "Puntos"; raiz.add_child(g_pts); g_pts.owner = raiz

	# --- 1) Suelos orgánicos (empalme suave desde -4520 del Mundo 5) ---
	# F1-F4: claro inicial + estampida + primer barranco
	_suelo(raiz, g_suelo, "Suelo_F1_F4", _franja([[-300, -4520], [500, -4520], [1800, -4525], [2900, -4520], [3600, -4520]], -3200))
	# F4-F6: isla tras primer puente hasta segundo barranco
	_suelo(raiz, g_suelo, "Suelo_F4_F6", _franja([[4040, -4520], [4900, -4518], [5600, -4522], [6180, -4520]], -3200))
	# F7-F8: carrera hasta barranco con liana
	_suelo(raiz, g_suelo, "Suelo_F7_F8", _franja([[6660, -4520], [7400, -4525], [8300, -4520]], -3200))
	# F9-F14: desfiladero bajo techo rocoso real + escalón a -4740 hasta estero
	_suelo(raiz, g_suelo, "Suelo_F9_F14", _franja([
		[8880, -4520], [9700, -4520], [11200, -4520], [12520, -4520],
		[12560, -4740], [13300, -4742], [14060, -4740]
	], -3200))
	# Techo rocoso orgánico REAL sobre el desfiladero F10-F11 (causa física visible del derrumbe)
	_techo(raiz, g_suelo, "Suelo_Techo_F10", PackedVector2Array([
		Vector2(9420, -5600), Vector2(11480, -5600),
		Vector2(11420, -5220), Vector2(11260, -5040), Vector2(10960, -4965),
		Vector2(10620, -4995), Vector2(10280, -4960), Vector2(9940, -4990),
		Vector2(9660, -5035), Vector2(9480, -5210)
	]))
	# F14-F15: lecho del estero del yacaré
	_suelo(raiz, g_suelo, "Suelo_Estero_F15", _franja([
		[14020, -4740], [14220, -4480], [14600, -4440], [14980, -4480], [15190, -4740]
	], -3200))
	# F15-F19: orilla tras estero + pared escalable en x=16100 hasta loma alta -5140
	_suelo(raiz, g_suelo, "Suelo_F15_F19", _franja([
		[15150, -4740], [15680, -4740], [16085, -4740],
		[16120, -5140], [17100, -5145], [18400, -5140], [19360, -5140]
	], -3200))
	# F20: bajada rápida resbalosa hacia el abismo (resbala=true)
	_suelo(raiz, g_suelo, "Suelo_Pendiente_F20", _franja([
		[19320, -5140], [19740, -4950], [20160, -4770], [20520, -4620]
	], -3200), true)
	# F21-F26: valle de persecución de Ao Ao + pindó sagrado + salida del Mundo 6
	_suelo(raiz, g_suelo, "Suelo_F21_F26", _franja([
		[21100, -4620], [21800, -4620], [22650, -4620], [23650, -4620], [24800, -4620], [26000, -4620]
	], -3200))

	# --- 2) Árboles reales de Oscar con raíces bien hundidas en el suelo ---
	var arboles_cfg := [
		[650, "res://vegetacion/arboles/a01_3.png", 540.0, false],
		[1680, "res://vegetacion/arboles/trepar_2.png", 530.0, false],
		[3430, "res://vegetacion/arboles/trepar_3.png", 540.0, false],   # sostiene primer tronco inclinado
		[4550, "res://vegetacion/arboles/a02_4.png", 550.0, true],
		[6000, "res://vegetacion/arboles/trepar_1.png", 540.0, false],   # sostiene segundo tronco inclinado
		[7550, "res://vegetacion/arboles/a05_1.png", 530.0, true],
		[9220, "res://vegetacion/arboles/trepar_4.png", 540.0, false],
		[13520, "res://vegetacion/arboles/trepar_2.png", 550.0, false],
		[15520, "res://vegetacion/arboles/a01_4.png", 520.0, true],
		[17080, "res://vegetacion/arboles/trepar_3.png", 540.0, false],
		[21450, "res://vegetacion/arboles/a02_2.png", 540.0, true],
		[22480, "res://vegetacion/arboles/a05_3.png", 530.0, false],
		[23650, "res://vegetacion/arboles/trepar_5.png", 640.0, false],  # EL PINDÓ SAGRADO que resiste al Ao Ao!
		[24850, "res://vegetacion/arboles/trepar_1.png", 540.0, true],
		[25580, "res://vegetacion/arboles/a01_6.png", 530.0, false],
	]
	for i in arboles_cfg.size():
		var a: Array = arboles_cfg[i]
		var ax := float(a[0])
		var alto := float(a[2])
		var y_base := _altura_suelo(g_suelo, ax)
		var nombre := "Arbol_Pindo_F24" if int(ax) == 23650 else ("Arbol_F_%d" % i)
		_arbol(raiz, g_arb, nombre, Vector2(ax, y_base + maxf(alto * 0.14, 70.0)), a[1], alto, a[3])

	# --- 3) Lianas naturales (incluida la de subida rápida al pindó sagrado) ---
	_liana(raiz, g_lia, "Liana_F8", Vector2(8590, -5360), 840.0, true)
	_liana(raiz, g_lia, "Liana_F15_A", Vector2(14420, -5580), 850.0, true)
	_liana(raiz, g_lia, "Liana_F15_B", Vector2(14790, -5580), 850.0, true)
	_liana(raiz, g_lia, "Liana_F21", Vector2(20810, -5450), 840.0, true)
	_liana(raiz, g_lia, "Liana_Pindo_F24", Vector2(23470, -5260), 540.0, true)

	# --- 4) Tapiz de lianas escalables bien visibles en la pared de F16 (x = 16076, y = -5140 .. -4740) ---
	for k in 2:
		var s := Sprite2D.new()
		s.name = "LianaPared_F16_%d" % k
		s.set_script(load("res://scripts/editor/pieza_planta.gd"))
		s.position = Vector2(16091.0, -5140.0 + 200.0 * float(k + 1))
		s.texture = load("res://vegetacion/frente/lianas.png")
		s.set("alto", 270.0)
		s.set("ancho", 70.0)
		s.set("solido", false)
		s.set("escalable", true)
		s.set("viento", 0.0)
		s.z_index = 4
		g_pl.add_child(s)
		s.owner = raiz

	# Troncos bajos para saltar durante la persecución de Ao Ao (F22-F23)
	_planta(raiz, g_pl, "Tronco_Salto_F22", Vector2(22180.0, -4614.0), "res://objetos/tronco_chico.png", 38.0, true, false)
	_planta(raiz, g_pl, "Tronco_Salto_F23", Vector2(22920.0, -4614.0), "res://objetos/tronco_chico.png", 42.0, true, false)

	# --- 5) Puntos de control ---
	var controles := [
		[220, -4520], [4300, -4520], [9180, -4520],
		[13250, -4740], [16600, -5140], [21480, -4620], [24450, -4620]
	]
	for i in controles.size():
		_punto(raiz, g_pts, "Control_F_%d" % i, Vector2(controles[i][0], controles[i][1]))

	var pack := PackedScene.new()
	pack.pack(raiz)
	var err := ResourceSaver.save(pack, DST_TSCN)
	raiz.free()
	print("Mundo 6 guardado en ", DST_TSCN, " (err=", err, ")")
	quit(0)


func _franja(arriba: Array, fondo_y: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(arriba[0][0]) + 606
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


func _techo(raiz: Node, padre: Node, nombre: String, poly: PackedVector2Array) -> void:
	var n := Polygon2D.new()
	n.name = nombre
	n.set_script(load("res://scripts/editor/pieza_suelo.gd"))
	n.polygon = poly
	n.color = Color.BLACK
	n.set("pasto", false)
	padre.add_child(n)
	n.owner = raiz


func _altura_suelo(g_suelo: Node, x: float) -> float:
	var peor := -INF
	for dx in [-35.0, 0.0, 35.0]:
		var tx: float = x + float(dx)
		for child in g_suelo.get_children():
			if not (child is Polygon2D) or String(child.name).begins_with("Suelo_Techo"):
				continue
			var pts: PackedVector2Array = child.polygon
			for i in pts.size() - 2:
				var a := pts[i]
				var b := pts[i + 1]
				if (a.x <= tx and tx <= b.x) or (b.x <= tx and tx <= a.x):
					if absf(b.x - a.x) > 0.01:
						var f: float = (tx - a.x) / (b.x - a.x)
						peor = maxf(peor, lerpf(a.y, b.y, f))
	return peor if peor > -1e8 else -4520.0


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
