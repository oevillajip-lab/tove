class_name EventoTejuJagua
extends Node2D
## Encuentro con el Teju Jagua (Mundo 3, Paso del Eco). Los mitos no hacen daño: asusta y
## con un gesto muestra qué hacer. Al llegar el niño, se corta el control y la cámara se abre:
## el Teju Jagua asoma en la cima, mira al niño con sus siete cabezas, empuja una roca que
## cae y queda trabada en el árbol (la pieza "cae" del grupo `roca`), mira un momento más,
## gira y se va caminando por la cima hasta salir de cuadro (no desaparece). La cámara sube y
## se abre mientras actúa, así se lo ve entero. Recién ahí vuelve el control: con piedras de la pedrera se suelta la roca, que
## cae al pie del árbol y sirve de escalón para la primera rama.
## cfg: {tipo: "teju_jagua", disparo_x, disparo_y, radio, x, y (en la cima), roca (grupo)}

const ENCUADRE_ADELANTE := 320.0
const ENCUADRE_ZOOM := 0.75          # se abre la cámara: se ve la cima y el árbol
const ENCUADRE_SUBE := 330.0         # y sube: el Teju Jagua entero, arriba de la cima
const CAMINA := 70.0                 # px/s yéndose (sin apuro)
const HUNDIDO := 220.0               # px debajo del borde de la cima al empezar
const MIRA := 2.2                    # s mostrándose con calma antes de acercarse a la roca
const ACERCA := 1.1                  # s acercándose despacio a la roca
const DESPUES := 1.6                 # s mirando después de que la roca queda trabada
const VUELO := 2.4                   # s: rueda con esfuerzo, cae con ruido, rebota y se traba

enum Paso { ASOMA, MIRA, ACERCA, EMPUJA, MIRA_2, GIRA, SE_VA }

var nino: Nino
var animado: Animado
var paso := Paso.ASOMA
var _t := 0.0
var _roca := "teju_roca"
var _empujo := false
var _piso := 0.0
var _vel := 0.0


func iniciar(cfg: Dictionary, n: Nino, esc: Escena) -> void:
	nino = n
	_roca = String(cfg.get("roca", _roca))
	var r := n.get_tree().get_first_node_in_group(_roca) as Node2D
	if r and r.visible:                  # ya pasó (el niño murió y volvió): no aparece de nuevo
		set_physics_process(false)
		queue_free.call_deferred()
		return
	var x := float(cfg.get("x", 0))
	global_position = Vector2(x, esc.terreno.altura_en(x, float(cfg.get("y", 0)) - 200.0) + 8.0)
	z_index = 3                          # detrás de la tierra (z 4): asoma desde atrás del borde de la cima
	animado = Animado.new()
	animado.cargar("res://mitos/teju_jagua")
	animado.mirando = 1.0                # el dibujo ya mira a la izquierda, hacia el niño
	animado.giro_suave = 0.65            # giro lento y pesado
	add_child(animado)
	animado.poner("asomar")
	_piso = global_position.y
	global_position.y += HUNDIDO         # empieza escondido detrás del borde de la cima
	nino.congelado = true                # el mito entra en acción: sin control
	nino.velocity.x = 0.0
	nino.mirando = signf(x - nino.global_position.x)
	var cam := get_viewport().get_camera_2d() as Camara
	if cam:
		cam.encuadrar(self, ENCUADRE_ADELANTE, ENCUADRE_ZOOM, ENCUADRE_SUBE)
	Ambiente.tocar(self, "arbol_cae", -14.0, 0.42)


func _physics_process(delta: float) -> void:
	_t += delta
	match paso:
		Paso.ASOMA:                          # sube desde atrás del borde, no aparece de la nada
			global_position.y = lerpf(_piso + HUNDIDO, _piso, minf(1.0, _t / 1.4))
			if not animado.is_playing() and _t >= 1.4:
				_a(Paso.MIRA, "mirar")
		Paso.MIRA:
			if _t >= MIRA:
				_a(Paso.ACERCA, "caminar")
		Paso.ACERCA:                         # se acerca despacio a la roca grande antes de empujarla
			global_position.x -= CAMINA * 0.65 * delta
			if _t >= ACERCA:
				_a(Paso.EMPUJA, "empujar")
				animado.speed_scale = 0.72   # empuje pausado y con esfuerzo
		Paso.EMPUJA:
			if not _empujo and animado.frame >= animado.cantidad("empujar") / 3:
				_empujo = true
				_lanzar_roca()
			if not animado.is_playing():
				animado.speed_scale = 1.0
				_a(Paso.MIRA_2, "mirar")
		Paso.MIRA_2:
			if _t >= VUELO + DESPUES:
				_a(Paso.GIRA, "mirar")
				animado.stop()
		Paso.GIRA:                           # un momento quieto y se da vuelta suavemente
			if _t >= 0.6:
				animado.mirando = -1.0
				_vel = 0.0
				_a(Paso.SE_VA, "caminar")
		Paso.SE_VA:                          # se va caminando por la cima hasta salir de cuadro
			if not animado.girando():
				_vel = move_toward(_vel, CAMINA, 90.0 * delta)
				global_position.x += _vel * delta
			if _fuera_de_cuadro():
				nino.congelado = false
				var cam := get_viewport().get_camera_2d() as Camara
				if cam:
					cam.soltar(self)
				queue_free()


func _fuera_de_cuadro() -> bool:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return _t > 8.0
	var medio := get_viewport_rect().size.x / cam.zoom.x / 2.0
	return global_position.x - 260.0 > cam.get_screen_center_position().x + medio or _t > 14.0


func _a(p: Paso, anim: String) -> void:
	paso = p
	_t = 0.0
	animado.poner(anim)


## La roca sale de delante de sus patas y vuela hasta trabarse en el árbol.
func _lanzar_roca() -> void:
	var roca := get_tree().get_first_node_in_group(_roca)
	if roca and roca.has_method("traer"):
		roca.traer(global_position + Vector2(-190, -40), VUELO)
	Ambiente.tocar(self, "rama_cruje", -2.0, 0.5)
