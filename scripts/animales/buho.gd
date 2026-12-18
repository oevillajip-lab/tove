class_name Buho
extends Node2D
## El ñakurutú, parado sobre una roca o un tocón (sólidos: el suelo los incluye).
## Es un animal bueno: cuando el niño se acerca, ulula dos veces (avisa que adelante
## hay peligro) y, si llega muy cerca o hace ruido, se va volando.
## cfg: {x}

enum Estado { POSADO, ULULA, VUELA }

var nino: Nino
var animado: Animado
var estado := Estado.POSADO
var _ululo := 0
var _t := 0.0
var _vel := Vector2.ZERO
var _terreno: Terreno
var _apoyado := false
var _desde := -500.0                 # varios pisos: se busca el suelo desde la altura dada (cfg "y")


func iniciar(cfg: Dictionary, n: Nino, esc: Escena) -> void:
	nino = n
	_terreno = esc.terreno
	global_position.x = float(cfg.get("x", 0))
	_desde = float(cfg.get("y", -200.0)) - 300.0
	visible = false               # se apoya cuando ya existen las rocas (decorado sólido)
	z_index = 5
	animado = Animado.new()
	animado.cargar("res://animales/buho")
	add_child(animado)
	animado.poner("posado")


func _physics_process(delta: float) -> void:
	if animado == null:
		return
	_t += delta
	if not _apoyado:
		_apoyar()
		return
	var dx := nino.global_position.x - global_position.x
	var cerca := absf(dx) < 320.0 or (absf(dx) < 700.0 and nino.ruido() >= 1.0)
	match estado:
		Estado.POSADO:
			if cerca:
				_volar(dx)
			elif absf(dx) < 1100.0 and _ululo < 2 and _t > 1.2:
				estado = Estado.ULULA
				_ululo += 1
				animado.mirando = signf(dx)
				animado.poner("ulular")
				animado.play("ulular")
				Ambiente.tocar(self, "ave_1", -10.0, 0.55)
		Estado.ULULA:
			if cerca:
				_volar(dx)
			elif not animado.is_playing():
				estado = Estado.POSADO
				_t = 0.0
				animado.poner("posado")
		Estado.VUELA:
			_vel.y = maxf(_vel.y - 300.0 * delta, -380.0)
			global_position += _vel * delta
			if _t > 6.0:
				queue_free()


func _volar(dx: float) -> void:
	estado = Estado.VUELA
	_t = 0.0
	animado.mirando = -signf(dx) if dx != 0.0 else -1.0
	_vel = Vector2(animado.mirando * 340.0, -120.0)
	z_index = 9
	global_position.y -= 45.0      # "volar" se ancla en el cuerpo, no en las patas
	animado.poner("volar")
	Ambiente.tocar(self, "hojas", -14.0, 1.6)


## Sobre lo más alto que haya en su x (roca o tocón sólido), apenas hundido.
func _apoyar() -> void:
	var y := _terreno.altura_en(global_position.x, _desde)
	if is_nan(y):
		if _t < 0.25:
			return
		queue_free()
		return
	var datos := Carga.json("res://animales/buho/animal.json")
	global_position.y = y + float(datos.get("hundir", 0.05)) * float(datos.get("alto", 62))
	_apoyado = true
	visible = true
