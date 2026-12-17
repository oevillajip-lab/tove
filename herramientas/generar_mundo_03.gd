extends SceneTree
## Arma el prototipo del Mundo 3 (tramos 1–3 del ascenso, ~1.800 px de subida) en
## escenas/mundo_03/mundo.tscn: suelos, árboles altos, liana y puntos de guardado.
## La cuña, el bloque y la pedrera van en escenas/mundo_03/escena.json ("objetos").
## Después todo se mueve a mano en el editor. Se puede volver a correr (pisa el tscn).
##   godot --headless --path . --script herramientas/generar_mundo_03.gd

const RUTA := "res://escenas/mundo_03/mundo.tscn"
const PIEZA_SUELO := preload("res://scripts/editor/pieza_suelo.gd")
const PIEZA_ALTO := preload("res://scripts/editor/pieza_arbol_alto.gd")
const PIEZA_LIANA := preload("res://scripts/editor/pieza_liana.gd")
const PIEZA_PUNTO := preload("res://scripts/editor/pieza_punto.gd")
const MUNDO := preload("res://scripts/editor/mundo_editable.gd")

## Suelos (y hacia arriba es negativo). Bordes con algo de irregularidad.
const SUELOS := [
	# el valle, con la pared del cerro derecho que sube hasta la terraza
	[[-300, 900], [400, 905], [820, 896], [900, 880], [930, -300], [1400, -306], [1880, -300],
		[2150, -296], [2150, 1500], [-300, 1500]],
	# el pilar de roca: de la terraza a la cima, con el estante del bloque a la izquierda
	# (a 170 px: el bloque lo tapa entero, no hay dónde pararse)
	[[2150, -296], [2148, -455], [1995, -462], [1990, -470], [2146, -478], [2160, -1500],
		[2320, -1506], [2500, -1498], [2510, 1500], [2150, 1500]],
	# el cerro de enfrente: se llega con la liana
	[[2980, -1500], [3300, -1494], [3800, -1502], [4300, -1498], [4320, 1500], [2990, 1500]],
]
const ARBOLES := [
	# el del valle: la rama derecha de -150 queda bajo el borde de la terraza (150 más arriba)
	{"x": 620.0, "y": 900.0, "alto": 1100.0, "paso": 150.0, "primera": 150.0, "largo": 210.0, "lado": 1},
	# el de la terraza: la primera rama (derecha, tapada por el bloque) a 280 px: sin el bloque no se alcanza
	{"x": 1985.0, "y": -300.0, "alto": 1400.0, "paso": 150.0, "primera": 280.0, "largo": 210.0, "lado": 1},
]
const GUARDAR := [[200, 890], [1150, -310], [2330, -1510], [3200, -1505]]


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
		p.polygon = pts
		_poner(grupos["Suelo"], p, raiz)
	for a in ARBOLES:
		var t: Node2D = PIEZA_ALTO.new()
		t.name = "ArbolAlto_%d" % int(a["x"])
		t.position = Vector2(a["x"], a["y"])
		for k in ["alto", "paso", "primera", "largo", "lado"]:
			t.set(k, a[k])
		_poner(grupos["ArbolesAltos"], t, raiz)
	var l: Node2D = PIEZA_LIANA.new()     # la primera liana: hueco de 480 px, punta 175 px sobre el borde
	l.name = "Liana_2665"                 # a 165 px del borde: se alcanza saltando corriendo
	l.position = Vector2(2665, -1500 - 175 - 1800)
	l.largo = 1800.0
	_poner(grupos["Lianas"], l, raiz)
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
	DirAccess.make_dir_recursive_absolute("res://escenas/mundo_03")
	print("guardado: ", ResourceSaver.save(empaque, RUTA))
	quit()


func _poner(grupo: Node, n: Node, raiz: Node) -> void:
	grupo.add_child(n)
	n.owner = raiz
