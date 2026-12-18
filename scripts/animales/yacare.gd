class_name Yacare
extends Node2D
## Un yacaré en un charco: solo asoman los ojos, la nariz y el lomo. Sigue despacio al
## niño desde el agua. Si el niño mete los pies en el charco cerca, sale de golpe y lo
## muerde: el niño se hunde y vuelve al último punto. El charco se cruza por la liana.
## cfg: {agua_x (un punto del charco)}

enum Estado { ACECHA, MUERDE }

const NADA := 55.0              # px/s acechando
const ATACA := 900.0            # px/s cuando sale
const ALCANCE := 300.0

const SUMERGE := 38.0          # px que va bajo la superficie (el agua, opaca, tapa patas y panza)
var _girando := false          # dando la vuelta (animación "girar")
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
	z_index = 2                  # detrás del agua (z 3): lo de abajo de la superficie no se ve
	animado = Animado.new()
	animado.cargar("res://animales/yacare")
	add_child(animado)
	global_position = Vector2((agua.x0 + agua.x1) / 2.0, agua.superficie + SUMERGE)   # hundido: asoman cabeza y lomo
	animado.poner("acecho")


func _physics_process(delta: float) -> void:
	if agua == null:
		return
	_t += delta
	var dx := nino.global_position.x - global_position.x
	match estado:
		Estado.ACECHA:
			if _girando:                       # da la vuelta en el agua; recién después nada
				if animado.is_playing():
					return
				_girando = false
				animado.mirando = -animado.mirando
			if absf(dx) > 40.0 and signf(dx) != animado.mirando and absf(dx) < 1200.0:
				_girando = true
				animado.poner("girar")
				animado.play("girar")
				return
			var antes := global_position.x
			if absf(dx) < 1200.0:
				global_position.x = clampf(global_position.x + clampf(dx, -NADA * delta, NADA * delta), agua.x0 + 90.0, agua.x1 - 90.0)
			animado.poner("nadar" if absf(global_position.x - antes) > 0.2 else "acecho")
			if nino.activo and not nino.trepando and nino.en_agua and absf(dx) < ALCANCE:
				estado = Estado.MUERDE
				_t = 0.0
				_mordio = false
				animado.mirando = signf(dx) if dx != 0.0 else 1.0
				animado.poner("morder")
				animado.play("morder")
		Estado.MUERDE:
			# la boca (unos 125 px adelante del ancla) va hasta el niño
			var meta := nino.global_position.x - animado.mirando * 125.0
			global_position.x = move_toward(global_position.x, meta, ATACA * delta)
			if not _mordio and animado.frame >= int(animado.datos["morder"].get("momento", 4)):
				_mordio = true
				_morder()
			if not animado.is_playing():
				estado = Estado.ACECHA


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
