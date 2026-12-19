extends SceneTree
## Arma el Mundo 4 ("Kurupí · El monte enredado") en escenas/mundo_04/mundo.tscn.
## Empieza a la altura donde termina la cima del Mundo 3 (y ≈ -4020): es el monte de copas.
##   Tramo 1: entrada por las copas, suelo firme con guardado.
##   Tramo 2: el cruce enredado. La liana libre (Liana_0) cruza el pozo, pero una liana tensa
##            (la del anclaje falso, en escena.json) atraviesa su arco y la frena. Se sube por el
##            árbol alto: la rama de arriba (la última, hacia el pozo) es el cruce por arriba y en
##            su punta está el anclaje falso. Si el niño cae al pozo, la repisa con raíces (dos
##            escalones de ~110 px) lo devuelve al borde del cruce.
##   Tramo 3: la senda entre las copas (la que descubre el Kurupí), con dos peñascos que se trepan.
## Medidas del niño: salto corriendo ~190 px, se agarra hasta ~180 px sobre sus pies, cae sin
## lastimarse hasta 420 px. Liana como la del Mundo 3 (140 px del borde, el otro borde a 350).
##   godot --headless --path . --script herramientas/generar_mundo_04.gd

const RUTA := "res://escenas/mundo_04/mundo.tscn"
const PIEZA_SUELO := preload("res://scripts/editor/pieza_suelo.gd")
const PIEZA_ARBOL := preload("res://scripts/editor/pieza_arbol.gd")
const PIEZA_PLANTA := preload("res://scripts/editor/pieza_planta.gd")
const PIEZA_LIANA := preload("res://scripts/editor/pieza_liana.gd")
const PIEZA_PUNTO := preload("res://scripts/editor/pieza_punto.gd")
const MUNDO := preload("res://scripts/editor/mundo_editable.gd")

## Suelos macizos hasta y=2200. Ningún borde recto: cada tramo con su ondulación.
const SUELOS := [
	# 0: entrada por las copas + borde del cruce (x 1500) + pared con dos escalones de raíz
	#    (-4020 → -3910 → -3800) + repisa con raíces en el fondo del pozo
	[
		[-420, -4019], [150, -4027], [420, -4017], [700, -4031], [980, -4021], [1200, -4027],
		[1380, -4019], [1470, -4015], [1500, -4022],
		[1505, -3990], [1497, -3956], [1503, -3922], [1511, -3911], [1540, -3907], [1568, -3913],   # escalón 1
		[1574, -3880], [1567, -3846], [1576, -3812], [1588, -3801],                                 # escalón 2
		[1640, -3805], [1700, -3797], [1760, -3806], [1820, -3799], [1860, -3802], [1960, -3805],                  # repisa
		[1962, 2200], [-420, 2200]
	],
	# 1: el otro borde del pozo (pared lisa de 220 px: desde la repisa no se trepa) + claro del
	#    Kurupí + senda entre las copas con dos peñascos (~120 px) y bajada suave al final
	[
		[1850, -3802], [1846, -3842], [1853, -3893], [1847, -3946], [1852, -3990], [1850, -4021],
		[1900, -4025], [2150, -4018], [2450, -4027], [2700, -4020],
		[2706, -4058], [2699, -4098], [2711, -4134], [2730, -4140],                                 # peñasco 1
		[2900, -4158], [3100, -4188],
		[3106, -4228], [3099, -4272], [3113, -4304], [3135, -4310],                                 # peñasco 2
		[3400, -4318], [3700, -4311], [3950, -4262], [4200, -4204], [4450, -4182],
		[4800, -4188], [5110, -4181],
		[5112, 2200], [1760, 2200]
	],
	# 2: cierre del recorrido (cerro alto e irregular). Si después viene el Mundo 5, Recorrido lo saca.
	[
		[4900, -4183], [4935, -4232], [4928, -4290], [4962, -4352], [4955, -4420], [5010, -4482],
		[5080, -4540], [5180, -4580], [5300, -4592], [5700, -4600], [5702, 2200], [4900, 2200]
	]
]

## Árbol alto del cruce por arriba: la primera rama (140) se alcanza del suelo; la última (560)
## sale hacia el pozo y en su punta está el anclaje falso de la liana tensa.
const ARBOLES_ALTOS := [
	{"x": 1200.0, "y": -4027.0, "alto": 820.0, "paso": 140.0, "largo": 180.0, "lado": -1,
	 "alturas": [140.0, 280.0, 420.0, 560.0]}
]

## Árboles del monte (no se trepan), con las raíces metidas en el suelo.
const ARBOLES := [
	{"pieza": "trepar_2", "x": 620.0, "y": -4031.0, "alto": 760.0, "espejo": false},
	{"pieza": "trepar_5", "x": 2420.0, "y": -4027.0, "alto": 820.0, "espejo": true},
	{"pieza": "trepar_4", "x": 3520.0, "y": -4318.0, "alto": 900.0, "espejo": false},
	{"pieza": "trepar_1", "x": 4350.0, "y": -4190.0, "alto": 620.0, "espejo": true}
]

## La liana libre del cruce (la que la tensa bloquea): 140 px del borde, como en el Mundo 3.
const LIANAS := [
	{"x": 1640.0, "y": -5972.0, "largo": 1795.0}
]

## Plantas del monte; raíces en los escalones y la repisa (se ve por dónde se vuelve).
const PLANTAS := [
	{"pieza": "res://vegetacion/plantas/helecho_2.png", "x": 330.0, "y": -4022.0, "alto": 110.0},
	{"pieza": "res://vegetacion/plantas/enredadera.png", "x": 880.0, "y": -4024.0, "alto": 120.0},
	{"pieza": "res://vegetacion/plantas/bromelia.png", "x": 1420.0, "y": -4017.0, "alto": 80.0},
	{"pieza": "res://vegetacion/suelo/raiz_chica.png", "x": 1538.0, "y": -3908.0, "alto": 70.0},
	{"pieza": "res://vegetacion/suelo/raiz_grande.png", "x": 1700.0, "y": -3799.0, "alto": 95.0},
	{"pieza": "res://vegetacion/plantas/helecho_bajo.png", "x": 1800.0, "y": -3800.0, "alto": 70.0},
	{"pieza": "res://vegetacion/plantas/costilla_adan.png", "x": 2250.0, "y": -4021.0, "alto": 115.0},
	{"pieza": "res://vegetacion/plantas/hojas_elefante.png", "x": 2950.0, "y": -4164.0, "alto": 120.0},
	{"pieza": "res://vegetacion/plantas/helecho_1.png", "x": 3800.0, "y": -4295.0, "alto": 110.0},
	{"pieza": "res://vegetacion/plantas/orquideas.png", "x": 4650.0, "y": -4185.0, "alto": 90.0}
]

## Guardados en suelo firme: entrada, antes del cruce, después del cruce y al final.
const GUARDAR := [[250, -4035], [1000, -4030], [2150, -4028], [4600, -4195]]


func _init() -> void:
	var raiz := Node2D.new()
	raiz.name = "Mundo"
	raiz.set_script(MUNDO)
	raiz.set("json_escena", "res://escenas/mundo_04/escena.json")
	var grupos := {}
	for g in ["Suelo", "ArbolesAltos", "Plantas", "Arboles", "Lianas", "Eventos", "Puntos"]:
		var n := Node2D.new()
		n.name = g
		_poner(raiz, n, raiz)
		grupos[g] = n

	for i in SUELOS.size():
		var p: Polygon2D = PIEZA_SUELO.new()
		p.name = "Suelo%d" % i
		var pts := PackedVector2Array()
		for v in SUELOS[i]:
			pts.append(Vector2(v[0], v[1]))
		p.polygon = pts
		_poner(grupos["Suelo"], p, raiz)

	for i in ARBOLES_ALTOS.size():
		var aa: Dictionary = ARBOLES_ALTOS[i]
		var ta: Node2D = PiezaArbolAlto.new()
		ta.name = "ArbolAlto_%d" % i
		ta.position = Vector2(aa["x"], aa["y"])
		for k in ["alto", "paso", "largo", "lado"]:
			ta.set(k, aa[k])
		ta.set("alturas", Array(aa["alturas"], TYPE_FLOAT, "", null))
		_poner(grupos["ArbolesAltos"], ta, raiz)

	for i in ARBOLES.size():
		var a: Dictionary = ARBOLES[i]
		var t: Sprite2D = PIEZA_ARBOL.new()
		t.name = "Arbol_%d_%s" % [i, a["pieza"]]
		t.position = Vector2(a["x"], a["y"])
		t.texture = load("res://vegetacion/arboles/%s.png" % a["pieza"])
		t.set("alto", a["alto"])
		t.set("espejo", a["espejo"])
		t.set("ramas", false)
		_poner(grupos["Arboles"], t, raiz)

	for i in LIANAS.size():
		var l: Node2D = PIEZA_LIANA.new()
		l.name = "Liana_%d" % i
		l.position = Vector2(LIANAS[i]["x"], LIANAS[i]["y"])
		l.largo = LIANAS[i]["largo"]
		_poner(grupos["Lianas"], l, raiz)

	for i in PLANTAS.size():
		var pl: Dictionary = PLANTAS[i]
		var pn: Sprite2D = PIEZA_PLANTA.new()
		pn.name = "Planta_%d" % i
		pn.position = Vector2(pl["x"], pl["y"])
		pn.texture = load(pl["pieza"])
		pn.set("alto", pl["alto"])
		_poner(grupos["Plantas"], pn, raiz)

	var ini: Node2D = PIEZA_PUNTO.new()
	ini.name = "Inicio"
	ini.position = Vector2(200, -4040)
	ini.clase = "Inicio"
	_poner(grupos["Puntos"], ini, raiz)
	for g in GUARDAR:
		var gp: Node2D = PIEZA_PUNTO.new()
		gp.name = "Guardar_%d" % int(g[0])
		gp.position = Vector2(g[0], g[1])
		gp.clase = "Guardar"
		_poner(grupos["Puntos"], gp, raiz)

	var empaque := PackedScene.new()
	empaque.pack(raiz)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://escenas/mundo_04"))
	print("Mundo 4 guardado: ", ResourceSaver.save(empaque, RUTA))
	_punta_del_cruce()
	quit()


## Dónde queda la punta de la rama de arriba (el anclaje falso va ahí).
func _punta_del_cruce() -> void:
	var a := ArbolAlto.new()
	a.armar(ARBOLES_ALTOS[0], false)
	for r in a.ramas:
		print("rama: base ", a.position + r[0], " punta ", a.position + r[r.size() - 1])
	a.free()


func _poner(grupo: Node, n: Node, raiz: Node) -> void:
	grupo.add_child(n)
	n.owner = raiz
