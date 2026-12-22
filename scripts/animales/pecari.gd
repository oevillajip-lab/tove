class_name Pecari
extends Node2D
## Un pecarí de la manada. Ninguno se mueve igual: tamaño, ritmo, reacción y velocidad
## al azar; algunos no persiguen; las crías siguen a su madre y nunca atacan.

enum Estado { LLEGA, BEBE, SE_VA, ALERTA, PERSIGUE, ESPERA, RODEA, HUYE }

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
var vel_huida := 0.0            # 0 = la suya
var por_arriba := false         # huyendo, una cuesta también se salta (no se van por la pendiente)
var cueva_x := INF              # huyendo, desde acá se mete en el cerro: pasa por detrás de la roca
var bebe_x := 0.0              # su lugar para tomar agua
var mirando := -1.0
var terreno: Terreno
var agua: Agua

var _t := 0.0
var _prox := 2.0
var _vel := 0.0
var _rodeo := 0.0              # lugar alrededor del niño cuando lo rodean
var _mordida := -1.0           # tiempo desde que llegó a morder (-1 = todavía no)
var _vy := 0.0                 # saltando un pozo
var _salto_vx := 0.0           # velocidad horizontal garantizada durante el salto de un barranco
var _en_aire := false
const SALTO := -580.0
const GRAVEDAD := 2000.0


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
			if absf(global_position.x - meta_x) < 6.0:   # llegó a su lugar para comer
				bebe_x = meta_x
				estado = Estado.BEBE
		Estado.HUYE:
			_ir(meta_x, vel_huida if vel_huida > 0.0 else velocidad * ritmo * 0.9, "correr")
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
			_rodeando = absf(global_position.x - _rodeo) > (8.0 if _rodeando else 40.0) and _mordida < 0.0
			if _rodeando:
				_ir(_rodeo, 160.0, "caminar")
				_al_suelo()
				return
			_vel = 0.0
			_morder(delta)
	if madre and estado != Estado.RODEA:      # la cría va pegada a la madre
		if _en_aire:
			global_position.x += mirando * _salto_vx * delta
			animado.mirando = mirando
			animado.poner("correr", -1, ritmo)
		else:
			var lugar := madre.global_position.x - madre.mirando * 34.0 * madre.tam
			var rapido := madre._vel > 200.0 or madre._en_aire
			if absf(global_position.x - lugar) > (6.0 if rapido else 30.0):
				_ir(lugar, maxf(520.0, vel_huida * 1.1) if rapido else 130.0, "correr" if rapido else "caminar")
			else:
				_vel = 0.0
				animado.poner("beber" if madre.estado == Estado.BEBE else "olfatear")
	_al_suelo()


## Persigue al niño hasta x; se frena si el niño quedó arriba (trepó).
## Corre a los saltitos (galope) y salta los pozos que encuentra.
func perseguir(x: float, delta: float) -> void:
	estado = Estado.PERSIGUE
	var en_agua := agua != null and agua.contiene(global_position.x)
	_vel = velocidad * ritmo * (0.75 if en_agua else 1.0)
	# ya llegó: espera parado (su secuencia de alerta entera); recién vuelve a correr si el niño se aleja bastante
	_espera = absf(x - global_position.x) < (70.0 if _espera else 14.0) and not _en_aire
	if _espera:
		_vel = 0.0
		animado.position.y = 0.0
		animado.poner("grunir" if int(_t * 1.5 + tam * 7.0) % 3 == 0 else "alerta", -1, 1.0)
		return
	mirando = signf(x - global_position.x)
	if not _en_aire and _pozo_adelante() and not _precipicio(global_position.x):
		_iniciar_salto_pozo(_vel)
	var vx := _salto_vx if _en_aire else _vel
	var paso_x := mirando * minf(vx * delta, absf(x - global_position.x))
	if not _en_aire and _muro_adelante(global_position.x + paso_x):
		_vel = 0.0
		animado.poner("alerta")
		return
	global_position.x += paso_x
	animado.mirando = mirando
	animado.poner("correr", -1, ritmo)
	if not _en_aire and not en_agua:   # galope: cada tranco un saltito
		animado.position.y = -absf(sin(_t * 5.5 * ritmo)) * 3.0 * tam


func _pozo_adelante() -> bool:
	var x := global_position.x + mirando * (CUERPO * 0.55 * tam + 24.0)
	var y := terreno.altura_en(x, global_position.y - 120.0)
	if por_arriba and _huyendo() and not is_nan(y) and terreno.es_cuesta(x, global_position.y - 120.0):
		return y - global_position.y > 22.0
	if not is_nan(y) and y - global_position.y < 160.0:
		for px in [x, global_position.x]:   # una cuesta se baja corriendo, hasta su pie
			if terreno.es_cuesta(px, global_position.y - 120.0):
				return false
	return is_nan(y) or y - global_position.y > 70.0


func _muro_adelante(sig_x: float) -> bool:
	var y := terreno.altura_en(sig_x, global_position.y - 120.0)
	return (not is_nan(y) and global_position.y - y > 110.0) or _precipicio(sig_x)


## El borde de un paredón alto sin otra orilla a la vista: frena, no se tira.
func _precipicio(sig_x: float) -> bool:
	var y0 := global_position.y - 200.0
	var y := terreno.altura_en(sig_x + mirando * 30.0, y0)
	if is_nan(y) or y - global_position.y < 300.0:
		return false
	for k in range(2, 40):
		var otra := terreno.altura_en(sig_x + mirando * k * 24.0, y0)
		if not is_nan(otra) and otra - global_position.y < 200.0:
			return false
	return true


## Calcula un salto largo que cruza entero el barranco (para adultos y crías por igual).
func _iniciar_salto_pozo(vel_base: float) -> void:
	_en_aire = true
	var destino_x := global_position.x + mirando * 300.0
	var destino_y := global_position.y
	var paso := 24.0
	var empezo_pozo := false
	for k in range(1, 40):
		var x := global_position.x + mirando * k * paso
		var y := terreno.altura_en(x, global_position.y - 200.0)
		if is_nan(y) or y - global_position.y > 70.0:
			empezo_pozo = true
		elif empezo_pozo:
			destino_x = x + mirando * 55.0
			destino_y = y + 10.0 * tam
			break
	var dist := maxf(absf(destino_x - global_position.x), 220.0)
	var t_vuelo := clampf(dist / maxf(vel_base, 440.0), 0.54, 1.15)
	_salto_vx = dist / t_vuelo
	var dy := destino_y - global_position.y
	_vy = minf((dy - 0.5 * GRAVEDAD * t_vuelo * t_vuelo) / t_vuelo, SALTO)


## Llegó al niño: una mordida hacia abajo (sacude la cabeza) y se queda quieto.
func _morder(delta: float) -> void:
	if _mordida < 0.0:
		_mordida = 0.0
		mirando = signf(_rodeo_mira) if _rodeo_mira != 0.0 else mirando
		animado.mirando = mirando
	_mordida += delta
	var t := _mordida - reaccion * 0.5      # cada uno a su tiempo
	animado.position.y = 0.0
	if t < 0.0:
		animado.poner("alerta")
	elif t < 0.45:
		animado.poner("beber", 0)
		var golpe := sin(t / 0.45 * PI)
		animado.position = Vector2(mirando * 8.0 * golpe, 6.0 * golpe)
	else:
		animado.position = Vector2.ZERO
		animado.poner("alerta", 0)


var _rodeo_mira := 0.0
var _espera := false           # esperando parado bajo el niño (con margen: no alterna correr/quieto)
var _rodeando := false         # yendo a su lugar alrededor del niño (con margen)


func rodear(x: float, mira: float) -> void:
	estado = Estado.RODEA
	_rodeo = x
	_rodeo_mira = mira
	_mordida = -1.0


func _huyendo() -> bool:
	return estado == Estado.HUYE or (madre != null and madre.estado == Estado.HUYE)


func _ir(x: float, vel: float, anim: String) -> void:
	if not _en_aire and _huyendo() and global_position.x > cueva_x - 90.0:
		z_index = 2                   # detrás de la roca: entra al cerro
		_vel = vel
		mirando = 1.0
		global_position.x += vel * get_physics_process_delta_time()
		animado.mirando = mirando
		animado.poner("correr", -1, ritmo)
		return
	if _en_aire:
		global_position.x += mirando * _salto_vx * get_physics_process_delta_time()
		animado.mirando = mirando
		animado.poner("correr", -1, ritmo)
		return
	var d := x - global_position.x
	if absf(d) < 4.0:
		_vel = 0.0
		return
	mirando = signf(d)
	if _pozo_adelante() and not _precipicio(global_position.x):   # nunca se cae: salta entero el barranco
		_iniciar_salto_pozo(maxf(vel, 440.0))
		global_position.x += mirando * _salto_vx * get_physics_process_delta_time()
		animado.mirando = mirando
		animado.poner("correr", -1, ritmo)
		return
	var paso_x := mirando * minf(vel * get_physics_process_delta_time(), absf(d))
	if _muro_adelante(global_position.x + paso_x):
		_vel = 0.0
		animado.poner("alerta")
		return
	_vel = vel
	global_position.x += paso_x
	animado.mirando = mirando
	animado.poner(anim, -1, ritmo)


## Ya estaba comiendo cuando se lo ve: con su pose puesta desde el primer cuadro.
func empezar_comiendo() -> void:
	estado = Estado.BEBE
	_prox = randf_range(0.2, 2.5)
	mirando = [-1.0, 1.0].pick_random()
	animado.mirando = mirando
	animado.poner(["beber", "olfatear", "alerta"].pick_random())


## Vuelve a su lugar, parado en el suelo (después de que atrapan al niño).
func reponer(x: float) -> void:
	global_position.x = x
	_en_aire = false
	_vy = 0.0
	_mordida = -1.0
	animado.position = Vector2.ZERO
	var y := terreno.altura_en(x)
	if not is_nan(y):
		global_position.y = y + 10.0 * tam


func _al_suelo() -> void:
	if z_index == 2:              # adentro del cerro: sigue derecho
		return
	var y := terreno.altura_en(global_position.x, global_position.y - 120.0)
	var suelo := NAN if is_nan(y) else y + (2.0 if agua and agua.contiene(global_position.x) else 10.0) * tam
	var dt := get_physics_process_delta_time()
	if global_position.y > 1450.0:   # por si acaso: nunca se pierde bajo tierra
		reponer(bebe_x)
		return
	if _en_aire or is_nan(suelo) or suelo - global_position.y > 12.0:   # en el aire: cae
		_en_aire = true
		_vy += GRAVEDAD * dt
		global_position.y += _vy * dt
		animado.position.y = 0.0
		if not is_nan(suelo) and global_position.y >= suelo and _vy > 0.0:
			global_position.y = suelo
			_en_aire = false
			_vy = 0.0
	else:
		global_position.y = suelo
