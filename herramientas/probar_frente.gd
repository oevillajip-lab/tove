extends SceneTree
## Lo gigante de adelante: ningún árbol, tronco ni liana desenfocados sobre una zona clave (ZonasClave), y los animales
## solo cruzan con todo lo visible parejo, asomando el lomo.
##   godot --headless --fixed-fps 60 --path . --script res://herramientas/probar_frente.gd [-- --solo=tapir --ancho=3060 --fotos=/tmp/f]

var j: Juego
var errores := 0
var fotos := ""
var solo := ""


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fotos="):
			fotos = a.trim_prefix("--fotos=")
		if a.begins_with("--solo="):
			solo = a.trim_prefix("--solo=")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ancho="):            # el de la pantalla, con 1080 de alto (teléfono: 2340 o 3060)
			root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
			root.content_scale_size = Vector2i(int(a.trim_prefix("--ancho=")), 1080)
	j = load("res://main.tscn").instantiate()
	root.add_child(j)
	_probar()


func comprobar(bien: bool, que: String) -> void:
	print("ok     " if bien else "FALLA  ", que)
	errores += 0 if bien else 1


func _cuadros(k: int) -> void:
	for i in k:
		await physics_frame


func _foto(nombre: String) -> void:
	if fotos != "":
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await process_frame
		root.get_texture().get_image().save_png("%s_%s.png" % [fotos, nombre])
		RenderingServer.render_loop_enabled = false


func _poner(x: float) -> void:
	var y := j.escena.terreno.altura_en(x, -3000.0)
	j.nino.reaparecer(Vector2(x, y - 20.0))
	j.nino.velocity = Vector2.ZERO
	j.nino.congelado = false
	j.nino.guion = 0.0
	await _cuadros(70)


func _probar() -> void:
	RenderingServer.render_loop_enabled = fotos == ""
	await _cuadros(20)
	j.eventos.process_mode = Node.PROCESS_MODE_DISABLED        # sin escenas que corten el control
	for h in j.escena.get_children():
		if h is Apertura:
			h.queue_free()
	var arboles: Array = j.escena.datos["arboles"]
	for g: Sprite2D in get_nodes_in_group("gigantes_frente"):
		var x: float = g.get_parent()._al_camino(g.position.x)
		for a in arboles:
			if absf(x - float(a["x"])) < 500.0:
				comprobar(absf(x - float(a["x"])) * 1.65 > 400.0, "%s en %d no tapa el árbol de %d" % [g.texture.resource_path.get_file(), x, a["x"]])
	var cruces := j.escena.get_children().filter(func(h): return h is CruceFrente)
	var medio := root.get_visible_rect().size.x * 0.5
	for c: CruceFrente in cruces:
		var x := float(c._cfg["x"])
		var nombre := str(c._cfg["animal"])
		if solo != "" and nombre != solo:
			continue
		await _poner(x - 450.0)
		var mal := 0
		var salio := false
		Input.action_press("derecha")
		var fotos_hechas := 0
		for i in (2000 if fotos != "" else 900):
			if j.nino.global_position.x < x - 2500.0:
				await _poner(x - 450.0)              # algo del mundo lo mató por el camino
			j.nino.congelado = false                 # el Pombero, si pasa cerca, le corta el control
			j.nino.guion = 0.0
			await _cuadros(1)
			if not is_instance_valid(c):
				break
			if c.cruzando():
				salio = true
				if fotos != "":                          # para las fotos, el niño se queda quieto mirándolo pasar
					Input.action_release("derecha")
				if absf(c._animal.position.x - j.camara.get_screen_center_position().x) < medio * 0.8 and i % 150 == 0 and fotos_hechas < 3:
					fotos_hechas += 1
					await _foto("%s_%d" % [nombre, fotos_hechas])
				if not is_instance_valid(c):
					break
				var cx := j.camara.get_screen_center_position().x
				if c._asoma > 0.0 and absf(c._animal.position.x - cx) < medio and not j.escena.zonas.parejo(cx - medio, cx + medio, j.nino.global_position.y - 420.0):
					mal += 1
		Input.action_release("derecha")
		if medio < 1200.0 or salio:              # en una pantalla más ancha puede no entrar todo parejo: ahí no pasa
			comprobar(salio, "%s cruza en su tramo parejo (x %d, el niño llegó a %d)" % [nombre, x, j.nino.global_position.x])
		comprobar(mal == 0, "%s nunca se ve con un pozo en pantalla (%d cuadros)" % [nombre, mal])
	print("ancho ", medio * 2.0, " errores: ", errores)
	quit(1 if errores else 0)
