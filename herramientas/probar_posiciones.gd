extends SceneTree
## godot --headless --path . --script res://herramientas/probar_posiciones.gd
## Ensaya guardar y recargar copias. Nunca escribe sobre las escenas de trabajo.

const GRUPOS := ["Arboles", "Plantas", "Lianas", "ArbolesAltos"]
var copias: Array[PackedScene] = []
var previstas := {}
var fallos := 0


func _initialize() -> void:
	call_deferred("_probar")


func _probar() -> void:
	for grupo in GRUPOS:
		previstas[grupo] = []
	for i in Juego.MUNDOS.size():
		if not _guardar_copia(i):
			push_error("No se pudo guardar y abrir el mundo %d" % (i + 1))
			quit(1)
			return

	var escena := Escena.new()
	root.add_child(escena)
	escena.cargar(Juego.MUNDOS)
	await physics_frame
	await physics_frame
	escena.decorar()
	_comparar(escena, "Arboles", func(n): return n is Arbol)
	_comparar(escena, "Plantas", func(n): return n is Sprite2D)
	_comparar(escena, "Lianas", func(n): return n is Liana)
	_comparar(escena, "ArbolesAltos", func(n): return n is ArbolAlto)
	print("Diferencias de posición o tamaño: ", fallos)
	quit(1 if fallos else 0)


func _guardar_copia(i: int) -> bool:
	var ruta := String(Juego.MUNDOS[i]).get_base_dir().path_join("mundo.tscn")
	var mundo: Node = load(ruta).instantiate()
	for grupo in GRUPOS:
		var padre := mundo.get_node_or_null(grupo) as Node2D
		if padre == null:
			continue
		padre.position += Vector2(-12, 7)
		for pieza in padre.get_children():
			if not pieza.has_method("datos"):
				continue
			if pieza.has_method("_preparar"):      # el tamaño que se ve en el editor
				pieza._preparar()
			pieza.position += Vector2(37.5, -121.25)
			var tam := Vector2.ZERO
			if pieza is Sprite2D:
				tam = pieza.texture.get_size() * pieza.scale.abs()
			previstas[grupo].append([i, pieza.name, pieza.position + padre.position, tam])

	var pack := PackedScene.new()
	var err := pack.pack(mundo)
	mundo.free()
	var tmp := "user://ensayo_posiciones_%d_%d.tscn" % [OS.get_process_id(), i]
	if err != OK or ResourceSaver.save(pack, tmp) != OK:
		return false
	var copia := ResourceLoader.load(tmp, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
	if copia == null:
		return false
	# Recorrido usará la copia solo en la memoria del proceso de prueba.
	copia.take_over_path(ruta)
	copias.append(copia)
	return true


func _comparar(escena: Escena, grupo: String, filtro: Callable) -> void:
	var reales := escena.get_children().filter(filtro)
	var piezas: Array = previstas[grupo]
	print(grupo, ": ", reales.size(), " de ", piezas.size())
	fallos += absi(reales.size() - piezas.size())
	for i in mini(reales.size(), piezas.size()):
		var base: Array = piezas[i]
		var nodo: Node2D = reales[i]
		var destino: Vector2 = base[2] + Vector2(escena.inicios[base[0]], escena.alturas[base[0]])
		var dibujo := nodo.get_child(0) as Sprite2D if nodo is Arbol else nodo as Sprite2D
		var tam := dibujo.texture.get_size() * dibujo.scale.abs() if dibujo else Vector2.ZERO
		if nodo.position.distance_to(destino) > 0.01 or tam.distance_to(base[3]) > 0.01:
			push_error("Mundo %d, %s/%s. Esperaba %s, salió %s" % [
				base[0] + 1, grupo, base[1], destino, nodo.position])
			fallos += 1
