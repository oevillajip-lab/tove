class_name Apertura
extends Node
## El comienzo del juego (Oscar, 22/12): se mira, no se juega, y no tiene cortes. El niño corre por
## lo alto de un peñasco con los hombres pisándole los talones, salta al vacío y cae de alto,
## pero no tanto como para matarse (Oscar, 23/12: la mitad). Ellos llegan al borde y se quedan mirando. Él queda tirado un rato, se levanta, y recién
## ahí empieza el juego. Se ve una sola vez: muriendo después se vuelve al punto de control.
## cfg: {entrada_x, borde_x (la punta del peñasco), personas: [nombres]}

const IZQUIERDA := -420       # hasta dónde se ve a la izquierda jugando: el pie del peñasco
const DETRAS := [230.0, 330.0, 455.0]   # a cuánto lo siguen
const CAE := 1300.0           # la caída, algo más lenta que un salto: es larga y tiene que verse
const CAE_MAX := 980.0
const TIRADO := 2.4           # s en el suelo, contando el golpe
const CADERA := 62.0          # px de los pies a la cadera: cayendo, el dibujo cuelga de ella
const HUNDIDO := 15.0         # px que el cuerpo tendido se mete en la base: nunca parece flotar (parado, lo de siempre)

var cfg := {}
var nino: Nino
var mundo: Node2D
var terreno: Terreno
var personas: Array[Persona] = []
var _cam: Camara
var _fase := "corre"
var _t := 0.0
var _vel := Vector2.ZERO


func iniciar(datos: Dictionary, n: Nino, m: Node2D, t: Terreno) -> void:
	cfg = datos
	nino = n
	mundo = m
	terreno = t
	_cam = mundo.get_viewport().get_camera_2d() as Camara
	_comenzar()


## Para probar otras partes del mundo sin pasar por la apertura.
func saltear() -> void:
	for p in personas:
		p.queue_free()
	personas.clear()
	_terminar()


func _borde() -> float:
	return float(cfg.get("borde_x", -170.0))


func _comenzar() -> void:
	var x := float(cfg.get("entrada_x", -2300.0))
	nino.reaparecer(Vector2(x, terreno.altura_en(x, -4000.0) - 4.0))
	nino.activo = false
	nino.guion = 1.0
	_cam.limit_left = -10000
	_cam.encuadrar(self, 90.0, 0.86)
	_cam.global_position = _cam._destino()
	var i := 0
	for nombre in cfg.get("personas", ["hombre_machete", "hombre_linterna", "hombre_viejo"]):
		var p := Persona.new()
		mundo.add_child(p)
		p.iniciar(nombre)
		var px: float = x - DETRAS[i] - 60.0
		p.global_position = Vector2(px, terreno.altura_en(px, -4000.0))
		p.ir(_borde() - 45.0 - i * 78.0, Nino.CORRER + 8.0 - i * 3.0, "correr")
		personas.append(p)
		i += 1
	mundo.set("_oscuridad", 1.0)
	mundo.create_tween().tween_property(mundo, "_oscuridad", 0.0, 1.4)


func _physics_process(delta: float) -> void:
	_t += delta
	if nino.activo:              # alguien lo puso en otro lado (reaparecer): la escena se terminó
		_terminar()
	match _fase:
		"corre":
			if _t > 1.0 and _t - delta <= 1.0:
				Ambiente.tocar(mundo, "hombres_encuentran", -10.0)
			if nino.global_position.x >= _borde() - 12.0:
				nino.trepando = true                 # desde acá lo mueve la escena
				_vel = Vector2(Nino.CORRER, Nino.SALTO)
				_cam.encuadrar(self, 40.0, 0.86, -230.0)   # se ve hacia dónde cae
				_pasar("cae")
		"cae":
			_caer(delta)
			_hombres()
		"tirado":
			_pegar()
			if _t > TIRADO:
				_pasar("levanta")
				_cam.soltar(self)
				nino.animado.poner("levantarse")
		"levanta":
			_pegar()
			if not nino.animado.is_playing():
				_terminar()


func _pasar(fase: String) -> void:
	_fase = fase
	_t = 0.0


func _caer(delta: float) -> void:
	_vel.y = minf(_vel.y + CAE * delta, CAE_MAX)
	_vel.x = move_toward(_vel.x, 200.0, 150.0 * delta)   # cae en el claro del pie, antes del helecho
	nino.global_position += _vel * delta
	var a := nino.animado
	var abajo := 0.0                                  # hasta dónde llega el cuerpo
	if _vel.y < 60.0:
		a.poner("salto_corriendo")
	else:                                            # manotea en el aire
		a.poner("caer_alto")
		a.position.y = -CADERA
		abajo = a.pies_en("caer_alto", a.frame) - CADERA
	var y := terreno.altura_en(nino.global_position.x, nino.global_position.y - 60.0)
	if _vel.y > 0.0 and nino.global_position.y + abajo >= y:
		a.position.y = Nino.HUNDIR
		a.poner("impacto")
		_pegar()
		nino.aterrizo.emit(nino.global_position, 1.0)
		_cam.temblar(9.0, 0.45)
		_cam.encuadrar(self, 60.0, 1.12, 0.0)
		_pasar("tirado")


## Tendido o levantándose: lo más bajo de su dibujo, siempre metido en el suelo.
func _pegar() -> void:
	var a := nino.animado
	var y := terreno.altura_en(nino.global_position.x, nino.global_position.y - 90.0)
	var parado := smoothstep(0.45, 0.85, float(a.frame) / a.cantidad("levantarse")) if a.animation == "levantarse" else 0.0
	nino.global_position.y = y - a.pies_en(a.animation, a.frame) + lerpf(HUNDIDO, Nino.HUNDIR, parado) - a.position.y


## Llegan a la orilla, frenan y miran para abajo.
func _hombres() -> void:
	for i in personas.size():
		var p := personas[i]
		if absf(p.global_position.x - (_borde() - 45.0 - i * 78.0)) < 5.0 and not p.has_meta("llego"):
			p.set_meta("llego", true)
			p.poses_rodeo = [[0.35, ["inclinarse", "quieto", "inclinarse"][i]]]
			if i == 0:
				Ambiente.tocar(mundo, "hombres_se_quedan", -13.0)


func _terminar() -> void:
	_fase = "fin"
	set_physics_process(false)
	for p in personas:                               # quedaron allá arriba, fuera de la pantalla
		p.queue_free()
	personas.clear()
	nino.animado.speed_scale = 1.0
	nino.animado.position.y = Nino.HUNDIR
	nino.guion = 0.0
	nino.trepando = false
	nino.velocity = Vector2.ZERO
	nino.activo = true
	_cam.soltar(self)
	_cam.limit_left = IZQUIERDA
