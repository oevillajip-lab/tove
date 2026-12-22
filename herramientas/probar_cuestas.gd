extends SceneTree
## Las cuestas que terminan en un abismo (E15 y F20): se bajan resbalando, se salta en el borde,
## se agarra la liana y se llega al otro lado. También se puede volver a subir en sigilo.
## godot --headless --fixed-fps 60 --path . --script res://herramientas/probar_cuestas.gd -- --captura=prueba [--solo=E15] [--fotos=/tmp/f]
## Con --fotos solo baja, salta una vez y saca las capturas (dibujar es lento).
const CUESTAS := [
	{"nombre": "E15", "mundo": 5, "arriba": 14400.0, "borde": 15500.0, "piso": -4520.0, "cima": -5010.0, "otro": 15870.0},
	{"nombre": "F20", "mundo": 6, "arriba": 19560.0, "borde": 20660.0, "piso": -4620.0, "cima": -5140.0, "otro": 21030.0},
]
var errores := 0
var n: Nino
var j: Juego
var fotos := ""
var solo := ""


func _initialize() -> void:
	call_deferred("_probar")


func _cuadros(k: int) -> void:
	for i in k:
		await physics_frame


func comprobar(ok: bool, mensaje: String) -> void:
	print("ok     " if ok else "FALLA  ", mensaje)
	errores += 0 if ok else 1


func _foto(nombre: String) -> void:
	if fotos != "":
		await process_frame
		root.get_texture().get_image().save_png("%s_%s.png" % [fotos, nombre])


func _poner(x: float, y: float) -> void:
	for a in ["derecha", "izquierda", "saltar", "sigilo"]:
		Input.action_release(a)
	n.reaparecer(Vector2(x, y))
	j.camara.global_position = j.camara._destino()
	await _cuadros(40)


func _probar() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fotos="):
			fotos = a.trim_prefix("--fotos=")
		if a.begins_with("--solo="):
			solo = a.trim_prefix("--solo=")
	j = Juego.new()
	root.add_child(j)
	current_scene = j
	j._prueba.clear()
	n = j.nino
	await _cuadros(15)
	j.eventos.pendientes.clear()
	Gestos.tactil = false
	for c in CUESTAS:
		if solo in ["", c["nombre"]]:
			await _cuesta(c)
	print("errores: ", errores)
	quit(1 if errores > 0 else 0)


func _cuesta(c: Dictionary) -> void:
	var x0: float = j.escena.inicios[c["mundo"] - 1]
	var y0: float = j.escena.alturas[c["mundo"] - 1]
	print("-- ", c["nombre"])
	var agarra := []
	for antes in ([45] if fotos != "" else [140, 100, 70, 45, 20]):   # px antes del borde donde salta
		if await _baja_y_salta(c, x0, y0, antes):
			agarra.append(antes)
	if fotos != "":
		await _foto(c["nombre"] + "_3")
		return
	print("       saltando a estos px del borde agarra la liana: ", agarra)
	comprobar(agarra.size() >= 2, "saltando cerca del borde se agarra de la liana")
	if not agarra.is_empty():
		await _baja_y_salta(c, x0, y0, agarra[-1])
	comprobar(await _cruza(c, x0), "de la liana llega al otro lado (x %d)" % (n.global_position.x - x0))
	comprobar(await _vuelve(c, x0, y0), "corriendo desde el otro lado también alcanza la liana")
	await _poner(x0 + c["arriba"] - 200.0, y0 + c["cima"] - 20.0)
	Input.action_press("sigilo")
	n.global_position = Vector2(x0 + c["borde"] - 260.0, j.escena.terreno.altura_en(x0 + c["borde"] - 260.0, y0 + c["cima"] - 100.0) - 2.0)
	Input.action_press("izquierda")
	await _cuadros(900)
	comprobar(n.activo and n.global_position.x - x0 < c["arriba"] + 100.0, "en sigilo se remonta (x %d)" % (n.global_position.x - x0))


## Baja resbalando, salta a "antes" px del borde y dice si se agarró de la liana.
func _baja_y_salta(c: Dictionary, x0: float, y0: float, antes: int) -> bool:
	await _poner(x0 + c["arriba"], y0 + c["cima"] - 20.0)
	if antes in [140, 45]:
		await _foto(c["nombre"] + "_1")
	Input.action_press("derecha")
	var sentado := true
	var foto := fotos != ""
	for i in 500:
		await _cuadros(1)
		var x := n.global_position.x - x0
		sentado = sentado and (x < c["arriba"] + 260.0 or n._empinado.resbalando)
		if foto and x > c["borde"] - 400.0:
			foto = false
			await _foto(c["nombre"] + "_2")
		if x > c["borde"] - antes:
			break
	if antes in [140, 45]:
		comprobar(sentado, "baja toda la cuesta deslizándose")
	Input.action_press("saltar")
	for i in 60:
		await _cuadros(1)
		if n._liana.colgado():
			return true
	return false


## Colgado, toma envión y se suelta cuando la liana va hacia adelante.
func _cruza(c: Dictionary, x0: float) -> bool:
	if not n._liana.colgado():
		return false
	Input.action_release("saltar")
	Input.action_release("derecha")
	await _cuadros(20)
	for i in 1500:
		await _cuadros(1)
		var l := n._liana.liana
		if l == null:
			return false
		var adelante := l.vel_ang <= 0.0
		Input.action_release("izquierda" if adelante else "derecha")
		Input.action_press("derecha" if adelante else "izquierda")
		if adelante and i > 500 and l.angulo < -0.06:
			n._liana.soltar(true, 1.0)
			break
	Input.action_release("izquierda")
	Input.action_press("derecha")
	await _cuadros(150)
	Input.action_release("derecha")
	return n.activo and n.is_on_floor() and n.global_position.x - x0 > c["otro"]


## Desde el otro lado, corriendo y saltando en el borde mismo, también se agarra.
func _vuelve(c: Dictionary, x0: float, y0: float) -> bool:
	for l: Liana in get_nodes_in_group("lianas"):   # todavía se balancea de la ida: quieta
		l.angulo = 0.0
		l.vel_ang = 0.0
	await _poner(x0 + c["otro"] + 300.0, y0 + c["piso"] - 20.0)
	Input.action_press("izquierda")
	for i in 200:
		await _cuadros(1)
		if n.global_position.x - x0 < c["otro"] + 14.0:
			break
	Input.action_press("saltar")
	for i in 60:
		await _cuadros(1)
		if n._liana.colgado():
			return true
	return false
