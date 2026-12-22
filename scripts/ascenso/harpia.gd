class_name Harpia
extends Node2D

enum Fase { POSADA, AVISO, PICADO, REMONTA }
var nino: Nino
var _ave := Animado.new()
var _zona: Vector2
var _piso: float
var _ramas: Array[Vector2] = []
var _indice := 0
var _fase := Fase.POSADA
var _desde := Vector2.ZERO
var _t := 0.0
var _huida := 0.0
var _avisada := false

func iniciar(cfg: Dictionary, n: Nino) -> void:
	nino = n
	z_index = 9
	_zona = Vector2(cfg.x, cfg.x + cfg.ancho)
	_piso = cfg.y
	add_child(_ave)
	_ave.cargar("res://animales/aguila")
	_ave.hide()
	_buscar_ramas.call_deferred()

func _buscar_ramas() -> void:
	for arbol in get_tree().get_nodes_in_group("arboles"):
		var raiz: Vector2 = arbol.global_position
		if raiz.x < _zona.x - 230 or raiz.x > _zona.y + 120 or absf(raiz.y - _piso) > 400:
			continue
		var mejor := INF
		var apoyo := Vector2.ZERO
		for cuerpo in arbol.get_children():
			if not cuerpo.is_in_group("ramas"):
				continue
			for col in cuerpo.get_children():
				if col is CollisionShape2D and col.shape is SegmentShape2D:
					var seg := col.shape as SegmentShape2D
					var p: Vector2 = col.to_global((seg.a + seg.b) / 2)
					var costo := absf(p.y - _piso + 385) - absf(p.x - raiz.x) * 0.4
					if costo < mejor:
						mejor = costo
						apoyo = p
		if mejor < INF:
			_ramas.append(apoyo)
	_ramas.sort_custom(func(a, b): return a.x < b.x)
	if not _ramas.is_empty():
		_indice = _ramas.size() - 1 if _ramas[0].x < _zona.x else 0
		_posar()

func _posar() -> void:
	_fase = Fase.POSADA
	_ave.show()
	_ave.poner("posada", 0)
	_ave.global_position = _ramas[_indice] - Vector2(0, _ave.pies_en("posada", 0) - 13)
	_t = 0

func _volver() -> void:
	_indice = (_indice + 1) % _ramas.size()
	_desde = _ave.global_position
	_ave.poner("volar")
	_fase = Fase.REMONTA
	_t = 0

func _physics_process(delta: float) -> void:
	if _ramas.is_empty():
		return
	var p := nino.global_position
	var dentro := nino.activo and not nino.congelado and not nino.trepando and p.x >= _zona.x and p.x <= _zona.y and absf(p.y - _piso) < 390
	if _huida > 0:
		_huida -= delta
		if _huida <= 0 or not dentro or p.x <= _zona.x + 5:
			nino.guion = 0
			_huida = 0
	_t += delta
	match _fase:
		Fase.POSADA:
			_ave.mirando = signf(p.x - _ave.global_position.x)
			if not dentro:
				_avisada = false
				if p.x > _zona.y and _indice == _ramas.size() - 1 and _ramas.size() > 1:
					_volver()   # ya pasó: vuelve al primer árbol y deja libre la subida
				return
			if not _avisada:
				Ambiente.tocar(self, "ave_1", -3, 1.5)
				_avisada = true
			if _t > 0.35 and not nino.sigilo() and nino.ruido() >= 0.9 and nino.guion == 0:
				_ave.poner("despegar")
				_fase = Fase.AVISO
				_t = 0
		Fase.AVISO:
			if _t > 0.32:
				_desde = _ave.global_position
				_ave.poner("picado")
				_fase = Fase.PICADO
				_t = 0
		Fase.PICADO:
			if not dentro or nino.sigilo():
				_volver()
				return
			var f := minf(_t / 0.65, 1)
			_ave.global_position = _desde.lerp(p - Vector2(0, 85), f * f)
			if f >= 1:
				Ambiente.tocar(self, "hojas", -4, 1.6)
				nino.golpe = 0.14
				nino.guion = -1
				_huida = 1.65
				_volver()
		Fase.REMONTA:
			var f := minf(_t / 1.8, 1)
			_ave.mirando = signf(_ramas[_indice].x - _desde.x)
			_ave.global_position = _desde.lerp(_ramas[_indice], f) - Vector2(0, 230 * sin(PI * f))
			if f >= 1:
				_posar()
