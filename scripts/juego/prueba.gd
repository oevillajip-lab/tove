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


static func _accion(nombre: String, apretada: bool) -> void:
	var e := InputEventAction.new()
	e.action = nombre
	e.pressed = apretada
	Input.parse_input_event(e)


static func paso(juego: Node, args: Dictionary) -> void:
	_cuadros += 1
	var hasta := int(args.get("hasta", "999999"))
	if args.has("derecha") and _cuadros > int(args.get("desde", "0")) and _cuadros < hasta:
		Input.action_press("derecha")
	if args.has("izquierda") and _cuadros > int(args.get("izq_desde", args.get("desde", "0"))) and _cuadros < int(args.get("izq_hasta", str(hasta))):
		Input.action_press("izquierda")
	if args.has("izq_hasta") and _cuadros == int(args["izq_hasta"]):
		Input.action_release("izquierda")
	if _cuadros == hasta:
		Input.action_release("derecha")
		Input.action_release("izquierda")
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
	for t in String(args.get("tocar", "")).split(",", false):
		if _cuadros == int(t):
			_accion("tocar", true)
		elif _cuadros == int(t) + 3:
			_accion("tocar", false)
	if args.has("lanzar"):
		if _cuadros == int(args["lanzar"]):
			_accion("apuntar", true)
		elif _cuadros == int(args["lanzar"]) + 20:
			if args.has("mira"):   # --mira=x,y (mundo, relativo al niño): como si el dedo apuntara ahí
				var m := String(args["mira"]).split(",")
				var w: Vector2 = (juego.get("nino") as Node2D).global_position + Vector2(float(m[0]), float(m[1]))
				Gestos.mira = juego.get_viewport().get_canvas_transform() * w
				Gestos.mira_valida = true
			_accion("apuntar", false)
	if args.has("bajar") and _cuadros >= int(args["bajar"]) and _cuadros < int(args.get("bajar_hasta", "999999")):
		Input.action_press("bajar")
	if args.has("bajar_hasta") and _cuadros == int(args["bajar_hasta"]):
		Input.action_release("bajar")
	if args.has("derecha2") and _cuadros >= int(String(args["derecha2"]).split("-")[0]) and _cuadros < int(String(args["derecha2"]).split("-")[1]):
		Input.action_press("derecha")
	if args.has("derecha2") and _cuadros == int(String(args["derecha2"]).split("-")[1]):
		Input.action_release("derecha")
	if args.has("subir"):   # --subir=a-b: mantiene arriba (trepar una liana) del cuadro a al b
		var r := String(args["subir"]).split("-")
		if _cuadros == int(r[0]):
			Input.action_press("saltar")
		elif _cuadros == int(r[1]):
			Input.action_release("saltar")
	if args.has("saltar") and _cuadros == int(args["saltar"]):
		Input.action_press("saltar")
	if args.has("saltar") and _cuadros == int(args["saltar"]) + 1:
		Input.action_release("saltar")
	var n0: Node2D = juego.get("nino")
	if args.has("lena") and _cuadros == 2:   # empieza con la leña encendida en la mano
		var l: NinoLena = n0.get("lena")
		l.tiene = true
		l.fuego.visible = true
		l.fuego.encender(true)
	if args.has("linterna") and _cuadros == 5:   # un hombre con linterna a la izquierda del niño
		var p := Persona.new()
		juego.add_child(p)
		p.iniciar("hombre_linterna")
		var x := n0.global_position.x - float(args["linterna"])
		p.global_position = Vector2(x - 60.0, n0.global_position.y)
		p.ir(x, 120.0, "caminar")
		p.alumbra_a = n0.global_position
	if args.has("espantar") and _cuadros == int(args["espantar"]):   # tres pedradas a los ka'i (ver cómo escapan)
		for k in juego.get_tree().get_nodes_in_group("blancos"):
			if k is Kai:
				for i in 3:
					if not k._monos.is_empty():
						k.golpeado(k._monos[0].position)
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
