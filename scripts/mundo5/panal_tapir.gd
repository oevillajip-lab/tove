class_name PanalTapir
extends Node2D
## Tramo 2 del Mundo 5: un tapir duerme bajo un panal de avispas (kava).
## Detrás, una roca sostiene un árbol inclinado hacia la derecha (raíces flojas).
## Si golpeás el panal con una piedra estando al descubierto, las avispas te persiguen.
## Si te agachás / refugiás bajo el alero (x < alero_x) y acertás al panal, el enjambre
## cae sobre el tapir, que huye a ciegas, embiste la roca y libera el árbol, que cae
## hacia la derecha (hacia donde ya estaba inclinado) formando la rampa.
## cfg: {tipo: "panal_tapir", x, y, alero_x, tapir_x, arbol_x, largo_rampa}

enum Estado { QUIETO, AVISPAS_NINO, AVISPAS_TAPIR, RESUELTO }

var nino: Nino
var _estado := Estado.QUIETO
var _alero_x := 0.0
var _panal: Sprite2D
var _avispas: CPUParticles2D
var _tapir: Animado
var _roca: Sprite2D
var _arbol: Node2D
var _rampa_col: StaticBody2D
var _t := 0.0


func iniciar(cfg: Dictionary, n: Nino, _terreno: Terreno = null) -> void:
	nino = n
	position = Vector2(float(cfg["x"]), float(cfg["y"]))
	_alero_x = float(cfg.get("alero_x", position.x - 320.0))
	z_index = 5
	add_to_group("blancos")

	# Panal de avispas colgado directamente de la rama del árbol (sin flotar)
	_panal = Silueta.crear("res://objetos/panal.png", 64.0)
	_panal.offset = Vector2(-_panal.texture.get_width() * 0.5, 0.0)
	_panal.position = Vector2(-115.0, -238.0)
	add_child(_panal)

	# Nubecita de avispas zumbando alrededor del panal
	_avispas = CPUParticles2D.new()
	_avispas.amount = 22
	_avispas.lifetime = 0.8
	_avispas.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_avispas.emission_sphere_radius = 38.0
	_avispas.gravity = Vector2.ZERO
	_avispas.initial_velocity_min = 15.0
	_avispas.initial_velocity_max = 45.0
	_avispas.scale_amount_min = 2.5
	_avispas.scale_amount_max = 4.0
	_avispas.color = Color.BLACK
	_avispas.position = _panal.position + Vector2(0, 32.0)
	add_child(_avispas)

	# Tapir descansando debajo del panal
	_tapir = Animado.new()
	_tapir.cargar("res://animales/tapir")
	_tapir.tam = 1.05
	_tapir.mirando = 1.0
	_tapir.position = Vector2(float(cfg.get("tapir_x", position.x)) - position.x, 11.0)
	_tapir.poner("correr", 0)
	add_child(_tapir)

	# Roca que traba el árbol inclinado hacia la derecha
	var ax := float(cfg.get("arbol_x", position.x + 260.0)) - position.x
	_roca = Silueta.crear("res://objetos/piedras/piedra_4.png", 76.0)
	_roca.offset = Vector2(-_roca.texture.get_width() * 0.5, -_roca.texture.get_height() * 0.85)
	_roca.position = Vector2(ax + 38.0, 8.0)
	add_child(_roca)

	# Árbol real inclinado YA hacia la derecha (-28° desde la vertical -> cae naturalmente a la derecha!)
	_arbol = Node2D.new()
	_arbol.position = Vector2(ax, 14.0)
	_arbol.rotation_degrees = 26.0    # inclinado a la derecha: solo puede caer a la derecha
	add_child(_arbol)
	var sp := Silueta.crear("res://vegetacion/arboles/trepar_2.png", 440.0)
	sp.offset = Vector2(-sp.texture.get_width() * 0.5, -sp.texture.get_height() * 0.92)
	_arbol.add_child(sp)

	# Colisión de rampa (inactiva hasta que el árbol cae)
	_rampa_col = StaticBody2D.new()
	_rampa_col.collision_layer = 0
	var col := CollisionPolygon2D.new()
	col.polygon = PackedVector2Array([
		Vector2(-15, -16), Vector2(360, -210), Vector2(380, -175), Vector2(0, 14)
	])
	_rampa_col.add_child(col)
	_rampa_col.position = Vector2(ax, 10.0)
	add_child(_rampa_col)


## Una piedra golpea el panal de avispas.
func golpeado(pos: Vector2) -> bool:
	if _estado != Estado.QUIETO:
		return false
	if to_global(_panal.position + Vector2(0, 32.0)).distance_to(pos) > 78.0:
		return false
	Ambiente.tocar(self, "hojas", -4.0, 1.6)
	var protegido := nino.global_position.x <= _alero_x + 40.0 or nino.sigilo()
	if not protegido:
		# Al descubierto: las avispas te espantan hacia atrás para que busques el alero
		_estado = Estado.AVISPAS_NINO
		_t = 0.0
		_avispas.emission_sphere_radius = 60.0
		return true
	# Protegido / agachado: el enjambre cae sobre el tapir
	_estado = Estado.AVISPAS_TAPIR
	_t = 0.0
	remove_from_group("blancos")
	_desatar_reaccion()
	return true


func _desatar_reaccion() -> void:
	var tw := create_tween()
	# 1) El panal se sacude y el enjambre baja sobre el tapir
	tw.tween_property(_avispas, "position", _tapir.position + Vector2(0, -45.0), 0.55).set_trans(Tween.TRANS_SINE)
	# 2) El tapir huye a ciegas hacia la derecha y embiste la roca
	tw.tween_callback(func():
		Ambiente.tocar(self, "pecari_alarma", -6.0, 0.75)
		_tapir.poner("correr", -1, 1.35))
	tw.tween_property(_tapir, "position:x", _roca.position.x - 10.0, 0.55).set_ease(Tween.EASE_IN)
	# 3) Impacto en la roca: sale rodando y el árbol cae hacia la derecha (a favor de su inclinación)
	tw.tween_callback(func():
		Ambiente.tocar(self, "arbol_cae", -4.0, 0.85)
		var cam := get_viewport().get_camera_2d()
		if cam and cam.has_method("temblar"):
			cam.temblar(6.0, 0.45)
		PiedrasQueCaen.polvo(self, to_global(_roca.position), 80.0, 14))
	tw.tween_property(_roca, "position", _roca.position + Vector2(220.0, 40.0), 0.65).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_roca, "rotation", 4.2, 0.65)
	tw.parallel().tween_property(_tapir, "position:x", _roca.position.x + 1100.0, 1.8)
	tw.parallel().tween_property(_arbol, "rotation_degrees", 60.0, 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		_rampa_col.collision_layer = Nino.CAPA_SUELO
		_estado = Estado.RESUELTO
		_tapir.queue_free())


func _physics_process(delta: float) -> void:
	if _estado == Estado.AVISPAS_NINO:
		_t += delta
		_avispas.position = _avispas.position.lerp(to_local(nino.global_position + Vector2(0, -90)), delta * 5.0)
		if _t > 0.35 and _t < 1.35 and nino.activo:
			nino.guion = -1.0
		elif _t >= 1.35:
			nino.guion = 0.0
			_estado = Estado.QUIETO
			_avispas.emission_sphere_radius = 38.0
			_avispas.position = _panal.position + Vector2(0, 32.0)
