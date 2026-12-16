class_name HojasFrente
extends Node2D
## Cada tanto cae una hoja grande y desenfocada en la capa del frente. Recurso mínimo:
## de a una, cada 4,5 a 8 segundos. Vive dentro de la capa del frente (se mueve con ella).

const SHADER := preload("res://shaders/silueta.gdshader")

var _proxima := 3.0
var _hojas: Array = []        # [sprite, velocidad, fase, caida]


func _process(delta: float) -> void:
	_proxima -= delta * (1.0 + Viento.ahora * 4.0)   # en la ráfaga caen más
	if _proxima <= 0.0:
		_proxima = randf_range(4.5, 8.0)
		_caer()
	var quedan := []
	for h in _hojas:
		var s: Sprite2D = h[0]
		var c: Dictionary = h[3]
		h[2] += delta * 3.0
		s.position += Vector2(c.vaiven * 2.0 * cos(h[2]) + Viento.ahora * 520.0, h[1]) * delta   # el viento las lleva
		s.rotation = deg_to_rad(c.giro) * sin(h[2]) + h[4] * h[2] * 0.15
		if s.position.y > 1500.0:
			s.queue_free()
		else:
			quedan.append(h)
	_hojas = quedan


func _caer() -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var h := Hojas.sacar()
	var s := Sprite2D.new()
	# ya desenfocada de antemano (vegetacion/hojas_borrosas): pegada a la cámara, nunca nítida
	s.texture = Carga.textura(String(h.ruta).replace("/hojas/", "/hojas_borrosas/"))
	s.flip_h = h.espejo
	var alto := randf_range(260.0, 420.0)
	s.scale = Vector2.ONE * alto / s.texture.get_height()
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("desenfoque", randf_range(3.0, 6.0) / s.scale.x)
	m.set_shader_parameter("color", Color(0, 0, 0, 0.92))
	s.material = m
	# en coordenadas de la capa del frente: arriba de la pantalla, en algún lugar a lo ancho
	var vista := get_viewport_rect().size
	var arriba_izq := (get_parent() as Node2D).to_local(cam.get_screen_center_position() - vista / 2.0)
	s.position = arriba_izq + Vector2(randf_range(120, vista.x - 120), -120)
	add_child(s)
	_hojas.append([s, h.caida.vel * 1.3, randf() * TAU, h.caida, 1.0 if randf() < 0.5 else -1.0])
