extends SceneTree
## Los murciélagos lo corren un tramo corto y siempre devuelven el control (B42, con el tronco detrás, y más adelante).
## godot --headless --fixed-fps 60 --path . --script res://herramientas/probar_murcielagos.gd -- --captura=prueba

func _initialize() -> void:
	call_deferred("_probar")


func _probar() -> void:
	var j := Juego.new()
	root.add_child(j)
	current_scene = j
	j._prueba.clear()
	var n: Nino = j.nino
	var mal := 0
	for i in 15: await physics_frame
	j.eventos.pendientes.clear()
	var x2: float = j.escena.inicios[1]
	for x in [38900.0, 39800.0, 41200.0, 42300.0]:
		var m := Murcielagos.new()
		j.add_child(m)
		m.iniciar({"zona": [x2 + 37000.0, x2 + 43000.0], "retroceso_x": x2 + 36750.0}, n)
		n.reaparecer(Vector2(x2 + x, j.escena.terreno.altura_en(x2 + x, -400.0) - 20.0))
		for i in 30: await physics_frame
		var desde := n.global_position.x
		m._bajar()
		var t := 0
		while t < 600 and m.estado != Murcielagos.Estado.SUBEN:
			await physics_frame
			t += 1
		var atras := desde - n.global_position.x
		var bien: bool = t < 600 and n.activo and n.guion == 0.0 and atras < 800.0
		print("ok     " if bien else "MAL    ", "desde B%d retrocede %d px y vuelve el control a los %.1f s (vivo %s)" % [int(x / 1000.0) + 1, atras, t / 60.0, n.activo])
		mal += 0 if bien else 1
		m._limpiar()
		m.queue_free()
	print("errores: ", mal)
	quit(mal)
