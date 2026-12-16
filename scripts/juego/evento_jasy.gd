class_name EventoJasy
extends Node2D
## El Jasy Jateré, parado en medio del camino, mirando al niño. No ataca. Si el niño se
## acerca, se da vuelta y se va caminando; si el niño corre, camina más rápido: nunca
## se lo alcanza. Se pierde fuera de la pantalla y no vuelve (hasta el final del juego).

signal se_fue

const CERCA := 420.0

var nino: Nino
var animado: Animado
var visible_en_pantalla := false
var esperar := false             # mientras el jaguar persigue, se queda parado mirando
var _yendo := false
var _hacia := 1.0                # para dónde se va (lejos del niño)
var _espero := false
var _t := 0.0
var _terreno: Terreno


func iniciar(x: float, n: Nino, t: Terreno) -> void:
	nino = n
	_terreno = t
	z_index = 5
	animado = Animado.new()
	animado.cargar("res://personajes/jasy_jatere")
	add_child(animado)
	animado.poner("frente", 0)
	animado.position.y = 8.0
	global_position = Vector2(x, 0)
	_apoyar()


func _apoyar() -> void:
	var y := _terreno.altura_en(global_position.x)
	if not is_nan(y):
		global_position.y = y


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	var en_pantalla := cam != null and absf(global_position.x - cam.get_screen_center_position().x) < 1000.0
	visible_en_pantalla = en_pantalla
	var d := global_position.x - nino.global_position.x
	if esperar:
		_espero = true
	elif _espero and not _yendo:   # el jaguar ya se fue: al rato se va él también
		_t += delta
	if not _yendo and not esperar and (absf(d) < CERCA or _t > 1.5):
		_yendo = true   # se da vuelta y se va, lejos del niño
		_hacia = 1.0 if d >= 0.0 else -1.0
		animado.mirando = _hacia
	if _yendo:
		var apura := absf(nino.velocity.x) > 200.0 and absf(d) < 700.0
		var vel := 380.0 if apura else 75.0
		global_position.x += _hacia * vel * delta
		animado.poner("caminar", -1, 2.2 if apura else 0.9)
		_apoyar()
		if not en_pantalla and absf(d) > 900.0:
			se_fue.emit()
			queue_free()
