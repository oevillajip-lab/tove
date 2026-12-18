class_name Kai
extends Node2D
## Los ka'i (monos capuchinos) del Mundo 3, tramo 6: una tropa vigila el árbol por donde se
## sube. Si el niño trepa a la vista, sacuden la rama y lo tiran (cae al suelo, sin morir:
## solo vigilan las ramas bajas, "alto" sobre el suelo). Una piedra al racimo del árbol de al
## lado tira frutas: bajan a comer y ahí se sube en sigilo. Si hace ruido (y no aúllan los
## carayás) o se acaban las frutas, vuelven. El racimo nunca se acaba: se puede reintentar.
## cfg: {tipo: "kai", x (el tronco), suelo_y, monos: [[dx, y], ...], racimo: [dx, y],
##       comer: [dx0, dx1], ancho, alto: [min, max], come (s)}

enum Estado { VIGILAN, SACUDEN, BAJAN, COMEN, VUELVEN }

const ANIM := "res://animales/mono_capuchino"

var nino: Nino
var estado := Estado.VIGILAN
var _x := 0.0
var _suelo := 0.0
var _ancho := 260.0
var _alto := Vector2(60.0, 380.0)
var _come := 22.0
var _monos: Array[Animado] = []
var _casas: Array[Vector2] = []
var _mesas: Array[Vector2] = []
var _racimo: Sprite2D
var _frutas: Array[Sprite2D] = []
var _t := 0.0
var _soltando := 0.0


func iniciar(cfg: Dictionary, n: Nino) -> void:
	nino = n
	process_physics_priority = -10       # antes que el niño: lo suelta en el mismo cuadro
	z_index = 3
	add_to_group("blancos")
	_x = float(cfg["x"])
	_suelo = float(cfg.get("suelo_y", 0.0))
	_ancho = float(cfg.get("ancho", 260.0))
	var al: Array = cfg.get("alto", [60, 380])
	_alto = Vector2(float(al[0]), float(al[1]))
	_come = float(cfg.get("come", 22.0))
	var c: Array = cfg.get("comer", [600, 700])
	var lista: Array = cfg.get("monos", [])
	for i in lista.size():
		var casa := Vector2(_x + float(lista[i][0]), float(lista[i][1]))
		_casas.append(casa)
		var f := float(i) / maxf(1.0, lista.size() - 1.0)
		_mesas.append(Vector2(_x + lerpf(float(c[0]), float(c[1]), f), _suelo + 6.0))
		var a := Animado.new()
		a.cargar(ANIM)
		a.mirando = 1.0
		a.poner("sentado")
		a.position = casa
		add_child(a)
		_monos.append(a)
	var r: Array = cfg.get("racimo", [600, _suelo - 270.0])
	_racimo = Silueta.crear("res://objetos/frutas/racimo.png", 46.0, Color.BLACK, 0.0, 4.0)
	_racimo.offset = Vector2(-_racimo.texture.get_width() / 2.0, -_racimo.texture.get_height() / 2.0)
	_racimo.position = Vector2(_x + float(r[0]), float(r[1]))
	add_child(_racimo)
	var tallo := Line2D.new()               # cuelga de la copa: nunca flota
	tallo.points = PackedVector2Array([_racimo.position + Vector2(0, -18), _racimo.position + Vector2(6, -90)])
	tallo.width = 4.0
	tallo.default_color = Color.BLACK
	add_child(tallo)


## Una piedra tirada pasa por pos: si toca el racimo, caen frutas.
func golpeado(pos: Vector2) -> bool:
	if pos.distance_to(_racimo.global_position) > 42.0:
		return false
	var tw := create_tween()
	tw.tween_property(_racimo, "rotation", 0.5, 0.12)
	tw.tween_property(_racimo, "rotation", 0.0, 0.6).set_trans(Tween.TRANS_ELASTIC)
	Ambiente.tocar(self, "hojas", -12.0, 1.3)
	for i in 3:
		_fruta(_racimo.position.x + randf_range(-60.0, 60.0))
	if estado == Estado.VIGILAN:
		_bajar()
	elif estado == Estado.COMEN:
		_t = 0.0                              # más frutas: se quedan más
	return true


func _fruta(x: float) -> void:
	var lista := ["res://objetos/frutas/fruta_1.png", "res://objetos/frutas/fruta_2.png", "res://objetos/frutas/fruta_3.png"]
	var s := Silueta.crear(lista[randi() % lista.size()], 16.0)
	s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height())
	s.position = _racimo.position
	add_child(s)
	_frutas.append(s)
	var tw := create_tween()
	tw.tween_property(s, "position", Vector2(x, _suelo + 4.0), 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func _physics_process(delta: float) -> void:
	_soltar(delta)
	_t += delta
	match estado:
		Estado.VIGILAN:
			if _lo_ven():
				_sacudir()
		Estado.SACUDEN:
			if _t > 0.45 and _soltando <= 0.0 and _t < 0.6:
				_tirar()
			if _t > 1.6:
				estado = Estado.VIGILAN
				for a in _monos:
					a.poner("sentado")
		Estado.BAJAN:
			if _t > 2.9:
				estado = Estado.COMEN
				_t = 0.0
		Estado.COMEN:
			var oyen := nino.ruido() >= 0.9 and not Aullido.sonando() and absf(nino.global_position.x - _x) < 1100.0
			if _t > _come or oyen:
				_volver()
		Estado.VUELVEN:
			if _t > 2.7:
				estado = Estado.VIGILAN


## Trepando en las ramas bajas, a la vista.
func _lo_ven() -> bool:
	var p := nino.global_position
	var h := _suelo - p.y
	return nino.activo and absf(p.x - _x) < _ancho and h > _alto.x and h < _alto.y and (nino.en_rama or nino.trepando)


func _sacudir() -> void:
	estado = Estado.SACUDEN
	_t = 0.0
	var cerca: Animado = _monos[0]
	for a in _monos:
		if a.position.distance_to(nino.global_position) < cerca.position.distance_to(nino.global_position):
			cerca = a
	cerca.mirando = signf(nino.global_position.x - cerca.position.x + 0.1)
	cerca.poner("sacudir")
	Ambiente.tocar(self, "hojas", -6.0, 0.8)
	PiedrasQueCaen.polvo(self, cerca.position + Vector2(0, -20), 160.0, 16, true)


## Lo sueltan de la rama: cae hasta el suelo, atravesando las ramas de abajo.
func _tirar() -> void:
	var r = nino.get("_ramas")
	if r:
		r.abortar()
	nino.collision_mask = Nino.CAPA_SUELO
	nino.velocity = Vector2(-nino.mirando * 60.0, -60.0)
	_soltando = 2.0


func _soltar(delta: float) -> void:
	if _soltando <= 0.0:
		return
	_soltando -= delta
	if _soltando <= 0.0 or (_soltando < 1.75 and nino.is_on_floor()):
		_soltando = 0.0
		nino.collision_mask = Nino.CAPA_SUELO | Nino.CAPA_RAMAS
	else:
		nino.collision_mask = Nino.CAPA_SUELO


func _bajar() -> void:
	estado = Estado.BAJAN
	_t = 0.0
	for i in _monos.size():
		_ir(_monos[i], [Vector2(_x + signf(_casas[i].x - _x) * 30.0, _suelo + 6.0), _mesas[i]], "sentado")


func _volver() -> void:
	estado = Estado.VUELVEN
	_t = 0.0
	for f in _frutas:
		f.queue_free()
	_frutas.clear()
	for i in _monos.size():
		_ir(_monos[i], [Vector2(_x + signf(_casas[i].x - _x) * 30.0, _suelo + 6.0), _casas[i]], "sentado")


## Un mono va por esos puntos (salta en el tronco, camina en el suelo) y termina en "fin".
func _ir(a: Animado, puntos: Array, fin: String) -> void:
	var tw := create_tween()
	for p in puntos:
		var destino: Vector2 = p
		tw.tween_callback(func():
			a.mirando = signf(destino.x - a.position.x + 0.01)
			a.poner("caminar" if absf(destino.y - a.position.y) < 30.0 else "saltar"))
		tw.tween_property(a, "position", destino, 1.3)
	tw.tween_callback(func(): a.poner(fin))
