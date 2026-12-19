class_name Liana
extends Node2D
## Una liana que cuelga de lo alto. Sola se mece apenas con el viento; con el niño
## colgado es un péndulo (NinoLiana la maneja). Se dibuja con el arte de Oscar
## (vegetacion/lianas, cortado por herramientas/cortar_lianas.py): una tira que sigue la
## curva y el vaivén, armada con el inicio (aferrada a una rama), tramos del medio al azar
## (cada liana distinta, siempre igual) y el fin (la punta). Hojas y zarcillos son parte de
## la tira: nunca se despegan. El tallo va justo por el medio (ahí se agarra el niño).

const GRAVEDAD := 2160.0

var largo := 300.0
var angulo := 0.0               # 0 = colgando derecho; positivo = la punta hacia la izquierda
var vel_ang := 0.0
var ocupada := false
var trepable := false           # colgado de ella se puede subir y bajar (NinoLiana)
var _cuerda: Line2D
var _t := 0.0
var _forma := PackedVector2Array()    # el tallo, del amarre a la punta (local)
var _floja := 1.0                     # 1 colgando suelta (con curva); 0 tensa: con el niño, recta hasta sus manos

const ARTE := "res://vegetacion/lianas/"
const ESCALA := 0.62                  # px del juego por px del arte (tallo de ~13 px)
var _escala := ESCALA
static var _piezas: Dictionary = {}   # nombre -> Image (se cargan una vez)
static var _info: Dictionary = {}



## cfg: {x, y (de dónde cuelga), largo, grosor (1), agarrable (true), trepable (false)}
func armar(cfg: Dictionary) -> void:
	position = Vector2(float(cfg["x"]), float(cfg["y"]))
	largo = float(cfg.get("largo", 300))
	trepable = bool(cfg.get("trepable", false))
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


## La tira de esta liana: inicio + tramos de su tipo + fin, del largo justo.
func _tira() -> ImageTexture:
	if _info.is_empty():
		_info = JSON.parse_string(FileAccess.get_file_as_string(ARTE + "piezas.json"))
		for p in _info["piezas"]:
			var img: Image = (load(ARTE + String(p[0])) as Texture2D).get_image()
			if img.is_compressed():
				img.decompress()
			img.convert(Image.FORMAT_RGBA8)
			_piezas[String(p[0])] = img
	# cada liana es de un solo tipo (una fila de la lámina: tramo_<tipo>_<k>), elegido al azar pero siempre igual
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
	var punta := "fin_%s.png" % tipo if _piezas.has("fin_%s.png" % tipo) else "fin.png"
	var lista: Array[String] = ["inicio.png"]
	var falta: float = largo / _escala - (_piezas["inicio.png"] as Image).get_width() - (_piezas[punta] as Image).get_width()
	while falta > 0.0:
		var t: String = tramos[rng.randi() % tramos.size()]
		lista.append(t)
		falta -= (_piezas[t] as Image).get_width()
	lista.append(punta)
	var ancho := 0
	for n in lista:
		ancho += (_piezas[n] as Image).get_width()
	var alto: int = (_piezas["inicio.png"] as Image).get_height()
	var tira := Image.create(ancho, alto, false, Image.FORMAT_RGBA8)
	var x := 0
	for n in lista:
		var img: Image = _piezas[n]
		tira.blit_rect(img, Rect2i(0, 0, img.get_width(), alto), Vector2i(x, 0))
		x += img.get_width()
	return ImageTexture.create_from_image(tira)


## Un punto del tallo a la fracción f del largo (local) y hacia dónde va.
func _en(f: float) -> Vector2:
	var i := clampi(int(f * (_forma.size() - 1)), 0, _forma.size() - 2)
	var r: float = f * (_forma.size() - 1) - i
	return _forma[i].lerp(_forma[i + 1], r)


## El punto del tallo DIBUJADO (con su curva y su vaivén) más cercano a p, y a qué
## distancia del amarre está (a lo largo de la liana). [punto, distancia]
func cercano(p: Vector2) -> Array:
	var mejor := Vector2.INF
	var dist := 0.0
	var andado := 0.0
	for i in _forma.size() - 1:
		var a := to_global(_forma[i])
		var b := to_global(_forma[i + 1])
		var c := Geometry2D.get_closest_point_to_segment(p, a, b)
		if c.distance_to(p) < mejor.distance_to(p):
			mejor = c
			dist = andado + a.distance_to(c)
		andado += a.distance_to(b)
	return [mejor, dist]


## Dónde queda un punto de la liana a cierta distancia del amarre.
func punto(dist: float) -> Vector2:
	return global_position + Vector2(-sin(angulo), cos(angulo)) * dist


func _process(delta: float) -> void:
	_t += delta
	_floja = move_toward(_floja, 0.0 if ocupada else 1.0, delta * (8.0 if ocupada else 1.5))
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
		# suelta, nunca recta: una S suave y el medio que se queda atrás del movimiento;
		# con el peso del niño se tensa y queda derecha (sus manos quedan justo sobre el tallo)
		p += Vector2(cos(angulo), sin(angulo)) * _floja * (sin(f * PI) * (6.0 * sin(_t * 0.8) + clampf(vel_ang, -0.6, 0.6) * largo * 0.05)
			+ sin(f * TAU) * minf(largo * 0.03, 30.0))
		puntos.append(p)
	_cuerda.points = puntos
	_forma = puntos
