class_name Apertura
extends Node
## El comienzo del juego (Oscar, 22/12): se mira, no se juega, y no tiene cortes. El niño corre por
## lo alto de un peñasco con los hombres pisándole los talones, salta al vacío y cae de alto,
## pero no tanto como para matarse (Oscar, 23/12: la mitad). Ellos llegan al borde y se quedan mirando. Él cae parado, como en cualquier salto, pero viene tan
## fuerte que se le doblan las piernas y se va de boca (Oscar, 23/12: nunca caer de panza). Se levanta y recién ahí empieza el juego. Se ve una sola vez: muriendo después se vuelve al punto de control.
## cfg: {entrada_x, borde_x (la punta del peñasco), personas: [nombres]}

const IZQUIERDA := -420       # hasta dónde se ve a la izquierda jugando: el pie del peñasco
const ACOMODA := 4.5          # s que tarda la cámara en llegar a ese tope, mientras él se levanta
const DETRAS := [230.0, 330.0, 455.0]   # a cuánto lo siguen
const CAE := 1300.0           # la caída, algo más lenta que un salto: es larga y tiene que verse
const CAE_MAX := 980.0
const PISA := 0.24            # s que aguanta de pie, agachándose
const DOBLA := 6              # cuadro de "caer_frente" en que ya va de rodillas
const TIRADO := 0.7           # s en el suelo antes de moverse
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
var _tope := 0.0              # borde izquierdo de lo que se ve cuando empieza a levantarse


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
		"pisa":                                      # los pies primero: se agacha por el envión
			_hombres()
			_resbalar(delta, 260.0)
			nino.animado.poner("aterrizar_fuerte", 1 if _t < PISA * 0.4 else 2)
			_pegar()
			if _t > PISA:
				nino.animado.poner("caer_frente", DOBLA)
				nino.animado.play("caer_frente", 1.25)
				_pasar("rueda")
		"rueda":                                     # y se va hacia adelante
			_hombres()
			_resbalar(delta, 230.0)
			_pegar()
			if _t > 0.2 and _t - delta <= 0.2:
				Ambiente.tocar(mundo, "aterrizar", -9.0)
				_cam.temblar(4.0, 0.25)
			if not nino.animado.is_playing():
				_pasar("tirado")
		"tirado":
			_hombres()
			_pegar()
			if _t > TIRADO:
				_pasar("levanta")
				_cam.soltar(self)
				_cam.a_ras = true
				_tope = _cam.get_screen_center_position().x - _cam.get_viewport_rect().size.x * 0.5 / _cam.zoom.x
				nino.animado.poner("levantarse")
		"levanta":
			_acomodar()
			_pegar()
			if not nino.animado.is_playing():
				_terminar()


## El tope de la izquierda entra de a poco: puesto de golpe al final, la cámara pegaba un tirón
## (más grande cuanto más ancha la pantalla). Cuando vuelve el control ya está en su lugar.
func _acomodar() -> void:
	_cam.limit_left = roundi(lerpf(minf(_tope, IZQUIERDA), IZQUIERDA, smoothstep(0.0, ACOMODA, _t)))


func _pasar(fase: String) -> void:
	_fase = fase
	_t = 0.0


## Lo que todavía avanza por el suelo.
func _resbalar(delta: float, freno: float) -> void:
	_vel.x = move_toward(_vel.x, 0.0, freno * delta)
	nino.global_position.x += _vel.x * delta


func _caer(delta: float) -> void:
	_vel.y = minf(_vel.y + CAE * delta, CAE_MAX)
	_vel.x = move_toward(_vel.x, 165.0, 190.0 * delta)   # cae en el claro del pie, antes del helecho
	nino.global_position += _vel * delta
	var a := nino.animado
	a.poner("salto_corriendo", NinoAnim.cuadro_salto(_vel.y))
	a.position.y = -a.pies_en(a.animation, a.frame)
	var y := terreno.altura_en(nino.global_position.x, nino.global_position.y - 60.0)
	if _vel.y > 0.0 and nino.global_position.y >= y:
		a.position.y = Nino.HUNDIR
		a.poner("aterrizar_fuerte", 1)
		_pegar()
		nino.aterrizo.emit(nino.global_position, 1.0)
		_cam.temblar(9.0, 0.45)
		_cam.encuadrar(self, 60.0, 1.12, 0.0)
		_pasar("pisa")


## Tendido o levantándose: lo más bajo de su dibujo, siempre metido en el suelo.
func _pegar() -> void:
	var a := nino.animado
	var y := terreno.altura_en(nino.global_position.x, nino.global_position.y - 90.0)
	var parado := 1.0 if a.animation == "aterrizar_fuerte" else 0.0
	if a.animation == "levantarse":
		parado = smoothstep(0.45, 0.85, float(a.frame) / a.cantidad("levantarse"))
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
	_cam.a_ras = false
	_cam.limit_left = IZQUIERDA
