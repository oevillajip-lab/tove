class_name Animal
extends Node2D
## Un animal que aparece de a uno. Su arte y datos están en animales/<nombre>/.
## capa: "carril" (el mismo suelo del niño), "atras" (detrás del camino, gris)
##       o "frente" (enorme y desenfocado, delante de todo).
## modo: "cruzar" (pasa y se va) o "persecucion" (corre tras el niño y luego se rinde).

enum Estado { CRUZA, PERSIGUE, FRENA, VUELVE }

var nombre := ""
var capa := "carril"
var direccion := 1.0
var datos := {}
var estado := Estado.CRUZA
var nino: Nino
var terreno: Terreno
var animado: Animado

var _alto := 80.0
var _sx := 0.0       # capa frente: posición horizontal relativa a la cámara
var _t := 0.0
var _visto := false


func iniciar(cfg: Dictionary, n: Nino, t: Terreno) -> void:
	nombre = cfg.get("animal", "")
	capa = cfg.get("capa", "carril")
	direccion = float(cfg.get("direccion", 1))
	nino = n
	terreno = t
	datos = Carga.json("res://animales/%s/animal.json" % nombre)
	_alto = float(datos.get("alto", 80))
	var color := Color.BLACK
	var desenfoque := 0.0
	var escala := 1.0
	match capa:
		"atras":
			color = Color("#3d3a36"); desenfoque = 1.5; escala = 0.8; z_index = -22
		"frente":
			desenfoque = 14.0; escala = 4.0; z_index = 25
		_:
			z_index = 5
	animado = Animado.new()
	animado.cargar("res://animales/" + nombre, color, desenfoque)
	add_child(animado)
	scale = Vector2.ONE * escala   # los cuadros ya vienen al tamaño del animal
	if cfg.get("modo", "cruzar") == "persecucion":
		estado = Estado.PERSIGUE
	_sx = -direccion * 1300.0
	global_position.x = float(cfg.get("x", _x_fuera_de_pantalla()))


func _x_fuera_de_pantalla() -> float:
	var cam := get_viewport().get_camera_2d()
	var centro := cam.get_screen_center_position().x if cam else nino.global_position.x
	return centro - direccion * 1400.0


func _physics_process(delta: float) -> void:
	_t += delta
	var vel := float(datos.get("velocidad_caminar", 80))
	match estado:
		Estado.PERSIGUE:
			direccion = signf(nino.global_position.x - global_position.x)
			vel = float(datos.get("velocidad_correr", 400))
			if _atrapo():
				nino.morir()
				estado = Estado.FRENA
				_t = 0.0
			elif _t > 7.0 or nino.global_position.y < global_position.y - 110.0 or not nino.activo:
				estado = Estado.FRENA
				_t = 0.0
		Estado.FRENA:
			vel *= 0.3
			if _t > 0.8:
				estado = Estado.VUELVE
				direccion = -direccion
		Estado.VUELVE, Estado.CRUZA:
			pass
	_mover(vel * delta)
	animado.mirando = direccion
	var corre := estado == Estado.PERSIGUE and animado.tiene("correr")
	animado.poner("correr" if corre else "caminar")
	_quitar_si_se_fue()


func _mover(paso: float) -> void:
	if capa == "frente":
		var cam := get_viewport().get_camera_2d()
		if cam:
			_sx += direccion * paso * 3.0
			global_position = cam.get_screen_center_position() + Vector2(_sx, 540.0 + _alto * scale.y * 0.25)
		return
	var nx := global_position.x + direccion * paso
	var y := terreno.altura_en(nx, global_position.y - 130.0 if global_position.y > 0 else -500.0)
	if is_nan(y) or (global_position.y > 0 and y < global_position.y - 60.0):
		return   # pared: no puede pasar
	global_position.x = nx
	var hundir := float(datos.get("hundir", 0.28)) * _alto
	global_position.y = y + hundir - (25.0 if capa == "atras" else 0.0)


func _atrapo() -> bool:
	var d := nino.global_position - global_position
	return absf(d.x) < 45.0 and absf(d.y) < 80.0


func _quitar_si_se_fue() -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var dx := _sx if capa == "frente" else global_position.x - cam.get_screen_center_position().x
	var lejos := absf(dx) > 1500.0
	if not lejos:
		_visto = true
	elif _visto or _t > 30.0:
		queue_free()
