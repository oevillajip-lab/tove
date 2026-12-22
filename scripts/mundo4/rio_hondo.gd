class_name RioHondo
extends Node2D
## Un río hondo que se cruza nadando (NinoNadar). El fondo es mortal. Cardúmenes mansos cruzan, y
## uno de pirañas: primero no le hace caso, después se arrima despacito y al final viene rápido.
## Quien se demora no llega; quien nada derecho sale justito.
## cfg: {tipo: "rio_hondo", x (orilla de entrada), destino_x (la otra), agua_y, fondo (px bajo la
##       superficie donde se ahoga), sale_x, sale_y, vuelve_x, vuelve_y (dónde queda parado en cada orilla)}

const MIRAN := 0.25            # parte del cruce desde la que se arriman despacio...
const VIENEN := 0.5           # ... y desde la que vienen con todo

var nino: Nino
var _x0 := 0.0
var _x1 := 0.0
var _fondo := 330.0
var _sale := Vector2.ZERO
var _vuelve := Vector2.ZERO
var _agua: Agua
var _mansos: Array[Cardumen] = []
var _piranas: Cardumen
var _ganas := 0.0
var _adentro := 0.0
var _nadando := false


func iniciar(cfg: Dictionary, n: Nino, esc: Escena) -> void:
	nino = n
	_x0 = float(cfg["x"])
	_x1 = float(cfg["destino_x"])
	_fondo = float(cfg.get("fondo", _fondo))
	_sale = Vector2(float(cfg["sale_x"]), float(cfg["sale_y"]))
	_vuelve = Vector2(float(cfg["vuelve_x"]), float(cfg["vuelve_y"]))
	_agua = esc.agua_en((_x0 + _x1) * 0.5)
	var y := _agua.superficie
	var largo := _x1 - _x0
	var zona := Rect2(_x0 + 60.0, y + 45.0, largo - 120.0, _fondo - 30.0)
	for c in [["mojarra", 12, 0.22, 0.25, 0.9], ["pacu", 6, 0.55, 0.62, 1.0], ["mojarra", 10, 0.78, 0.3, 0.9], ["dorado", 4, 0.4, 0.75, 1.0]]:
		var k := Cardumen.new()
		add_child(k)
		k.iniciar(c[0], c[1], zona, Vector2(_x0 + largo * float(c[2]), y + _fondo * float(c[3])), n, false, c[4])
		_mansos.append(k)
	_piranas = Cardumen.new()
	add_child(_piranas)
	_piranas.iniciar("pirana", 16, zona, Vector2(_x0 + largo * 0.12, y + _fondo * 0.72), n, true)


func _physics_process(delta: float) -> void:
	var p := nino.global_position
	if absf(clampf(p.x, _x0, _x1) - p.x) > 1500.0:
		return
	if not nino.activo:
		if _nadando:
			_nadando = false
			_ganas = 0.0
	elif not nino.nado.activo:
		_nadando = false
		if nino.en_agua and p.x > _x0 and p.x < _x1 and p.y > _agua.superficie + 24.0:
			nino.nado.empezar(_agua, _fondo)
			_nadando = true
			_adentro = 0.0
			_ganas = 0.0
			_piranas.reiniciar()
	else:
		_adentro += delta
		_orillas(p)
		var avance := (p.x - _x0) / (_x1 - _x0)
		var quiere := 0.0
		if avance > VIENEN or _adentro > 13.0:
			quiere = 1.05 + minf(0.35, _adentro * 0.01)
		elif avance > MIRAN or _adentro > 7.0:
			quiere = 0.8
		_ganas = move_toward(_ganas, quiere, delta * 0.8)
	for c in _mansos:
		c.mover(delta, 0.0)
	_piranas.mover(delta, _ganas if _nadando else 0.0)


## Cerca de una orilla y de la superficie, sale solo.
func _orillas(p: Vector2) -> void:
	if nino.nado.cuerpo().y - _agua.superficie > 70.0:
		return
	var e := nino.eje()
	if p.x > _x1 - 95.0 and e > 0.1:
		nino.nado.salir(_sale)
	elif p.x < _x0 + 95.0 and e < -0.1 and _adentro > 1.0:
		nino.nado.salir(_vuelve)
