class_name EventoJaguar
extends Node2D
## El final del mundo 1. En el camino recto, de golpe, el jaguar aparece por detrás y
## persigue al niño. Si lo alcanza, salta, lo derriba y se queda mirándolo (lo devuelve
## el lavado gris). Si el niño corre sin parar llega al Jasy Jateré: el jaguar lo ve,
## frena, se queda mirando, gira y se va. El Jasy Jateré se va y no vuelve.
## cfg: {disparo_x, jasy_x}

signal atrapo

var nino: Nino
var terreno: Terreno
var jaguar: Animado
var jasy: EventoJasy
var _disparo := 0.0
var _estado := "espera"     # espera, corre, salta, mira, frena, vuelve, listo
var _t := 0.0
var _vel := 0.0


func iniciar(cfg: Dictionary, n: Nino, t: Terreno) -> void:
	nino = n
	terreno = t
	_disparo = float(cfg["disparo_x"])
	jasy = EventoJasy.new()
	add_child(jasy)
	jasy.iniciar(float(cfg["jasy_x"]), n, t)
	jasy.se_fue.connect(func(): jasy = null)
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
				_vel = 260.0
				jaguar.visible = true
				jaguar.position.x = nx - 1100.0
				jasy.esperar = true
		"corre":
			if nx < _disparo - 200.0:   # el niño reapareció atrás: empieza de nuevo
				_reiniciar()
				return
			_vel = minf(470.0, _vel + 45.0 * delta)
			jaguar.position.x += _vel * delta
			jaguar.mirando = 1.0
			jaguar.poner("correr", -1, clampf(_vel / 400.0, 0.7, 1.2))
			if jasy and jasy.visible_en_pantalla and jasy.global_position.x - jaguar.position.x < 900.0:
				_estado = "frena"   # ve al Jasy Jateré
				_t = 0.0
			elif nino.activo and nx - jaguar.position.x < 110.0 and nino.global_position.y > _suelo(nx) - 60.0:
				_estado = "salta"
				_t = 0.0
		"salta":
			jaguar.poner("saltar", mini(5, int(_t * 12.0)))
			jaguar.position.x += 220.0 * delta * maxf(0.0, 1.0 - _t * 2.0)
			if _t > 0.25 and nino.activo:
				nino.atrapado(true)
			if _t > 0.6:
				_estado = "mira"
				_t = 0.0
		"mira":
			jaguar.poner("mirar_abajo")
			if _t > 1.6:
				atrapo.emit()
				_estado = "espera_vuelta"
		"espera_vuelta":
			if nino.activo and nx < _disparo - 200.0:
				_reiniciar()
		"frena":
			_vel = maxf(0.0, _vel - 900.0 * delta)
			jaguar.position.x += _vel * delta
			jaguar.poner("mirar_abajo" if _vel < 20.0 else "correr", 0 if _vel < 20.0 else -1)
			if _t > 2.2:   # gira y se va caminando; el Jasy Jateré ya puede irse
				_estado = "vuelve"
				jaguar.mirando = -1.0
				if jasy:
					jasy.esperar = false
		"vuelve":
			jaguar.position.x -= 90.0 * delta
			jaguar.poner("caminar")
			if nx - jaguar.position.x > 1600.0:
				jaguar.visible = false
				_estado = "listo"
	if jaguar.visible:
		jaguar.position.y = _suelo(jaguar.position.x) + 8.0


func _suelo(x: float) -> float:
	var y := terreno.altura_en(x)
	return 900.0 if is_nan(y) else y


func _reiniciar() -> void:
	_estado = "espera"
	jaguar.visible = false
	if jasy:
		jasy.esperar = false


## Está persiguiendo o atacando (los hombres no aparecen mientras tanto).
func ocupado() -> bool:
	return _estado in ["corre", "salta", "mira", "frena", "vuelve"]
