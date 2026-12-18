class_name EventoTejuJagua
extends Node2D
## Encuentro final del Mundo 3: Teju Jagua, guardián de las cavernas y pasos ocultos.
## Al acercarse a la grieta del paso del eco, el niño se detiene (se suspende el control):
## Teju Jagua aparece agazapado sobre una repisa oscura, enciende su mirada de fuego
## iluminando fugazmente la cuña oculta del bloque, y se retira despacio a la sombra.
## Recién ahí vuelve el control para que el niño resuelva el tiro y alcance la cima.
## cfg: {tipo: "teju_jagua", disparo_x, disparo_y, radio, x, y, cuna_x, cuna_y, alto}

const SILUETA := "res://mitos/teju_jagua/silueta.png"

var nino: Nino
var _cuerpo: Sprite2D
var _ojo: Polygon2D
var _halo_ojo: Sprite2D
var _haz: Polygon2D
var _halo_cuna: Sprite2D
var _cuna := Vector2.ZERO
var _t := 0.0
var _fase := 0   # 0 aparece, 1 mira e ilumina la cuña, 2 se retira, 3 listo


func iniciar(cfg: Dictionary, n: Nino, _esc: Escena) -> void:
	nino = n
	z_index = 4
	position = Vector2(float(cfg.get("x", 0)), float(cfg.get("y", 0)))
	_cuna = Vector2(float(cfg.get("cuna_x", position.x - 260.0)), float(cfg.get("cuna_y", position.y + 80.0)))
	var alto := float(cfg.get("alto", 190.0))

	# cuerpo en silueta negra plena, mirando hacia la izquierda (hacia el niño y la cuña)
	_cuerpo = Silueta.crear(SILUETA, alto, Color.BLACK, 0.0, 0.0)
	_cuerpo.offset = Vector2(-_cuerpo.texture.get_width() / 2.0, -_cuerpo.texture.get_height())
	_cuerpo.modulate.a = 0.0
	add_child(_cuerpo)

	# ojo encendido de Teju Jagua (sobre la cabeza izquierda de la silueta)
	var ojo_pos := Vector2(-alto * 0.88, -alto * 0.68)
	_ojo = Polygon2D.new()
	var pts := PackedVector2Array()
	for k in 10:
		pts.append(Vector2(cos(k * TAU / 10.0) * 5.5, sin(k * TAU / 10.0) * 3.8))
	_ojo.polygon = pts
	_ojo.color = Color(1.0, 0.72, 0.25, 0.0)
	_ojo.position = ojo_pos
	_ojo.z_index = 2
	add_child(_ojo)

	_halo_ojo = _radial(Color(1.0, 0.48, 0.12, 0.75), 120.0)
	_halo_ojo.position = ojo_pos
	_halo_ojo.modulate.a = 0.0
	_halo_ojo.z_index = 1
	add_child(_halo_ojo)

	# haz tenue de mirada hacia la cuña oculta
	var cuna_loc := to_local(_cuna)
	_haz = Polygon2D.new()
	var dir := (cuna_loc - ojo_pos).normalized()
	var perp := Vector2(-dir.y, dir.x)
	_haz.polygon = PackedVector2Array([
		ojo_pos + perp * 4.0,
		ojo_pos - perp * 4.0,
		cuna_loc - perp * 52.0,
		cuna_loc + perp * 52.0
	])
	_haz.color = Color(1.0, 0.62, 0.2, 0.0)
	_haz.z_index = 1
	add_child(_haz)

	_halo_cuna = _radial(Color(1.0, 0.65, 0.22, 0.85), 160.0)
	_halo_cuna.position = cuna_loc
	_halo_cuna.modulate.a = 0.0
	_halo_cuna.z_index = 2
	add_child(_halo_cuna)

	# suspender control mientras el mito actúa (regla del proyecto)
	nino.congelado = true
	nino.velocity.x = 0.0
	nino.mirando = signf(position.x - nino.global_position.x)
	Ambiente.tocar(self, "arbol_cae", -14.0, 0.42)


func _radial(col: Color, diam: float) -> Sprite2D:
	var g := Gradient.new()
	g.set_color(0, col)
	g.set_color(1, Color(col.r, col.g, col.b, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 128
	tex.height = 128
	var s := Sprite2D.new()
	s.texture = tex
	s.scale = Vector2.ONE * (diam / 128.0)
	return s


func _physics_process(delta: float) -> void:
	if _cuerpo == null or _ojo == null:
		return
	_t += delta
	# respiración sutil de la bestia
	if _cuerpo:
		var resp := 1.0 + 0.015 * sin(_t * 2.4)
		_cuerpo.scale.y = absf(_cuerpo.scale.x) * resp
	match _fase:
		0:   # emerge de la sombra (1.1 s)
			var f := clampf(_t / 1.1, 0.0, 1.0)
			_cuerpo.modulate.a = f
			_ojo.color.a = f
			_halo_ojo.modulate.a = f * 0.7
			if _t >= 1.1:
				_fase = 1
				_t = 0.0
		1:   # fija la mirada encendida sobre la cuña oculta (2.3 s)
			var f := clampf(_t / 0.55, 0.0, 1.0)
			var pulso := 0.85 + 0.15 * sin(_t * 7.0)
			_haz.color.a = f * 0.22 * pulso
			_halo_cuna.modulate.a = f * 0.85 * pulso
			_halo_ojo.modulate.a = (0.8 + 0.2 * f) * pulso
			if _t >= 2.3:
				_fase = 2
				_t = 0.0
		2:   # apaga el resplandor y se retira despacio a la oscuridad (1.5 s)
			var f := clampf(1.0 - _t / 1.5, 0.0, 1.0)
			_haz.color.a = f * 0.15
			_halo_cuna.modulate.a = f * 0.5
			_ojo.color.a = f
			_halo_ojo.modulate.a = f * 0.6
			_cuerpo.modulate.a = f
			position.x += 45.0 * delta
			if _t >= 1.5:
				_fase = 3
				nino.congelado = false
				queue_free()
