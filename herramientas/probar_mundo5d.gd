extends "res://herramientas/probar_mundo5c.gd"
## Mundo 5, parte 6: las lianas de los árboles enormes y la cueva de Moñái.

const MONTANA := "res://escenas/mundo_05/montana.json"

var m6: Dictionary


func _montana(tipos: Array, x: float, alto := 20.0) -> void:
	m6 = JSON.parse_string(FileAccess.get_file_as_string(MONTANA))
	_con5(tipos + ["grieta"])
	await _poner(x, m6["suelo_y"] + dy - alto)
	await _cuadros(20)


## De la liana en la que está: sube "sube" cuadros y salta a la siguiente, manteniendo para agarrarse.
func _a_la_otra(sube: int) -> bool:
	Input.action_press("saltar")
	for k in sube:
		await _cuadros(1)
	Input.action_release("saltar")
	if not n.en_liana():
		return false
	var esta: Liana = n._liana.liana
	Gestos.solto_liana_dir = 1.0
	await _soltar_dedo()
	Input.action_press("derecha")
	_toque(DEDO, true)
	for k in 120:
		await _cuadros(1)
		if n.en_liana() and n._liana.liana != esta or n.is_on_floor() or not n.activo:
			break
	Input.action_release("derecha")
	return n.activo


func _tramo(desde: int, hasta: int, subidas: Array) -> void:
	var t: TramoLianas = _nodo(TramoLianas)
	for i in range(desde, hasta):
		var antes := n.global_position.y
		await _a_la_otra(subidas[i - desde])
		var en: int = t.lianas.find(n._liana.liana) if n.en_liana() else -1
		print("liana ", i, " -> ", en, " ", _donde(), " bajó ", int(n.global_position.y - antes), " golpes ", t.atacan.golpes if t.atacan else -1)
		if not n.activo or en < 0:
			break


func _lianas() -> void:
	await _montana(["tramo_lianas"], JSON.parse_string(FileAccess.get_file_as_string(MONTANA))["desde_x"] - 300)
	Input.action_press("derecha")
	for k in 200:
		await _cuadros(1)
		if mio(n.global_position.x) > m6["desde_x"] - 16.0:
			break
	await _deslizar(Vector2(0, -120))
	for k in 60:
		await _cuadros(1)
		if n.en_liana():
			break
	Input.action_release("derecha")
	comprobar(n.en_liana(), "se agarra de la primera " + _donde())
	await _tramo(0, 6, [420, 300, 4, 300, 4, 200])
	if n.en_liana():                          # agarró la del peñasco: de ahí cae a la rama
		Gestos.solto_liana_dir = 1.0
	await _soltar_dedo()
	await _cuadros(50)
	comprobar(n.activo and n.en_rama, "descansa en el árbol " + _donde())


## Del árbol a la tierra firme.
func _lianas_2() -> void:
	m6 = JSON.parse_string(FileAccess.get_file_as_string(MONTANA))
	await _montana(["tramo_lianas"], m6["descanso_x"][1] - 60.0, 260.0)
	comprobar(n.en_rama, "parado en la rama de la derecha " + _donde())
	Input.action_press("derecha")
	for k in 200:
		await _cuadros(1)
		if mio(n.global_position.x) > m6["descanso_x"][1] - 28.0:
			break
	await _deslizar(Vector2(0, -120))
	for k in 60:
		await _cuadros(1)
		if n.en_liana():
			break
	Input.action_release("derecha")
	comprobar(n.en_liana(), "se agarra de la siguiente " + _donde())
	await _tramo(6, 12, [400, 4, 360, 4, 4, 200])
	await _soltar_dedo()
	await _cuadros(90)
	comprobar(n.activo and n.is_on_floor() and mio(n.global_position.x) > m6["hasta_x"], "salta a tierra firme " + _donde())
	comprobar((_nodo(TramoLianas) as TramoLianas).atacan == null, "los murciélagos se van")


## La cueva: las lomas se deslizan, lo mira y descubre la salida.
func _monai() -> void:
	m6 = JSON.parse_string(FileAccess.get_file_as_string(MONTANA))
	await _montana(["monai"], m6["monai_x"] + 330.0, 160.0)
	Input.action_press("derecha")
	var c: CuevaMonai
	var antes := ""
	for k in 2700:
		await _cuadros(1)
		c = _nodo(CuevaMonai)
		if c and c.fase != antes:
			antes = c.fase
			print(antes, " cuadro ", k, " ", _donde(), " cabeza ", (c.monai.cabeza() - n.global_position).round() if c.monai else Vector2.ZERO)
		if mio(n.global_position.x) > m6["pared_x"] + 1750.0 or not n.activo:
			break
	Input.action_release("derecha")
	comprobar(n.activo and c.fase == "fin" and mio(n.global_position.x) > m6["pared_x"] + 1740.0, "sale de la cueva " + _donde())


## El pasadizo solo, con sus grabados: para mirarlo sin hacer todo el encuentro.
func _pasadizo() -> void:
	m6 = JSON.parse_string(FileAccess.get_file_as_string(MONTANA))
	await _montana(["monai"], m6["pared_x"] + 40.0)
	Input.action_press("derecha")
	await _cuadros(330)
	Input.action_release("derecha")
	comprobar(n.activo and mio(n.global_position.x) > m6["pared_x"] + 900.0, "camina por el pasadizo " + _donde())


## Si cae al peñasco del árbol, hay una liana para volver a la rama. Y si cae al fondo, vuelve al borde con todas las lianas.
func _penasco() -> void:
	m6 = JSON.parse_string(FileAccess.get_file_as_string(MONTANA))
	var medio: float = m6["descanso_x"][0] + 344.5
	await _montana(["tramo_lianas"], medio - 320.0, -330.0)
	await _cuadros(40)
	print("en el peñasco ", _donde())
	Input.action_press("izquierda")
	await _cuadros(3)
	await _deslizar(Vector2(0, -120))
	for k in 50:
		await _cuadros(1)
		if n.en_liana():
			break
	Input.action_release("izquierda")
	comprobar(n.en_liana(), "se agarra desde el peñasco " + _donde())
	Input.action_press("saltar")
	for k in 700:
		await _cuadros(1)
		if n.global_position.y < m6["suelo_y"] + dy - 150.0:
			break
	Input.action_release("saltar")
	Gestos.solto_liana_dir = 1.0
	await _soltar_dedo()
	for k in 14:
		await _cuadros(4)
		if k == 3:
			Input.action_release("derecha")
	comprobar(n.activo and n.en_rama, "vuelve a la rama " + _donde())
	var t: TramoLianas = _nodo(TramoLianas)
	t._cortar(t.lianas[2])
	await _poner(m6["desde_x"] + 420.0, m6["suelo_y"] + dy - 200.0)
	await _cuadros(200)
	comprobar(not n.activo or n.global_position.y < m6["suelo_y"] + dy + 60.0, "caer al fondo lo mata " + _donde())
	await _cuadros(400)
	comprobar(n.activo and is_instance_valid(t.lianas[2]) and t.lianas[2].is_in_group("lianas"), "reaparece y las lianas vuelven " + _donde())
