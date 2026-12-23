extends SceneTree
## El comienzo: la escena termina sola, devuelve el control y no se repite al morir.
## godot --headless --fixed-fps 60 --path . --script res://herramientas/probar_apertura.gd -- --captura=prueba

func _initialize() -> void:
	call_deferred("_correr")


func _ver(bien: bool, que: String) -> int:
	print("ok     " if bien else "MAL    ", que)
	return 0 if bien else 1


func _correr() -> void:
	var j := Juego.new()
	root.add_child(j)
	current_scene = j
	j._prueba.clear()
	var n: Nino = j.nino
	var mal := 0
	var alto := INF
	var cuadros := 0
	while cuadros < 1300 and not (j.apertura and j.apertura._fase == "fin"):
		await physics_frame
		alto = minf(alto, n.global_position.y)
		cuadros += 1
	mal += _ver(cuadros < 1300, "la escena termina sola (%.1f s)" % (cuadros / 60.0))
	mal += _ver(n.global_position.y - alto > 600.0 and n.global_position.y - alto < 950.0, "cae de alto, no mortal (%d px)" % (n.global_position.y - alto))
	mal += _ver(n.activo and not n.trepando and n.guion == 0.0, "vuelve el control")
	var x := n.global_position.x
	Input.action_press("derecha")
	for i in 60: await physics_frame
	Input.action_release("derecha")
	mal += _ver(n.global_position.x > x + 200.0, "corre para adelante")
	Input.action_press("izquierda")
	for i in 400: await physics_frame
	Input.action_release("izquierda")
	mal += _ver(n.global_position.x > -80.0 and n.global_position.y < 900.0, "el pie del peñasco lo frena (x %d)" % n.global_position.x)
	n.morir()
	for i in 200: await physics_frame
	mal += _ver(n.activo and n.global_position.x > 0.0 and n.global_position.y > 700.0, "al morir vuelve al punto de control (%d, %d)" % [n.global_position.x, n.global_position.y])
	print("errores: ", mal)
	quit(mal)
