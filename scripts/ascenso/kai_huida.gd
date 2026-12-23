class_name KaiHuida
extends Node
## Cómo se escapa un mono (ka'i o carayá) cuando lo espantan, de verdad y a la vista: grita, salta de la copa al borde del cerro,
## corre por arriba, en la otra punta se da vuelta, baja por la liana de cabeza, salta al suelo y sale corriendo; si hay agua,
## la cruza nadando (asoman la cabeza y el lomo). Nunca desaparece en pantalla: se borra recién cuando salió de ella.
## Va colgado del mono. El camino son puntos ("huida" de la cfg): largo y llano, corre pegado al suelo; derecho hacia abajo, baja
## por la liana; lo demás, salta. Después del último sigue corriendo para el mismo lado.

const CORRE := 440.0              # px/s
const BAJA := 270.0
const NADA := 165.0
const GIRA := 9.0                 # rad/s: se da vuelta de a poco, nunca de golpe
const HUNDE := 0.62               # qué parte del cuerpo va bajo la superficie, nadando
const GRITA := 0.45

var _a: Animado
var _camino: Array[Vector2] = []
var _i := 0                       # el punto al que va
var _espera := 0.0
var _grita := false
var _hacia := 1.0
var _de := Vector2.ZERO
var _t := 0.0
var _pausa := 0.0
var _cae := 0.0
var _dir := 1.0
var _nadando := false
var _paso := 1.0                  # cada uno a su ritmo


## Los puntos por donde escapa, cada mono con su pequeña diferencia (no van en fila exacta).
static func camino(desde: Vector2, huida: Array[Vector2], suelo: float) -> Array[Vector2]:
	var r: Array[Vector2] = []
	if suelo - desde.y < 60.0:            # estaba en el pasto: primero trepa por las ramas bajas
		r.append(desde + Vector2(70.0, -262.0))
	for i in huida.size():
		var en_liana := i > 0 and _es_bajada(huida[i - 1], huida[i]) or i < huida.size() - 1 and _es_bajada(huida[i], huida[i + 1])
		r.append(huida[i] + Vector2(0.0 if en_liana else randf_range(-14, 14), 0.0))
	return r


static func huir(a: Animado, espera: float, grita: bool, por: Array[Vector2], hacia_nino: float) -> void:
	var h := KaiHuida.new()
	h._a = a
	h._espera = maxf(espera, 0.01)
	h._grita = grita
	h._camino = por
	h._hacia = hacia_nino
	h._paso = randf_range(0.92, 1.08)
	a.add_child(h)


static func _es_bajada(de: Vector2, a: Vector2) -> bool:
	return a.y - de.y > 200.0 and absf(a.x - de.x) < 60.0


func _corriendo() -> String:
	return "correr" if _a.tiene("correr") else "caminar"


func _physics_process(delta: float) -> void:
	if _espera > 0.0:
		_espera -= delta
		if _espera <= 0.0 and _grita:
			_grita = false
			_espera = GRITA
			_a.mirando = _hacia
			_a.poner("sacudir" if _a.tiene("sacudir") else "aullar", -1, 0.7)
		if _espera <= 0.0:
			_arrancar()
		return
	if _t == 0.0 and _i == 0:
		_arrancar()
	if _pausa > 0.0:
		_pausa -= delta
		return
	_t += delta
	if _i >= _camino.size():                       # ya no hay más puntos: sigue de largo hasta que no se lo ve
		_correr(delta)
		if Vista.fuera(_a.get_parent(), _a.position.x, 140.0):
			_a.queue_free()
		return
	var hasta := _camino[_i]
	if _es_bajada(_de, hasta):
		_a.poner(_corriendo(), -1, 0.85)
		_girar(PI / 2.0 * _dir, delta)
		_a.global_position = _a.global_position.move_toward(hasta, BAJA * _paso * delta)
		if _a.global_position.distance_to(hasta) < 1.0:
			_llego()
	elif absf(hasta.x - _de.x) > 250.0:
		_correr(delta)
		if (hasta.x - _a.global_position.x) * _dir <= 0.0:
			_llego()
	else:
		_saltar(hasta, delta)


func _arrancar() -> void:
	_de = _a.global_position
	_t = 0.001
	_cae = 0.0
	if _i < _camino.size():
		_dir = signf(_camino[_i].x - _de.x + 0.01) if absf(_camino[_i].x - _de.x) > 30.0 else _dir
	_a.mirando = _dir


func _llego() -> void:
	_i += 1
	_arrancar()
	if _i < _camino.size() - 1 and _es_bajada(_camino[_i], _camino[_i + 1]):     # en el borde mira para abajo antes de largarse
		_a.poner("saltar", 0)
		_pausa = randf_range(0.2, 0.4)
	elif not _es_bajada(_de, _camino[mini(_i, _camino.size() - 1)]):
		PiedrasQueCaen.polvo(_a.get_parent(), _a.global_position + Vector2(0, 4.0), 30.0, 5)


## Un salto en arco. Si cae en una liana para bajar, en el aire se da vuelta y queda cabeza abajo.
func _saltar(hasta: Vector2, delta: float) -> void:
	var largo := _de.distance_to(hasta)
	var dura := 0.22 + largo / 1150.0
	var f := minf(1.0, _t / dura)
	var alto := clampf(largo * 0.3, 14.0, 110.0)
	var antes := _a.global_position
	_a.global_position = _de.lerp(hasta, f) + Vector2(0, -sin(f * PI) * alto)
	_a.poner("saltar", int(f * (_a.cantidad("saltar") - 1)))
	var va := _a.global_position - antes
	var a_liana := _i < _camino.size() - 1 and _es_bajada(hasta, _camino[_i + 1])
	_girar(PI / 2.0 * _dir if a_liana else clampf(atan2(va.y, absf(va.x) + 0.01) * 0.5, -0.6, 0.6) * _dir, delta)
	if f >= 1.0:
		_llego()


## Pegado a lo que haya debajo (tierra o tronco); en lo hondo, nada.
func _correr(delta: float) -> void:
	var p := _a.global_position
	var esc := get_tree().get_first_node_in_group("escena") as Escena
	var piso := _piso(p)
	var agua: Agua = esc.agua_en(p.x) if esc else null
	var nada := agua != null and piso > agua.superficie + 30.0
	if nada:
		piso = agua.superficie + HUNDE * _a.medida().y
	p.x += _dir * (NADA if _nadando else CORRE) * _paso * delta
	var aire := false
	if piso > p.y + 5.0:                           # se acabó el piso: cae
		_cae += 2200.0 * delta
		p.y = minf(piso, p.y + _cae * delta)
		aire = true
	else:
		_cae = 0.0
		aire = p.y - piso > 14.0                   # un escalón o un tronco: lo salta
		p.y = move_toward(p.y, piso, 560.0 * delta)
	if nada and not aire and not _nadando:
		var fx := get_tree().get_first_node_in_group("efectos") as Efectos
		if fx:
			fx.salpicar(Vector2(p.x, agua.superficie), "chica", 0.9)
	_nadando = nada and not aire
	_a.z_index = -1 if nada else 0                 # detrás del agua: lo de abajo de la superficie no se ve
	if _nadando and int(_t * 60.0) % 20 == 0:
		agua.onda(p.x, 0.3)
	_a.poner("saltar" if aire else _corriendo(), 2 if aire else -1, 0.5 if _nadando else 1.35)
	_girar(-0.16 * _dir if _nadando else 0.0, delta)
	_a.global_position = p


func _piso(p: Vector2) -> float:
	var q := PhysicsRayQueryParameters2D.create(p + Vector2(0, -130), p + Vector2(0, 700), Nino.CAPA_SUELO)
	var r := _a.get_world_2d().direct_space_state.intersect_ray(q)
	return r["position"].y + 4.0 if r else p.y


func _girar(a: float, delta: float) -> void:
	_a.rotation = rotate_toward(_a.rotation, a, GIRA * delta)
