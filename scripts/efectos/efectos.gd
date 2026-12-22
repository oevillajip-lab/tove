class_name Efectos
extends Node2D
## Partículas del mundo: hojitas que saltan del pasto, gotas, salpicaduras.
## Cada partícula es un Sprite con física simple; se borra al tocar el suelo.

const SHADER := preload("res://shaders/silueta.gdshader")
const AGUA := "res://efectos/agua"

var _vivas: Array = []        # [sprite, velocidad, giro, piso, caida]
var _mat: ShaderMaterial


func _ready() -> void:
	z_index = 9
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER


## Hojitas del pasto: al arrancar, caer, saltar o aterrizar. hacia: empuje horizontal.
func hojitas(pos: Vector2, cuantas: int, fuerza := 1.0, hacia := 0.0) -> void:
	for i in cuantas:
		var h := Hojas.sacar()
		var alto := randf_range(22.0, 40.0)
		_soltar(h.tex, alto, pos, Vector2(randf_range(-140, 140) + hacia, -randf_range(180, 400)) * fuerza, h.caida, h.espejo)


## Hojitas muy chicas que caen desde arriba (al agarrarse o mover una liana).
func hojitas_caen(pos: Vector2, cuantas: int, hasta_y: float, ancho := 55.0) -> void:
	for i in cuantas:
		var h := Hojas.sacar()
		var alto := randf_range(9.0, 15.0)
		var inicio := pos + Vector2(randf_range(-ancho, ancho), randf_range(-24.0, 24.0))
		var vel := Vector2(randf_range(-45.0, 45.0), randf_range(10.0, 65.0))
		_soltar(h.tex, alto, inicio, vel, h.caida, h.espejo, hasta_y + randf_range(-20.0, 40.0))


## Salpicadura (grande o chica) sobre la superficie: el dibujo del agua que se abre y las gotas que
## vuelan, del color claro del agua. hacia: el envión con que venía (px/s), para donde salta.
func salpicar(pos: Vector2, tipo: String, escala := 1.0, hacia := 0.0) -> void:
	var esc := get_tree().get_first_node_in_group("escena") as Escena
	var color := esc.color_agua(pos.x) if esc else Color(0.78, 0.78, 0.8)
	var a := Animado.new()
	a.cargar(AGUA)
	a.position = pos
	a.mirando = 1.0 if randf() < 0.5 else -1.0
	add_child(a)
	(a.material as ShaderMaterial).set_shader_parameter("color", color.darkened(0.35))
	a.poner(tipo)
	a.scale *= escala
	a.animation_finished.connect(a.queue_free)
	var grande := tipo == "grande"
	_rocio(pos, color, int((34 if grande else 11) * maxf(escala, 0.5)), 62.0, Vector2(130.0, 400.0 if grande else 250.0) * escala, hacia)
	if grande:                             # el chorro que sube del medio cuando el agua se cierra
		get_tree().create_timer(0.1).timeout.connect(func():
			_rocio(pos + Vector2(hacia * 0.1, 0.0), color, int(16 * escala), 13.0, Vector2(330.0, 620.0) * escala, hacia * 0.4))


## Una gota que cae sola (el niño recién salido del agua).
func gota(pos: Vector2, color: Color) -> void:
	_rocio(pos, color, 1, 30.0, Vector2(0.0, 30.0), 0.0)


## Gotas sueltas de un forcejeo en el agua o de algo que chorrea.
func gotas(pos: Vector2, cuantas: int, fuerza := 1.0) -> void:
	var esc := get_tree().get_first_node_in_group("escena") as Escena
	_rocio(pos, esc.color_agua(pos.x) if esc else Color(0.78, 0.78, 0.8), cuantas, 40.0, Vector2(280.0, 520.0) * fuerza, 0.0)


## Gotas que vuelan de golpe hacia arriba y caen; se apagan antes de atravesar el fondo.
func _rocio(pos: Vector2, color: Color, cuantas: int, abre: float, vel: Vector2, hacia: float) -> void:
	var cp := CPUParticles2D.new()
	cp.one_shot = true
	cp.explosiveness = 0.92
	cp.amount = maxi(1, cuantas)
	cp.lifetime = clampf(2.0 * vel.y / 1450.0, 0.35, 0.95)
	cp.position = pos + Vector2(0, -3.0)
	cp.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	cp.emission_rect_extents = Vector2(16.0 if cuantas > 1 else 1.0, 1.0)
	cp.direction = Vector2(hacia, -maxf(vel.y, 1.0))
	cp.spread = abre
	cp.gravity = Vector2(0, 1450.0)
	cp.initial_velocity_min = vel.x
	cp.initial_velocity_max = vel.y
	cp.texture = _gota_tex()
	cp.particle_flag_align_y = true        # estirada para donde vuela
	cp.scale_amount_min = 0.35
	cp.scale_amount_max = 1.0
	cp.color = color
	cp.color_ramp = _apaga()
	cp.emitting = true
	add_child(cp)
	cp.finished.connect(cp.queue_free)


static var _tex_gota: Texture2D
static var _rampa: Gradient


static func _gota_tex() -> Texture2D:
	if _tex_gota == null:
		var img := Image.create(7, 15, false, Image.FORMAT_RGBA8)
		for y in 15:
			for x in 7:
				var d := Vector2((x - 3.0) / 3.4, (y - 7.0) / 7.4).length()
				img.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - d) * 2.2, 0.0, 1.0)))
		_tex_gota = ImageTexture.create_from_image(img)
	return _tex_gota


static func _apaga() -> Gradient:
	if _rampa == null:
		_rampa = Gradient.new()
		_rampa.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
		_rampa.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	return _rampa


func _soltar(tex: Texture2D, alto: float, pos: Vector2, vel: Vector2, caida: Dictionary, espejo: bool, piso := NAN) -> void:
	var s := Sprite2D.new()
	s.texture = tex
	s.scale = Vector2.ONE * alto / tex.get_height()
	s.flip_h = espejo
	s.material = _mat
	s.position = pos
	s.rotation = randf() * TAU
	add_child(s)
	var fin_y := (pos.y + randf_range(-4.0, 10.0)) if is_nan(piso) else piso
	_vivas.append([s, vel, randf_range(-9.0, 9.0), fin_y, caida, randf() * TAU])


func _process(delta: float) -> void:
	for p in _vivas:
		var s: Sprite2D = p[0]
		var c: Dictionary = p[4]
		p[1].y = minf(p[1].y + 1600.0 * delta, c.vel)     # el aire las frena según su tipo
		p[1].x *= 0.97
		p[5] += delta * 5.0
		s.position += (p[1] + Vector2(c.vaiven * sin(p[5]) + Viento.ahora * 260.0, 0)) * delta   # el viento las corre
		s.rotation += p[2] * delta * (0.3 if c.giro < 10.0 else 1.0)
	var quedan := []
	for p in _vivas:
		if p[1].y > 0.0 and p[0].position.y > p[3]:
			p[0].queue_free()
		else:
			quedan.append(p)
	_vivas = quedan
