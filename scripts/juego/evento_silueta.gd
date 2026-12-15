class_name EventoSilueta
extends Node2D
## Silueta que aparece en la pantalla unos segundos (urutau, mitos, personas).
## Va en una capa de pantalla, delante del camino. Modos: "aparecer" o "cruzar".

const SHADER := preload("res://shaders/silueta.gdshader")

var cfg := {}
var _sprite: Sprite2D
var _t := 0.0
var _dur := 5.0
var _ancho := 1920.0


func iniciar(datos: Dictionary, ancho_vista: float) -> void:
	cfg = datos
	_ancho = ancho_vista
	_dur = float(cfg.get("duracion", 5.0))
	_sprite = Sprite2D.new()
	_sprite.texture = Carga.textura(cfg.get("ruta", ""))
	_sprite.scale = Vector2.ONE * float(cfg.get("escala", 1.0))
	_sprite.flip_h = bool(cfg.get("espejo", false))
	var m := ShaderMaterial.new()
	m.shader = SHADER
	_sprite.material = m
	add_child(_sprite)
	var pos: Array = cfg.get("pos", [960, 540])
	position = Vector2(float(pos[0]) / 1920.0 * ancho_vista, float(pos[1]))
	modulate.a = 0.0


func _process(delta: float) -> void:
	_t += delta
	var k := _t / _dur
	if k >= 1.0:
		queue_free()
		return
	if cfg.get("modo", "aparecer") == "cruzar":
		var dir := float(cfg.get("direccion", 1))
		position.x = lerpf(-400.0 if dir > 0 else _ancho + 400.0, _ancho + 400.0 if dir > 0 else -400.0, k)
		modulate.a = 1.0
	else:
		modulate.a = smoothstep(0.0, 0.2, k) * (1.0 - smoothstep(0.75, 1.0, k))
		_sprite.rotation = sin(_t * 1.3) * 0.02
