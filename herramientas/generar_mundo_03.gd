extends SceneTree
## Genera escenas/mundo_03/mundo.tscn exactamente según las 7 láminas dibujadas por Oscar
## (Mundo 3: Teju Jagua, 21800 px).
## Uso: godot --headless --path . --script res://herramientas/generar_mundo_03.gd

const DST_TSCN := "res://escenas/mundo_03/mundo.tscn"


const OCULTO := 1000.0  # lianas colgantes: cuánto sube el amarre por encima del cuadro


func _initialize() -> void:
	call_deferred("_generar")


func _generar() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://escenas/mundo_03"))
	var raiz := Node2D.new()
	raiz.name = "Mundo03"
	raiz.set_script(load("res://scripts/editor/mundo_editable.gd"))

	var g_suelo := Node2D.new(); g_suelo.name = "Suelo"; raiz.add_child(g_suelo); g_suelo.owner = raiz
	var g_arb := Node2D.new(); g_arb.name = "Arboles"; raiz.add_child(g_arb); g_arb.owner = raiz
	var g_pl := Node2D.new(); g_pl.name = "Plantas"; raiz.add_child(g_pl); g_pl.owner = raiz
	var g_lia := Node2D.new(); g_lia.name = "Lianas"; raiz.add_child(g_lia); g_lia.owner = raiz
	var g_pts := Node2D.new(); g_pts.name = "Puntos"; raiz.add_child(g_pts); g_pts.owner = raiz

	# --- 1) Suelos de las 7 láminas ---
	# Lámina 1: entrada -> barranco con liana alcanzable (950..1290) -> escalón con lianas (1900) -> árbol -> grieta saltable (2520..2675 = 155 px!) -> piedras -> lomada -> pareja de tapires -> matorral -> águila -> pared alta con lianas
	_suelo(raiz, g_suelo, "Suelo_L1_A", _franja([[-300, 820], [450, 820], [950, 820]], 2000))
	_suelo(raiz, g_suelo, "Suelo_L1_B", _franja([
		[1290, 820], [1896, 820], [1900, 580], [2520, 580]
	], 2000))
	_suelo(raiz, g_suelo, "Suelo_L1_C", _franja([
		[2675, 580], [2950, 575], [3350, 540], [3650, 580], [4350, 580], [5396, 580],
		[5400, 140], [6520, 140]
	], 2000))

	# Lámina 2: saliente superior secreta con borde inferior rocoso orgánico irregular + pared al final
	# (la forma irregular de la saliente y de la pendiente se afinó en mundo.tscn: no regenerar encima)
	_techo(raiz, g_suelo, "Suelo_L2_Secreto", PackedVector2Array([
		Vector2(6740, 128), Vector2(7320, 122), Vector2(7900, 118), Vector2(8420, 118),
		Vector2(8420, 235), Vector2(7980, 212), Vector2(7520, 265), Vector2(7110, 230), Vector2(6790, 175)
	]), true)
	_techo(raiz, g_suelo, "Suelo_L2_SecretoPared", PackedVector2Array([
		Vector2(8390, -450), Vector2(8680, -450), Vector2(8680, 235), Vector2(8390, 235)
	]), false)
	_suelo(raiz, g_suelo, "Suelo_L2_Pendiente", _franja([
		[6500, 140], [6790, 390], [7080, 630], [7330, 760]
	], 2000), true, false)
	# Charco seguro (poco profundo: no morís al resbalar; sin pasto en el lecho)
	_suelo(raiz, g_suelo, "Suelo_L2_Charco", _franja([
		[7300, 760], [7520, 835], [7950, 835], [8170, 760]
	], 2000), false, false)
	# Base de los 3 árboles crecientes + pared hasta meseta alta de Lámina 3
	_suelo(raiz, g_suelo, "Suelo_L2_L3", _franja([
		[8140, 760], [8750, 755], [9390, 760],
		[9425, 220], [10480, 220]
	], 2000))

	# Lámina 3 y 4: meseta tras el tronco flojo empujable -> bajada por árbol grande -> fogata en boca de cueva
	_suelo(raiz, g_suelo, "Suelo_L3_L4_Alta", _franja([
		[10940, 220], [11350, 215], [11780, 220]
	], 2000))
	_suelo(raiz, g_suelo, "Suelo_L4_L5_A", _franja([
		[11750, 760], [12560, 760], [13250, 760], [13820, 760]
	], 2000))
	# Techo rocoso orgánico de la cueva de murciélagos (Lámina 5)
	_techo(raiz, g_suelo, "Suelo_L5_TechoCueva", PackedVector2Array([
		Vector2(12650, -350), Vector2(15160, -350),
		Vector2(15120, 330), Vector2(14650, 310), Vector2(14100, 345),
		Vector2(13550, 315), Vector2(13050, 340), Vector2(12690, 310)
	]), false)
	# Suelo tras grieta de la cueva -> cascada -> zona de monos -> pared alta a meseta de Lámina 6
	_suelo(raiz, g_suelo, "Suelo_L5_L6", _franja([
		[14040, 760], [14850, 760], [15460, 760], [16120, 760],
		[16155, 180], [17100, 180]
	], 2000))

	# Lámina 6 y 7: orilla del río + lecho del río (10 s) + orilla final + pared alta de Teju Jagua
	_suelo(raiz, g_suelo, "Suelo_L6_Orilla", _franja([
		[17080, 760], [17340, 760]
	], 2000))
	_suelo(raiz, g_suelo, "Suelo_L6_Rio", _franja([
		[17310, 760], [17550, 1080], [18550, 1120], [19520, 1080], [19780, 760]
	], 2000), false, false)
	_suelo(raiz, g_suelo, "Suelo_L7_Final", _franja([
		[19740, 760], [20400, 760], [20905, 760],
		[20935, 200], [21800, 200]
	], 2000))

	# --- 2) Árboles reales de Oscar con raíces bien hundidas en el suelo ---
	var arboles_cfg := [
		[2360, "res://vegetacion/arboles/a01_2.png", 440.0, false],      # L1 borde de grieta saltable (155 px)
		[4820, "res://vegetacion/arboles/trepar_2.png", 520.0, false],   # L1 posadero águila 1
		[5160, "res://vegetacion/arboles/trepar_4.png", 510.0, true],    # L1 posadero águila 2
		[5950, "res://vegetacion/arboles/a02_3.png", 440.0, false],      # L2 árbol de pecaríes
		[8340, "res://vegetacion/arboles/trepar_1.png", 330.0, false],   # L2 árbol 1 (chico)
		[8760, "res://vegetacion/arboles/trepar_3.png", 470.0, false],   # L2 árbol 2 (mediano)
		[9190, "res://vegetacion/arboles/trepar_5.png", 630.0, false],   # L2 árbol 3 (grande hasta meseta!)
		[10260, "res://vegetacion/arboles/trepar_2.png", 500.0, false],  # L3 sostiene tronco flojo
		[11960, "res://vegetacion/arboles/trepar_5.png", 660.0, false],  # L4 árbol grande de bajada a la fogata
		[15940, "res://vegetacion/arboles/trepar_5.png", 640.0, false],  # L5 árbol zona de monos hasta meseta
		[20760, "res://vegetacion/arboles/trepar_5.png", 630.0, false],  # L7 árbol envuelto en lianas (Teju Jagua)
	]
	for i in arboles_cfg.size():
		var a: Array = arboles_cfg[i]
		var ax := float(a[0])
		var alto := float(a[2])
		var y_base := _altura_suelo(g_suelo, ax)
		_arbol(raiz, g_arb, "Arbol_L_%d" % i, Vector2(ax, y_base + maxf(alto * 0.14, 70.0)), a[1], alto, a[3])

	# --- 3) Lianas colgantes y lianas pegadas a paredes escalables (bien visibles!) ---
	_liana(raiz, g_lia, "Liana_L1_Barranco", Vector2(1115, 110), 740.0, true)
	# Lianas pegadas a la pared en escalón L1 (x=1896), pared alta L1 (x=5396) y bajada L6 (x=17104)
	_pared_lianas(raiz, g_pl, "LianaPared_L1_Escalon", 1896.0, 580.0, 820.0, false)
	_pared_lianas(raiz, g_pl, "LianaPared_L1_Alta", 5396.0, 140.0, 580.0, false)
	_pared_lianas(raiz, g_pl, "LianaPared_L6_Bajada", 17104.0, 180.0, 760.0, true)
	# Lianas de escape visibles en la zona de monos (L5)
	_liana(raiz, g_lia, "Liana_Monos_Escape", Vector2(16050, 160), 540.0, true)

	# --- 4) Puntos de control ---
	var controles := [
		[220, 820], [3200, 580], [5520, 140], [9650, 220],
		[12380, 760], [15350, 760], [17180, 760], [20100, 760], [21250, 200]
	]
	for i in controles.size():
		_punto(raiz, g_pts, "Control_L_%d" % i, Vector2(controles[i][0], controles[i][1]))

	var pack := PackedScene.new()
	pack.pack(raiz)
	var err := ResourceSaver.save(pack, DST_TSCN)
	raiz.free()
	print("Mundo 3 (7 láminas de Oscar) guardado en ", DST_TSCN, " (err=", err, ")")
	quit(0)


## UNA sola pieza continua de lianas finas reales (pared_liana.png) naciendo desde el borde superior de la pared
## y cayendo pegada hacia abajo por la roca (sin cortes horizontales, sin piezas apiladas y sin sobresalir arriba).
func _pared_lianas(raiz: Node, padre: Node, prefijo: String, x: float, y_arriba: float, y_abajo: float, espejo: bool = false) -> void:
	var h_total := maxf(80.0, y_abajo - y_arriba - 6.0)
	var s := Sprite2D.new()
	s.name = prefijo
	s.set_script(load("res://scripts/editor/pieza_planta.gd"))
	s.position = Vector2(x + (12.0 if espejo else -12.0), y_abajo + 6.0)
	s.texture = load("res://vegetacion/lianas/pared_liana.png")
	s.set("alto", h_total)
	s.set("ancho", 64.0)
	s.flip_h = espejo
	s.set("solido", false)
	s.set("escalable", true)
	s.set("viento", 0.0)
	s.z_index = 4
	padre.add_child(s)
	s.owner = raiz


func _franja(arriba: Array, fondo_y: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(arriba[0][0]) + 303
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
					pts.append(p.lerp(q, f) + Vector2(0, rng.randf_range(-5.0, 5.0)))
	pts.append(Vector2(float(arriba[-1][0]), fondo_y))
	pts.append(Vector2(float(arriba[0][0]), fondo_y))
	return pts


func _suelo(raiz: Node, padre: Node, nombre: String, poly: PackedVector2Array, resbala: bool = false, con_pasto: bool = true) -> void:
	var n := Polygon2D.new()
	n.name = nombre
	n.set_script(load("res://scripts/editor/pieza_suelo.gd"))
	n.polygon = poly
	n.color = Color.BLACK
	n.set("resbala", resbala)
	n.set("pasto", con_pasto)
	padre.add_child(n)
	n.owner = raiz


func _techo(raiz: Node, padre: Node, nombre: String, poly: PackedVector2Array, con_pasto: bool) -> void:
	var n := Polygon2D.new()
	n.name = nombre
	n.set_script(load("res://scripts/editor/pieza_suelo.gd"))
	n.polygon = poly
	n.color = Color.BLACK
	n.set("pasto", con_pasto)
	padre.add_child(n)
	n.owner = raiz


func _altura_suelo(g_suelo: Node, x: float) -> float:
	var peor := -INF
	for dx in [-35.0, 0.0, 35.0]:
		var tx: float = x + float(dx)
		for child in g_suelo.get_children():
			if not (child is Polygon2D) or String(child.name).contains("Techo") or String(child.name).contains("Secreto"):
				continue
			var pts: PackedVector2Array = child.polygon
			for i in pts.size() - 2:
				var a := pts[i]
				var b := pts[i + 1]
				if (a.x <= tx and tx <= b.x) or (b.x <= tx and tx <= a.x):
					if absf(b.x - a.x) > 0.01:
						var f: float = (tx - a.x) / (b.x - a.x)
						peor = maxf(peor, lerpf(a.y, b.y, f))
	return peor if peor > -1e8 else 760.0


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
