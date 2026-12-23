class_name Yacare
extends Node2D
## Un yacaré en un charco: asoma del medio para arriba (lomo y cabeza). Sigue despacio al
## niño desde el agua y gira lento; si el niño salta cerca, levanta la cabeza con la boca
## abierta (nunca salta). Si el niño mete los pies en el charco cerca, sale de golpe y lo
## muerde: el niño se hunde y vuelve al último punto. El charco se cruza por la liana.
## cfg: {agua_x (un punto del charco), lugar_x (dónde espera; si no, en el medio)}

enum Estado { ACECHA, MUERDE, HUYE }

const NADA := 30.0              # px/s acechando: nada lento
const CABEZA := 5               # cuadro de "morder" con la cabeza más alta y la boca abierta
const ATACA := 900.0            # px/s cuando sale
const ALCANCE := 300.0

const SUMERGE := 12.0          # px que va bajo la superficie: el agua (opaca) tapa del medio para abajo
var _girando := false          # dando la vuelta (animación "girar")
var _giro := 0.0               # tiempo desde el último giro (no gira a cada rato)
var _nada := false             # nadando (con margen: no alterna nadar/quieto a cada cuadro)
var _asoma := 0.0              # > 0: con la cabeza levantada (segundos que le quedan)
var nino: Nino
var agua: Agua
var animado: Animado
var estado := Estado.ACECHA
var _t := 0.0
var _mordio := false


func iniciar(cfg: Dictionary, n: Nino, esc: Escena) -> void:
	nino = n
	agua = esc.agua_en(float(cfg.get("agua_x", 0)))
	if agua == null:
		queue_free()
		return
	add_to_group("yacares")
	z_index = 2                  # detrás del agua (z 3): lo de abajo de la superficie no se ve
	animado = Animado.new()
	animado.cargar("res://animales/yacare")
	add_child(animado)
	global_position = Vector2(float(cfg.get("lugar_x", (agua.x0 + agua.x1) / 2.0)), agua.superficie + SUMERGE)   # hundido: asoman cabeza y lomo
	animado.poner("acecho")


func _physics_process(delta: float) -> void:
	if agua == null:
		return
	_t += delta
	var dx := nino.global_position.x - global_position.x
	match estado:
		Estado.ACECHA:
			_giro += delta
			if _girando:                       # da la vuelta en el agua, despacio; recién después nada
				if animado.is_playing():
					return
				_girando = false
				_giro = 0.0
				animado.mirando = -animado.mirando
			if not nino.is_on_floor() and not nino.en_agua and absf(dx) < 400.0:
				_asoma = 1.4                   # saltó cerca: levanta la cabeza con la boca abierta
			if _asoma > 0.0:
				_asoma -= delta
				var sube := clampf(minf(1.4 - _asoma, _asoma) / 0.35, 0.0, 1.0)   # sube, se queda, baja
				animado.poner("morder", int(round(sube * CABEZA)))
			elif absf(dx) > 160.0 and absf(dx) < 1200.0 and signf(dx) != animado.mirando and _giro > 2.5:
				_girando = true
				animado.poner("girar")
				animado.play("girar")
				animado.speed_scale = 0.5
				return
			else:
				_nada = absf(dx) > (60.0 if _nada else 120.0) and absf(dx) < 1200.0
				var antes := global_position.x
				if _nada:
					global_position.x = clampf(global_position.x + signf(dx) * NADA * delta, agua.x0 + 90.0, agua.x1 - 90.0)
				var mueve := absf(global_position.x - antes) > 0.01
				animado.poner("nadar" if mueve else "acecho", -1, 0.6 if mueve else 1.0)
			if nino.activo and nino.en_agua and nino.pies_y() > agua.superficie - 6.0 and absf(dx) < ALCANCE:
				estado = Estado.MUERDE
				_t = 0.0
				_mordio = false
				_asoma = 0.0
				animado.mirando = signf(dx) if dx != 0.0 else 1.0
				animado.poner("morder", 0)
				animado.play("morder")
		Estado.HUYE:                       # nada rápido para el otro lado y se hunde
			animado.mirando = 1.0
			animado.poner("nadar", -1, 1.6)
			global_position.x += 250.0 * minf(1.0, _t) * delta
			global_position.y += 38.0 * maxf(0.0, _t - 1.2) * delta
			if _t > 4.0:
				queue_free()
		Estado.MUERDE:
			# la boca (unos 125 px adelante del ancla) va hasta el niño
			var meta := nino.global_position.x - animado.mirando * 125.0
			global_position.x = move_toward(global_position.x, meta, ATACA * delta)
			if not _mordio and animado.frame >= int(animado.datos["morder"].get("momento", 4)):
				_mordio = true
				_morder()
			if not animado.is_playing():
				estado = Estado.ACECHA


## Salió algo más grande que él: se va.
func irse() -> void:
	estado = Estado.HUYE
	_t = 0.0


func _morder() -> void:
	var p := nino.global_position
	var fx: Efectos = get_tree().get_first_node_in_group("efectos")
	if fx:
		fx.salpicar(Vector2(p.x, agua.superficie), "grande", 1.4)
	agua.onda(p.x, 1.6)
	Ambiente.tocar(self, "chapuzon", -4.0, 0.8)
	var cerca := absf(p.x - (global_position.x + animado.mirando * 125.0)) < 120.0
	if nino.activo and nino.en_agua and cerca:   # si salió del agua a tiempo, se salvó
		nino.morir()                   # primero: morir() no avisa si ya no está activo
		nino.atrapado(true)            # el gesto de muerte, rápido: lo tumba
		nino.animado.speed_scale = 1.8
		get_tree().create_timer(0.45).timeout.connect(func(): nino.animado.visible = false)   # y se lo lleva abajo
		var y0 := global_position.y
		var tw := create_tween()       # se sumerge con él: se lo comió
		tw.tween_interval(0.5)
		tw.tween_property(self, "global_position:y", y0 + 140.0, 1.0).set_ease(Tween.EASE_IN)
		tw.tween_interval(2.5)
		tw.tween_property(self, "global_position:y", y0, 1.5)
