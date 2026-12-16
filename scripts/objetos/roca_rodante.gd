class_name RocaRodante
extends Node2D
## Una roca redonda que espera arriba de la loma. Cuando el niño pasa, rueda cuesta
## abajo detrás de él, cada vez más rápido. Si lo alcanza, lo aplasta (salvo que esté
## arriba, en una rama). Al chocar contra la pared se queda: es el escalón para subir.
## Si el niño muere antes, la roca vuelve arriba a esperar.
## cfg: {disparo_x, desde_x, pared_x, radio}

var nino: Nino
var terreno: Terreno
var radio := 62.0
var _desde := 0.0
var _disparo := 0.0
var _pared := 0.0
var _vel := 0.0
var _estado := "espera"     # espera, rueda, quieta
var _forma: Polygon2D


func iniciar(cfg: Dictionary, n: Nino, t: Terreno) -> void:
	nino = n
	terreno = t
	radio = float(cfg.get("radio", radio))
	_desde = float(cfg["desde_x"])
	_disparo = float(cfg["disparo_x"])
	_pared = float(cfg["pared_x"])
	z_index = 5
	_forma = Polygon2D.new()
	_forma.color = Color.BLACK
	_forma.polygon = _contorno()
	add_child(_forma)
	_volver()


## Un canto rodado: redondo pero irregular (nunca un círculo perfecto).
func _contorno() -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var p := PackedVector2Array()
	for i in 36:
		var a := float(i) / 36.0 * TAU
		p.append(Vector2(cos(a), sin(a)) * radio * (1.0 + 0.05 * sin(a * 3.0 + 1.0) + rng.randf_range(-0.025, 0.025)))
	return p


func _volver() -> void:
	_estado = "espera"
	_vel = 0.0
	_apoyar(_desde)


func _apoyar(x: float) -> void:
	var y := terreno.altura_en(x)
	if not is_nan(y):
		global_position = Vector2(x, y - radio * 0.92)


func _physics_process(delta: float) -> void:
	var nx := nino.global_position.x
	match _estado:
		"espera":
			if nino.activo and nx > _disparo:
				_estado = "rueda"
		"rueda":
			if nx < _disparo - 150.0:   # el niño volvió atrás (reapareció): la roca vuelve arriba
				_volver()
				return
			var y0 := terreno.altura_en(global_position.x)
			var y1 := terreno.altura_en(global_position.x + 20.0)
			var bajada := 0.0 if is_nan(y0) or is_nan(y1) else (y1 - y0) / 20.0
			_vel = clampf(_vel + (120.0 + bajada * 1400.0) * delta, 60.0, 470.0)
			var x := global_position.x + _vel * delta
			_forma.rotation += _vel / radio * delta
			if x + radio >= _pared:   # choca contra la pared y se queda
				x = _pared - radio
				_quedarse()
			_apoyar(x)
			_aplastar()
		"quieta":
			pass


func _aplastar() -> void:
	if not nino.activo:
		return
	var d := (nino.global_position + Vector2(0, -50)) - global_position
	var arriba := nino.global_position.y < global_position.y - radio - 4.0
	if d.length() < radio + 30.0 and not arriba:
		nino.morir()


## Queda quieta contra la pared: ahora es suelo (se pisa y se trepa).
func _quedarse() -> void:
	_estado = "quieta"
	var cuerpo := StaticBody2D.new()
	var col := CollisionPolygon2D.new()
	var pol := PackedVector2Array()
	for v in _forma.polygon:
		pol.append(v.rotated(_forma.rotation))
	col.polygon = pol
	cuerpo.add_child(col)
	add_child(cuerpo)
