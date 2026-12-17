class_name Animal
extends Node2D
## Un animal que aparece de a uno. Su arte y datos están en animales/<nombre>/.
## capa: "carril" (el mismo suelo del niño), "lejos" (chico y gris, sobre la base
##       lejana de la capa de árboles) o "frente" (enorme y desenfocado, delante de todo).
## modo: "cruzar" (pasa y se va), "persecucion" (corre tras el niño y luego se rinde) o
##       "huir" (quieto, pastando; cuando el niño se acerca sale corriendo: lo oye de más lejos
##       cuanto más ruido hace, así en sigilo se llega más cerca).

enum Estado { CRUZA, PERSIGUE, FRENA, VUELVE, PASTA, HUYE }

var nombre := ""
var capa := "carril"
var direccion := 1.0
var datos := {}
var estado := Estado.CRUZA
var nino: Nino
var terreno: Terreno
var lejana: BaseLejana
var animado: Animado

var _alto := 80.0
var _sx := 0.0       # capa frente: posición horizontal relativa a la cámara
var _t := 0.0
var _visto := false
var _huye := false
var _vel_huir := 560.0


## Con capa "lejos" el animal tiene que estar ya dentro de la capa de la base lejana.
func iniciar(cfg: Dictionary, n: Nino, esc: Escena) -> void:
	nombre = cfg.get("animal", "")
	capa = cfg.get("capa", "carril")
	direccion = float(cfg.get("direccion", 1))
	nino = n
	terreno = esc.terreno
	lejana = esc.lejana
	datos = Carga.json("res://animales/%s/animal.json" % nombre)
	_alto = float(datos.get("alto", 80))
	var color := Color.BLACK
	var desenfoque := 0.0
	var escala := 1.0
	match capa:
		"lejos":
			color = lejana.color; desenfoque = 1.0; escala = float(cfg.get("escala", 0.9))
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
	elif cfg.get("modo", "") == "huir":
		estado = Estado.PASTA
		_vel_huir = float(cfg.get("velocidad_huir", 560))
	_sx = -direccion * 1300.0
	var margen := 1050.0 if capa == "lejos" else 1400.0   # justo fuera de la pantalla
	position.x = float(cfg.get("x", _centro_pantalla() - direccion * margen))
	if capa == "lejos":
		_mover(0.0)


## Centro de la pantalla en las coordenadas del padre (la capa lejana tiene las suyas).
func _centro_pantalla() -> float:
	var cam := get_viewport().get_camera_2d()
	var centro := cam.get_screen_center_position() if cam else nino.global_position
	return (get_parent() as Node2D).to_local(centro).x


func _physics_process(delta: float) -> void:
	_t += delta
	var vel := float(datos.get("velocidad_caminar", 80))
	if capa == "lejos":   # ¿viene el jaguar? se da vuelta y huye
		for c in get_tree().get_nodes_in_group("caza"):
			var jx: float = c.cazador_x()
			if absf(jx - position.x) < 650.0:
				direccion = signf(position.x - jx)
				vel *= 3.5
				_huye = true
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
		Estado.PASTA:
			vel = 0.0
			var oye := 260.0 + 560.0 * nino.ruido()   # quieto: casi encima; corriendo: desde lejos
			if nino.activo and absf(nino.global_position.x - global_position.x) < oye:
				estado = Estado.HUYE
				direccion = signf(global_position.x - nino.global_position.x)
				_t = 0.0
		Estado.HUYE:
			vel = _vel_huir
		Estado.VUELVE, Estado.CRUZA:
			pass
	_mover(vel * delta)
	animado.mirando = direccion
	var corre := estado in [Estado.PERSIGUE, Estado.HUYE] and animado.tiene("correr")
	if estado == Estado.PASTA:
		animado.poner("caminar", 0, 0.0)   # quieto
	else:
		animado.poner("correr" if corre else "caminar", -1, 2.4 if _huye or estado == Estado.HUYE else 1.0)
	_quitar_si_se_fue()


func _mover(paso: float) -> void:
	if capa == "frente":
		var cam := get_viewport().get_camera_2d()
		if cam:
			_sx += direccion * paso * 3.0
			global_position = cam.get_screen_center_position() + Vector2(_sx, 540.0 + _alto * scale.y * 0.25)
		return
	if capa == "lejos":
		position.x += direccion * paso * scale.x
		position.y = lejana.altura_en(position.x) + 6.0 + _alto * 0.22   # medio cuerpo entre el pasto: casi no se ven las patas
		return
	var nx := global_position.x + direccion * paso
	var y := terreno.altura_en(nx, global_position.y - 130.0 if global_position.y > 0 else -500.0)
	var sube := 170.0 if estado == Estado.HUYE else 60.0   # huyendo salta piedras, troncos y escalones
	if is_nan(y) or (global_position.y > 0 and y < global_position.y - sube):
		return   # pared: no puede pasar
	global_position.x = nx
	var hundir := float(datos.get("hundir", 0.28)) * _alto
	global_position.y = y + hundir


func _atrapo() -> bool:
	var d := nino.global_position - global_position
	return absf(d.x) < 45.0 and absf(d.y) < 80.0


func _quitar_si_se_fue() -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var dx := _sx if capa == "frente" else position.x - _centro_pantalla()
	var lejos := absf(dx) > 1500.0
	if not lejos:
		_visto = true
	elif _visto or (_t > 30.0 and estado != Estado.PASTA):
		queue_free()
