class_name RocaRueda
extends Node2D
## La piedra enorme de la grieta: medio redonda, rueda según lo que avanza, golpea y aplasta.

const ARTE := "res://objetos/piedras/piedra_3.png"
const RADIO := 94.0

var _sprite: Sprite2D
var _cuerpo: StaticBody2D
var _sonido: AudioStreamPlayer


func _ready() -> void:
	z_index = 5
	_sprite = Sprite2D.new()
	_sprite.texture = Carga.textura(ARTE)
	_sprite.scale = Vector2(RADIO * 2.1 / _sprite.texture.get_width(), RADIO * 2.0 / _sprite.texture.get_height())
	add_child(_sprite)


## La lleva a un lugar: gira lo que avanza.
func llevar(a: Vector2) -> void:
	_sprite.rotation += (a.x - position.x) / RADIO
	position = a


func aplasta(n: Nino) -> bool:
	var cerca := Vector2(n.global_position.x, clampf(global_position.y, n.pies_y() - 125.0, n.pies_y() - 8.0))
	return n.activo and cerca.distance_to(global_position) < RADIO + 14.0


func matar(n: Nino) -> void:
	n.morir()
	n.atrapado(true)
	n.animado.speed_scale = 2.0


func golpe(fuerza := 1.0) -> void:
	Ambiente.tocar(self, "aterrizar", -8.0 + 8.0 * fuerza, 0.62 - 0.2 * fuerza)
	(get_viewport().get_camera_2d() as Camara).temblar(5.0 + 9.0 * fuerza, 0.2 + 0.35 * fuerza)
	PiedrasQueCaen.polvo(get_parent(), global_position + Vector2(0, RADIO - 6.0), RADIO * 1.8, int(6 + 14 * fuerza))


func rodar(si: bool) -> void:
	if si and _sonido == null:
		_sonido = Ambiente.tocar(self, "terremoto", -9.0, 1.5)
	elif not si and _sonido:
		Ambiente.apagar(_sonido, 0.5)
		_sonido = null


## Quieta para siempre: se pisa.
func asentar(si: bool) -> void:
	if si and _cuerpo == null:
		_sprite.rotation = 0.0
		_cuerpo = StaticBody2D.new()
		_cuerpo.collision_layer = Nino.CAPA_SUELO
		add_child(_cuerpo)
		for pts in Silueta.formas(_sprite):
			var c := CollisionPolygon2D.new()
			c.polygon = pts
			_cuerpo.add_child(c)
	elif not si and _cuerpo:
		_cuerpo.queue_free()
		_cuerpo = null
