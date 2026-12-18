class_name Derrumbe
extends Node2D
## La cornisa (Mundo 3, tramo 5): del techo de roca caen piedras por tandas. Primero cae
## polvo (el aviso, se ve sin sonido), después las piedras. Bajo los aleros ("refugios")
## no llega nada: se mira una tanda, se corre al siguiente alero en la calma y se espera
## la otra. Si las piedras lo encuentran fuera de un alero, muere (vuelve a guardar).
## En la primera tanda cae también la roca grande que queda trabada como peldaño al final.
## Solo funciona mientras el niño está en la cornisa.
## cfg: {tipo: "derrumbe", x, ancho, techo_y, piso: [[dx, y], ...] (la cornisa),
##       refugios: [[dx0, dx1], ...], seguro (dx: desde acá empieza el peligro),
##       roca: {dx, alto, piso_y} (la que queda de peldaño)}

enum Fase { QUIETO, POLVO, PIEDRAS }

const DURA := {Fase.QUIETO: 3.5, Fase.POLVO: 1.5, Fase.PIEDRAS: 1.4}
const GOLPE := 0.75             # s desde que sueltan hasta que las piedras llegan abajo

var nino: Nino
var _x0 := 0.0
var _x1 := 0.0
var _seguro := 0.0
var _techo := 0.0
var _piso := PackedVector2Array()
var _refugios: Array[Vector2] = []
var _fase := Fase.QUIETO
var _t := 0.0
var _activo := false
var _roca: PiezaQueCae
var _piedras: PiedrasQueCaen


func iniciar(cfg: Dictionary, n: Nino) -> void:
	nino = n
	_x0 = float(cfg["x"])
	_x1 = _x0 + float(cfg.get("ancho", 1000))
	_seguro = _x0 + float(cfg.get("seguro", 0))
	_techo = float(cfg.get("techo_y", -1000))
	for p in cfg.get("piso", []):
		_piso.append(Vector2(_x0 + float(p[0]), float(p[1])))
	for r in cfg.get("refugios", []):
		_refugios.append(Vector2(_x0 + float(r[0]), _x0 + float(r[1])))
	_piedras = PiedrasQueCaen.new()
	add_child(_piedras)
	if cfg.has("roca"):
		var r: Dictionary = cfg["roca"]
		var rx := _x0 + float(r.get("dx", 0))
		var alto := float(r.get("alto", 100))
		_roca = PiezaQueCae.new()
		add_child(_roca)
		_roca.armar({"pieza": "res://objetos/bloque/cayendo.png", "alto": alto, "x": rx,
			"y": _techo + alto * 0.8, "giro": 8, "disparo": "manual", "destino_x": rx,   # metida en el techo: trabada, no flota
			"destino_y": float(r.get("piso_y", _techo + 400)), "destino_giro": 0,
			"pieza_final": "res://objetos/bloque/asentado.png"})


func _physics_process(delta: float) -> void:
	var dentro := _en_cornisa()
	if not _activo:
		if not dentro:
			return
		_activo = true
		_fase = Fase.QUIETO
		_t = 0.0
	_t += delta
	if _fase == Fase.PIEDRAS and _t > GOLPE and _expuesto():
		nino.morir()
	if _t < DURA[_fase]:
		return
	_t = 0.0
	match _fase:
		Fase.QUIETO:
			if not dentro:            # se fue: la cornisa se calma
				_activo = false
				return
			_fase = Fase.POLVO
			_avisar()
		Fase.POLVO:
			_fase = Fase.PIEDRAS
			_soltar_piedras()
		Fase.PIEDRAS:
			_fase = Fase.QUIETO


## Polvo y piedritas desde el techo, a lo largo de toda la cornisa.
func _avisar() -> void:
	Ambiente.tocar(self, "arbol_cae", -20.0, 0.5)
	var x := _x0 + 80.0
	while x < _x1:
		if not _bajo_alero(x):
			PiedrasQueCaen.polvo(self, Vector2(x, _techo + 4.0), 90.0, 10, true)
			if randf() < 0.4:
				_piedras.soltar(Vector2(x + randf_range(-40, 40), _techo), _piso_en(x), 12.0)
		x += 160.0


func _soltar_piedras() -> void:
	Ambiente.tocar(self, "arbol_cae", -8.0, 0.8)
	var x := _x0 + randf_range(20.0, 90.0)
	while x < _x1:
		if not _bajo_alero(x):
			_piedras.soltar(Vector2(x, _techo + 10.0), _piso_en(x), randf_range(28.0, 46.0))
		x += randf_range(70.0, 130.0)
	if _roca and not _roca.cayo:
		_roca.soltar()
	var cam := get_viewport().get_camera_2d()
	if cam and cam.has_method("temblar"):
		cam.temblar(5.0, 0.6)


## En la cornisa (cerca de su piso, entre sus puntas), parado o saltando.
func _en_cornisa() -> bool:
	var p := nino.global_position
	if p.x < _x0 - 60.0 or p.x > _x1 + 60.0:
		return false
	return absf(p.y - _piso_en(p.x)) < 260.0


func _expuesto() -> bool:
	var p := nino.global_position
	if not nino.activo or p.x < _seguro or p.x > _x1:
		return false
	return absf(p.y - _piso_en(p.x)) < 200.0 and not _bajo_alero(p.x)


func _bajo_alero(x: float) -> bool:
	for r in _refugios:
		if x >= r.x and x <= r.y:
			return true
	return false


func _piso_en(x: float) -> float:
	if _piso.is_empty():
		return _techo + 400.0
	if x <= _piso[0].x:
		return _piso[0].y
	for i in _piso.size() - 1:
		if x <= _piso[i + 1].x:
			return lerpf(_piso[i].y, _piso[i + 1].y, (x - _piso[i].x) / (_piso[i + 1].x - _piso[i].x))
	return _piso[_piso.size() - 1].y
