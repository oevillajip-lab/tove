class_name PiedrasQueCaen
extends Node2D
## Piedras y rocas sueltas que caen (cornisa, zona de monos, temblores, derrumbes):
## usa las siluetas reales de rocas de Oscar (objetos/piedras/), con gravedad, giro,
## rebotes físicos y sonido de impacto al caer. Si mata = true y cae sobre el niño, lo aplasta.

const GRAVEDAD := 1650.0
const CARPETA := "res://objetos/piedras"

static var _texturas: Array[Texture2D] = []
var _vivas: Array = []          # [sprite, vel, giro, piso, tam, mata, rebotes]


func _ready() -> void:
	z_index = 9                      # delante del pasto: las rocas caídas se ven en el suelo
	if _texturas.is_empty():
		for r in Carga.archivos(CARPETA, ".png"):
			var t := Carga.textura(r)
			if t:
				_texturas.append(t)


## Una roca que cae desde "desde" hasta la altura "piso" (y del suelo donde rebota y queda).
func soltar(desde: Vector2, piso: float, tam := 30.0, mata := true, vx := NAN) -> void:
	if _texturas.is_empty():
		for r in Carga.archivos(CARPETA, ".png"):
			var t := Carga.textura(r)
			if t:
				_texturas.append(t)
	var s := Sprite2D.new()
	if not _texturas.is_empty():
		var tex: Texture2D = _texturas[randi() % _texturas.size()]
		s.texture = tex
		var lado := maxf(float(tex.get_width()), float(tex.get_height()))
		s.scale = Vector2.ONE * (tam / maxf(lado, 1.0))
	s.position = desde
	s.rotation = randf() * TAU
	add_child(s)
	var vel_x := randf_range(-45.0, 45.0) if is_nan(vx) else vx
	var giro := randf_range(-6.0, 6.0)
	_vivas.append([s, Vector2(vel_x, randf_range(0.0, 60.0)), giro, piso, tam, mata, 0])


func _process(delta: float) -> void:
	var quedan := []
	var nino: Nino = get_tree().get_first_node_in_group("nino")
	for p in _vivas:
		var s: Sprite2D = p[0]
		var vel: Vector2 = p[1]
		vel.y += GRAVEDAD * delta
		s.position += vel * delta
		s.rotation += float(p[2]) * delta
		p[1] = vel
		var tam: float = p[4]
		if p[5] and nino and nino.activo and s.position.distance_to(nino.global_position + Vector2(0, -70)) < tam * 0.5 + 20.0:
			nino.morir()                   # le cayó encima: aplastado
			nino.atrapado(true)
			nino.animado.speed_scale = 1.8
		var suelo_y: float = p[3] - tam * 0.25
		if s.position.y >= suelo_y and vel.y > 0.0:
			s.position.y = suelo_y
			var rebotes: int = p[6]
			var vol := lerpf(-22.0, -8.0, clampf(tam / 55.0, 0.0, 1.0)) - rebotes * 5.0
			var tono := lerpf(2.1, 0.75, clampf(tam / 55.0, 0.0, 1.0)) + randf_range(-0.1, 0.1)
			Ambiente.tocar(self, "aterrizar", vol, tono)
			if rebotes == 0:
				polvo(self, Vector2(s.position.x, p[3]), tam, maxi(4, int(tam * 0.18)))
			if rebotes < 2 and vel.y > 190.0:
				p[1] = Vector2(vel.x * 0.65 + randf_range(-35.0, 35.0), -vel.y * 0.34)
				p[2] = float(p[2]) * 0.55
				p[6] = rebotes + 1
				quedan.append(p)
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
