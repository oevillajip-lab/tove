extends "res://herramientas/probar_mundo5b.gd"
## El dedo de verdad (toques y arrastres): correr, saltar y seguir corriendo al caer; la leña en el cerco; el Ao Ao al tocarlo.
## godot --headless --fixed-fps 60 --path . --script res://herramientas/probar_dedo.gd -- --captura=prueba --solo=salto


func _dedo(p: bool, pos: Vector2, i := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.pressed = p
	e.position = root.get_final_transform() * pos      # sin ventana la pantalla es de 64 px: así son px del juego
	Input.parse_input_event(e)


func _arrastra(pos: Vector2, i := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = root.get_final_transform() * pos      # sin ventana la pantalla es de 64 px: así son px del juego
	Input.parse_input_event(e)


func _salto() -> void:
	j.eventos.pendientes = []
	x0 = j.escena.inicios[0]
	for caso in ["sin levantar el dedo", "levanta el dedo y desliza arriba", "toca en el aire y deja el dedo", "salta y desliza al costado"]:
		n.reaparecer(Vector2(x0 + 6000, 600))
		await _cuadros(90)
		_dedo(true, Vector2(500, 700))
		_arrastra(Vector2(600, 700))
		await _cuadros(70)
		match caso:
			"sin levantar el dedo":
				_arrastra(Vector2(610, 600))
			"levanta el dedo y desliza arriba":
				_dedo(false, Vector2(600, 700))
				await _cuadros(6)
				_dedo(true, Vector2(500, 700))
				await _cuadros(1)
				_arrastra(Vector2(505, 600))
			"toca en el aire y deja el dedo":
				_arrastra(Vector2(610, 600))
				await _cuadros(3)
				_dedo(false, Vector2(610, 600))
				await _cuadros(4)
				_dedo(true, Vector2(500, 700))
			_:
				_dedo(false, Vector2(600, 700))
				await _cuadros(45)
				_dedo(true, Vector2(500, 700))
				await _cuadros(1)
				_arrastra(Vector2(505, 600))
				await _cuadros(3)
				_arrastra(Vector2(640, 600))
		await _cuadros(8)
		var aire := not n.is_on_floor()
		for k in 120:
			if n.is_on_floor():
				break
			await _cuadros(1)
		await _cuadros(40)
		comprobar(aire and n.velocity.x > 180.0, "%s: al caer sigue corriendo (%d)" % [caso, n.velocity.x])
		_dedo(false, Vector2(600, 600))
		await _cuadros(30)
		comprobar(absf(n.velocity.x) < 5.0, "al levantar el dedo se para")


const RECTO := [[5, -40], [8, -90], [10, -150]]
const OTRO := Vector2(1200, 600)


## Uno avanza (cualquiera de los dos) y el otro salta, aunque salga torcido o se apoye antes: nunca frena al que avanza.
func _dos() -> void:
	j.eventos.pendientes = []
	x0 = j.escena.inicios[0]
	for caso in [["recto", RECTO, false, 0], ["inclinado adelante", [[25, -35], [60, -80], [110, -120]], false, 0],
			["arriba y después adelante", [[10, -60], [40, -80], [110, -95]], false, 0], ["acostado", [[45, -30], [80, -90], [100, -150]], false, 0],
			["inclinado atrás", [[-45, -40], [-80, -90], [-100, -150]], false, 0], ["recién vuelto a apoyar el que avanza", RECTO, true, 0],
			["apoyado 0,3 s antes", RECTO, false, 20]]:
		n.reaparecer(Vector2(x0 + 6000, 600))
		await _cuadros(50)
		await _avanza(0)
		if caso[2]:
			_dedo(false, Vector2(400, 700))
			await _cuadros(4)
			await _avanza(4)
		await _cuadros(40)
		_dedo(true, OTRO, 1)
		await _cuadros(1 + caso[3])
		for q in caso[1]:
			_arrastra(OTRO + Vector2(q[0], q[1]), 1)
			await _cuadros(1)
		_dedo(false, OTRO, 1)
		await _cuadros(6)
		var aire := not n.is_on_floor()
		await _cuadros(75)
		comprobar(aire and n.velocity.x > 180.0, "a dos manos, %s: salta y sigue corriendo (%d)" % [caso[0], n.velocity.x])
		_dedo(false, Vector2(400, 700))
		await _cuadros(20)
		comprobar(absf(n.velocity.x) < 5.0, "se para al levantar el que avanza")


func _avanza(cuadros: int) -> void:
	_dedo(true, Vector2(300, 700))
	_arrastra(Vector2(400, 700))
	await _cuadros(cuadros)


## Un dedo quieto mantiene el sigilo (aunque se corra) y el otro avanza; al soltar el del sigilo, corre.
func _sigilo() -> void:
	j.eventos.pendientes = []
	x0 = j.escena.inicios[0]
	for corre in [0, 15, 35, 60]:
		n.reaparecer(Vector2(x0 + 6000, 600))
		await _cuadros(50)
		_dedo(true, Vector2(300, 700))
		if corre == 15:
			_arrastra(Vector2(315, 700))
		await _cuadros(2 if corre == 0 else 25)       # el primero, casi a la vez que el que avanza
		_arrastra(Vector2(300 + corre, 700))
		_dedo(true, OTRO, 1)
		_arrastra(OTRO + Vector2(100, 0), 1)
		await _cuadros(50)
		var lento := n.velocity.x
		_dedo(false, Vector2(300 + corre, 700))
		await _cuadros(40)
		comprobar(lento > 40.0 and lento < 90.0 and n.velocity.x > 180.0, "sigilo corrido %d px: %d, y al soltarlo corre a %d" % [corre, lento, n.velocity.x])
		_dedo(false, OTRO, 1)
		await _cuadros(20)


## Corre con uno, salta y mantiene con el otro: se cuelga. Con cualquiera de los dos apoyado sigue colgado; sin ninguno, cae.
func _liana() -> void:
	for caso in ["queda el que avanza", "queda el que salta", "suelta sin mantener", "desliza y suelta los dos"]:
		await _evento5([], 31700)
		await _avanza(0)
		for k in 300:
			await _cuadros(1)
			if mio(n.global_position.x) > 31960.0 - 18.0:
				break
		_dedo(true, OTRO, 1)
		_arrastra(OTRO + Vector2(40, -80), 1)
		await _cuadros(2)
		if caso == "suelta sin mantener":
			_dedo(false, OTRO, 1)
		for k in 60:
			await _cuadros(1)
			if n.en_liana():
				break
		if caso == "suelta sin mantener":
			comprobar(not n.en_liana(), "si suelta el que salta, no se agarra")
			_dedo(false, Vector2(400, 700))
			await _cuadros(200)
			continue
		comprobar(n.en_liana(), "corre, salta manteniendo y se cuelga " + _donde())
		await _cuadros(20)
		if caso == "desliza y suelta los dos":
			_arrastra(OTRO + Vector2(120, -80), 1)
			for k in 200:
				await _cuadros(1)
				if n._liana.liana.vel_ang < -0.05 and n._liana.liana.angulo < -0.1:
					break
			_dedo(false, OTRO + Vector2(120, -80), 1)
			await _cuadros(4)
			_dedo(false, Vector2(400, 700))
			await _cuadros(3)
			comprobar(not n.en_liana() and n.velocity.x > 150.0 and n.velocity.y < 0.0, "deslizando y soltando los dos, salta para ese lado %s" % n.velocity.round())
			await _cuadros(200)
			continue
		var queda := 0 if caso == "queda el que avanza" else 1
		_dedo(false, OTRO, 1 - queda)
		await _cuadros(60)
		comprobar(n.en_liana(), caso + ": sigue colgado")
		_dedo(false, OTRO if queda == 1 else Vector2(400, 700), queda)
		await _cuadros(3)
		comprobar(not n.en_liana() and n.velocity.y > 0.0, "sin ningún dedo cae %s" % n.velocity.round())
		await _cuadros(200)


## Rodeado y con la leña: el dedo que estaba quieto, si desliza, corre; no tira la leña.
func _con_lena() -> void:
	var m := await _monte(44200)
	await _corre(44470)
	_dedo(true, Vector2(500, 500))
	await _cuadros(30)
	var x := n.global_position.x
	_arrastra(Vector2(700, 500))
	await _cuadros(30)
	comprobar(n.global_position.x > x + 60.0, "desliza y corre (%d px)" % (n.global_position.x - x))
	_dedo(false, Vector2(700, 500))
	await _cuadros(30)
	comprobar(n.lena.tiene and m.cerco.manda(), "no tira la leña")


## Uno parado al lado: apenas se tocan las siluetas, ataca y lo mata, por delante y por atrás.
func _toca() -> void:
	await _evento5(["ao_ao"], 9000)
	var manada := ManadaAoAo.new()
	j.add_child(manada)
	manada.iniciar(n, j.escena.terreno, [1.0])
	manada.alcanzo.connect(func(): n.morir())
	var a := manada.todos[0]
	for d in [230.0, 184.0, -184.0, -152.0]:       # del lado del hocico: lejos y tocando; del lado de la cola: igual
		n.reaparecer(Vector2(x0 + 9000, j.escena.terreno.altura_en(x0 + 9000, dy + 500) - 10.0))
		await _cuadros(30)
		a.poner_en(n.global_position.x - d)
		a.animado.mirando = 1.0
		a.visible = true
		a.gesto("quieto")
		await _cuadros(3)
		var ataca := a.ataque.falta >= 0.0
		await _cuadros(20)
		var toca: bool = d == 184.0 or d == -152.0
		comprobar(ataca == toca and n.activo != toca, "a %d px %s" % [d, "ataca y mata" if toca else "no lo toca"])
		a.visible = false
		await _cuadros(200)
