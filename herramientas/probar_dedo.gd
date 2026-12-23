extends "res://herramientas/probar_mundo5b.gd"
## El dedo de verdad (toques y arrastres): correr, saltar y seguir corriendo al caer; la leña en el cerco; el Ao Ao al tocarlo.
## godot --headless --fixed-fps 60 --path . --script res://herramientas/probar_dedo.gd -- --captura=prueba --solo=salto


func _dedo(p: bool, pos: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.pressed = p
	e.position = pos
	Input.parse_input_event(e)


func _arrastra(pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.position = pos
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


## Rodeado y con la leña: el dedo que estaba quieto, si desliza, corre; no tira la leña.
func _con_lena() -> void:
	var m := await _monte(42300)
	await _corre(42570)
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
