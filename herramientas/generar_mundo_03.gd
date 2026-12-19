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
	# 0: Valle de entrada + primer cerro: laderas de tierra con raíces (se caminan) cortadas por
	#    peñascos de 105-130 px (se trepan con el salto real); árboles en las laderas
	[
		[-300, 900], [220, 904], [620, 896], [850, 886], [880, 869], [910, 853], [940, 837], [970, 816], [973, 782], [964, 747], [969, 713], [974, 704], [982, 701], [1017, 675], [1052, 655], [1087, 630], [1122, 606], [1125, 568], [1116, 531], [1121, 493], [1126, 484], [1134, 481], [1164, 460], [1194, 441], [1224, 426], [1227, 394], [1217, 363], [1223, 333], [1228, 324], [1236, 321], [1266, 302], [1296, 276], [1326, 258], [1356, 235], [1386, 211], [1389, 172], [1377, 133], [1385, 93], [1390, 84], [1398, 81], [1431, 64], [1465, 45], [1498, 21], [1501, -15], [1491, -51], [1497, -87], [1502, -96], [1510, -99], [1542, -126], [1575, -146], [1608, -173], [1640, -194], [1643, -227], [1630, -259], [1639, -291], [1644, -300], [1652, -303],
		[1890, -302], [2150, -296], [2160, 2200], [-300, 2200]
	],
	# 1: Segundo cerro: peñascos irregulares (115-130 px) con laderas cortas entre medio y
	#    árboles; se sube con el salto real hasta la cima del primer cruce (-1350)
	[
		[2150, -296], [2153, -332], [2142, -368], [2149, -404], [2154, -413], [2162, -416], [2192, -441], [2222, -461], [2225, -498], [2214, -536], [2221, -574], [2226, -583], [2234, -586], [2262, -604], [2289, -626], [2292, -661], [2283, -697], [2288, -732], [2293, -741], [2301, -744], [2332, -769], [2363, -790], [2366, -829], [2357, -868], [2362, -908], [2367, -917], [2375, -920], [2402, -941], [2430, -960], [2433, -994], [2426, -1029], [2429, -1063], [2434, -1072], [2442, -1075], [2472, -1095], [2502, -1120], [2505, -1157], [2498, -1193], [2501, -1230], [2506, -1239], [2514, -1242], [2539, -1259], [2564, -1280], [2620, -1350], [2720, -1348],
		[2740, 2200], [2150, 2200]
	],
	# 2: Cerro derecho tras la primera liana + piso de la Gruta A: una cueva larga y oscura que sube
	#    de a poco (-1350 a -1850) con tres grietas sin fondo (120-130 px: se saltan corriendo, a la
	#    vista solo con la leña encendida) y dos colonias de murciélagos
	[
		[3070, -1352], [3180, -1350], [3460, -1356], [3860, -1348], [4180, -1354],
		[4420, -1404], [4640, -1452],
		[4652, -1400], [4634, -1180], [4660, -960], [4642, -760], [4700, -720], [4752, -760], [4770, -980], [4748, -1200], [4766, -1410],   # grieta 1
		[4770, -1462], [5050, -1522], [5300, -1584], [5420, -1600],
		[5432, -1550], [5414, -1330], [5440, -1110], [5422, -900], [5480, -860], [5540, -900], [5560, -1120], [5538, -1340], [5556, -1560],   # grieta 2
		[5552, -1612], [5800, -1676], [6050, -1712], [6250, -1756], [6450, -1776],
		[6462, -1730], [6444, -1510], [6470, -1290], [6452, -1080], [6510, -1040], [6566, -1080], [6584, -1300], [6562, -1520], [6578, -1740],   # grieta 3
		[6575, -1790], [6720, -1818], [6920, -1846], [7424, -1855],
		[7427, -1640], [7421, -1330], [7426, -1040], [7423, 2200], [3050, 2200]   # rendija bajo la cascada: el agua se filtra
	],
	# 3: Techo macizo de la Gruta A (envuelve la cueva; por dentro, bultos de roca a 310-360 px del piso)
	[
		[3840, -3350], [4300, -3480], [5100, -3520], [6000, -3460], [6700, -3420], [7220, -3300], [7400, -2700],
		[6980, -2140], [6640, -2132], [6300, -2110], [5950, -2052], [5600, -1962], [5250, -1928],
		[4900, -1842], [4500, -1772], [4080, -1720], [3920, -1710], [3860, -2100], [3700, -2700]
	],
	# 4: Cornisa de derrumbes (tramo 5) + aleros de refugio + ascenso a terraza de los ka'i (-1850 a -2250)
	[
		[7440, -1856], [7750, -1870], [8100, -1930], [8450, -2010], [8650, -2050],
		[8656, -2110], [8649, -2148], [8656, -2160], [8675, -2164], [8705, -2158], [8732, -2166],   # dos peñascos al final de la cornisa
		[8738, -2210], [8734, -2240], [8746, -2250], [8760, -2248], [9080, -2254], [9480, -2246], [9860, -2252],
		[9880, 2200], [7438, 2200], [7441, -1040], [7436, -1330], [7442, -1640]
	],
	# 5: Techo de roca sobre la cornisa (para el derrumbe, con aleros más bajos en los refugios)
	[
		[7320, -3350], [7385, -3364], [7404, -3340], [7480, -3334], [7500, -3370], [7560, -3382], [7590, -3452], [7650, -3496], [7730, -3478], [7790, -3436], [8000, -3450], [8700, -3300],   # hoyo del charco y peñón de la naciente [8738, -3150], [8778, -3140], [8792, -3020], [8840, -2905], [8912, -2892], [8922, -2862], [8836, -2828], [8620, -2340],   # repisa y bultos: los ka'i escapan por acá
		[8300, -2310], [8255, -2215], [8200, -2170], [8130, -2158], [8062, -2182], [8032, -2250], [8015, -2320],   # alero 2
		[7830, -2305], [7790, -2205], [7735, -2140], [7668, -2122], [7600, -2142], [7560, -2208], [7535, -2285]   # alero 1
	],
	# 6: Ladera de los ka'i con salientes rocosas (sube de -2250 a -3050 junto a trepar_4)
	[
		[9480, -2246], [9530, -2420], [9690, -2428],
		[9560, -2580], [9730, -2588],
		[9590, -2740], [9760, -2748],
		[9610, -2895], [9780, -2902],
		[9520, -3050], [9860, -3056], [10200, -3048],
		# dos peñascos para volver a subir desde la repisa de la liana frágil (~130 px cada uno)
		[10208, -2985], [10196, -2918], [10252, -2912], [10294, -2906],
		[10306, -2850], [10298, -2782],
		[10220, 2200], [9480, 2200]
	],
	# 7: Repisa segura debajo de la liana frágil (tramo 7); se vuelve a subir por los peñascos del suelo 6
	[
		[10200, -2780], [10380, -2784], [10540, -2776],
		[10562, -2730], [10450, -2620], [10320, -2520], [10210, -2380]
	],
	# 8: Meseta alta de los carayás y el águila harpía (tramo 8, con dos hondonadas-refugio)
	[
		[10755, -3046], [10900, -3050], [11280, -3054], [11580, -3048],   # el borde, al alcance del vaivén de la liana firme
		[11820, -3048], [11860, -2985], [12040, -2985], [12080, -3050],   # hondonada refugio 1
		[12320, -3052], [12360, -2985], [12540, -2985], [12580, -3052],   # hondonada refugio 2
		[12720, -3190], [12860, -3350], [13450, -3352],
		[13460, 2200], [10735, 2200]
	],
	# 9: Terraza del Paso del Eco hasta el pie del árbol y el paredón de la Cima Tranquila
	# (el paredón no se trepa: se sube por el árbol, desde la roca que empuja el Teju Jagua)
	[
		[13820, -3352], [14180, -3358], [14560, -3350], [14950, -3352], [15360, -3350],
		[15700, -3354], [15785, -3356], [15840, -3410], [15822, -3490], [15868, -3575],
		[15836, -3655], [15880, -3735], [15848, -3820], [15886, -3895], [15858, -3962],
		[15850, -4015], [16180, -4026], [16680, -4018],   # paredón con bultos de roca (nada recto), sin repisas
		[16700, 2200], [13810, 2200]
	]
]

## Árboles orgánicos reales (trepar_1..5), apoyados con sus raíces bien hundidas en tierra.
const ARBOLES := [
	# Tramo 1: gran árbol orgánico del valle al pie del primer montículo
	{"pieza": "trepar_4", "x": 690.0, "y": 896.0, "alto": 940.0, "espejo": false},
	# Tramo 2: árbol grande en la meseta de la pedrera (lejos del claro)
	{"pieza": "trepar_5", "x": 1960.0, "y": -298.0, "alto": 900.0, "espejo": false},
	# Tramo 1: árboles en las laderas del primer cerro (de adorno)
	{"pieza": "trepar_1", "x": 1035.0, "y": 665.0, "alto": 520.0, "espejo": true},
	{"pieza": "trepar_3", "x": 1420.0, "y": 70.0, "alto": 480.0, "espejo": false},
	# Tramo 2: árboles entre los peñascos del segundo cerro (de adorno)
	{"pieza": "trepar_2", "x": 2235.0, "y": -587.0, "alto": 420.0, "espejo": false},
	{"pieza": "trepar_1", "x": 2450.0, "y": -1080.0, "alto": 460.0, "espejo": true},
	# Tramo 6: árbol vigilado por los ka'i + árbol vecino con el racimo de frutas
	{"pieza": "trepar_4", "x": 9280.0, "y": -2248.0, "alto": 960.0, "espejo": false},
	{"pieza": "trepar_3", "x": 9720.0, "y": -2250.0, "alto": 680.0, "espejo": true},
	# Tramo 8: árbol alto de los carayás (mirando el paso de la harpía)
	{"pieza": "trepar_5", "x": 11480.0, "y": -3050.0, "alto": 760.0, "espejo": false},
	# Tramo 9: árbol que sube hasta la rama partida (el puente futuro)
	{"pieza": "trepar_2", "x": 13270.0, "y": -3352.0, "alto": 620.0, "espejo": false},
	# Decorativo en la cima tranquila
	{"pieza": "trepar_5", "x": 16420.0, "y": -4020.0, "alto": 820.0, "espejo": false}
]

## Árboles altos para trepar (ArbolAlto): ramas cada "paso", la primera a "primera" del suelo.
const ARBOLES_ALTOS := [
	# Tramo 10: hacia la Cima Tranquila. La primera rama (262) solo se alcanza desde la roca
	# que empuja el Teju Jagua; la última (661) queda a la altura de la cima, del lado del paredón.
	{"x": 15660.0, "y": -3352.0, "alto": 800.0, "paso": 133.0, "primera": 262.0, "largo": 190.0, "lado": -1,
	 "alturas": [262.0, 386.0, 524.0, 661.0]}
]

## Lianas firmes (las frágiles van en escena.json -> objetos).
const LIANAS := [
	# Tramo 3: cruce sobre el primer abismo (x 2720..3180)
	{"x": 2860.0, "y": -3300.0, "largo": 1795.0},
	# Tramo 7: cruce firme después de la liana frágil (del borde 8400 a la meseta 8955; se alcanza saltando del borde)
	{"x": 10420.0, "y": -4980.0, "largo": 1775.0}
]

## Rocas y vegetación decorativa para que los bordes y terrazas se vean salvajes.
const PLANTAS := [
	{"pieza": "res://vegetacion/plantas/bromelia.png", "x": 2665.0, "y": -1350.0, "alto": 90.0},
	{"pieza": "res://vegetacion/plantas/helecho_2.png", "x": 3480.0, "y": -1352.0, "alto": 115.0},
	{"pieza": "res://vegetacion/plantas/costilla_adan.png", "x": 8860.0, "y": -2252.0, "alto": 115.0},
	{"pieza": "res://vegetacion/plantas/helecho_1.png", "x": 11150.0, "y": -3052.0, "alto": 110.0},
	{"pieza": "res://vegetacion/suelo/raiz_chica.png", "x": 14060.0, "y": -3354.0, "alto": 100.0},
	{"pieza": "res://vegetacion/plantas/helecho_2.png", "x": 16140.0, "y": -4022.0, "alto": 120.0}
]

## Guardados en suelo firme antes de cada peligro y después de cada cambio irreversible.
const GUARDAR := [
	[200, 890],
	[1730, -310],
	[2660, -1360],
	[3350, -1360],
	[7080, -1860],
	[8820, -2260],
	[9650, -3060],
	[11080, -3060],
	[12900, -3360],
	[14020, -3360],
	[16050, -4030]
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
		if i in [3, 5]:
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

	for i in ARBOLES_ALTOS.size():
		var aa: Dictionary = ARBOLES_ALTOS[i]
		var ta: Node2D = PiezaArbolAlto.new()
		ta.name = "ArbolAlto_%d" % i
		ta.position = Vector2(aa["x"], aa["y"])
		for k in ["alto", "paso", "primera", "largo", "lado", "alturas"]:
			if aa.has(k):
				ta.set(k, aa[k] if k != "alturas" else Array(aa[k], TYPE_FLOAT, "", null))
		_poner(grupos["ArbolesAltos"], ta, raiz)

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
