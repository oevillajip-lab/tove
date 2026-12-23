class_name Liana
extends Node2D
## Una liana que cuelga de lo alto. Sola se mece apenas con el viento; con el niño
## colgado es un péndulo (NinoLiana la maneja). Usa las variantes de arte de Oscar
## (vegetacion/lianas/, piezas.json) y sigue el perfil exacto del tallo negro para
## que las manos del niño apoyen siempre sobre el tallo real sin píxeles vacíos.

const GRAVEDAD := 2160.0

var largo := 300.0
var angulo := 0.0               # 0 = colgando derecho; positivo = la punta hacia la izquierda
var vel_ang := 0.0
var ocupada := false
var trepable := false           # colgado de ella se puede subir y bajar (NinoLiana)
var dura := false              # gruesa y tensa: casi no se balancea, hay que saltar a la siguiente
var _cuerda: Line2D
var _t := 0.0
var _forma := PackedVector2Array()    # el tallo, del amarre a la punta (local)
var _perfil := PackedFloat32Array()   # desplazamiento real del tallo negro a lo largo de la tira (px de textura)
var _floja := 1.0                     # 1 colgando suelta (con curva); 0 tensa con el niño
var _vibra := 0.0                     # vibración al sujetarse (se disipa rápido)
var _vibra_t := 0.0

const ARTE := "res://vegetacion/lianas/"
const ESCALA := 0.62                  # px del juego por px del arte (tallo de ~13 px)
var _escala := ESCALA
static var _piezas: Dictionary = {}   # nombre -> Image (se cargan una vez)
static var _info: Dictionary = {}


## cfg: {x, y (de dónde cuelga), largo, grosor (1), agarrable (true), trepable (false), dura (false)}
func armar(cfg: Dictionary) -> void:
	position = Vector2(float(cfg["x"]), float(cfg["y"]))
	largo = float(cfg.get("largo", 300))
	trepable = bool(cfg.get("trepable", false))
	dura = bool(cfg.get("dura", false))
	z_index = 3
	_escala = ESCALA * float(cfg.get("grosor", 1.0))
	if cfg.get("agarrable", true):          # las finitas que cuelgan de un árbol no se agarran
		add_to_group("lianas")
	_cuerda = Line2D.new()
	_cuerda.texture = _tira()
	_cuerda.texture_mode = Line2D.LINE_TEXTURE_STRETCH
	_cuerda.width = float(_info.get("banda", 300)) * _escala
	_cuerda.joint_mode = Line2D.LINE_JOINT_ROUND
	add_child(_cuerda)
	_dibujar()


## Vibración al sujetarse a la liana + caída de hojitas chicas desde arriba.
func sacudir(fuerza := 1.0, mano_y := NAN) -> void:
	_vibra = maxf(_vibra, clampf(fuerza, 0.4, 1.4))
	_vibra_t = 0.0
	var fx: Efectos = get_tree().get_first_node_in_group("efectos") if is_inside_tree() else null
	if fx:
		var y_base := global_position.y + 24.0
		var y_origen := y_base if is_nan(mano_y) else maxf(y_base, mano_y - 230.0)
		var hasta := (global_position.y + largo + 120.0) if is_nan(mano_y) else (mano_y + 280.0)
		var cuantas := int(round(6.0 * clampf(fuerza, 0.4, 1.4)))
		fx.hojitas_caen(Vector2(global_position.x - sin(angulo) * maxf(0.0, y_origen - global_position.y), y_origen),
			maxi(2, cuantas), hasta, 48.0)


## La tira de esta liana: inicio + tramos de su tipo + fin, del largo justo, con su perfil de tallo.
func _tira() -> ImageTexture:
	if _info.is_empty():
		_info = JSON.parse_string(FileAccess.get_file_as_string(ARTE + "piezas.json"))
		for p in _info["piezas"]:
			var img: Image = (load(ARTE + String(p[0])) as Texture2D).get_image()
			if img.is_compressed():
				img.decompress()
			img.convert(Image.FORMAT_RGBA8)
			_piezas[String(p[0])] = img
	var tipos := {}
	for p in _info["piezas"]:
		var partes := String(p[0]).split("_")
		if partes[0] == "tramo":
			if not tipos.has(partes[1]):
				tipos[partes[1]] = []
			tipos[partes[1]].append(String(p[0]))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(position.x * 7.0 + position.y)
	var claves := tipos.keys()
	claves.sort()
	var tipo: String = claves[rng.randi() % claves.size()]
	var tramos: Array = tipos[tipo]
	var ini := "ini_%s.png" % tipo if _piezas.has("ini_%s.png" % tipo) else "inicio.png"
	var punta := "fin_%s.png" % tipo if _piezas.has("fin_%s.png" % tipo) else "fin.png"
	var lista: Array[String] = [ini]
	var falta: float = largo / _escala - (_piezas[ini] as Image).get_width() - (_piezas[punta] as Image).get_width()
	while falta > 0.0:
		var t: String = tramos[rng.randi() % tramos.size()]
		lista.append(t)
		falta -= (_piezas[t] as Image).get_width()
	lista.append(punta)
	var ancho := 0
	for n in lista:
		ancho += (_piezas[n] as Image).get_width()
	var alto: int = (_piezas[ini] as Image).get_height()
	var tira := Image.create(ancho, alto, false, Image.FORMAT_RGBA8)
	var perfiles: Dictionary = _info.get("perfiles", {})
	_perfil.clear()
	var x := 0
	for n in lista:
		var img: Image = _piezas[n]
		tira.blit_rect(img, Rect2i(0, 0, img.get_width(), alto), Vector2i(x, 0))
		x += img.get_width()
		var pf: Array = perfiles.get(n, [0.0, 0.0])
		for v in pf:
			_perfil.append(float(v))
	return ImageTexture.create_from_image(tira)


## Desplazamiento lateral (px del mundo) del tallo negro real en la fracción f (0..1) de la liana.
func _offset_tallo(f: float) -> float:
	if _perfil.size() < 2:
		return 0.0
	var pos := clampf(f, 0.0, 1.0) * (_perfil.size() - 1)
	var i := clampi(int(pos), 0, _perfil.size() - 2)
	return lerpf(_perfil[i], _perfil[i + 1], pos - i) * _escala


## Un punto del tallo a la fracción f del largo (local).
func _en(f: float) -> Vector2:
	var i := clampi(int(f * (_forma.size() - 1)), 0, _forma.size() - 2)
	var r: float = f * (_forma.size() - 1) - i
	return _forma[i].lerp(_forma[i + 1], r)


## El punto del tallo DIBUJADO (con su curva, vibración y eje negro real) más cercano a p.
func cercano(p: Vector2) -> Array:
	var mejor := Vector2.INF
	var dist := 0.0
	var andado := 0.0
	var perp := Vector2(cos(angulo), sin(angulo))
	var n := _forma.size() - 1
	for i in n:
		var a := to_global(_forma[i] + perp * _offset_tallo(float(i) / n))
		var b := to_global(_forma[i + 1] + perp * _offset_tallo(float(i + 1) / n))
		var c := Geometry2D.get_closest_point_to_segment(p, a, b)
		if c.distance_to(p) < mejor.distance_to(p):
			mejor = c
			dist = andado + a.distance_to(c)
		andado += a.distance_to(b)
	return [mejor, dist]


## Dónde queda el tallo negro real de la liana a cierta distancia del amarre.
func punto(dist: float) -> Vector2:
	var f := clampf(dist / maxf(largo, 1.0), 0.0, 1.0)
	var perp := Vector2(cos(angulo), sin(angulo))
	return to_global(_en(f) + perp * _offset_tallo(f))


func _process(delta: float) -> void:
	_t += delta
	_floja = move_toward(_floja, 0.0 if ocupada else 1.0, delta * (8.0 if ocupada else 1.5))
	if _vibra > 0.001:
		_vibra_t += delta
		_vibra = maxf(0.0, _vibra * exp(-delta * 6.5) - delta * 0.15)
	if not ocupada:   # suelta: vuelve a colgar derecha y se mece con el viento
		var viento := (0.02 + Viento.ahora * 0.06) * sin(_t * 1.3)
		vel_ang += (-GRAVEDAD / largo * sin(angulo - viento)) * delta
		vel_ang *= 1.0 - 1.2 * delta
		angulo += vel_ang * delta
	_dibujar()


func _dibujar() -> void:
	var puntos := PackedVector2Array()
	var perp := Vector2(cos(angulo), sin(angulo))
	for i in 25:
		var f := float(i) / 24.0
		var p := Vector2(-sin(angulo), cos(angulo)) * largo * f
		var onda := _floja * (sin(f * PI) * (6.0 * sin(_t * 0.8) + clampf(vel_ang, -0.6, 0.6) * largo * 0.05)
			+ sin(f * TAU) * minf(largo * 0.03, 30.0))
		if _vibra > 0.001:
			onda += sin(f * PI) * sin(_vibra_t * 36.0 + f * 3.0) * _vibra * 7.0
		p += perp * onda
		puntos.append(p)
	_cuerda.points = puntos
	_forma = puntos
