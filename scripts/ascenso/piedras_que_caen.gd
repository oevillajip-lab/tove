class_name PiedrasQueCaen
extends Node2D
## Piedras sueltas que caen (cornisa, temblores, derrumbes): rocas negras irregulares (cada
## una distinta) que caen con gravedad desde el techo hasta el piso dado, levantan polvo y
## QUEDAN ahí tiradas. Si una le cae encima al niño, lo aplasta (gesto de muerte rápido).
## También hace el polvo que cae antes de las piedras (el aviso que se ve sin sonido).

const GRAVEDAD := 1600.0

var _vivas: Array = []          # [roca, velocidad, piso, tamaño] mientras caen


func _ready() -> void:
	z_index = 9                      # delante del pasto: las rocas caídas se ven en el suelo


## Una piedra que cae desde "desde" hasta la altura "piso" (y del suelo donde pega).
func soltar(desde: Vector2, piso: float, tam := 30.0, mata := true) -> void:
	var s := Polygon2D.new()
	var lados := randi_range(7, 10)
	var pts := PackedVector2Array()
	for i in lados:   # una roca irregular: radio distinto en cada punta, un poco aplastada
		var a := TAU * i / lados + randf_range(-0.25, 0.25)
		pts.append(Vector2(cos(a), sin(a) * 0.75) * tam * 0.5 * randf_range(0.65, 1.1))
	s.polygon = pts
	s.color = Color.BLACK
	s.position = desde
	s.rotation = randf() * TAU
	add_child(s)
	_vivas.append([s, Vector2(randf_range(-30, 30), randf_range(0, 60)), piso, tam, mata])


func _process(delta: float) -> void:
	var quedan := []
	var nino: Nino = get_tree().get_first_node_in_group("nino")
	for p in _vivas:
		var s: Polygon2D = p[0]
		p[1].y += GRAVEDAD * delta
		s.position += p[1] * delta
		s.rotation += delta * 4.0
		if p[4] and nino and nino.activo and s.position.distance_to(nino.global_position + Vector2(0, -70)) < p[3] * 0.5 + 22.0:
			nino.morir()                   # le cayó encima: aplastado
			nino.atrapado(true)
			nino.animado.speed_scale = 1.8
		if s.position.y >= p[2] - p[3] * 0.25:
			s.position.y = p[2] - p[3] * 0.25   # queda tirada en el suelo, un poco hundida
			polvo(self, Vector2(s.position.x, p[2]), p[3], 6)
		else:
			quedan.append(p)
	_vivas = quedan


## Polvo gris que cae o se levanta (sin arte: partículas). ancho: de dónde sale.
static func polvo(en: Node, donde: Vector2, ancho := 60.0, cuantas := 14, cae := false) -> void:
	if not en.is_inside_tree():
		return
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.amount = maxi(1, cuantas)
	p.lifetime = 1.4 if cae else 0.8
	p.explosiveness = 0.3 if cae else 0.9
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(ancho / 2.0, 4.0)
	p.direction = Vector2(0, 1) if cae else Vector2(0, -1)
	p.spread = 25.0 if cae else 70.0
	p.gravity = Vector2(0, 260.0 if cae else 120.0)
	p.initial_velocity_min = 10.0 if cae else 40.0
	p.initial_velocity_max = 50.0 if cae else 110.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 5.0
	p.color = Color(0.12, 0.11, 0.1, 0.7)
	p.z_index = 9
	en.get_tree().current_scene.add_child(p)
	p.global_position = donde
	p.emitting = true
	en.get_tree().create_timer(p.lifetime + 0.6).timeout.connect(p.queue_free)
