class_name CascadaFluida
extends Node2D
## Cascada fluida con shader ahumado/plateado y partículas de bruma y gotas en la base.
## Si el niño pasa con la antorcha encendida por el chorro, el agua la apaga.
## cfg: {tipo: "cascada", x, y0, y1, ancho}

const SHADER := preload("res://shaders/cascada.gdshader")

var nino: Nino
var _x := 0.0
var _y0 := 0.0
var _y1 := 0.0
var _ancho := 68.0


func iniciar(cfg: Dictionary, n: Nino, _terreno: Terreno = null) -> void:
	nino = n
	_x = float(cfg["x"])
	_y0 = float(cfg["y0"])
	_y1 = float(cfg["y1"])
	_ancho = float(cfg.get("ancho", 72.0))
	position = Vector2(_x, _y0)
	z_index = 4

	var alto := maxf(80.0, _y1 - _y0)
	var rect := ColorRect.new()
	rect.position = Vector2(-_ancho * 0.5, 0.0)
	rect.size = Vector2(_ancho, alto)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	rect.material = mat
	add_child(rect)

	# Bruma ahumada en la base donde golpea la cascada
	var bruma := CPUParticles2D.new()
	bruma.amount = 28
	bruma.lifetime = 1.1
	bruma.position = Vector2(0.0, alto - 8.0)
	bruma.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	bruma.emission_rect_extents = Vector2(_ancho * 0.55, 8.0)
	bruma.direction = Vector2(0, -1)
	bruma.spread = 65.0
	bruma.gravity = Vector2(0, 60.0)
	bruma.initial_velocity_min = 35.0
	bruma.initial_velocity_max = 95.0
	bruma.texture = _mota()
	bruma.scale_amount_min = 0.5
	bruma.scale_amount_max = 1.1
	bruma.color = Color(0.75, 0.84, 0.94, 0.28)
	add_child(bruma)

	# Gotas físicas saltando desde la base
	var gotas := CPUParticles2D.new()
	gotas.amount = 22
	gotas.lifetime = 0.32              # suben y se pierden antes de volver al suelo: no lo atraviesan
	gotas.position = Vector2(0.0, alto - 6.0)
	gotas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	gotas.emission_rect_extents = Vector2(_ancho * 0.45, 4.0)
	gotas.direction = Vector2(0, -1)
	gotas.spread = 55.0
	gotas.gravity = Vector2(0, 1200.0)
	gotas.initial_velocity_min = 120.0
	gotas.initial_velocity_max = 280.0
	gotas.scale_amount_min = 2.5
	gotas.scale_amount_max = 5.0
	gotas.color = Color(0.78, 0.88, 0.96, 0.72)
	add_child(gotas)


## Una mota redonda y difusa: la bruma no se ve como cuadraditos.
func _mota() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.8))
	g.set_color(1, Color(1, 1, 1, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 48
	t.height = 48
	return t


func _physics_process(_delta: float) -> void:
	if nino == null:
		return
	if not nino.lena.encendida():
		return
	var p := nino.lena.llama()      # en la mano o tirada: lo que cruza el agua se apaga al instante
	var cruza := absf(nino.global_position.x - _x) < _ancho * 0.5 and nino.lena.tiene
	if (cruza or absf(p.x - _x) < _ancho * 0.5 + 10.0) and p.y > _y0 and p.y < _y1 + 40.0:
		nino.lena.mojar(1.0)
