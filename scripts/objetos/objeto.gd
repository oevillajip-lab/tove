class_name Objeto
extends Node2D
## Objeto que el niño puede agarrar y tirar. Su dibujo es objetos/<tipo>.svg (o .png).
## La vela además da una luz cálida que titila. Tirado, vuela con el mismo arco siempre:
## choca con las paredes, golpea los "blancos" (una cuña: grupo "blancos", método
## golpeado(pos) -> bool) y al caer hace ruido que oyen los animales (grupo "oyentes",
## método oir(pos, fuerza)).

var tipo := ""
var terreno: Terreno
var _vel := Vector2.ZERO        # al lanzarlo vuela hasta tocar el suelo
var _brillo: Sprite2D
var _t := 0.0
var _pego := false              # ya le pegó a algo en este tiro: no vuelve a pegar


## Los que vienen en varias formas (una al azar) y su ancho en el juego.
const VARIAS := {"piedra": ["res://objetos/piedras", 26.0]}


func configurar(t: String) -> void:
	tipo = t
	var s := Sprite2D.new()
	var ruta := "res://objetos/%s.svg" % tipo
	if VARIAS.has(tipo):
		var lista := Carga.archivos(VARIAS[tipo][0], ".png")
		ruta = lista[randi() % lista.size()]
	elif not ResourceLoader.exists(ruta):
		ruta = "res://objetos/%s.png" % tipo
	s.texture = Carga.textura(ruta)
	if s.texture:
		if VARIAS.has(tipo):
			s.scale = Vector2.ONE * float(VARIAS[tipo][1]) / s.texture.get_width()
			s.rotation = randf_range(-0.4, 0.4)
		s.offset = Vector2(0, -s.texture.get_height() / 2.0)
	add_child(s)
	if tipo == "vela":
		_brillo = Sprite2D.new()
		var g := GradientTexture2D.new()
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(0.5, 0.0)
		var grad := Gradient.new()
		grad.set_color(0, Color(1.0, 0.75, 0.35, 0.5))
		grad.set_color(1, Color(1.0, 0.75, 0.35, 0.0))
		g.gradient = grad
		_brillo.texture = g
		_brillo.position = Vector2(0, -78)
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_brillo.material = m
		add_child(_brillo)


## Lo lanza hacia donde mira el niño.
func lanzar(v: Vector2, t: Terreno) -> void:
	_vel = v
	terreno = t
	_pego = false


func volando() -> bool:
	return _vel != Vector2.ZERO


func _process(delta: float) -> void:
	if _vel != Vector2.ZERO:
		_volar(delta)
	if _brillo:
		_t += delta
		var f := 2.1 + sin(_t * 9.0) * 0.06 + sin(_t * 23.0) * 0.04
		_brillo.scale = Vector2(f, f)


func _volar(delta: float) -> void:
	_vel.y += 1800.0 * delta
	var nueva := position + _vel * delta
	var q := PhysicsRayQueryParameters2D.create(global_position, global_position + _vel * delta)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	if hit and hit.collider == terreno.cuerpo and absf(hit.normal.y) < 0.6:   # una pared: rebota y cae
		_vel = Vector2(-_vel.x * 0.25, maxf(_vel.y, 0.0))
		nueva = position + hit.normal * 2.0
	if not _pego:
		for b in get_tree().get_nodes_in_group("blancos"):
			if b.golpeado(nueva):                  # le pegó: rebota y cae (una sola vez por tiro)
				_pego = true
				_vel = Vector2(-_vel.x * 0.3, maxf(-_vel.y * 0.2, 40.0))
				break
	position = nueva
	rotation += _vel.x * delta * 0.03                   # gira en el aire
	var y := terreno.altura_en(position.x, position.y - 60.0)
	if not is_nan(y) and position.y >= y and _vel.y > 0.0:
		position.y = y
		Ambiente.tocar(self, "aterrizar", -18.0 if _vel.y > 250.0 else -26.0, 1.7)
		if _vel.y > 250.0:                              # rebota en el suelo y rueda un poco
			_vel = Vector2(_vel.x * 0.45, -_vel.y * 0.3)
			return
		_vel = Vector2.ZERO
		for o in get_tree().get_nodes_in_group("oyentes"):   # una piedra que cae: los animales miran
			o.oir(global_position, 1.0)
	elif position.y > 3000.0:
		_vel = Vector2.ZERO
