extends "res://herramientas/armador.gd"
## Mundo 5, parte 6: los árboles enormes y las lianas (TramoLianas), y la cueva de Moñái (CuevaMonai). Arranca donde termina la
## parte 5 y guarda sus lugares en escenas/mundo_05/montana.json.
## godot --headless --path . --script res://herramientas/mundo5/parte_6.gd [-- --rehacer]

const RUTA := "res://escenas/mundo_05/mundo.tscn"
const GRIETA := "res://escenas/mundo_05/grieta.json"
const DATOS := "res://escenas/mundo_05/montana.json"
const PASO := 262.0                       # de liana a liana: saltando se pierden unos 200 px de alto
const LARGO := 860.0
## true: se suelta medio segundo después de agarrarla
const IDA := [false, false, true, false, true, false]
const VUELTA := [false, true, false, true, true, false]
const MATAS := ["vegetacion/plantas/arbusto.png", "vegetacion/plantas/helecho_bajo.png", "vegetacion/plantas/hierbas.png", "vegetacion/plantas/helecho_arbol.png"]

const CUERPO := 900.0                     # del borde a donde asoma Moñái
const PARED := CUERPO + 3850.0            # la pared de la salida

var _y := 0.0


func _init() -> void:
	_armar.call_deferred()


func _armar() -> void:
	if not abrir(RUTA, "P6"):
		quit(1)
		return
	var g: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GRIETA))
	var x0: float = g["fondo_x"] + 3200.0         # el borde donde termina la tierra firme
	_y = g["fondo_y"] + 92.0
	var lianas := []
	var x := x0 + 150.0
	for f in IDA:
		lianas.append([x, f])
		x += PASO
	# el descanso: un árbol del arte, con las raíces en un peñasco que sale del fondo
	var tex: Texture2D = load("res://vegetacion/arboles/trepar_3.png")
	var ramas: Array = JSON.parse_string(FileAccess.get_file_as_string("res://vegetacion/arboles/trepar_3.json"))["ramas"]
	var k := 940.0 / tex.get_height()
	var izq := INF
	var der := -INF
	for r in ramas:
		for p in r:
			izq = minf(izq, (p[0] - tex.get_width() / 2.0) * k)
			der = maxf(der, (p[0] - tex.get_width() / 2.0) * k)
	var medio := x - PASO + 175.0 - izq
	suelo("penasco", [[medio - 450, _y + 590], [medio - 385, _y + 500], [medio - 250, _y + 440], [medio - 120, _y + 372], [medio + 60, _y + 360], [medio + 190, _y + 420],
			[medio + 300, _y + 545]], _y + 1240, 10.0, {"pasto": false})
	var horqueta := arbol("trepar_3", medio, 940, false, 0.1, true, _y + 200).position.y - 566.0
	liana(medio - 376, _y + 440, 990)           # del peñasco se vuelve a subir por acá
	x = medio + der + 140.0
	for f in VUELTA:
		lianas.append([x, f])
		x += PASO
	var llega := x - PASO + 215.0
	suelo("pozo", [[x0 - 200, _y + 1020], [x0 + 900, _y + 990], [x0 + 2100, _y + 1026], [llega + 200, _y + 1000]], _y + 1260, 14.0, {"pasto": false})
	for a in [[-330, 2500, false], [560, 2350, true], [1350, 2600, false], [2560, 2420, true], [3330, 2560, false], [4010, 2380, true]]:
		var t := arbol("gigante", x0 + a[0], a[1], a[2], 0.06, false, _y + 900)
		t.z_index = 0
	control(x0 - 260, "Guardar", _y)
	control(medio - 190, "Guardar", _y - 130)
	control(llega + 90, "Guardar", _y)
	_cueva(llega)
	guardar(RUTA)
	var f := FileAccess.open(DATOS, FileAccess.WRITE)
	f.store_string(JSON.stringify({"nota": "lo escribe herramientas/mundo5/parte_6.gd", "suelo_y": _y, "raiz_y": _y - 80.0 - LARGO, "largo": LARGO,
		"lianas": lianas, "desde_x": x0,
		"horqueta": [medio - 108.0, medio + 92.0, horqueta], "descanso_x": [medio + izq - 10.0, medio + der + 10.0], "hasta_x": llega,
		"monai_x": llega + CUERPO, "pared_x": llega + PARED}, "\t", false))
	f.close()
	print("desde ", x0, " árbol ", medio, " ramas ", izq, " ", der, " llega ", llega)
	quit(0)


## La tierra firme del otro lado, la cueva de Moñái (CuevaMonai pone el cuerpo) y la salida, un pasadizo en la pared.
func _cueva(x: float) -> void:
	suelo("entrada", [[x, _y - 6], [x + 400, _y + 6], [x + 860, _y]], _y + 1040, 4.0, {})
	suelo("cueva", [[x + 855, _y], [x + 1500, _y], [x + 3000, _y], [x + 4900, _y], [x + 7400, _y]], _y + 1040, 0.0, {})
	var p := x + PARED
	roca("pared", [[p, _y - 1100], [p - 24, _y - 900], [p + 12, _y - 700], [p - 10, _y - 520], [p + 26, _y - 380], [p + 90, _y - 300], [p + 230, _y - 268],
			[p + 420, _y - 292], [p + 610, _y - 262], [p + 800, _y - 284], [p + 960, _y - 250], [p + 1130, _y - 276], [p + 1290, _y - 262], [p + 1400, _y - 310],
			[p + 1470, _y - 430], [p + 1505, _y - 640], [p + 1530, _y - 1100]], false)
	for q in [[190, 84, 1], [430, 120, 0], [700, 96, 2], [PARED - 260, 92, 2], [PARED + 330, 70, 1], [PARED + 760, 84, 0], [PARED + 1560, 110, 0], [PARED + 1790, 80, 2]]:
		planta(MATAS[q[2]], x + q[0], q[1], 0.15, {}, _y - 60)
	control(x + PARED + 500, "Guardar", _y)
