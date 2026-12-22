extends SceneTree
## Godot --headless --fixed-fps 60 --path . --script res://herramientas/probar_monte.gd -- --captura=prueba --mundo=3 --x=4560 --y=540
var errores := 0

func _initialize():
	call_deferred("_probar")

func comprobar(ok: bool, mensaje: String):
	if not ok:
		push_error(mensaje)
		errores += 1

func _probar():
	var j := Juego.new()
	root.add_child(j)
	current_scene = j
	j._prueba.clear()
	var n := j.nino
	var x := j.escena.inicios[2]
	for k in 15:
		await physics_frame
	var h: Harpia
	var puentes := 0
	for a in j.get_children():
		if a is Harpia:
			comprobar(a._ramas.size() >= 2, "Falta posadero")
			if h == null:
				h = a
		if a is RamaPartida and a._golpes > 0:
			puentes += 1
			comprobar(not a.golpeado(a.to_global(Vector2(190, 200))), "Impacto fuera del tronco")
			for k in a._golpes:
				comprobar(a.golpeado(a.to_global(Vector2(190, 0))), "Impacto en el tronco")
	var rama := h._indice
	Input.action_press("derecha")
	var retrocedio := false
	for k in 190:
		await physics_frame
		if n.guion < 0 and n.velocity.x < -100:
			retrocedio = true
	comprobar(retrocedio and n.activo and n.guion == 0 and rama != h._indice, "Retirada y cambio de árbol")
	Input.action_release("derecha")
	n.reaparecer(Vector2(x + 4560, 540))
	Input.action_press("sigilo")
	Input.action_press("derecha")
	for k in 560:
		await physics_frame
	comprobar(n.position.x > x + 5200 and n.activo and h._fase == Harpia.Fase.POSADA, "Paso en sigilo")
	Input.action_release("sigilo")
	Input.action_release("derecha")
	n.reaparecer(Vector2(j.escena.inicios[3] + 47240, j.escena.alturas[3] - 4378))
	var liana: Liana
	for k in 620:
		await physics_frame
		if k == 100:
			for a in j.get_children():
				if a is EventoKurupi:
					liana = a._soga
					comprobar(n.congelado and liana.scale.y < 1, "Presentación")
	comprobar(liana != null and liana.scale.y < 1 and not n.congelado, "Salida de Kurupi")
	if liana:
		var piedra := Objeto.new()
		j.add_child(piedra)
		piedra.configurar("piedra")
		piedra.position = Vector2(j.escena.inicios[3]+47620, j.escena.alturas[3] - 4500)
		piedra.lanzar(Lanzar.hacia(piedra.position,liana.global_position + Vector2(0,90)),j.escena.terreno)
		for k in 115:
			await physics_frame
		comprobar(liana.scale.y == 1 and liana.is_in_group("lianas"), "Segundo golpe")
		n.reaparecer(liana.global_position + Vector2(-8,480))
		for k in 30:
			await physics_frame
		Input.action_press("saltar")
		for k in 570:
			await physics_frame
			match k:
				455: Input.action_release("saltar")
				460: Input.action_press("derecha")
				470: Input.action_press("saltar")
				475: Input.action_release("saltar")
		Input.action_release("derecha")
		comprobar(n.position.x > liana.position.x+200 and n.is_on_floor(), "Salida a la cornisa")
	for a in j.get_children():
		if a is RamaPartida and a.estado == RamaPartida.Estado.PUENTE:
			puentes -= 1
	comprobar(puentes == 0, "Puentes tras reaparecer")
	print("Errores del monte: ", errores)
	quit(errores)
