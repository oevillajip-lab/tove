class_name YvyPersecucion
extends Node2D
## El Yvy Póra persigue por una o varias tierras separadas por barrancos. No salta: cuando el niño
## cruza, se hunde y vuelve a ser arbusto, y del otro lado se levanta otro arbusto (es él mismo:
## se ramifica entre las matas). Corre igual que el niño; en la última tierra puede ir apurando.
## Si el niño queda fuera de su alcance, arbusto otra vez.
## cfg: {tipo: "yvy_pora", tierras: [[desde_x, hasta_x, arbusto_x], ...], falsos: [dx, ...] (matas iguales que no son él), apura (px/s
##       de más al final de la última tierra), velocidad, manso: true (mundo 2: una sola vez se mueve
##       raro cuando el niño ya pasó, y nunca se levanta)}

const PASO := 85.0            # px que el niño lo tiene que pasar para que se levante
const ALCANCE := 52.0

var nino: Nino
var _tierras: Array = []
var _bichos: Array[YvyPora] = []
var _lado: Array[float] = []  # de qué lado del arbusto estaba el niño
var _vel := Nino.CORRER
var _apura := 0.0
var _murio := false
var _manso := false
var _hecho := false           # el manso ya hizo lo suyo


func iniciar(cfg: Dictionary, n: Nino, terreno: Terreno) -> void:
	nino = n
	if not cfg.get("manso", false):
		add_to_group("peligros")
	_vel = float(cfg.get("velocidad", _vel))
	_apura = float(cfg.get("apura", 0.0))
	_manso = cfg.get("manso", false)
	var dx := float(cfg["x"])                # las x de las tierras se cuentan desde "x"
	for t in cfg["tierras"]:
		_tierras.append([dx + float(t[0]), dx + float(t[1])])
		var b := YvyPora.new()
		add_child(b)
		b.iniciar(dx + float(t[2]), terreno)
		_bichos.append(b)
		_lado.append(0.0)
	for f in cfg.get("falsos", []):
		add_child(YvyPora.mata(dx + float(f), terreno.altura_en(dx + float(f))))


func acecha() -> bool:
	return nino.activo and _bichos.any(func(b): return b.estado in [YvyPora.Estado.LEVANTA, YvyPora.Estado.CORRE])


func _physics_process(delta: float) -> void:
	if not nino.activo:
		_murio = true
		return
	if _murio:                               # reapareció: todo vuelve a ser un matorral
		_murio = false
		for i in _bichos.size():
			_bichos[i].reiniciar()
			_lado[i] = 0.0
		return
	for i in _bichos.size():
		_uno(i, delta)


func _uno(i: int, delta: float) -> void:
	var b := _bichos[i]
	var p := nino.global_position
	var d := p.x - b.position.x
	var aca: bool = p.x > _tierras[i][0] - 10.0 and p.x < _tierras[i][1] + 10.0 and absf(p.y - b.position.y) < 210.0
	if b.es_arbusto():
		if not aca:
			_lado[i] = 0.0
			return
		if _lado[i] == 0.0 or absf(d) < PASO:
			_lado[i] = signf(d) if _lado[i] == 0.0 else _lado[i]
			if absf(d) < PASO and signf(d) != _lado[i]:
				b.inquietar()
			return
		if signf(d) != _lado[i]:             # ya lo pasó
			_lado[i] = signf(d)
			if not _manso:
				b.levantarse(signf(d))
			elif not _hecho:
				_hecho = true
				b.inquietar(2.2)
				Ambiente.tocar(self, "hojas", -10.0, 0.7)
		return
	if not aca:
		b.esconderse()
		return
	if b.estado == YvyPora.Estado.CORRE:
		var largo: float = _tierras[i][1] - _tierras[i][0]
		var v := _vel
		if i == _bichos.size() - 1:
			v += _apura * clampf((b.position.x - float(_tierras[i][0])) / largo, 0.0, 1.0)
		b.correr(signf(d + 0.01), v, float(_tierras[i][0]) + 45.0, float(_tierras[i][1]) - 45.0, delta)
		if Alcance.llega(nino, b.position, ALCANCE, YvyPora.ALTO):
			b.agarrar()
			nino.morir()                     # primero: morir() no avisa si ya no está activo
			nino.atrapado(true)
			nino.animado.speed_scale = 1.8
			Ambiente.tocar(self, "hojas", -2.0, 0.5)
