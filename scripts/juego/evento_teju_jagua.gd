class_name EventoTejuJagua
extends Node2D
## Encuentro con el Teju Jagua (Mundo 3, Paso del Eco). Los mitos no hacen daño: asusta y
## con un gesto muestra qué hacer. Al llegar el niño, se corta el control y la cámara se abre:
## el Teju Jagua asoma en la cima, mira al niño con sus siete cabezas, empuja una roca que
## cae y queda trabada en el árbol (la pieza "cae" del grupo `roca`), mira un momento más y
## se retira. Recién ahí vuelve el control: con piedras de la pedrera se suelta la roca, que
## cae al pie del árbol y sirve de escalón para la primera rama.
## cfg: {tipo: "teju_jagua", disparo_x, disparo_y, radio, x, y (en la cima), roca (grupo)}

const ENCUADRE_ADELANTE := 320.0
const ENCUADRE_ZOOM := 0.75          # se abre la cámara: se ve la cima y el árbol
const MIRA := 1.6                    # s mirando antes de empujar
const DESPUES := 1.4                 # s mirando después de que la roca queda trabada
const VUELO := 1.0                   # s que tarda la roca en llegar al árbol

enum Paso { ASOMA, MIRA, EMPUJA, MIRA_2, SE_VA }

var nino: Nino
var animado: Animado
var paso := Paso.ASOMA
var _t := 0.0
var _roca := "teju_roca"
var _empujo := false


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
	z_index = 5
	animado = Animado.new()
	animado.cargar("res://mitos/teju_jagua")
	animado.mirando = 1.0                # el dibujo ya mira a la izquierda, hacia el niño
	add_child(animado)
	animado.poner("asomar")
	animado.modulate.a = 0.0
	nino.congelado = true                # el mito entra en acción: sin control
	nino.velocity.x = 0.0
	nino.mirando = signf(x - nino.global_position.x)
	var cam := get_viewport().get_camera_2d() as Camara
	if cam:
		cam.encuadrar(self, ENCUADRE_ADELANTE, ENCUADRE_ZOOM)
	Ambiente.tocar(self, "arbol_cae", -14.0, 0.42)


func _physics_process(delta: float) -> void:
	_t += delta
	match paso:
		Paso.ASOMA:
			animado.modulate.a = minf(1.0, _t / 0.6)
			if not animado.is_playing():
				_a(Paso.MIRA, "mirar")
		Paso.MIRA:
			if _t >= MIRA:
				_a(Paso.EMPUJA, "empujar")
		Paso.EMPUJA:
			if not _empujo and animado.frame >= animado.cantidad("empujar") / 2:
				_empujo = true
				_lanzar_roca()
			if not animado.is_playing():
				_a(Paso.MIRA_2, "mirar")
		Paso.MIRA_2:
			if _t >= VUELO + DESPUES:
				_a(Paso.SE_VA, "irse")
		Paso.SE_VA:
			animado.modulate.a = clampf(1.0 - (_t - 1.2) / 0.8, 0.0, 1.0)
			global_position.x += 30.0 * delta
			if animado.modulate.a <= 0.0:
				nino.congelado = false
				var cam := get_viewport().get_camera_2d() as Camara
				if cam:
					cam.soltar(self)
				queue_free()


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
