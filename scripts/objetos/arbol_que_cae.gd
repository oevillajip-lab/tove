class_name ArbolQueCae
extends Node2D
## El cierre del mundo 1: un árbol gigante, de los de primer plano (la copa fuera de la
## pantalla). Cuando el niño lo pasa, cruje, tiembla y cae hacia adelante, cada vez más
## rápido. Si el niño queda debajo lo aplasta; si corre hasta la pared, cae a centímetros:
## queda apoyado en el borde de arriba y el tronco es la rampa para subir.
## Si el niño muere, el árbol vuelve a estar parado.
## cfg: {x, pieza, alto, pared_x, pared_y}

const SHADER := preload("res://shaders/silueta.gdshader")
const CUEVA := 170.0           # el hueco bajo el alero de roca, al pie de la pared
const MEDIO_ANCHO := 100.0     # medio grosor del tronco (la corteza de arriba es la rampa)

var nino: Nino
var _base := Vector2.ZERO
var _borde := Vector2.ZERO
var _alto := 2500.0
var _angulo_final := 1.2
var _ang := 0.0
var _vel := 0.0
var _estado := "parado"     # parado, cruje, cae, caido
var _t := 0.0
var _sprite: Sprite2D
var _sonido: AudioStreamPlayer


func iniciar(cfg: Dictionary, n: Nino, suelo_y: float) -> void:
	nino = n
	z_index = 2
	_base = Vector2(float(cfg["x"]), suelo_y)
	_alto = float(cfg.get("alto", 2500))
	_borde = Vector2(float(cfg["pared_x"]), float(cfg["pared_y"]))
	position = _base + Vector2(0, 70.0)   # las raíces bien metidas en la tierra
	# cae hasta que la corteza de arriba toca el borde de la pared
	var d := position.distance_to(_borde)
	var a := atan2(_borde.x - position.x, position.y - _borde.y)
	_angulo_final = a + asin(clampf(MEDIO_ANCHO / d, 0.0, 0.5))
	var tex: Texture2D = Carga.textura("res://vegetacion/arboles/%s.png" % cfg.get("pieza", "gigante"))
	_sprite = Sprite2D.new()
	_sprite.texture = tex
	_sprite.centered = false
	_sprite.scale = Vector2.ONE * _alto / tex.get_height()
	_sprite.offset = Vector2(-tex.get_width() / 2.0 - 16.0, -tex.get_height() + 20.0)   # el eje del tronco en el origen
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("arbol", true)
	mat.set_shader_parameter("viento", 3.0 / _sprite.scale.x)
	mat.set_shader_parameter("copa", 0.3)
	_sprite.material = mat
	add_child(_sprite)
	_cuevita(suelo_y)


## Al pie de la pared, un alero de roca: una cuevita. Si llega corriendo ahí, el árbol cae
## encima del alero y no lo toca; si no llega, lo aplasta.
func _cuevita(suelo_y: float) -> void:
	var px := _borde.x
	var roca := Polygon2D.new()
	roca.color = Color.BLACK
	roca.polygon = PackedVector2Array([Vector2(px + 10, suelo_y - 240), Vector2(px - 60, suelo_y - 205),
		Vector2(px - 140, suelo_y - 190), Vector2(px - CUEVA - 15, suelo_y - 168), Vector2(px - CUEVA - 6, suelo_y - 152),
		Vector2(px - CUEVA + 20, suelo_y - 156), Vector2(px - 90, suelo_y - 160), Vector2(px - 35, suelo_y - 150),
		Vector2(px + 10, suelo_y - 120)])
	roca.z_as_relative = false
	roca.z_index = 7
	get_parent().add_child.call_deferred(roca)


func _dir() -> Vector2:
	return Vector2(sin(_ang), -cos(_ang))


func _physics_process(delta: float) -> void:
	_t += delta
	var nx := nino.global_position.x
	match _estado:
		"parado":
			if nino.activo and not nino.congelado and nx > _base.x + 160.0:
				_estado = "cruje"
				_t = 0.0
				_sonido = Ambiente.tocar(self, "arbol_cae", -2.0)
				_hojas(10)
		"cruje":   # tiembla y se empieza a inclinar
			_ang = 0.012 * _t + sin(_t * 28.0) * 0.003
			if _t > 1.2:
				_estado = "cae"
				_vel = 0.04
		"cae":
			_vel += (1.0 + 3.0 * sin(_ang)) * delta   # cada vez más rápido
			_ang += _vel * delta
			_aplastar()
			if _ang >= _angulo_final:
				_ang = _angulo_final
				_estado = "caido"
				Ambiente.apagar(_sonido, 0.5)   # ya cayó: el crujido no sigue
				Ambiente.tocar(self, "aterrizar", 2.0, 0.45)   # el golpe contra el borde
				_golpe()
				_rampa()
				_sacudir()
	if _estado in ["cruje", "cae"] and nx < _base.x - 150.0:   # el niño volvió (reapareció)
		_estado = "parado"
		_ang = 0.0
		Ambiente.apagar(_sonido, 0.2)
	_sprite.rotation = _ang


func _aplastar() -> void:
	if not nino.activo:
		return
	if nino.global_position.x > _borde.x - CUEVA and nino.global_position.x < _borde.x + 20.0:
		return                        # adentro de la cuevita: el alero lo cubre
	var rel := nino.global_position - position
	var largo := rel.dot(_dir())
	if largo < 0.0 or largo > _alto * 0.8:
		return
	var lejos := absf(rel.cross(_dir()))   # distancia del niño al eje del tronco
	if lejos < MEDIO_ANCHO + 40.0 and _ang > 0.4:
		nino.morir()


## Caído y apoyado en el borde: la corteza de arriba es una rampa (se sube saltando).
## Se arma mirando el dibujo mismo: en cada punto, donde empieza el tronco por arriba;
## así los pies van justo sobre la corteza que se ve, nunca flotando.
func _rampa() -> void:
	var cuerpo := StaticBody2D.new()
	cuerpo.collision_layer = Nino.CAPA_RAMAS
	cuerpo.collision_mask = 0
	cuerpo.add_to_group("ramas")
	add_child(cuerpo)
	var puntos := _corteza()
	while puntos.size() > 1 and puntos[puntos.size() - 1].x > _borde.x - 60.0:   # cerca del borde, la rampa sube derecho al borde
		puntos.remove_at(puntos.size() - 1)
	puntos.append(_borde + Vector2(-18.0, -4.0))   # llega a la altura del borde antes de tocarlo: sin escalón
	puntos.append(_borde + Vector2(50.0, -6.0))
	for i in puntos.size() - 1:
		var seg := SegmentShape2D.new()
		seg.a = puntos[i] - global_position
		seg.b = puntos[i + 1] - global_position
		var c := CollisionShape2D.new()
		c.shape = seg
		c.one_way_collision = true
		cuerpo.add_child(c)


func _corteza() -> PackedVector2Array:
	var img := _sprite.texture.get_image()
	if img.is_compressed():
		img.decompress()
	var dir := _dir()
	var res := PackedVector2Array()
	var x := position.x + 180.0
	while x < _borde.x - 30.0:
		var t := (x - position.x) / dir.x
		var eje := position.y + dir.y * t
		for y in range(int(eje - 240.0), int(eje + 40.0), 3):
			if _opaco(img, Vector2(x, y)):
				res.append(Vector2(x, y + 3.0))   # los pies apenas metidos en la corteza
				break
		x += 24.0
	for i in range(1, res.size() - 1):   # sin saltitos: cada punto, el del medio de sus vecinos
		var ys := [res[i - 1].y, res[i].y, res[i + 1].y]
		ys.sort()
		res[i].y = ys[1]
	return res


func _opaco(img: Image, mundo: Vector2) -> bool:
	var l := (mundo - global_position).rotated(-_ang) / _sprite.scale.x - _sprite.offset
	if l.x < 0 or l.y < 0 or l.x >= img.get_width() or l.y >= img.get_height():
		return false
	return img.get_pixelv(Vector2i(l)).a > 0.5


func _sacudir() -> void:   # el golpe lo hace rebotar apenas
	var tw := create_tween()
	tw.tween_property(_sprite, "position:y", -6.0, 0.08)
	tw.tween_property(_sprite, "position:y", 0.0, 0.25)


## El golpe contra el suelo: tiembla la pantalla y saltan muchas hojas a lo largo
## del tronco y de la copa, que caen despacio.
func _golpe() -> void:
	var cam := get_viewport().get_camera_2d()
	if cam and cam.has_method("temblar"):
		cam.temblar(9.0, 0.6)
	var ef := get_tree().get_first_node_in_group("efectos")
	if ef == null:
		return
	for i in 14:
		var p := position + _dir() * _alto * randf_range(0.15, 0.95)
		ef.hojitas(p, 4, randf_range(0.8, 1.5), randf_range(-60.0, 60.0))
	ef.hojitas(Vector2(_base.x + 300.0, _base.y), 12, 1.3, 80.0)   # las del suelo, levantadas por el golpe


func _hojas(n: int) -> void:
	var ef := get_tree().get_first_node_in_group("efectos")
	if ef:
		ef.hojitas(position + _dir() * _alto * 0.75, n, 1.2, 0.0)
