extends Node2D
## Escena principal: arma el mundo, el niño, la cámara, los eventos,
## el postproceso y los controles. Cada parte vive en su propio script.

const ESCENA_INICIAL := "res://escenas/mundo_01/escena.json"
const SHADER_POST := preload("res://shaders/postproceso.gdshader")

var escena: Escena
var nino: Nino
var camara: Camara
var eventos: Eventos
var post: ShaderMaterial
var objetos: Array[Objeto] = []
var punto_control := Vector2.ZERO
var _oscuridad := 0.0
var _prueba := {}


func _ready() -> void:
	_acciones()
	_prueba = Prueba.leer_argumentos()
	escena = Escena.new()
	add_child(escena)
	escena.cargar(ESCENA_INICIAL)

	var ini: Array = escena.datos.get("inicio", [220, 880])
	punto_control = Vector2(ini[0], ini[1])
	nino = Nino.new()
	nino.z_index = 5
	nino.position = Vector2(float(_prueba.get("x", ini[0])), float(ini[1]) - 40.0)
	add_child(nino)
	nino.murio.connect(_al_morir)

	camara = Camara.new()
	add_child(camara)
	camara.seguir(nino, escena.largo)

	var capa_eventos := _capa(1)
	eventos = Eventos.new()
	add_child(eventos)
	eventos.iniciar(escena.datos.get("eventos", []), self, capa_eventos)

	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post = ShaderMaterial.new()
	post.shader = SHADER_POST
	r.material = post
	_capa(5).add_child(r)
	if DisplayServer.is_touchscreen_available() or _prueba.has("tactil"):
		_capa(10).add_child(ControlesTactiles.new())
	_despues_de_la_fisica()


func _capa(n: int) -> CanvasLayer:
	var c := CanvasLayer.new()
	c.layer = n
	add_child(c)
	return c


## Lo que necesita el suelo ya armado (decorado, objetos, ubicar al niño).
func _despues_de_la_fisica() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	escena.decorar()
	for o in escena.datos.get("objetos", []):
		var obj := Objeto.new()
		obj.configurar(o.get("tipo", ""))
		obj.z_index = 6
		var x := float(o.get("x", 0))
		obj.position = Vector2(x, escena.terreno.altura_en(x))
		add_child(obj)
		objetos.append(obj)


func _acciones() -> void:
	var mapa := {
		"izquierda": [KEY_LEFT, KEY_A], "derecha": [KEY_RIGHT, KEY_D],
		"saltar": [KEY_SPACE, KEY_UP, KEY_W], "agarrar": [KEY_E, KEY_SHIFT],
	}
	for accion in mapa:
		if not InputMap.has_action(accion):
			InputMap.add_action(accion)
		for k in mapa[accion]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(accion, ev)


func _process(_delta: float) -> void:
	var x := nino.global_position.x
	nino.en_sigilo = escena.en_sigilo(x)
	escena.actualizar(x, camara.get_screen_center_position().x)
	eventos.revisar(x, nino, escena.terreno)
	post.set_shader_parameter("oscuridad", _oscuridad)
	_puntos_de_control()
	if Input.is_action_just_pressed("agarrar"):
		_agarrar_o_soltar()
	if not _prueba.is_empty():
		Prueba.paso(self, _prueba)


func _puntos_de_control() -> void:
	for p in escena.datos.get("puntos_control", []):
		var v := Vector2(p[0], p[1])
		if nino.global_position.x >= v.x and v.x > punto_control.x and nino.is_on_floor():
			punto_control = v


func _agarrar_o_soltar() -> void:
	if nino.objeto_en_mano:
		var o := nino.objeto_en_mano
		nino.objeto_en_mano = null
		o.global_position = nino.global_position + Vector2(nino.mirando * 30.0, 0)
		return
	for o in objetos:
		if o.global_position.distance_to(nino.global_position) < 110.0:
			nino.objeto_en_mano = o
			return


func _al_morir() -> void:
	var t := create_tween()
	t.tween_property(self, "_oscuridad", 1.0, 0.6)
	t.tween_interval(0.3)
	t.tween_callback(func():
		nino.reaparecer(punto_control + Vector2(0, -40))
		camara.global_position = punto_control)
	t.tween_property(self, "_oscuridad", 0.0, 0.8)
