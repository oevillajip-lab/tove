class_name Pecari
extends Node2D
## Un pecarí de la manada. Ninguno se mueve igual: tamaño, ritmo, reacción y velocidad
## al azar; algunos no persiguen; las crías siguen a su madre y nunca atacan.

enum Estado { LLEGA, BEBE, SE_VA, ALERTA, PERSIGUE, ESPERA, RODEA }

const CUERPO := 115.0          # largo de un pecarí adulto (px): la distancia se mide en cuerpos

var estado := Estado.LLEGA
var animado: Animado
var madre: Pecari = null
var tam := 1.0
var ritmo := 1.0
var reaccion := 0.4
var velocidad := 400.0         # más rápido que el niño (330)
var sigue := true
var meta_x := 0.0
var bebe_x := 0.0              # su lugar para tomar agua
var mirando := -1.0
var terreno: Terreno
var agua: Agua

var _t := 0.0
var _prox := 2.0
var _vel := 0.0
var _rodeo := 0.0              # lugar alrededor del niño cuando lo rodean


func iniciar(es_cria: bool, m: Pecari, t: Terreno, a: Agua) -> void:
	madre = m
	terreno = t
	agua = a
	tam = randf_range(0.5, 0.6) if es_cria else randf_range(0.82, 1.18)
	ritmo = randf_range(0.8, 1.2)
	reaccion = randf_range(0.15, 0.8)
	velocidad = randf_range(370.0, 440.0)
	sigue = not es_cria and randf() > 0.25
	animado = Animado.new()
	animado.cargar("res://animales/pecari")
	animado.tam = tam
	add_child(animado)
	z_index = 5


func es_cria() -> bool:
	return madre != null


func _physics_process(delta: float) -> void:
	_t += delta
	match estado:
		Estado.LLEGA:
			_ir(meta_x, 120.0 * ritmo, "caminar")
			if absf(global_position.x - meta_x) < 6.0:
				estado = Estado.BEBE
		Estado.SE_VA:
			_ir(meta_x, 110.0 * ritmo, "caminar")
		Estado.BEBE:
			_vel = 0.0
			_prox -= delta
			if _prox <= 0.0:   # toman agua, olfatean, levantan la cabeza
				_prox = randf_range(1.5, 3.5)
				animado.poner(["beber", "beber", "beber", "olfatear", "alerta"].pick_random())
		Estado.ALERTA, Estado.ESPERA:
			_vel = 0.0
			animado.poner("grunir" if int(_t * 1.5 + tam * 7.0) % 3 == 0 else "alerta")
		Estado.RODEA:
			if absf(global_position.x - _rodeo) > 8.0:
				_ir(_rodeo, 220.0, "caminar")
				_al_suelo()
				return
			_vel = 0.0
			_prox -= delta
			if _prox <= 0.0:   # cabeza gacha, alboroto
				_prox = randf_range(0.1, 0.25)
				animado.poner(["beber", "olfatear", "grunir"].pick_random())
			animado.position.x = randf_range(-5, 5)
	if madre and estado != Estado.RODEA:      # la cría va pegada a la madre
		var lugar := madre.global_position.x - madre.mirando * 34.0 * madre.tam
		var rapido := madre._vel > 200.0
		_ir(lugar, 520.0 if rapido else 130.0, "correr" if rapido else "caminar")
		if absf(global_position.x - lugar) < 6.0:
			animado.poner("beber" if madre.estado == Estado.BEBE else "olfatear")
	_al_suelo()


## Persigue al niño hasta x; se frena si el niño quedó arriba (trepó).
func perseguir(x: float, delta: float) -> void:
	estado = Estado.PERSIGUE
	var en_agua := agua != null and agua.contiene(global_position.x)
	_vel = velocidad * ritmo * (0.75 if en_agua else 1.0)
	mirando = signf(x - global_position.x)
	global_position.x += mirando * minf(_vel * delta, absf(x - global_position.x))
	animado.mirando = mirando
	animado.poner("correr", -1, ritmo)


func rodear(x: float, _mira: float) -> void:
	estado = Estado.RODEA
	_rodeo = x


func _ir(x: float, vel: float, anim: String) -> void:
	var d := x - global_position.x
	if absf(d) < 4.0:
		_vel = 0.0
		return
	mirando = signf(d)
	_vel = vel
	global_position.x += mirando * minf(vel * get_physics_process_delta_time(), absf(d))
	animado.mirando = mirando
	animado.poner(anim, -1, ritmo)


func _al_suelo() -> void:
	var y := terreno.altura_en(global_position.x, global_position.y - 120.0)
	if not is_nan(y):
		global_position.y = y + (2.0 if agua and agua.contiene(global_position.x) else 10.0) * tam
