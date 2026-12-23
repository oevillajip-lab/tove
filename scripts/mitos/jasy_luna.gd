class_name JasyLuna
extends Animado
## El Jasy Jateré que ayuda con su polvo de luna: llega corriendo, se inclina, levanta la vara al cielo
## y la tiende sobre el niño; de la punta cae el polvo. Después se va, o se deshace en polvo de luna.

const PUNTA := Vector2(75, -150)     # la punta de la vara tendida, mirando a la derecha
const CIELO := Vector2(22, -186)     # ... y levantada
const CAE_EL_POLVO := 2.75           # segundo del gesto en que lo echa
const GESTO := 4.2

var nino: Nino
var terreno: Terreno
var _t := 0.0
var _cae := 0.0                      # el salto en los barrancos
var _brillo := false


func iniciar(n: Nino, t: Terreno) -> void:
	nino = n
	terreno = t
	cargar("res://personajes/jasy_jatere")
	z_index = 5
	visible = false


func poner_en(x: float, mira: float) -> void:
	visible = true
	modulate.a = 1.0
	mirando = mira
	position.x = x
	_t = 0.0
	_cae = 0.0
	_brillo = false
	_apoyar()
	poner("bendecir", 0)


func _apoyar() -> void:
	var y := terreno.altura_en(position.x, nino.global_position.y - 300.0)
	if not is_nan(y):
		position.y = y + 4.0


## Corre hasta ahí; avisa cuando llegó.
func llegar(x: float, delta: float) -> bool:
	position.x = move_toward(position.x, x, 330.0 * delta)
	_apoyar()
	poner("correr")
	_t = 0.0
	return position.x == x


## El gesto entero. Devuelve true en el momento en que echa el polvo.
func bendecir(delta: float) -> bool:
	_t += delta
	poner("bendecir", mini(int(_t * 15.0), cantidad("bendecir") - 1))
	if _t > 1.8 and not _brillo:                 # la vara en alto toma la luz de la luna
		_brillo = true
		PolvoLuna.echar(get_parent(), position + CIELO * Vector2(mirando, 1), position + (CIELO + Vector2(8, -40)) * Vector2(mirando, 1))
	if _t - delta < CAE_EL_POLVO and _t >= CAE_EL_POLVO:
		PolvoLuna.echar(get_parent(), position + PUNTA * Vector2(mirando, 1), nino.global_position + Vector2(0, -90))
		return true
	return false


func termino() -> bool:
	return _t >= GESTO


## Se va adelante, saltando los barrancos, hasta perderse.
func irse(delta: float) -> void:
	if not visible:
		return
	if position.x > nino.global_position.x + 1500.0:
		visible = false
		return
	mirando = 1.0
	poner("correr")
	position.x += 740.0 * delta
	var y := terreno.altura_en(position.x + 30.0, nino.global_position.y - 300.0)
	if is_nan(y) and _cae == 0.0:
		_cae = -330.0
	if _cae != 0.0:
		_cae += 1900.0 * delta
		position.y += _cae * delta
		if _cae > 0.0 and not is_nan(y) and position.y >= y:
			_cae = 0.0
	if _cae == 0.0:
		_apoyar()


## Se deshace en polvo de luna, ahí donde está.
func desvanecerse() -> void:
	for i in 3:
		PolvoLuna.echar(get_parent(), position + Vector2(0, -30 - i * 34), position + Vector2(randf_range(-60, 60), -190))
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.9)
	tw.tween_callback(func(): visible = false)
