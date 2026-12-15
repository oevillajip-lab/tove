class_name EventoSilueta
extends Node2D
## Una silueta que aparece en primer plano cuando el niño pasa por un punto.
## Modos: "aparecer" (se ve unos segundos y se va) y "cruzar" (atraviesa la pantalla).
## Datos en tramo.json -> "eventos". El dibujo es siluetas/<silueta>.svg.

var cfg := {}
var _sprite: Sprite2D
var _t := 0.0
var _dur := 5.0
var _ancho_vista := 1920.0


func iniciar(datos: Dictionary, ancho_vista: float) -> void:
	cfg = datos
	_ancho_vista = ancho_vista
	_dur = float(cfg.get("duracion", 5.0))
	var escala := float(cfg.get("escala", 1.0))
	_sprite = Sprite2D.new()
	_sprite.texture = Svg.textura("res://siluetas/%s.svg" % cfg.get("silueta", ""), escala)
	_sprite.flip_h = bool(cfg.get("espejo", false))
	add_child(_sprite)
	var pos: Array = cfg.get("pos", [960, 540])
	position = Vector2(float(pos[0]) / 1920.0 * ancho_vista, float(pos[1]))
	modulate.a = 0.0
	var sonido := "res://sonidos/%s" % cfg.get("sonido", "")
	if cfg.has("sonido") and FileAccess.file_exists(sonido):
		var a := AudioStreamPlayer.new()
		a.stream = AudioStreamOggVorbis.load_from_file(sonido)
		add_child(a)
		a.play()


func _process(delta: float) -> void:
	_t += delta
	var k := _t / _dur
	if k >= 1.0:
		queue_free()
		return
	match cfg.get("modo", "aparecer"):
		"cruzar":
			var dir := float(cfg.get("direccion", 1))
			var margen := 400.0
			var x0 := -margen if dir > 0 else _ancho_vista + margen
			var x1 := _ancho_vista + margen if dir > 0 else -margen
			position.x = lerpf(x0, x1, k)
			modulate.a = 1.0
			if cfg.get("silueta", "") == "serpiente":
				_sprite.position.y = sin(_t * 5.0) * 6.0
				_sprite.rotation = sin(_t * 3.0) * 0.05
			else:
				_sprite.position.y = absf(sin(_t * 3.2)) * -6.0
		_:
			modulate.a = smoothstep(0.0, 0.2, k) * (1.0 - smoothstep(0.75, 1.0, k))
			_sprite.rotation = sin(_t * 1.3) * 0.02
