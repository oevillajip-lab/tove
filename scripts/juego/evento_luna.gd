class_name EventoLuna
extends Node2D
## Algo posado en la punta de un árbol seco de la capa del frente, que queda
## recortado contra la luna justo cuando el niño pasa por "encuentro_x".
## Ahí hace su animación una sola vez (el urutau canta) y se queda quieto.
## Se mueve como la capa del frente: rápido respecto de la luna, que casi no se mueve.

const SHADER := preload("res://shaders/silueta.gdshader")

var cfg := {}
var escena: Escena
var animado: Animado
var _paralaje := 1.35     # frente (1.4) menos luna (0.05)
var _encuentro := 0.0
var _hecho := false
static var ya_paso := false   # el urutau canta una sola vez en todo el juego


func iniciar(datos: Dictionary, esc: Escena) -> void:
	cfg = datos
	escena = esc
	z_index = 20
	_encuentro = float(cfg.get("encuentro_x", 0)) + Camara.ADELANTE
	_paralaje = float(esc.datos.get("frente", {}).get("paralaje", 1.4)) - 0.05
	var arbol := Sprite2D.new()
	arbol.texture = Carga.textura(cfg.get("arbol", "res://vegetacion/frente/arbol_seco.png"))
	var punta: Array = Carga.json(String(cfg.get("arbol", "res://vegetacion/frente/arbol_seco.png")).get_basename() + ".json").get("punta", [0, 0])
	arbol.centered = false
	arbol.offset = -Vector2(punta[0], punta[1])
	arbol.material = _silueta(float(cfg.get("desenfoque", 5.0)))   # del frente: desenfocado, no es un obstáculo
	add_child(arbol)
	animado = Animado.new()
	animado.cargar("res://animales/" + String(cfg.get("animal", "urutau")), Color.BLACK, 3.5)
	add_child(animado)
	animado.poner(String(cfg.get("quieto", "posado")))
	_hecho = ya_paso


func _silueta(desenfoque: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("desenfoque", desenfoque)
	return m


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null or escena.luna == null:
		return
	var c := cam.get_screen_center_position().x
	var luna := escena.luna.global_position
	global_position = Vector2(luna.x + (_encuentro - c) * _paralaje, luna.y + float(cfg.get("bajo_luna", 60)))
	# canta cuando se acerca a la luna (antes de tapar el disco), así se ve entero
	if not _hecho and global_position.x - luna.x < float(cfg.get("canta_antes", 260)):
		_hecho = true
		ya_paso = true
		animado.poner(String(cfg.get("accion", "cantar")), -1, 0.75)
		Ambiente.tocar(self, "urutau_canto", -6.0)
	if c - _encuentro > 3000.0:
		queue_free()
