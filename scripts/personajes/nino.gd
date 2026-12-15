class_name Nino
extends CharacterBody2D
## El niño: movimiento, saltos y elección de animación.
## Trepar y bajar bordes están en NinoTrepar. Las animaciones salen de
## personajes/nino/animaciones/ (una carpeta por movimiento).

signal murio

const CAMINAR := 210.0
const CORRER := 420.0
const SIGILO := 105.0
const TIEMPO_A_CORRER := 0.55   # segundos apretando para pasar de caminar a correr
const ACELERACION := 2200.0
const FRENADO := 3000.0
const CONTROL_AIRE := 1300.0
const SALTO := -960.0
const GRAVEDAD := 2700.0
const CAIDA_MAX := 1700.0
const TIEMPO_COYOTE := 0.1
const TIEMPO_BUFFER := 0.12
const LIMITE_CAIDA := 1700.0
const HUNDIR := 12.0            # los pies quedan dentro del pasto

var mirando := 1.0
var activo := true
var en_sigilo := false
var trepando := false
var objeto_en_mano: Node2D = null
var animado: Animado

var _apretado := 0.0
var _coyote := 0.0
var _buffer := 0.0
var _corto := true
var _salto_anim := "salto_quieto"
var _aterrizaje := 0.0
var _en_aire := false
var _trepar: NinoTrepar


func _ready() -> void:
	var forma := CapsuleShape2D.new()
	forma.radius = 20
	forma.height = 128
	var col := CollisionShape2D.new()
	col.shape = forma
	col.position = Vector2(0, -64)
	add_child(col)
	floor_snap_length = 14.0
	floor_max_angle = deg_to_rad(50)
	animado = Animado.new()
	animado.cargar("res://personajes/nino/animaciones")
	animado.position.y = HUNDIR
	add_child(animado)
	_trepar = NinoTrepar.new()
	add_child(_trepar)
	_trepar.iniciar(self)


func _physics_process(delta: float) -> void:
	if trepando:
		return
	var eje := Input.get_axis("izquierda", "derecha") if activo else 0.0
	_apretado = _apretado + delta if absf(eje) > 0.1 else 0.0
	if absf(eje) > 0.1:
		mirando = signf(eje)

	if is_on_floor():
		_coyote = TIEMPO_COYOTE
	else:
		_coyote -= delta
		velocity.y = minf(velocity.y + GRAVEDAD * delta, CAIDA_MAX)

	_buffer = TIEMPO_BUFFER if activo and Input.is_action_just_pressed("saltar") else _buffer - delta
	if _buffer > 0.0 and _coyote > 0.0:
		_saltar()
	if not _corto and not Input.is_action_pressed("saltar") and velocity.y < 0.0:
		velocity.y *= 0.5
		_corto = true

	var tope := SIGILO if en_sigilo else (CORRER if _apretado > TIEMPO_A_CORRER else CAMINAR)
	var acel := ACELERACION if is_on_floor() else CONTROL_AIRE
	if absf(eje) < 0.1 and is_on_floor():
		acel = FRENADO
	velocity.x = move_toward(velocity.x, eje * tope, acel * delta)

	move_and_slide()
	if activo and _trepar.intentar(eje):
		return
	if global_position.y > LIMITE_CAIDA and activo:
		morir()


func _saltar() -> void:
	velocity.y = SALTO
	_buffer = 0.0
	_coyote = 0.0
	_corto = false
	_salto_anim = "salto_corriendo" if absf(velocity.x) > 300.0 else "salto_quieto"


func _process(delta: float) -> void:
	if not trepando:
		_animar(delta)
	if objeto_en_mano:
		objeto_en_mano.global_position = global_position + Vector2(26 * mirando, -70)


func _animar(delta: float) -> void:
	animado.mirando = mirando
	var vx := absf(velocity.x)
	if not is_on_floor():
		_en_aire = true
		var c := 1 if velocity.y < -500.0 else (2 if velocity.y < -150.0 else (3 if velocity.y < 250.0 else 4))
		animado.poner(_salto_anim, c)
		return
	if _en_aire:
		_en_aire = false
		_aterrizaje = 0.12
	if _aterrizaje > 0.0:
		_aterrizaje -= delta
		animado.poner(_salto_anim, 5)
	elif vx < 15.0:
		animado.poner("quieto", 0)
	elif en_sigilo:
		animado.poner("sigilo", -1, vx / SIGILO)
	elif vx > (CAMINAR + CORRER) / 2.0:
		animado.poner("correr", -1, vx / CORRER)
	else:
		animado.poner("caminar", -1, vx / CAMINAR)


func morir() -> void:
	if not activo:
		return
	activo = false
	murio.emit()


func reaparecer(pos: Vector2) -> void:
	global_position = pos
	velocity = Vector2.ZERO
	trepando = false
	activo = true
