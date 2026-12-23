extends "res://herramientas/probar_mundo4.gd"
## Mundo 5, de E1 a E5: la entrada sin escenas ajenas y el árbol atado que se empuja.
## godot --headless --fixed-fps 60 --path . --script res://herramientas/probar_mundo5.gd -- --captura=prueba --solo=entrada,empujar [--fotos=/tmp/f]


func _x5() -> float:
	return j.escena.inicios[4] - x0


func _entrada() -> void:
	var borde := _x5() - 600.0              # la orilla de allá de la laguna, ya sin perseguidores
	await _poner(borde, j.escena.terreno.altura_en(x0 + borde, j.escena.alturas[4] - 5000.0) - 20.0)
	Input.action_press("derecha")
	var cortes := 0
	for k in 900:                      # hasta el borde del pozo de E3
		await _cuadros(1)
		if mio(n.global_position.x) - _x5() > 2150.0:
			break
		if n.congelado or is_instance_valid(j.camara._quien):
			cortes += 1
	Input.action_release("derecha")
	comprobar(cortes == 0 and n.activo and mio(n.global_position.x) - _x5() > 2100.0, "entra al mundo 5 y sigue hasta E3, sin corte de cámara ni de control (x %d, cortes %d, vivo %s)" % [mio(n.global_position.x) - _x5(), cortes, n.activo])


func _empujar() -> void:
	var y5: float = j.escena.alturas[4]
	var t: TroncoAtado
	for c in j.get_children():
		if c is TroncoAtado and c.global_position.x > x0 + _x5():
			t = c
	await _poner(_x5() + 3850, y5 - 4400)
	await _foto("1_atado")
	for k in 3:
		n.reaparecer(Vector2(t.cara_empuje().x - 80.0, t.cara_empuje().y - 10.0))
		await _cuadros(20)
		for i in 2:                    # doble toque: se pone en posición
			_toque(DEDO, true)
			await _cuadros(3)
			_toque(DEDO, false)
			await _cuadros(4)
		await _deslizar(Vector2(120, 0))
		await _cuadros(300 if k == 0 else 220)
		if k == 1:
			await _foto("2_empuja")
		comprobar(t._rotas() == k + 1, "empujón %d: corta una sola liana (%d)" % [k + 1, t._rotas()])
		await _soltar_dedo()
		await _cuadros(80)
	await _cuadros(140)
	comprobar(t.estado == RamaPartida.Estado.PUENTE and n.activo and not n.congelado, "cae de puente")
	await _foto("3_puente")
	await _deslizar(Vector2(120, 0))
	await _cuadros(150)
	await _soltar_dedo()
	comprobar(n.activo and mio(n.global_position.x) - _x5() > 4650.0, "cruza por el puente (x %d)" % (mio(n.global_position.x) - _x5()))
	Input.action_press("izquierda")
	await _cuadros(200)
	Input.action_release("izquierda")
	comprobar(n.activo and mio(n.global_position.x) - _x5() < 4100.0, "y puede volver")


func _cruce() -> void:                    # E21 a E24: Mbói Tu'ĩ lo cruza sobre el lomo
	_mas_alla = _x5()
	_con(["mboi_tui"])
	var x := _x5() + 20600.0
	await _poner(x, j.escena.terreno.altura_en(x0 + x, j.escena.alturas[4] - 5200.0) - 20.0)
	Input.action_press("derecha")
	var t := 0
	while t < 200 and not n.congelado:
		await _cuadros(1)
		t += 1
	Input.action_release("derecha")
	comprobar(n.congelado, "empieza el encuentro (x %d, y %d)" % [mio(n.global_position.x) - _x5(), n.global_position.y - j.escena.alturas[4]])
	t = 0
	while t < 3600 and n.congelado:
		await _cuadros(1)
		t += 1
	await _cuadros(30)
	comprobar(n.activo and not n.congelado and n.is_on_floor() and mio(n.global_position.x) - _x5() > 23000.0, "lo deja del otro lado a los %.1f s (x %d)" % [t / 60.0, mio(n.global_position.x) - _x5()])
