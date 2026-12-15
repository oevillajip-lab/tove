extends Node2D
## Escena principal: arma el tramo, el niño, la cámara, los eventos,
## el postproceso y los controles.

const TRAMO_INICIAL := "res://tramos/tramo_01"
const SHADER_POST := preload("res://shaders/postproceso.gdshader")

var tramo: Tramo
var nino: Nino
var camara: Camera2D
var capa_eventos: CanvasLayer
var post: ShaderMaterial
var objetos: Array[Objeto] = []
var eventos_pendientes: Array = []
var punto_control := Vector2(220, 860)
var _oscuridad := 0.0
var _captura := {}


func _ready() -> void:
	_acciones()
	_leer_argumentos()

	tramo = Tramo.new()
	add_child(tramo)
	tramo.cargar(TRAMO_INICIAL)

	nino = Nino.new()
	nino.z_index = 5
	var ini: Array = tramo.datos.get("inicio", [220, 860])
	punto_control = Vector2(ini[0], ini[1])
	nino.position = punto_control
	if _captura.has("x"):
		nino.position.x = float(_captura["x"])
	add_child(nino)
	nino.cayo.connect(_al_caer)

	camara = Camera2D.new()
	camara.limit_left = 0
	camara.limit_top = 0
	camara.limit_right = int(tramo.largo)
	camara.limit_bottom = 1080
	camara.position = nino.position + Vector2(0, -200)
	add_child(camara)
	camara.make_current()

	_crear_objetos()
	eventos_pendientes = tramo.datos.get("eventos", []).duplicate()

	capa_eventos = CanvasLayer.new()
	capa_eventos.layer = 1
	add_child(capa_eventos)

	var capa_post := CanvasLayer.new()
	capa_post.layer = 5
	add_child(capa_post)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post = ShaderMaterial.new()
	post.shader = SHADER_POST
	r.material = post
	capa_post.add_child(r)

	var capa_ui := CanvasLayer.new()
	capa_ui.layer = 10
	add_child(capa_ui)
	if DisplayServer.is_touchscreen_available() or _captura.has("tactil"):
		capa_ui.add_child(ControlesTactiles.new())


func _acciones() -> void:
	var mapa := {
		"izquierda": [KEY_LEFT, KEY_A],
		"derecha": [KEY_RIGHT, KEY_D],
		"saltar": [KEY_SPACE, KEY_UP, KEY_W],
		"agarrar": [KEY_E, KEY_SHIFT],
	}
	for accion in mapa:
		if not InputMap.has_action(accion):
			InputMap.add_action(accion)
		for k in mapa[accion]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(accion, ev)


func _crear_objetos() -> void:
	# esperar a que el suelo exista en el mundo físico
	await get_tree().physics_frame
	await get_tree().physics_frame
	for o in tramo.datos.get("objetos", []):
		var obj := Objeto.new()
		obj.configurar(o.get("tipo", ""))
		obj.z_index = 4
		obj.position = Vector2(float(o.get("x", 0)), _suelo_en(float(o.get("x", 0))))
		add_child(obj)
		objetos.append(obj)


## Altura del suelo en x (busca hacia abajo con un rayo).
func _suelo_en(x: float) -> float:
	var espacio := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, 0), Vector2(x, 1200))
	var hit := espacio.intersect_ray(q)
	return hit.position.y if hit else 900.0


func _process(delta: float) -> void:
	# cámara: sigue al niño y mira un poco hacia adelante
	var objetivo := nino.global_position + Vector2(nino.mirando * 220.0, -210.0)
	camara.global_position = camara.global_position.lerp(objetivo, minf(1.0, delta * 3.0))
	var cam_x := camara.get_screen_center_position().x
	tramo.actualizar_niebla(cam_x)
	post.set_shader_parameter("tono", tramo.tono_en(nino.global_position.x))
	post.set_shader_parameter("oscuridad", _oscuridad)

	_revisar_eventos()
	_revisar_puntos_control()

	if Input.is_action_just_pressed("agarrar"):
		_agarrar_o_soltar()

	if not _captura.is_empty():
		_paso_captura()


func _revisar_eventos() -> void:
	var x := nino.global_position.x
	for e in eventos_pendientes.duplicate():
		if x >= float(e.get("disparo_x", 0)):
			eventos_pendientes.erase(e)
			var ev := EventoSilueta.new()
			capa_eventos.add_child(ev)
			ev.iniciar(e, get_viewport_rect().size.x)


func _revisar_puntos_control() -> void:
	for p in tramo.datos.get("puntos_control", []):
		var v := Vector2(p[0], p[1])
		if nino.global_position.x >= v.x and v.x > punto_control.x and nino.is_on_floor():
			punto_control = v


func _agarrar_o_soltar() -> void:
	if nino.objeto_en_mano:
		var o := nino.objeto_en_mano
		nino.objeto_en_mano = null
		o.position = Vector2(nino.global_position.x + nino.mirando * 30.0, nino.global_position.y)
		return
	var mano := nino.posicion_mano()
	for o in objetos:
		if o.global_position.distance_to(nino.global_position) < 110.0 or o.global_position.distance_to(mano) < 90.0:
			nino.objeto_en_mano = o
			return


func _al_caer() -> void:
	var t := create_tween()
	t.tween_property(self, "_oscuridad", 1.0, 0.6)
	t.tween_interval(0.3)
	t.tween_callback(func():
		nino.reaparecer(punto_control)
		camara.global_position = punto_control + Vector2(0, -210))
	t.tween_property(self, "_oscuridad", 0.0, 0.8)


# ------------------------------------------------- capturas para pruebas
# Uso: godot --path . -- --captura=/tmp/foto.png --x=3000 [--correr] [--tactil]
func _leer_argumentos() -> void:
	for a in OS.get_cmdline_user_args():
		var partes := a.trim_prefix("--").split("=", true, 1)
		_captura[partes[0]] = partes[1] if partes.size() > 1 else "1"
	if not _captura.has("captura"):
		_captura.clear()


var _cuadros := 0


func _paso_captura() -> void:
	_cuadros += 1
	if _captura.has("correr"):
		Input.action_press("derecha")
	if _cuadros == int(_captura.get("cuadros", "90")):
		var img := get_viewport().get_texture().get_image()
		img.save_png(_captura["captura"])
		print("nino: ", nino.global_position, " cam: ", camara.get_screen_center_position(), " eventos: ", capa_eventos.get_children().map(func(n): return [n.position, n.modulate.a]))
		print("captura guardada: ", _captura["captura"])
		get_tree().quit()
