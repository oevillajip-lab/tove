class_name Orilla
extends Node2D
## Relieve visual en coordenadas del paralaje. No crea cuerpos ni modifica Terreno.

var tono := Color.BLACK
var centro := 0.0
var corre := 0.0                       # px/s que se corre este plano mientras el niño avanza
var posaderos: Array[Sprite2D] = []
var primer_matorral := 0
var _arbustos: Array[Sprite2D] = []
var _lejos: bool
var _agua: Color
var _brillo: Color
var seco := ShaderMaterial.new()      # troncos caídos: no se mecen (FondoTalado)
var escala_tala := 0.5
var _hojas := ShaderMaterial.new()
var _copas := ShaderMaterial.new()
var _fase := 0.0
var _reloj := 0.0
var _inicio := -INF


func armar(largo: float, lejos: bool) -> void:
	_lejos = lejos
	escala_tala = 0.3 if lejos else 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = 312 if lejos else 701
	for m in [_hojas, _copas, seco]:
		m.shader = preload("res://shaders/silueta.gdshader")
		m.set_shader_parameter("desenfoque", 1.8 if lejos else 0.9)
		m.set_shader_parameter("viento", 10.0 if m == seco else 6.0)
		m.set_shader_parameter("arbol", m == _copas)
		m.set_shader_parameter("copa", 0.43 if m == _copas else 1.0)
	var x := -2200.0
	var i := 0
	while x < largo + 2600:
		var h := rng.randf_range(115, 290) if lejos else rng.randf_range(230, 500)
		var especie := rng.randi_range(1, 6)
		var ruta := "res://vegetacion/monte/arbol_%02d.png" % especie
		var con_ramas := not lejos and i % 3 == 0
		var chico := i % 4 == 2
		if con_ramas:
			ruta = "res://vegetacion/arboles/trepar_%d.png" % rng.randi_range(1, 5)
			h = rng.randf_range(380, 520)
		elif chico:
			var p_ruta := "res://vegetacion/arboles/p%02d_%d.png" % [rng.randi_range(1, 18), rng.randi_range(1, 6)]
			if ResourceLoader.exists(p_ruta):
				ruta = p_ruta
				h = rng.randf_range(65, 130) if lejos else rng.randf_range(110, 210)
		var s := Sprite2D.new()
		s.texture = Carga.textura(ruta)
		s.centered = false
		s.offset = -s.texture.get_size() * Vector2(0.5, 1)
		s.scale = Vector2.ONE * h / s.texture.get_height()
		s.flip_h = rng.randf() < 0.5
		s.material = _hojas if chico else _copas
		var pie := h * 0.1
		s.position = Vector2(x, maxf(altura(x), maxf(altura(x - pie), altura(x + pie))) + h * 0.16)
		add_child(s)
		if con_ramas:
			posaderos.append(s)
		elif chico:
			_arbustos.append(s)
		x += rng.randf_range(120, 275) if lejos else rng.randf_range(265, 535)
		i += 1
	var cfg := {"carpetas": ["res://vegetacion/plantas"], "semilla": rng.seed,
		"alto": [25, 65] if lejos else [35, 90], "separacion": [95, 192]}
	primer_matorral = get_child_count()
	Matas.sembrar(self, cfg, -2100, largo + 2300, altura, _hojas, 0.19)
	for j in range(primer_matorral, get_child_count()):
		var c := get_child(j)
		if c is Sprite2D:
			_arbustos.append(c)


## Sacude suavemente los arbustos y árboles chicos del fondo cuando pasa un animal corriendo.
func rozar(x_local: float, dir: float) -> void:
	var ahora := Time.get_ticks_msec() * 0.001
	for s in _arbustos:
		if absf(s.position.x - x_local) > 62.0:
			continue
		if float(s.get_meta("rozado", -9.0)) + 0.7 > ahora:
			continue
		s.set_meta("rozado", ahora)
		var ang := dir * (0.07 if _lejos else 0.11)
		var tw := s.create_tween()
		tw.tween_property(s, "rotation", ang, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "rotation", -ang * 0.45, 0.18).set_trans(Tween.TRANS_SINE)
		tw.tween_property(s, "rotation", 0.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func altura(x: float) -> float:
	var a := x + (1312.0 if _lejos else 0.0)
	return 22 * sin(a * 0.003) + 11 * cos(a * 0.008) + 4 * sin(a * 0.025)


func pintar(paleta: Dictionary, cam: Vector2, dt: float) -> void:
	var punto := (get_parent() as Node2D).to_local(cam)
	corre = lerpf(corre, clampf((punto.x - centro) / maxf(dt, 0.001), -300.0, 300.0), 0.1)
	centro = punto.x
	position.y = punto.y + (-120.0 if _lejos else -3.0) - Camara.SUBIDA
	tono = paleta["monte"].lerp(paleta["niebla"], 0.13) if _lejos else paleta["arboles"]
	_hojas.set_shader_parameter("color", tono)
	_copas.set_shader_parameter("color", tono)
	seco.set_shader_parameter("color", tono)
	_agua = tono.lerp(paleta["niebla"], 0.30)
	_brillo = _agua.lerp(paleta["cielo_abajo"], 0.28)
	_reloj += dt
	if absf(centro - _inicio) > 320 or _reloj > 0.09:
		_fase += _reloj
		_reloj = 0
		_inicio = centro
		queue_redraw()


func _draw() -> void:
	if not is_finite(_inicio):
		return
	var izq := floori(_inicio / 20) * 20 - 2400
	var borde := PackedVector2Array()
	for x in range(izq, izq + 4801, 20):
		borde.append(Vector2(x, altura(x)))
	borde.append(Vector2(izq + 4800, 2100))
	borde.append(Vector2(izq, 2100))
	draw_colored_polygon(borde, tono)
	# El agua ocupa remansos entre las orillas. En el otro plano se abre un sendero.
	for k in range(floori(izq / 1800.0) - 1, ceili((izq + 4800) / 1800.0) + 1):
		var x0 := k * 1800.0 + (0 if _lejos else 840)
		var forma := PackedVector2Array()
		var vuelta := PackedVector2Array()
		for i in 49:
			var t := i / 48.0
			var x := x0 + 1130.0 * t
			var y := _curso(x)
			var ancho := sin(PI * t) * (16.0 + 5.0 * cos(x * 0.017) + 1.8 * sin(x * 0.095))
			forma.append(Vector2(x, y - ancho))
			if i > 0 and i < 48:
				vuelta.append(Vector2(x, y + ancho))
		vuelta.reverse()
		forma.append_array(vuelta)
		draw_colored_polygon(forma, _agua if _lejos else tono.lerp(_agua, 0.48))
		if _lejos:
			for i in range(6, 44, 3):
				var x := x0 + 1130.0 * i / 48
				var v := Vector2(x, _curso(x) + sin(i * 7.0) * 5)
				var r := Vector2(10.0 + 8.0 * sin(_fase * 2.0 + i), 0)
				draw_line(v - r, v + r, _brillo, 2.0, true)


func _curso(x: float) -> float:
	return 69.0 + 17 * sin(x * 0.007) + 5 * cos(x * 0.022)
