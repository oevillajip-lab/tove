class_name Harpia
extends Node2D
## El águila harpía (Mundo 3, tramo 10). Antes de cada pasada los carayás aúllan y se
## esconden en la copa (la señal, también sin sonido). Después la sombra cruza el suelo con
## el chillido y la harpía cae en picado hacia donde estaba el niño. En un refugio (las
## hondonadas con matas) no lo alcanza; afuera, lo atrapa (muere y vuelve a guardar).
## Mientras remonta y en la calma, se corre al refugio siguiente.
## cfg: {tipo: "harpia", x, ancho, y (piso de la zona), banda,
##       refugios: [[dx0, dx1, y], ...] (adentro: los pies más abajo que y),
##       carayas: {dx, y, cantidad}}

enum Fase { FUERA, CALMA, AULLAN, SOMBRA, PICADO, REMONTA }

const DURA := {Fase.CALMA: 6.0, Fase.AULLAN: 2.2, Fase.SOMBRA: 1.3, Fase.PICADO: 0.55, Fase.REMONTA: 1.4}
const ALCANCE := 130.0

var nino: Nino
var _x0 := 0.0
var _x1 := 0.0
var _y := 0.0
var _banda := 350.0
var _refugios: Array[Vector3] = []
var _fase := Fase.FUERA
var _t := 0.0
var _blanco := Vector2.ZERO
var _desde := Vector2.ZERO
var _ave: Animado
var _sombra: Polygon2D
var _carayas: Carayas


func iniciar(cfg: Dictionary, n: Nino) -> void:
	nino = n
	z_index = 9
	_x0 = float(cfg["x"])
	_x1 = _x0 + float(cfg.get("ancho", 800))
	_y = float(cfg.get("y", 0.0))
	_banda = float(cfg.get("banda", 350.0))
	for r in cfg.get("refugios", []):
		_refugios.append(Vector3(_x0 + float(r[0]), _x0 + float(r[1]), float(r[2])))
	_ave = Animado.new()
	_ave.cargar("res://animales/aguila")
	_ave.visible = false
	add_child(_ave)
	_sombra = Polygon2D.new()
	var pts := PackedVector2Array()
	for k in 16:
		pts.append(Vector2(cos(k * TAU / 16.0) * 70.0, sin(k * TAU / 16.0) * 9.0))
	_sombra.polygon = pts
	_sombra.color = Color(0, 0, 0, 0.45)
	_sombra.visible = false
	_sombra.z_index = -1
	add_child(_sombra)
	if cfg.has("carayas"):
		var c: Dictionary = cfg["carayas"]
		_carayas = Carayas.new()
		get_parent().add_child(_carayas)
		_carayas.armar({"x": _x0 + float(c.get("dx", 0)), "y": float(c.get("y", _y - 500.0)),
			"cantidad": int(c.get("cantidad", 3)), "dura": 2.0})


func _physics_process(delta: float) -> void:
	var dentro := _en_zona()
	if _fase == Fase.FUERA:
		if dentro and nino.activo:
			_fase = Fase.CALMA
			_t = DURA[Fase.CALMA] - 2.5           # al entrar, un respiro para llegar al primer refugio
		return
	_t += delta
	match _fase:
		Fase.SOMBRA:                              # la sombra sigue al niño hasta que se tira
			_blanco = nino.global_position
			_sombra.global_position = _sombra.global_position.lerp(Vector2(_blanco.x, _piso_bajo(_blanco)), minf(1.0, delta * 5.0))
		Fase.PICADO:
			var f := minf(1.0, _t / DURA[Fase.PICADO])
			_ave.global_position = _desde.lerp(_blanco + Vector2(0, -60), f * f)
		Fase.REMONTA:
			_ave.global_position += Vector2(_ave.mirando * 520.0, -620.0) * delta
	if _t < DURA.get(_fase, 1.0):
		return
	_t = 0.0
	match _fase:
		Fase.CALMA:
			if not dentro or not nino.activo:
				_fase = Fase.FUERA
				return
			_fase = Fase.AULLAN
			if _carayas:
				_carayas.aullar()
		Fase.AULLAN:
			_fase = Fase.SOMBRA
			Ambiente.tocar(self, "ave_1", -2.0, 1.5)   # el chillido
			_sombra.visible = true
			_sombra.global_position = Vector2(nino.global_position.x + 600.0, _piso_bajo(nino.global_position))
		Fase.SOMBRA:
			_fase = Fase.PICADO
			_desde = _blanco + Vector2(520.0, -760.0)
			_ave.visible = true
			_ave.mirando = -1.0
			_ave.poner("picado")
			_ave.global_position = _desde
		Fase.PICADO:
			_fase = Fase.REMONTA
			_sombra.visible = false
			_ave.poner("volar")
			Ambiente.tocar(self, "hojas", -6.0, 1.6)
			if _atrapa():
				nino.morir()
		Fase.REMONTA:
			_fase = Fase.CALMA
			_ave.visible = false
			if _carayas:
				_carayas.asomar()


func _en_zona() -> bool:
	var p := nino.global_position
	return p.x > _x0 and p.x < _x1 and absf(p.y - _y) < _banda


func _atrapa() -> bool:
	var p := nino.global_position
	if not nino.activo or p.distance_to(_blanco) > ALCANCE:
		return false
	for r in _refugios:
		if p.x >= r.x and p.x <= r.y and p.y > r.z:
			return false
	return true


## La sombra va por el suelo de la zona (un poco debajo de los pies).
func _piso_bajo(p: Vector2) -> float:
	return p.y + 4.0
