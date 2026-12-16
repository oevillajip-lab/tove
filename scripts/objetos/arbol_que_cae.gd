class_name ArbolQueCae
extends Node2D
## El cierre del mundo 1: un árbol gigante en el camino. Cuando el niño lo pasa, cruje,
## tiembla y cae hacia adelante, cada vez más rápido. Si el niño no corre lo aplasta;
## si llega a la esquina de la pared, cae a centímetros: queda apoyado en el borde de
## arriba y el tronco es la rampa para subir. Si el niño muere, el árbol vuelve a pararse.
## cfg: {x, pieza, alto, pared_x, pared_y}

const SHADER := preload("res://shaders/silueta.gdshader")

var nino: Nino
var _base := Vector2.ZERO
var _alto := 1000.0
var _angulo_final := 1.2
var _borde := Vector2.ZERO
var _ang := 0.0
var _vel := 0.0
var _estado := "parado"     # parado, cruje, cae, caido
var _t := 0.0
var _sprite: Sprite2D
var _mat: ShaderMaterial


func iniciar(cfg: Dictionary, n: Nino, suelo_y: float) -> void:
	nino = n
	z_index = 2
	_base = Vector2(float(cfg["x"]), suelo_y)
	_alto = float(cfg.get("alto", 1000))
	var pared := Vector2(float(cfg["pared_x"]), float(cfg["pared_y"]))
	_borde = pared
	position = _base + Vector2(0, 80.0)   # las raíces bien metidas en la tierra
	var hasta := pared + Vector2(0, 28.0)   # el eje pasa por debajo: la corteza apoya en el borde
	_angulo_final = atan2(hasta.x - position.x, position.y - hasta.y)   # desde la vertical
	var tex: Texture2D = Carga.textura("res://vegetacion/arboles/%s.png" % cfg.get("pieza", "gigante"))
	_sprite = Sprite2D.new()
	_sprite.texture = tex
	_sprite.centered = false
	_sprite.scale = Vector2.ONE * _alto / tex.get_height()
	_sprite.offset = Vector2(-tex.get_width() / 2.0, -tex.get_height())
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("viento", 6.0 / _sprite.scale.x)
	_mat.set_shader_parameter("copa", 0.25)
	_sprite.material = _mat
	add_child(_sprite)


func _physics_process(delta: float) -> void:
	_t += delta
	var nx := nino.global_position.x
	match _estado:
		"parado":
			if nino.activo and not nino.congelado and nx > _base.x + 120.0:
				_estado = "cruje"
				_t = 0.0
				Ambiente.tocar(self, "arbol_cae", -2.0)
				_hojas(8)
		"cruje":   # tiembla y se empieza a inclinar
			_ang = 0.015 * _t + sin(_t * 30.0) * 0.004
			if _t > 1.3:
				_estado = "cae"
				_vel = 0.05
		"cae":
			_vel += 3.6 * sin(maxf(_ang, 0.05)) * delta + 0.3 * delta
			_ang += _vel * delta
			_aplastar()
			if _ang >= _angulo_final:
				_ang = _angulo_final
				_estado = "caido"
				_hojas(14)
				_rampa()
		"caido":
			pass
	if _estado in ["cruje", "cae"] and nx < _base.x - 150.0:   # el niño volvió (reapareció)
		_estado = "parado"
		_ang = 0.0
	_sprite.rotation = _ang


func _aplastar() -> void:
	if not nino.activo:
		return
	var dx := nino.global_position.x - _base.x
	if dx < 0.0 or dx > _alto * sin(_ang):
		return
	var altura := dx / maxf(tan(_ang), 0.001)   # qué tan alto pasa el tronco sobre el niño
	if altura < 150.0 and _ang > 0.5 and nino.global_position.y > _base.y - 160.0:
		nino.morir()


## Caído y apoyado en el borde: el tronco es una rampa (se sube por arriba, se pasa por abajo).
func _rampa() -> void:
	var cuerpo := StaticBody2D.new()
	cuerpo.collision_layer = Nino.CAPA_RAMAS
	cuerpo.collision_mask = 0
	cuerpo.add_to_group("ramas")
	var seg := SegmentShape2D.new()   # la corteza de arriba, del suelo al borde de la pared
	seg.a = Vector2(_base.x + 70.0, _base.y - 4.0) - global_position
	seg.b = _borde + Vector2(6.0, -1.0) - global_position
	var c := CollisionShape2D.new()
	c.shape = seg
	c.one_way_collision = true
	cuerpo.add_child(c)
	add_child(cuerpo)


func _hojas(n: int) -> void:
	var ef := get_tree().get_first_node_in_group("efectos")
	if ef:
		var copa := _base + Vector2(sin(_ang), -cos(_ang)) * _alto * 0.8
		ef.hojitas(copa, n, 1.2, 0.0)
