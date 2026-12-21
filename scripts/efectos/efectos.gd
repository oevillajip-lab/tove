class_name Efectos
extends Node2D
## Partículas del mundo: hojitas que saltan del pasto, gotas, salpicaduras.
## Cada partícula es un Sprite con física simple; se borra al tocar el suelo.

const SHADER := preload("res://shaders/silueta.gdshader")
const GOTAS := "res://efectos/agua/gotas"

var _vivas: Array = []        # [sprite, velocidad, giro, piso, caida]
var _gotas: Array = []
var _mat: ShaderMaterial


func _ready() -> void:
	z_index = 9
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	for r in Carga.archivos(GOTAS, ".png"):
		_gotas.append(Carga.textura(r))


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


## Gotas sueltas de una salpicadura o de un forcejeo en el agua.
func gotas(pos: Vector2, cuantas: int, fuerza := 1.0) -> void:
	for i in cuantas:
		_soltar(_gotas[randi() % _gotas.size()], randf_range(10.0, 22.0), pos,
			Vector2(randf_range(-200, 200), -randf_range(280, 520)) * fuerza, {"vel": 900.0, "vaiven": 0.0, "giro": 0.0}, false)


## Salpicadura animada (grande o chica) sobre la superficie del agua.
func salpicar(pos: Vector2, tipo: String, escala := 1.0) -> void:
	var a := Animado.new()
	a.cargar(GOTAS.get_base_dir())
	if not a.tiene(tipo):
		a.queue_free()
		return
	a.position = pos
	a.mirando = 1.0 if randf() < 0.5 else -1.0
	add_child(a)
	a.poner(tipo)
	a.scale *= escala
	a.animation_finished.connect(a.queue_free)
	# Partículas físicas reales de agua (gotas con gravedad y dispersión)
	var cp := CPUParticles2D.new()
	cp.one_shot = true
	cp.explosiveness = 0.85
	cp.amount = int(18 * escala) if tipo == "grande" else int(9 * escala)
	cp.lifetime = 0.55
	cp.position = pos + Vector2(0, -4.0)
	cp.direction = Vector2(0, -1)
	cp.spread = 58.0
	cp.gravity = Vector2(0, 1450.0)
	cp.initial_velocity_min = 160.0 * escala
	cp.initial_velocity_max = (390.0 if tipo == "grande" else 240.0) * escala
	cp.scale_amount_min = 2.5
	cp.scale_amount_max = 5.5
	cp.color = Color(0.68, 0.78, 0.88, 0.78)
	cp.emitting = true
	add_child(cp)
	get_tree().create_timer(0.8).timeout.connect(cp.queue_free)
	if tipo == "grande":
		gotas(pos + Vector2(0, -10), 7, escala)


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
