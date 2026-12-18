extends SceneTree
## Arma el Mundo 3 completo ("Teju Jagua · Los pasos ocultos") en escenas/mundo_03/mundo.tscn:
## montículos y cerros macizos con salientes rocosas irregulares (sin paredes rectas ni
## árboles tipo escalera), árboles orgánicos grandes (trepar_1..5), lianas firmes,
## decorado de monte y puntos de guardado en suelo firme.
## Los puzles, grutas, derrumbes, ka'i, harpía, rama partida y Teju Jagua van en escena.json.
##   godot --headless --path . --script herramientas/generar_mundo_03.gd

const RUTA := "res://escenas/mundo_03/mundo.tscn"
const PIEZA_SUELO := preload("res://scripts/editor/pieza_suelo.gd")
const PIEZA_ARBOL := preload("res://scripts/editor/pieza_arbol.gd")
const PIEZA_PLANTA := preload("res://scripts/editor/pieza_planta.gd")
const PIEZA_LIANA := preload("res://scripts/editor/pieza_liana.gd")
const PIEZA_PUNTO := preload("res://scripts/editor/pieza_punto.gd")
const MUNDO := preload("res://scripts/editor/mundo_editable.gd")

## Suelos macizos (siempre llegan hasta y=2200 para que nunca se vea a través de un cerro).
## Salientes de piedra irregulares esculpidas en los flancos para alternar con los árboles.
const SUELOS := [
	# 0: Valle de entrada + primer montículo: escalones de roca irregulares (sube de 886 a -298),
	#    ~132 px cada uno (se trepan con el salto real), sin aleros ni placas rectas
	[
		[-300, 900], [220, 904], [620, 896], [850, 886], [879, 886], [883, 840], [878, 794], [883, 766], [889, 757], [900, 754], [934, 748], [958, 758], [977, 754], [984, 708], [979, 662], [983, 635], [989, 626], [1000, 623], [1024, 621], [1060, 623], [1077, 623], [1085, 577], [1078, 531], [1083, 503], [1089, 494], [1100, 491], [1125, 486], [1158, 495], [1180, 491], [1182, 445], [1181, 399], [1183, 372], [1189, 363], [1200, 360], [1233, 354], [1260, 364], [1277, 360], [1286, 314], [1279, 268], [1283, 240], [1289, 231], [1300, 228], [1330, 222], [1360, 228], [1381, 228], [1388, 182], [1376, 136], [1383, 109], [1389, 100], [1400, 97], [1428, 94], [1459, 101], [1477, 97], [1486, 51], [1477, 5], [1483, -23], [1489, -32], [1500, -35], [1532, -40], [1558, -31], [1581, -35], [1587, -81], [1576, -127], [1583, -154], [1589, -163], [1600, -166], [1629, -172], [1665, -166], [1681, -166], [1682, -212], [1679, -258], [1683, -286], [1689, -295], [1700, -298], [1760, -300], [1890, -302], [2220, -296], [2240, 2200], [-300, 2200]
	],
	# 1: Segundo cerro macizo (de -300 a -1350) con estante del bloque y salientes naturales
	[
		[2220, -296], [2205, -458], [2020, -466], [2015, -478], [2200, -486],   # estante del bloque
		[2240, -645], [2380, -652], [2395, -672],                                # saliente 1
		[2260, -805], [2420, -812], [2435, -832],                                # saliente 2
		[2280, -965], [2445, -972], [2460, -992],                                # saliente 3
		[2310, -1120], [2475, -1128], [2490, -1148],                             # saliente 4
		[2330, -1245], [2460, -1252],
		[2310, -1350], [2480, -1356], [2720, -1348],                             # cima del primer cruce
		[2740, 2200], [2220, 2200]
	],
	# 2: Cerro derecho tras la primera liana + piso de Gruta A (sube en rampa suave de -1350 a -1850)
	[
		[3180, -1350], [3460, -1356], [3860, -1348], [4180, -1354],
		[4520, -1480], [4860, -1660], [5120, -1846], [5620, -1854],
		[5640, 2200], [3160, 2200]
	],
	# 3: Techo macizo de Gruta A (envuelve la cueva)
	[
		[3840, -3350], [4300, -3480], [4900, -3420], [5420, -3300], [5600, -2700],
		[5180, -2140], [4820, -2010],
		[4450, -1840], [4080, -1720], [3920, -1710], [3860, -2100], [3700, -2700]
	],
	# 4: Cornisa de derrumbes (tramo 5) + aleros de refugio + ascenso a terraza de los ka'i (-1850 a -2250)
	[
		[5620, -1854], [5950, -1870], [6300, -1930], [6650, -2010], [6850, -2050],
		[6870, -2140], [6960, -2248], [7280, -2254], [7680, -2246], [8060, -2252],
		[8080, 2200], [5620, 2200]
	],
	# 5: Techo de roca sobre la cornisa (para el derrumbe, con aleros más bajos en los refugios)
	[
		[5520, -3350], [6200, -3450], [6900, -3300], [7020, -2900], [6820, -2340],
		[6500, -2310], [6455, -2215], [6400, -2170], [6330, -2158], [6262, -2182], [6232, -2250], [6215, -2320],   # alero 2
		[6030, -2305], [5990, -2205], [5935, -2140], [5868, -2122], [5800, -2142], [5760, -2208], [5735, -2285]   # alero 1
	],
	# 6: Ladera de los ka'i con salientes rocosas (sube de -2250 a -3050 junto a trepar_4)
	[
		[7680, -2246], [7730, -2420], [7890, -2428],
		[7760, -2580], [7930, -2588],
		[7790, -2740], [7960, -2748],
		[7810, -2895], [7980, -2902],
		[7720, -3050], [8060, -3056], [8400, -3048],
		[8420, 2200], [7680, 2200]
	],
	# 7: Repisa segura debajo de la liana frágil (tramo 7) con escalones para volver a subir
	[
		[8400, -2780], [8580, -2784], [8740, -2776],
		[8762, -2730], [8650, -2620], [8520, -2520], [8410, -2380]
	],
	# 8: Meseta alta de los carayás y el águila harpía (tramo 8, con dos hondonadas-refugio)
	[
		[9100, -3050], [9480, -3054], [9780, -3048],
		[10020, -3048], [10060, -2985], [10240, -2985], [10280, -3050],   # hondonada refugio 1
		[10520, -3052], [10560, -2985], [10740, -2985], [10780, -3052],   # hondonada refugio 2
		[10920, -3190], [11060, -3350], [11650, -3352],
		[11660, 2200], [9080, 2200]
	],
	# 9: Saliente rocosa sin salida arriba del abismo de la rama partida (unida a la entrada de la gruta, nunca flotando)
	[
		[12050, -3620], [12260, -3626], [12590, -3660], [12620, -3810],
		[12550, -3540], [12260, -3520], [12060, -3530]
	],
	# 10: Terraza del Paso del Eco (tras cruzar el puente de la rama partida) hasta la grieta de Teju Jagua
	[
		[12020, -3352], [12380, -3358], [12760, -3350], [13150, -3352],
		[13160, 2200], [12010, 2200]
	],
	# 11: Techo oscuro del Paso del Eco (gruta de Teju Jagua)
	[
		[12450, -4700], [13200, -4820], [13900, -4650], [13960, -4250],
		[13860, -3820], [13240, -3780], [12620, -3810], [12500, -4150]
	],
	# 12: Cerro final + repisa de Teju Jagua + Cima Tranquila (y = -4020)
	[
		[13580, -3352], [13860, -3356], [13940, -3500], [14090, -3508],
		[13970, -3660], [14130, -3668],
		[13990, -3825], [14160, -3832],
		[14020, -4020], [14380, -4026], [14880, -4018],
		[14900, 2200], [13560, 2200]
	]
]

## Árboles orgánicos reales (trepar_1..5), apoyados con sus raíces bien hundidas en tierra.
const ARBOLES := [
	# Tramo 1: gran árbol orgánico del valle al pie del primer montículo
	{"pieza": "trepar_4", "x": 690.0, "y": 896.0, "alto": 940.0, "espejo": false},
	# Tramo 2: árbol orgánico detrás del bloque (su rama baja se alcanza al caer el bloque)
	{"pieza": "trepar_5", "x": 2120.0, "y": -298.0, "alto": 980.0, "espejo": false},
	# Tramo 2: copa alta que ayuda a llegar al borde del cruce
	{"pieza": "trepar_2", "x": 2270.0, "y": -808.0, "alto": 680.0, "espejo": true},
	# Tramo 6: árbol vigilado por los ka'i + árbol vecino con el racimo de frutas
	{"pieza": "trepar_4", "x": 7480.0, "y": -2248.0, "alto": 960.0, "espejo": false},
	{"pieza": "trepar_3", "x": 7920.0, "y": -2250.0, "alto": 680.0, "espejo": true},
	# Tramo 8: árbol alto de los carayás (mirando el paso de la harpía)
	{"pieza": "trepar_5", "x": 9680.0, "y": -3050.0, "alto": 760.0, "espejo": false},
	# Tramo 9: árbol que sube hasta la rama partida (el puente futuro)
	{"pieza": "trepar_2", "x": 11470.0, "y": -3352.0, "alto": 620.0, "espejo": false},
	# Tramo 10: árbol final hacia la Cima Tranquila
	{"pieza": "trepar_4", "x": 13810.0, "y": -3354.0, "alto": 920.0, "espejo": true},
	# Decorativo en la cima tranquila
	{"pieza": "trepar_5", "x": 14620.0, "y": -4020.0, "alto": 820.0, "espejo": false}
]

## Lianas firmes (las frágiles van en escena.json -> objetos).
const LIANAS := [
	# Tramo 3: cruce sobre el primer abismo (x 2720..3180)
	{"x": 2950.0, "y": -3300.0, "largo": 1760.0},
	# Tramo 7: cruce firme después de la liana frágil (x 8400..9100)
	{"x": 8840.0, "y": -4980.0, "largo": 1740.0}
]

## Rocas y vegetación decorativa para que los bordes y terrazas se vean salvajes.
const PLANTAS := [
	{"pieza": "res://vegetacion/suelo/raiz_grande.png", "x": 800.0, "y": 890.0, "alto": 135.0},
	{"pieza": "res://vegetacion/plantas/helecho_1.png", "x": 1712.0, "y": -300.0, "alto": 110.0},
	{"pieza": "res://vegetacion/plantas/bromelia.png", "x": 2560.0, "y": -1350.0, "alto": 90.0},
	{"pieza": "res://vegetacion/plantas/helecho_2.png", "x": 3480.0, "y": -1352.0, "alto": 115.0},
	{"pieza": "res://vegetacion/suelo/raiz_grande.png", "x": 5320.0, "y": -1852.0, "alto": 130.0},
	{"pieza": "res://vegetacion/plantas/costilla_adan.png", "x": 7060.0, "y": -2252.0, "alto": 115.0},
	{"pieza": "res://vegetacion/plantas/helecho_1.png", "x": 9350.0, "y": -3052.0, "alto": 110.0},
	{"pieza": "res://vegetacion/suelo/raiz_chica.png", "x": 12260.0, "y": -3354.0, "alto": 100.0},
	{"pieza": "res://vegetacion/plantas/helecho_2.png", "x": 14340.0, "y": -4022.0, "alto": 120.0}
]

## Guardados en suelo firme antes de cada peligro y después de cada cambio irreversible.
const GUARDAR := [
	[200, 890],
	[1730, -310],
	[2480, -1360],
	[3350, -1360],
	[5280, -1860],
	[7020, -2260],
	[7850, -3060],
	[9280, -3060],
	[11100, -3360],
	[12220, -3360],
	[14250, -4030]
]


func _init() -> void:
	var raiz := Node2D.new()
	raiz.name = "Mundo"
	raiz.set_script(MUNDO)
	raiz.set("json_escena", "res://escenas/mundo_03/escena.json")
	var grupos := {}
	for g in ["Suelo", "ArbolesAltos", "Plantas", "Arboles", "Lianas", "Eventos", "Puntos"]:
		var n := Node2D.new()
		n.name = g
		raiz.add_child(n)
		n.owner = raiz
		grupos[g] = n

	for i in SUELOS.size():
		var p: Polygon2D = PIEZA_SUELO.new()
		p.name = "Suelo%d" % i
		var pts := PackedVector2Array()
		for v in SUELOS[i]:
			pts.append(Vector2(v[0], v[1]))
		p.polygon = _organico(pts, i)
		# los techos de gruta no llevan pasto arriba
		if i in [3, 5, 11]:
			p.set("pasto", false)
		_poner(grupos["Suelo"], p, raiz)

	for i in ARBOLES.size():
		var a: Dictionary = ARBOLES[i]
		var t: Sprite2D = PIEZA_ARBOL.new()
		t.name = "Arbol_%d_%s" % [i, a["pieza"]]
		t.position = Vector2(a["x"], a["y"])
		t.texture = load("res://vegetacion/arboles/%s.png" % a["pieza"])
		t.set("alto", a["alto"])
		t.set("espejo", a["espejo"])
		_poner(grupos["Arboles"], t, raiz)

	for i in LIANAS.size():
		var lcfg: Dictionary = LIANAS[i]
		var l: Node2D = PIEZA_LIANA.new()
		l.name = "Liana_%d" % i
		l.position = Vector2(lcfg["x"], lcfg["y"])
		l.largo = lcfg["largo"]
		_poner(grupos["Lianas"], l, raiz)

	for i in PLANTAS.size():
		var pl: Dictionary = PLANTAS[i]
		var pn: Sprite2D = PIEZA_PLANTA.new()
		pn.name = "Planta_%d" % i
		pn.position = Vector2(pl["x"], pl["y"])
		pn.texture = load(pl["pieza"])
		pn.set("alto", pl["alto"])
		if pl.get("solido", false):
			pn.set("solido", true)
		_poner(grupos["Plantas"], pn, raiz)

	var ini: Node2D = PIEZA_PUNTO.new()
	ini.name = "Inicio"
	ini.position = Vector2(200, 880)
	ini.clase = "Inicio"
	_poner(grupos["Puntos"], ini, raiz)

	for g in GUARDAR:
		var p: Node2D = PIEZA_PUNTO.new()
		p.name = "Guardar_%d" % int(g[0])
		p.position = Vector2(g[0], g[1])
		p.clase = "Guardar"
		_poner(grupos["Puntos"], p, raiz)

	var empaque := PackedScene.new()
	empaque.pack(raiz)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://escenas/mundo_03"))
	print("Mundo 3 guardado: ", ResourceSaver.save(empaque, RUTA))
	quit()


## Nada de torres: una pared que baja hasta lo hondo (más de 700 px) queda casi recta los
## primeros ~280 px (el acantilado que se ve y donde se cuelga una liana) y después se abre
## de a poco, como el talud de un cerro. Lo rugoso del borde lo pone Terreno al dibujar.
func _organico(pts: PackedVector2Array, _semilla: int) -> PackedVector2Array:
	var res := PackedVector2Array()
	var n := pts.size()
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		res.append(a)
		_techo_irregular(a, b, pts, res)
		if absf(b.y - a.y) < 700.0 or absf(b.x - a.x) > 120.0:
			continue
		var baja := b.y > a.y                       # la pared se recorre hacia abajo o hacia arriba
		var arriba := a if baja else b
		var abajo := b if baja else a
		var medio := (a + b) / 2.0
		var afuera := 1.0 if not Geometry2D.is_point_in_polygon(medio + Vector2(8, 0), pts) else -1.0
		var talud := []
		for t in [[280.0, 0.0], [520.0, 50.0], [820.0, 150.0], [1250.0, 320.0]]:
			if arriba.y + t[0] < abajo.y - 80.0:
				var x: float = arriba.x + (abajo.x - arriba.x) * (float(t[0]) / (abajo.y - arriba.y))
				talud.append(Vector2(x + afuera * float(t[1]), arriba.y + float(t[0])))
		if not baja:
			talud.reverse()
		for p in talud:
			res.append(p)
	return res


## La parte de abajo de un techo o un alero (casi horizontal, con el aire debajo) no es una
## regla: cuelga en bultos irregulares de roca. Los pisos no se tocan (se caminan).
func _techo_irregular(a: Vector2, b: Vector2, pts: PackedVector2Array, res: PackedVector2Array) -> void:
	var d := b - a
	if d.length() < 110.0 or absf(d.y) > absf(d.x) * 0.6:
		return
	var medio := (a + b) / 2.0
	if Geometry2D.is_point_in_polygon(medio + Vector2(0, 10), pts):
		return                     # adentro por debajo: es un piso
	var n := int(d.length() / 42.0)
	for k in range(1, n):
		var p := a.lerp(b, float(k) / n)
		res.append(p + Vector2(0, (sin(p.x * 0.09) * 0.6 + sin(p.x * 0.23 + 1.3) * 0.4) * 12.0 + 6.0))


func _poner(grupo: Node, n: Node, raiz: Node) -> void:
	grupo.add_child(n)
	n.owner = raiz
