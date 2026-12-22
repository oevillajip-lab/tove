class_name PolvoLuna
extends CPUParticles2D
## Los polvitos blancos del Jasy Jateré: salen de él, flotan y caen despacio sobre el niño, o
## quedan saliendo del niño mientras dura el brillo (estela).


static func echar(padre: Node, desde: Vector2, hasta: Vector2) -> PolvoLuna:
	var p := PolvoLuna.new()
	p._base(70, 2.2)
	p.one_shot = true
	p.explosiveness = 0.45
	p.position = desde
	p.direction = hasta - desde + Vector2(0, -160)
	p.spread = 24.0
	p.initial_velocity_min = desde.distance_to(hasta) * 0.55
	p.initial_velocity_max = desde.distance_to(hasta) * 1.0
	p.gravity = Vector2(0, 46)
	padre.add_child(p)
	p.finished.connect(p.queue_free)
	return p


static func estela(nino: Node2D) -> PolvoLuna:
	var p := PolvoLuna.new()
	p._base(26, 1.1)
	p.local_coords = false
	p.position = Vector2(0, -72)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(16, 52)
	p.spread = 180.0
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 34.0
	p.gravity = Vector2(0, 28)
	nino.add_child(p)
	return p


func _base(cuantos: int, dura: float) -> void:
	z_index = 10
	amount = cuantos
	lifetime = dura
	texture = _punto()
	scale_amount_min = 0.25
	scale_amount_max = 0.8
	color = Nino.LUNA
	color_ramp = Efectos._apaga()
	damping_min = 20.0
	damping_max = 60.0
	emitting = true


static var _tex: Texture2D


static func _punto() -> Texture2D:
	if _tex == null:
		var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		for y in 16:
			for x in 16:
				var d := Vector2(x - 7.5, y - 7.5).length() / 7.5
				img.set_pixel(x, y, Color(1, 1, 1, pow(clampf(1.0 - d, 0.0, 1.0), 1.6)))
		_tex = ImageTexture.create_from_image(img)
	return _tex
