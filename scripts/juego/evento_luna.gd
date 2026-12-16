class_name EventoLuna
extends Node2D
## El urutau posado en la punta de un árbol seco, en el mismo plano que el niño: el
## árbol ya está ahí desde lejos y entra en la pantalla caminando, como todo. La luna
## sigue su paralaje de siempre, pero se acomoda (sin saltos: mientras todavía no se ve)
## para que justo cuando el niño llega a "encuentro_x" el urutau quede recortado contra
## el disco. Ahí abre el pico y canta, una sola vez en todo el juego.
## cfg: {disparo_x, encuentro_x, arbol_x, luna_dx, luna_dy, animal, arbol}

const SHADER := preload("res://shaders/silueta.gdshader")
const PARALAJE := 0.05      # el de la capa de la luna

var cfg := {}
var escena: Escena
var animado: Animado
var _c_encuentro := 0.0     # centro de la cámara en el encuentro
var _luna := Vector2.ZERO   # dónde queda la luna en pantalla (desde el centro) en el encuentro
var _hecho := false
var _canto := -1.0
const DURA_CANTO := 20.0   # lo que dura el canto entero
const NOTA := 3.2          # cada cuánto vuelve a abrir el pico
static var ya_paso := false


func nino_x() -> float:
	var n: Node2D = get_tree().get_first_node_in_group("nino")
	return n.global_position.x if n else -INF


func iniciar(datos: Dictionary, esc: Escena) -> void:
	cfg = datos
	escena = esc
	z_index = 2
	_c_encuentro = float(cfg["encuentro_x"]) + Camara.ADELANTE
	var cam := esc.get_viewport().get_camera_2d()
	if cam:   # cerca del final la cámara ya no avanza: el encuentro tiene que pasar antes
		var medio := esc.get_viewport().get_visible_rect().size.x / 2.0 / cam.zoom.x
		_c_encuentro = minf(_c_encuentro, cam.limit_right - medio - 40.0)
	_luna = Vector2(float(cfg.get("luna_dx", 300)), float(cfg.get("luna_dy", -330)))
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
	arbol.material = m
	add_child(arbol)
	animado = Animado.new()
	animado.cargar("res://animales/" + String(cfg.get("animal", "urutau")), Color.BLACK, float(cfg.get("tam", 1.2)))
	add_child(animado)
	animado.poner(String(cfg.get("quieto", "posado")))


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null or escena.luna == null:
		return
	var c := cam.get_screen_center_position()
	var vp := get_viewport()
	var r: Rect2 = vp.get_canvas_transform().affine_inverse() * vp.get_visible_rect()
	_c_encuentro = cam.limit_right - r.size.x / 2.0   # adonde llega la cámara al final (cualquier pantalla)
	_luna.x = global_position.x - _c_encuentro
	# la luna: casi quieta en la pantalla (se corre un poquito, como su capa)
	escena.luna.global_position = Vector2(c.x + _luna.x - PARALAJE * (c.x - _c_encuentro), c.y + _luna.y)
	if not _hecho and nino_x() > global_position.x - 60.0:   # el niño pasa por al lado: canta
		_hecho = true
		_canto = 0.0
		Ambiente.tocar(self, "urutau_canto", -6.0)
	if _canto >= 0.0:   # canta todo lo que dura el sonido: abre el pico en cada nota
		var antes := _canto
		_canto += get_process_delta_time()
		if _canto < DURA_CANTO and fmod(antes, NOTA) > fmod(_canto, NOTA) or antes == 0.0:
			var a := String(cfg.get("accion", "cantar"))
			animado.poner(a, -1, 0.75)
			animado.stop()
			animado.play(a)   # de nuevo desde el principio: otra nota
		if _canto >= DURA_CANTO:
			_canto = -1.0
			animado.poner(String(cfg.get("quieto", "posado")))
