class_name PiedrasQueCaen
extends Node2D
## Piedras sueltas que caen (cornisa, temblores, derrumbes): siluetas de objetos/piedras
## que caen con gravedad desde el techo de roca hasta el piso dado y ahí se deshacen en
## polvo. Solo se ven: el daño lo decide quien las suelta. También hace el polvo que cae
## antes de las piedras (el aviso que se ve sin sonido).

const CARPETA := "res://objetos/piedras"
const GRAVEDAD := 1600.0

var _vivas: Array = []          # [sprite, velocidad, piso]
var _texturas: Array = []


func _ready() -> void:
	z_index = 7
	for r in Carga.archivos(CARPETA, ".png"):
		_texturas.append(r)


## Una piedra que cae desde "desde" hasta la altura "piso" (y del suelo donde pega).
func soltar(desde: Vector2, piso: float, tam := 30.0) -> void:
	if _texturas.is_empty():
		return
	var s := Silueta.crear(_texturas[randi() % _texturas.size()], tam)
	s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height() / 2.0)
	s.position = desde
	s.rotation = randf() * TAU
	add_child(s)
	_vivas.append([s, Vector2(randf_range(-30, 30), randf_range(0, 60)), piso])


func _process(delta: float) -> void:
	var quedan := []
	for p in _vivas:
		var s: Sprite2D = p[0]
		p[1].y += GRAVEDAD * delta
		s.position += p[1] * delta
		s.rotation += delta * 4.0
		if s.position.y >= p[2]:
			polvo(self, Vector2(s.position.x, p[2]), 18.0, 5)
			s.queue_free()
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
