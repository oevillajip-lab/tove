extends "res://herramientas/probar_mundo4.gd"
## El agua en todos los mundos: de una orilla al ras no se sujeta (se cae al agua), salpica al entrar.
## godot --headless --fixed-fps 60 --path . --script res://herramientas/probar_agua.gd -- --captura=prueba --solo=orillas,deslizada


## En cada agua honda, desde el aire y con el dedo apoyado contra cada orilla: nunca queda colgado.
func _orillas() -> void:
	for agua in j.escena.aguas:
		for lado in [-1.0, 1.0]:
			n.reaparecer(Vector2(agua.x0 + 60.0 if lado < 0.0 else agua.x1 - 60.0, agua.superficie - 30.0))
			var tecla := "izquierda" if lado < 0.0 else "derecha"
			Input.action_press(tecla)
			await _deslizar(Vector2(lado * 120.0, 0))
			var colgo := false
			var mojo := false
			var rama := false                 # se agarró de una rama de árbol que cuelga sobre el agua
			for k in 70:
				await _cuadros(1)
				colgo = colgo or n._trepar.colgado()
				mojo = mojo or n.en_agua
				rama = rama or n._ramas.colgado()
			await _soltar_dedo()
			Input.action_release(tecla)
			comprobar(not colgo and (mojo or n.is_on_floor() or n.trepando or rama), "agua en x %d, orilla %s: cae al agua o pisa la orilla (%s)" % [agua.x0, tecla, "se colgó" if colgo else "no se cuelga, x %d y %d, %s" % [n.global_position.x - agua.x0, n.global_position.y - agua.superficie, n.animado.animation]])
			for k in 240:
				await _cuadros(1)
				if n.activo and not j._volviendo and k > 20:
					break


func _deslizada() -> void:
	var dx: float = j.escena.inicios[2]
	await _poner(dx - x0 + 7170.0, 400.0)
	var ruido := 0.0
	Input.action_press("derecha")
	for k in 110:
		await _cuadros(1)
		ruido = maxf(ruido, n.ruido_extra)
	Input.action_release("derecha")
	comprobar(n.activo and ruido > 2.5, "mundo 3: deslizándose al charco hace chapuzón (%.1f) %s" % [ruido, _donde()])
