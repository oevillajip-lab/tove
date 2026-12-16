class_name EventoJaguar
extends Node2D
## El final del mundo 1. Cuando el niño pisa el suelo pasando la línea (después de la
## liana, nunca colgado), ruge el jaguar sin verse. Recién cuando el niño se mueve, el
## jaguar aparece saltando el barranco de atrás y lo persigue, más rápido que él: la
## carrera es tensa y lo va alcanzando justo hasta el Jasy Jateré. Si te alcanza antes,
## salta y te queda encima. Si llegás, suena el silbido fuerte, el niño queda quieto, el
## Jasy se levanta, el jaguar frena, mira, se da vuelta y huye.
## cfg: {disparo_x, jasy_x}

signal atrapo

const SILBIDO := preload("res://sonidos/jasy_silbido.ogg")
const SALTO := 240.0          # desde esta distancia el jaguar salta

var nino: Nino
var terreno: Terreno
var jaguar: Animado
var jasy: EventoJasy
var _disparo := 0.0
var _jasy_x := 0.0
var _estado := "espera"     # espera, corre, salta, mira, frena, huye, listo
var _t := 0.0
var _vel := 0.0
var _salto_desde := 0.0
var _salto_hasta := 0.0
var _br_dur := 0.9
var _inicio := 0.0


func iniciar(cfg: Dictionary, n: Nino, t: Terreno) -> void:
	nino = n
	terreno = t
	_disparo = float(cfg["disparo_x"])
	_jasy_x = float(cfg["jasy_x"])
	jasy = EventoJasy.new()
	add_child(jasy)
	jasy.iniciar(_jasy_x, n, t)
	jasy.se_fue.connect(_jasy_se_fue)
	jaguar = Animado.new()
	jaguar.cargar("res://animales/jaguar")
	jaguar.z_index = 5
	jaguar.visible = false
	add_child(jaguar)


func _physics_process(delta: float) -> void:
	_t += delta
	var nx := nino.global_position.x
	match _estado:
		"espera":   # pisó el suelo pasando la línea (no colgado de la liana): ruge, sin verse
			if nino.activo and nx > _disparo and nino.is_on_floor() and not nino._liana.colgado() and jasy != null:
				_estado = "ruge"
				_t = 0.0
				Ambiente.tocar(self, "jaguar_rugido", -4.0)
				_silbar(-22.0)   # el Jasy, muy a lo lejos
		"ruge":   # recién cuando el niño se mueve, aparece saltando el barranco de atrás
			if absf(nino.velocity.x) > 30.0 and _t > 0.4:
				_entrar(nx)
		"entra":   # el salto largo por encima del barranco
			var f := minf(1.0, _t / _br_dur)
			jaguar.position.x = lerpf(_salto_desde, _salto_hasta, f)
			jaguar.poner("saltar", mini(4, int(f * 4.99)))
			if f >= 1.0:
				_estado = "corre"
				_vel = 420.0
				_inicio = nx
		"corre":
			# lo va alcanzando: la distancia que deja se achica hasta casi tocarlo al llegar al Jasy
			var avance := clampf((nx - _inicio) / maxf(1.0, _jasy_x - 650.0 - _inicio), 0.0, 1.0)
			var deja := lerpf(520.0, SALTO + 25.0, avance)
			var gap := nx - jaguar.position.x
			_vel = clampf(maxf(nino.velocity.x, 0.0) + (gap - deja) * 2.5, 120.0, 560.0)
			if nino.velocity.x < 150.0:   # si se frena o vuelve, va directo a agarrarlo
				_vel = 540.0
			_avanzar(_vel * delta)
			jaguar.mirando = 1.0
			if _br.is_empty():
				jaguar.poner("correr", -1, clampf(_vel / 400.0, 0.7, 1.2))
			if nx > _jasy_x - 650.0:   # llegó al centro: aparece el Jasy Jateré, todo se detiene
				_estado = "frena"
				_t = 0.0
				nino.congelado = true
				nino.mirando = 1.0
				jasy.esperar = true
				_silbar(-3.0)
			elif nino.activo and nx - jaguar.position.x < SALTO and nino.global_position.y > _suelo(nx) - 60.0:
				_estado = "salta"
				_t = 0.0
				_salto_desde = jaguar.position.x
				_salto_hasta = nx - 10.0   # el cuerpo le queda encima
		"salta":   # un salto largo en arco: le cae encima y se queda echado sobre él
			var f := minf(1.0, _t / 0.5)
			jaguar.position.x = lerpf(_salto_desde, _salto_hasta, f)
			jaguar.poner("saltar", mini(4, int(f * 4.99)))   # en el aire, estirado; se echa recién al tocar
			if f > 0.7 and nino.activo:
				nino.atrapado(true)
			if f >= 1.0:
				_estado = "mira"
				_t = 0.0
				jaguar.poner("saltar", 5)   # cae encima y queda echado
				nino.animado.visible = false   # queda tapado debajo del jaguar
		"mira":
			jaguar.poner("saltar", 5)   # echado encima, no se mueve más
			jaguar.z_index = 9          # delante del pasto y del niño: se ve que lo tiene
			if _t > 1.8:
				atrapo.emit()
				_estado = "espera_vuelta"
		"espera_vuelta":
			pass
		"frena":   # frena detrás del niño, se queda un segundo mirando, y huye
			_vel = maxf(0.0, _vel - 1100.0 * delta)
			_avanzar(_vel * delta)
			if _br.is_empty():
				jaguar.poner("mirar_abajo" if _vel < 30.0 else "correr", 0 if _vel < 30.0 else -1)
			if _t > 1.4:
				_estado = "huye"
				jaguar.mirando = -1.0
				jasy.esperar = false
				jasy.acercarse()
		"huye":
			_avanzar(-520.0 * delta)
			if _br.is_empty():
				jaguar.poner("correr")
			if nx - jaguar.position.x > 1600.0:
				jaguar.visible = false
				_estado = "listo"
	if jaguar.visible:
		var y := _suelo(jaguar.position.x) + (-2.0 if _estado in ["mira", "salta"] else 8.0)   # aterriza a la misma altura en que queda
		if _estado == "salta":
			y -= sin(minf(1.0, _t / 0.5) * PI) * 80.0
		if _estado == "entra":   # el arco del salto sobre el barranco
			var f := minf(1.0, _t / _br_dur)
			y = lerpf(_suelo(_salto_desde), _suelo(_salto_hasta), f) + 8.0 - sin(f * PI) * 170.0
		if not _br.is_empty():   # saltando un pozo
			_br["t"] += delta
			var f := minf(1.0, _br["t"] / _br["dur"])
			jaguar.position.x = lerpf(_br["a"], _br["b"], f)
			y = lerpf(_suelo(_br["a"]), _suelo(_br["b"]), f) + 8.0 - sin(f * PI) * 70.0
			jaguar.poner("saltar", mini(3, int(f * 4.0)))
			if f >= 1.0:
				_br = {}
		jaguar.position.y = y


var _br := {}   # salto de un pozo: {a, b, t, dur}


## Corre por el suelo; si adelante hay un pozo, lo salta (nunca cae ni pasa por el aire).
func _avanzar(dx: float) -> void:
	if not _br.is_empty() or dx == 0.0:
		return
	var x := jaguar.position.x
	var dir := signf(dx)
	if not is_nan(terreno.altura_en(x + dx + dir * 45.0)):
		jaguar.position.x += dx
		return
	for s in range(60, 460, 20):
		var lx := x + dir * s
		if not is_nan(terreno.altura_en(lx)) and not is_nan(terreno.altura_en(lx + dir * 30.0)):
			_br = {"a": x, "b": lx + dir * 40.0, "t": 0.0, "dur": clampf((s + 40.0) / maxf(absf(dx) * 60.0, 300.0), 0.3, 0.7)}
			return
	jaguar.position.x += dx   # no hay dónde caer (no debería pasar en el camino)


## Aparece del otro lado del barranco que el niño acaba de cruzar y lo salta.
func _entrar(nx: float) -> void:
	var x := nx
	while x > nx - 1500.0 and not is_nan(terreno.altura_en(x)):   # el borde del barranco
		x -= 10.0
	var borde := x
	while x > borde - 1500.0 and is_nan(terreno.altura_en(x)):    # el otro lado
		x -= 10.0
	_salto_desde = x - 60.0
	_salto_hasta = borde + 90.0
	_br_dur = clampf((_salto_hasta - _salto_desde) / 700.0, 0.6, 1.1)
	jaguar.position.x = _salto_desde
	jaguar.mirando = 1.0
	jaguar.visible = true
	_estado = "entra"
	_t = 0.0


## El niño murió y reaparece: el jaguar vuelve a esperar (el niño no lo vio).
func reiniciar() -> void:
	if _estado in ["ruge", "entra", "corre", "salta", "mira", "espera_vuelta"]:
		_reiniciar()


func _jasy_se_fue() -> void:
	jasy = null
	nino.congelado = false   # vuelve el control


func _suelo(x: float) -> float:
	var y := terreno.altura_en(x)
	return 900.0 if is_nan(y) else y


func _reiniciar() -> void:
	_estado = "espera"
	jaguar.z_index = 5
	jaguar.visible = false
	if jasy:
		jasy.esperar = false


func _silbar(db: float) -> void:
	var a: Node = get_tree().get_first_node_in_group("ambiente")
	if a:
		a.sonar(SILBIDO, db)


## Está persiguiendo o atacando (los hombres no aparecen mientras tanto).
func ocupado() -> bool:
	return _estado in ["ruge", "entra", "corre", "salta", "mira", "frena", "huye"]
