class_name Prueba
extends RefCounted
## Herramienta de prueba: saca capturas automáticas sin intervención.
## Uso: godot --path . -- --captura=/tmp/a.png --x=3000 [--derecha] [--sigilo] [--saltar=40] [--bajar=60] [--cuadros=120]

static var _cuadros := 0


static func leer_argumentos() -> Dictionary:
	var res := {}
	for a in OS.get_cmdline_user_args():
		var partes := a.trim_prefix("--").split("=", true, 1)
		res[partes[0]] = partes[1] if partes.size() > 1 else "1"
	return res if res.has("captura") else {}


static func _toque(i: int, p: Vector2, apretado: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = apretado
	Input.parse_input_event(e)


static func _arrastre(i: int, p: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = p
	Input.parse_input_event(e)


static func paso(juego: Node, args: Dictionary) -> void:
	_cuadros += 1
	var hasta := int(args.get("hasta", "999999"))
	if args.has("derecha") and _cuadros > int(args.get("desde", "0")) and _cuadros < hasta:
		Input.action_press("derecha")
	if _cuadros == hasta:
		Input.action_release("derecha")
	if args.has("sigilo"):
		Input.action_press("sigilo")
	if args.has("dedo"):   # un dedo que toca, desliza a la derecha y se queda
		var t0 := int(args["dedo"])
		if _cuadros == t0:
			_toque(0, Vector2(500, 700), true)
		elif _cuadros > t0 and _cuadros <= t0 + 10:
			_arrastre(0, Vector2(500 + (_cuadros - t0) * 12, 700))
	for t in String(args.get("arriba", "")).split(",", false):   # un dedo que desliza hacia arriba (saltar)
		var t1 := int(t)
		if _cuadros == t1:
			_toque(1, Vector2(1400, 700), true)
		elif _cuadros > t1 and _cuadros <= t1 + 4:
			_arrastre(1, Vector2(1400, 700 - (_cuadros - t1) * 30))
		elif _cuadros == t1 + 5:
			_toque(1, Vector2(1400, 580), false)
	if args.has("bajar") and _cuadros >= int(args["bajar"]):
		Input.action_press("bajar")
	if args.has("saltar") and _cuadros == int(args["saltar"]):
		Input.action_press("saltar")
	if args.has("saltar") and _cuadros == int(args["saltar"]) + 1:
		Input.action_release("saltar")
	var n0: Node2D = juego.get("nino")
	if args.has("registro") and _cuadros % int(args["registro"]) == 0:
		print(_cuadros, " ", n0.global_position.round(), " ", n0.get("animado").animation, " ", n0.get("animado").frame, " esc ", snappedf(n0.get("animado").scale.y, 0.01))
	if str(_cuadros) in String(args.get("fotos", "")).split(",", false):
		juego.get_viewport().get_texture().get_image().save_png(args["captura"].replace(".png", "_%d.png" % _cuadros))
	if _cuadros == int(args.get("cuadros", "90")):
		var img := juego.get_viewport().get_texture().get_image()
		img.save_png(args["captura"])
		var n: Node2D = juego.get("nino")
		print("captura: ", args["captura"], " niño: ", n.global_position, " anim: ", n.get("animado").animation)
		juego.get_tree().quit()
