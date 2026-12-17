extends SceneTree
## Genera la lámina de referencia con el shader real y comprueba que las
## copas individuales usadas en Monte no estén cortadas en su textura.
## Ejecutar con pantalla: godot --script herramientas/revisar_arboles.gd -- /tmp/arboles.png

const MODELOS := [1, 6, 4, 5]
const LADO := 680


func _initialize() -> void:
	call_deferred("_revisar")


func _revisar() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		push_error("Indicá el PNG de salida después de --")
		quit(1)
		return
	var capas: Array = Carga.json("res://escenas/mundo_01/escena.json")["capas"]
	var monte: Dictionary = capas.filter(func(c): return c.tipo == "monte")[0]
	var ids := MODELOS.duplicate()
	for pieza in monte.arboles:
		if not ids.has(int(pieza[0])):
			ids.append(int(pieza[0]))
	var vista := SubViewport.new()
	vista.size = Vector2i(LADO * 2, LADO * 2)
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vista)
	var fondo := ColorRect.new()
	fondo.size = vista.size
	fondo.color = Color("f5eedc")
	vista.add_child(fondo)
	var fallo := false
	for i in ids.size():
		var ruta := "%s/arbol_%02d.png" % [monte.carpeta, ids[i]]
		var tex := Carga.textura(ruta)
		if not tex or _toca_borde(tex.get_image()):
			push_error("Revisar margen de " + ruta)
			fallo = true
			continue
		if i >= MODELOS.size():
			continue
		var tam := tex.get_size()
		var alto := LADO * 0.82 * tam.y / maxf(tam.x, tam.y)
		var s := Silueta.crear(ruta, alto)
		s.centered = true
		s.position = Vector2(i % 2 + 0.5, floori(i / 2.0) + 0.5) * LADO
		s.material.set_shader_parameter("arbol", true)
		s.material.set_shader_parameter("sellar_tronco", true)
		vista.add_child(s)
	await RenderingServer.frame_post_draw
	var captura := vista.get_texture().get_image()
	if captura.save_png(args[0]) != OK:
		fallo = true
	quit(1 if fallo else 0)


func _toca_borde(img: Image) -> bool:
	var w := img.get_width()
	var h := img.get_height()
	for x in w:
		if maxf(img.get_pixel(x, 0).a, img.get_pixel(x, h - 1).a) >= 0.40:
			return true
	for y in h:
		if maxf(img.get_pixel(0, y).a, img.get_pixel(w - 1, y).a) >= 0.40:
			return true
	return false
