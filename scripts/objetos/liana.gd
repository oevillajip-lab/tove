class_name Liana
extends Node2D
## Una liana que cuelga de lo alto. Sola se mece apenas con el viento; con el niño
## colgado es un péndulo (NinoLiana la maneja). Se dibuja como una liana de verdad: un tallo
## grueso que se afina hacia abajo, otra hebra más fina enroscada alrededor, nudos, hojas
## a los costados y algún zarcillo suelto. Todo sigue el vaivén.

const GRAVEDAD := 2160.0

var largo := 300.0
var angulo := 0.0               # 0 = colgando derecho; positivo = la punta hacia la izquierda
var vel_ang := 0.0
var ocupada := false
var _cuerda: Line2D
var _hebra: Line2D
var _hojas: Array[Sprite2D] = []
var _nudos: Array[Polygon2D] = []
var _zarcillos: Array[Line2D] = []
var _t := 0.0
var _forma := PackedVector2Array()    # el tallo, del amarre a la punta (local)

const HOJAS := ["res://vegetacion/hojas/hoja_00.png", "res://vegetacion/hojas/hoja_01.png", "res://vegetacion/hojas/hoja_02.png", "res://vegetacion/hojas/hoja_03.png", "res://vegetacion/hojas/hoja_04.png"]
const EN_HOJAS := [0.08, 0.15, 0.22, 0.3, 0.37, 0.44, 0.51, 0.58, 0.65, 0.72, 0.79, 0.86, 0.92, 0.97]
const EN_NUDOS := [0.2, 0.44, 0.69]
const EN_ZARCILLOS := [0.3, 0.57, 0.82]


## cfg: {x, y (de dónde cuelga), largo}
func armar(cfg: Dictionary) -> void:
	position = Vector2(float(cfg["x"]), float(cfg["y"]))
	largo = float(cfg.get("largo", 300))
	z_index = 3
	add_to_group("lianas")
	_cuerda = Line2D.new()
	_cuerda.default_color = Color.BLACK
	_cuerda.width = 20.0
	_cuerda.width_curve = _afinar(0.4)
	_cuerda.joint_mode = Line2D.LINE_JOINT_ROUND
	_cuerda.end_cap_mode = Line2D.LINE_CAP_ROUND
	add_child(_cuerda)
	_hebra = Line2D.new()                  # la hebra fina que se enrosca
	_hebra.default_color = Color.BLACK
	_hebra.width = 8.0
	_hebra.width_curve = _afinar(0.5)
	_hebra.joint_mode = Line2D.LINE_JOINT_ROUND
	add_child(_hebra)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(position.x)             # cada liana, siempre igual
	for f in EN_NUDOS:
		var n := Polygon2D.new()
		var pts := PackedVector2Array()
		var r: float = rng.randf_range(11.0, 15.0) * (1.0 - f * 0.4)
		for k in 9:
			pts.append(Vector2(cos(k * TAU / 9.0) * r * 0.8, sin(k * TAU / 9.0) * r * 1.3))
		n.polygon = pts
		n.color = Color.BLACK
		add_child(n)
		_nudos.append(n)
	for i in EN_HOJAS.size():
		var h := Silueta.crear(HOJAS[rng.randi() % HOJAS.size()], rng.randf_range(48.0, 70.0), Color.BLACK, 0.0, 2.0, i * 1.3)
		h.offset = Vector2(0.0, -h.texture.get_height() / 2.0)   # nace del tallo
		h.flip_v = i % 2 == 1
		add_child(h)
		_hojas.append(h)
	for f in EN_ZARCILLOS:
		var z := Line2D.new()
		z.default_color = Color.BLACK
		z.width = 5.0
		z.width_curve = _afinar(0.2)
		add_child(z)
		_zarcillos.append(z)
	_dibujar()


func _afinar(punta: float) -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0, 1.0))
	c.add_point(Vector2(1, punta))
	return c


## Un punto del tallo a la fracción f del largo (local) y hacia dónde va.
func _en(f: float) -> Vector2:
	var i := clampi(int(f * (_forma.size() - 1)), 0, _forma.size() - 2)
	var r: float = f * (_forma.size() - 1) - i
	return _forma[i].lerp(_forma[i + 1], r)


## Dónde queda un punto de la liana a cierta distancia del amarre.
func punto(dist: float) -> Vector2:
	return global_position + Vector2(-sin(angulo), cos(angulo)) * dist


func _process(delta: float) -> void:
	_t += delta
	if not ocupada:   # suelta: vuelve a colgar derecha y se mece con el viento
		var viento := (0.02 + Viento.ahora * 0.06) * sin(_t * 1.3)
		vel_ang += (-GRAVEDAD / largo * sin(angulo - viento)) * delta
		vel_ang *= 1.0 - 1.2 * delta
		angulo += vel_ang * delta
	_dibujar()


func _dibujar() -> void:
	var puntos := PackedVector2Array()
	for i in 25:   # toda entera, del amarre a la punta, con una curva apenas
		var f := float(i) / 24.0
		var p := Vector2(-sin(angulo), cos(angulo)) * largo * f
		# una cuerda pesada: la parte del medio se queda atrás del movimiento
		p += Vector2(cos(angulo), sin(angulo)) * (sin(f * PI) * (6.0 * sin(_t * 0.8) + clampf(vel_ang, -0.6, 0.6) * largo * 0.05)
			+ sin(f * TAU) * minf(largo * 0.03, 30.0))   # nunca recta: una S suave
		puntos.append(p)
	_cuerda.points = puntos
	_forma = puntos
	var lado := Vector2(cos(angulo), sin(angulo))      # perpendicular al tallo
	var abajo := Vector2(-sin(angulo), cos(angulo))
	var hebra := PackedVector2Array()
	for i in 49:                                        # se enrosca: va y viene alrededor del tallo
		var f := float(i) / 48.0
		hebra.append(_en(f) + lado * sin(f * 22.0) * 11.0 * (1.0 - f * 0.4))
	_hebra.points = hebra
	for k in _nudos.size():
		_nudos[k].position = _en(EN_NUDOS[k])
		_nudos[k].rotation = angulo
	for k in _hojas.size():
		var f: float = EN_HOJAS[k]
		var s := 1.0 if k % 2 == 0 else -1.0
		_hojas[k].position = _en(f)
		_hojas[k].rotation = angulo + s * 0.9 + 0.08 * sin(_t * 2.0 + k)   # salen hacia afuera y un poco abajo
		_hojas[k].scale.x = absf(_hojas[k].scale.x) * s
	for k in _zarcillos.size():
		var f: float = EN_ZARCILLOS[k]
		var s := -1.0 if k % 2 == 0 else 1.0
		var base := _en(f)
		var z := PackedVector2Array()
		for j in 6:                                     # una ramita fina que cuelga y se riza
			var g := j / 5.0
			z.append(base + lado * s * (14.0 + 30.0 * g) + abajo * (60.0 * g) + lado * s * sin(g * 7.0 + _t) * 8.0 * g)
		_zarcillos[k].points = z
