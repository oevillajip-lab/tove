class_name EventoLuna
extends Node2D
## El urutau posado en la punta de un árbol seco, en PRIMER PLANO (más grande, desenfocado,
## pasa más rápido que el camino), entero en pantalla: el
## árbol ya está ahí desde lejos y entra en la pantalla caminando, como todo. La luna
## sigue su paralaje de siempre, pero se acomoda (sin saltos: mientras todavía no se ve)
## para que justo cuando el niño llega a "encuentro_x" el urutau quede recortado contra
## el disco. Ahí abre el pico y canta, una sola vez en todo el juego.
## cfg: {disparo_x, encuentro_x, arbol_x, luna_dx, luna_dy, animal, arbol}

const SHADER := preload("res://shaders/silueta.gdshader")
const PARALAJE := 0.05      # el de la capa de la luna
const FRENTE := 0.45        # cuánto más rápido que el camino pasa (está cerca de la cámara)
const GRANDE := 1.5         # más grande: está más cerca (entero en pantalla)
const DESENFOQUE := 3.0     # desenfocado, como lo de primer plano
const BAJA := 270.0         # px que baja respecto de la luna para que se vea entero

var _vista: Node2D

var cfg := {}
var escena: Escena
var animado: Animado
var _c_encuentro := 0.0     # centro de la cámara en el encuentro
var _luna := Vector2.ZERO   # dónde queda la luna en pantalla (desde el centro) en el encuentro
var _hecho := false
var _canto := -1.0
const REARME := 1500.0     # alejarse tanto hace que al volver cante de nuevo
var _dura := 5.5           # lo que dura el canto (el sonido)
static var ya_paso := false


func nino_x() -> float:
	var n: Node2D = get_tree().get_first_node_in_group("nino")
	return n.global_position.x if n else -INF


func iniciar(datos: Dictionary, esc: Escena) -> void:
	cfg = datos
	escena = esc
	z_as_relative = false
	z_index = 30                 # en primer plano: delante del camino, del niño y del pasto
	_vista = Node2D.new()        # árbol y urutau: se mueven como la capa del frente (más rápido)
	_vista.scale = Vector2.ONE * GRANDE
	_vista.position.y = BAJA        # más abajo que la luna: el urutau entero en pantalla
	add_child(_vista)
	_c_encuentro = float(cfg["encuentro_x"]) + Camara.ADELANTE
	var cam := esc.get_viewport().get_camera_2d()
	if cam:   # cerca del final la cámara ya no avanza: el encuentro tiene que pasar antes
		var medio := esc.get_viewport().get_visible_rect().size.x / 2.0 / cam.zoom.x
		_c_encuentro = minf(_c_encuentro, cam.limit_right - medio - 40.0)
	_luna = Vector2(float(cfg.get("luna_dx", 300)), float(cfg.get("luna_dy", -330)) - Camara.SUBIDA * 0.8)
	var x := float(cfg.get("arbol_x", _c_encuentro + _luna.x))
	_luna.x = x - _c_encuentro                           # la luna, justo encima del árbol en ese momento
	var suelo := esc.terreno.altura_en(x)
	var cam_y := suelo - (Camara.ALTURA_SUELO - 0.5) * 1080.0
	var arriba := cam_y + _luna.y - 10.0                 # los pies del urutau: el cuerpo tapa el disco
	global_position = Vector2(x, arriba)
	var ruta := String(cfg.get("arbol", "res://vegetacion/frente/arbol_seco.png"))
	var tex: Texture2D = Carga.textura(ruta)
	var punta: Array = Carga.json(ruta.get_basename() + ".json").get("punta", [0, 0])
	var arbol := Sprite2D.new()
	arbol.texture = tex
	arbol.centered = false
	var k := (suelo + 40.0 - arriba) / (tex.get_height() - float(punta[1]))   # de la punta hasta enterrado
	arbol.scale = Vector2.ONE * k
	arbol.offset = -Vector2(punta[0], punta[1])
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("arbol", true)
	m.set_shader_parameter("desenfoque", DESENFOQUE / k)
	arbol.material = m
	_vista.add_child(arbol)
	animado = Animado.new()
	animado.cargar("res://animales/" + String(cfg.get("animal", "urutau")), Color.BLACK, float(cfg.get("tam", 1.2)))
	_vista.add_child(animado)
	(animado.material as ShaderMaterial).set_shader_parameter("desenfoque", DESENFOQUE)
	animado.poner(String(cfg.get("quieto", "posado")))


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null or escena.luna == null:
		return
	var c := cam.get_screen_center_position()
	_vista.position.x = -FRENTE * (c.x - _c_encuentro)   # primer plano: pasa más rápido que el camino
	_luna.x = global_position.x - _c_encuentro   # (los mundos van de corrido: el encuentro es encuentro_x, no el final)
	# la luna: casi quieta en la pantalla (se corre un poquito, como su capa)
	escena.luna.global_position = Vector2(c.x + _luna.x - PARALAJE * (c.x - _c_encuentro), c.y + _luna.y)
	var nx := nino_x()
	if _hecho and _canto < 0.0 and nx < global_position.x - REARME:   # se alejó mucho: al volver, canta otra vez
		_hecho = false
	if not _hecho and nx > global_position.x - 60.0:   # el niño pasa por al lado: canta (una vez)
		_hecho = true
		_canto = 0.0
		var p := Ambiente.tocar(self, "urutau_canto", 4.0)   # en primer plano: fuerte, encima
		_dura = p.stream.get_length() if p and p.stream else 5.5
	if _canto >= 0.0:   # abre el pico, lo deja abierto todo el canto y recién al final lo cierra
		_canto += get_process_delta_time()
		var a := String(cfg.get("accion", "cantar"))
		var abierto := 4   # el cuadro con el pico más abierto
		var cuadro := mini(abierto, int(_canto * 10.0))
		var cierra := _dura - 0.35
		if _canto > cierra:
			cuadro = abierto + 1 + int((_canto - cierra) * 10.0)
		if cuadro >= animado.cantidad(a):
			_canto = -1.0
			animado.poner(String(cfg.get("quieto", "posado")))
		else:
			animado.poner(a, cuadro)
