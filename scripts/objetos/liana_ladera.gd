class_name LianaLadera
extends StaticBody2D
## El agarre de una liana (o raíz) que cuelga sobre una pared: su forma, en una capa que el niño
## no pisa (NinoEscalar la busca para seguirla). Cuando el niño la usa se balancea apenas,
## firme arriba y más suelta abajo, y se calma sola al soltarla.

const CUANTO := 0.045            # del largo de la liana, en la punta de abajo
const TOPE := 20.0               # px
const RITMO := 2.7               # vaivén (rad/s): lento, es pesada

var _dibujo: Sprite2D
var _t := 0.0
var _fuerza := 0.0               # 0 quieta, 1 con el niño moviéndose por ella
var _usada := 0.0                # se apaga si el niño deja de avisar que está agarrado
var _pide := 0.0
var _hacia := -1.0               # se separa de la pared hacia este lado
var _corre := 0.0                # px que está corrida la punta


func armar(s: Sprite2D) -> void:
	_dibujo = s
	collision_layer = Nino.CAPA_ESCALAR
	collision_mask = 0
	add_to_group("escalable")
	for pts in Silueta.franjas(s):
		var c := CollisionPolygon2D.new()
		c.polygon = pts
		add_child(c)
	set_physics_process(false)


## El niño está agarrado (cada cuadro): moviéndose la mece más que quieto. La pared queda hacia `dir`.
func usar(dir: float, moviendo: bool) -> void:
	if _fuerza <= 0.0:
		_t = 0.0
	_usada = 0.15
	_pide = 1.0 if moviendo else 0.4
	_hacia = -dir
	set_physics_process(true)


## Cuánto está corrida la liana a esta altura (px): el niño se mece con ella.
func corrida_en(y: float) -> float:
	var alto := _dibujo.texture.get_height() * _dibujo.scale.y
	return _corre * clampf((y - (_dibujo.position.y - alto)) / alto, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	_t += delta
	_usada -= delta
	_fuerza = move_toward(_fuerza, _pide if _usada > 0.0 else 0.0, delta * (1.6 if _usada > 0.0 else 0.5))
	var alto := _dibujo.texture.get_height() * _dibujo.scale.y
	var vaiven := 0.45 - 0.55 * cos(_t * RITMO) + 0.12 * sin(_t * RITMO * 2.3)   # casi todo hacia afuera
	_corre = _hacia * minf(alto * CUANTO, TOPE) * _fuerza * vaiven
	(_dibujo.material as ShaderMaterial).set_shader_parameter("mece", _corre / _dibujo.scale.x)
	if _fuerza <= 0.0 and _usada <= 0.0:
		set_physics_process(false)
