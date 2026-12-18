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
	# 0: Valle de entrada + primer cerro de rocas sueltas, cada una de su tamaño (88-140 px de
	#    alto, se trepan con el salto real); arriba la meseta de la pedrera (-298)
	[
		[-300, 900], [220, 904], [620, 896], [850, 886], [880, 886], [875, 856], [868, 821], [878, 782], [883, 772], [891, 768], [911, 762], [930, 766], [950, 768], [945, 734], [938, 693], [948, 646], [953, 636], [961, 632], [988, 628], [1016, 630], [1043, 630], [1070, 632], [1065, 606], [1058, 575], [1068, 542], [1073, 532], [1081, 528], [1108, 523], [1134, 528], [1131, 493], [1127, 451], [1132, 402], [1137, 392], [1145, 388], [1173, 386], [1201, 387], [1229, 388], [1227, 358], [1223, 321], [1227, 280], [1232, 270], [1240, 266], [1268, 262], [1296, 263], [1323, 261], [1351, 264], [1379, 266], [1375, 242], [1368, 213], [1377, 184], [1382, 174], [1390, 170], [1410, 163], [1431, 168], [1451, 170], [1448, 136], [1444, 94], [1449, 46], [1454, 36], [1462, 32], [1488, 27], [1513, 30], [1539, 32], [1537, 4], [1533, -30], [1537, -66], [1542, -76], [1550, -80], [1578, -81], [1605, -80], [1602, -112], [1597, -152], [1603, -196], [1608, -206], [1616, -210], [1641, -216], [1666, -212], [1690, -216], [1715, -210], [1711, -232], [1705, -258], [1713, -284], [1718, -294], [1726, -298], [1750, -302],
		[1890, -302], [2150, -296], [2160, 2200], [-300, 2200]
	],
	# 1: Segundo cerro: la primera roca (264 px) solo se sube desde el bloque caído; después
	#    rocas de 110-135 px hasta la cima del primer cruce (-1350)
	[
		[2150, -296], [2146, -362], [2141, -441], [2148, -546], [2153, -556], [2161, -560], [2186, -566], [2210, -560], [2208, -592], [2204, -632], [2208, -676], [2213, -686], [2221, -690], [2243, -691], [2265, -690], [2261, -718], [2256, -750], [2263, -786], [2268, -796], [2276, -800], [2300, -804], [2325, -800], [2321, -834], [2315, -874], [2323, -921], [2328, -931], [2336, -935], [2358, -937], [2380, -935], [2377, -962], [2372, -996], [2378, -1031], [2383, -1041], [2391, -1045], [2413, -1048], [2435, -1045], [2433, -1079], [2430, -1119], [2433, -1166], [2438, -1176], [2446, -1180], [2468, -1182], [2490, -1180], [2485, -1208], [2478, -1240], [2488, -1276], [2493, -1286], [2501, -1290], [2526, -1296], [2610, -1350], [2720, -1348],
		[2740, 2200], [2150, 2200]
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
	# Tramo 2: árbol grande en la meseta de la pedrera (lejos del claro)
	{"pieza": "trepar_5", "x": 1960.0, "y": -298.0, "alto": 900.0, "espejo": false, "ramas": false},
	# Tramo 1: árbol entre las rocas del primer cerro (de adorno: la subida es por las rocas)
	{"pieza": "trepar_1", "x": 1300.0, "y": 266.0, "alto": 560.0, "espejo": true, "ramas": false},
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
	[2660, -1360],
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
		t.set("ramas", a.get("ramas", true))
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
