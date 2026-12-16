class_name EventoJaguar
extends Node2D
## El final del mundo 1. En el camino recto suena a lo lejos el silbido del Jasy Jateré
## y aparece el jaguar por detrás. Si te alcanza, salta desde unos cuerpos y te derriba
## (vuelve el lavado gris). Si corrés bien y llegás al centro, vuelve el silbido, fuerte:
## el niño se queda quieto sin control mirando al Jasy Jateré; el jaguar frena, se queda
## un segundo, se da vuelta y huye. El Jasy Jateré se acerca un poco, te mira, se da
## vuelta y se va despacio; cuando sale de la pantalla, volvés a moverte.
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
		"espera":
			if nino.activo and nx > _disparo and jasy != null:
				_estado = "corre"
				_t = 0.0
				_vel = 650.0
				jaguar.visible = true
				jaguar.position.x = nx - 1500.0   # viene de lejos (fuera de la pantalla) y entra corriendo
				_silbar(-22.0)   # a lo lejos, antes de que aparezca
				Ambiente.tocar(self, "jaguar_rugido", -5.0)
		"corre":
			if nx < _disparo - 200.0:   # el niño reapareció atrás: empieza de nuevo
				_reiniciar()
				return
			if nx - jaguar.position.x < 900.0:   # ya se lo ve: persigue a la par
				_vel = move_toward(_vel, 470.0, 60.0 * delta)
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
			jaguar.poner("saltar", mini(5, int(f * 5.99)))
			if f > 0.7 and nino.activo:
				nino.atrapado(true)
			if f >= 1.0:
				_estado = "mira"
				_t = 0.0
		"mira":
			jaguar.poner("saltar", 5)   # echado encima, no se mueve más
			jaguar.z_index = 9          # delante del pasto y del niño: se ve que lo tiene
			if _t > 1.8:
				atrapo.emit()
				_estado = "espera_vuelta"
		"espera_vuelta":
			if nino.activo and nx < _disparo - 200.0:
				_reiniciar()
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
		var y := _suelo(jaguar.position.x) + (-2.0 if _estado == "mira" else 8.0)
		if _estado == "salta":
			y -= sin(minf(1.0, _t / 0.5) * PI) * 80.0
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
	return _estado in ["corre", "salta", "mira", "frena", "huye"]
