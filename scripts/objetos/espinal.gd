class_name Espinal
extends Node2D
## Un espinal cerrado que tapa el camino (tipo "espinal" en "objetos"). Es más alto que lo
## que el niño alcanza saltando (ni se salta ni se trepa: regla del salto real). Un golpe de
## leña encendida cerca lo prende (está en el grupo "miedo_fuego", como murciélagos y
## pecaríes): el fuego corre de un lado al otro, arde unos segundos (hay que esperar) y lo
## consume hasta abrir el paso. Sin leña, hay que volver a la fogata a encenderla.
## El que se queda pegado al fuego se quema: hay que apartarse y esperar a que se consuma.
## cfg: {x, ancho (px), alto (px), y (opcional: desde qué altura buscar el suelo)}

const PIEZAS := ["res://vegetacion/plantas/arbusto_espinoso.png", "res://vegetacion/plantas/cardo.png"]
const ARDE := 6.0               # s que tarda en consumirse
const ANCHO_FUEGO := 2.2       # cuánto se ensancha la llama (una sola) para cubrir la mata
const QUEMA := 1.8              # s desde que prende hasta que mata: el rato para apartarse
const CRECE := 2.2              # s que tarda el fuego en tomar toda la mata

var _ancho := 280.0
var _alto := 270.0
var _cuerpo: StaticBody2D
var _matas: Array[Sprite2D] = []
var _fuegos: Array[Fuego] = []
var _incendio: Node2D
var _t := -1.0                  # < 0: sin prender
var _sonido: AudioStreamPlayer


func armar(cfg: Dictionary, terreno: Terreno) -> void:
	_ancho = float(cfg.get("ancho", _ancho))
	_alto = float(cfg.get("alto", _alto))
	var x := float(cfg["x"])
	var desde := float(cfg.get("y", -200.0)) - 300.0
	var y := -INF
	for f in [-0.5, -0.25, 0.0, 0.25, 0.5]:   # apoyado en lo más bajo bajo todo su ancho
		var h := terreno.altura_en(x + _ancho * f, desde)
		if not is_nan(h):
			y = maxf(y, h)
	position = Vector2(x, y)
	z_index = 7                     # delante del niño: llega a la mata y queda entre las ramas
	add_to_group("miedo_fuego")
	_dibujar()
	_solido()


## Arbustos espinosos encimados (los de afuera tapan las caras del cuerpo) y cardos al pie.
func _dibujar() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(position.x)
	var partes := [[-0.42, 1.0, 0], [0.0, 1.08, 0], [0.4, 0.97, 0], [-0.22, 0.8, 0], [0.22, 0.85, 0],
		[-0.55, 0.45, 1], [0.52, 0.5, 1]]
	for p in partes:
		var alto: float = _alto * float(p[1]) * rng.randf_range(0.95, 1.05)
		var s := Silueta.crear(PIEZAS[p[2]], alto, Color.BLACK, 0.0, 6.0, position.x + p[0] * 100.0)
		s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height())
		s.position = Vector2(_ancho * float(p[0]), alto * 0.1)   # el pie, metido en la base
		s.flip_h = rng.randf() < 0.5
		s.set_meta("k", s.scale.y)
		add_child(s)
		_matas.append(s)


## El cuerpo: una cúpula irregular con caras casi paradas, así a 30 px de la cara ya pasa
## lo que alcanzan las manos en lo alto del salto (no hay borde de donde agarrarse).
func _solido() -> void:
	var m := _ancho / 2.0
	var a := _alto
	_cuerpo = StaticBody2D.new()
	var c := CollisionPolygon2D.new()
	c.polygon = PackedVector2Array([Vector2(-m, 20), Vector2(-m + 4, -a * 0.82), Vector2(-m + 26, -a * 0.94),
		Vector2(-m * 0.45, -a * 1.0), Vector2(-m * 0.05, -a * 0.96), Vector2(m * 0.4, -a * 1.02),
		Vector2(m - 24, -a * 0.93), Vector2(m - 5, -a * 0.8), Vector2(m, 20)])
	_cuerpo.add_child(c)
	add_child(_cuerpo)


## Un golpe de leña: si la llama llega a la mata, prende.
func espantar(desde: Vector2, radio: float) -> void:
	if _t >= 0.0:
		return
	var cerca := absf(desde.x - position.x) - _ancho / 2.0
	if cerca < radio * 0.5 and desde.y > position.y - _alto * 1.1:
		_prender()


func _prender() -> void:
	_t = 0.0
	# un solo fuego grande (no lenguas sueltas): la mata queda adentro del fuego y adelante solo
	# se ve el pasto del camino, que tapa la base; arranca chiquito y crece
	_incendio = Node2D.new()
	_incendio.position = Vector2(0, 14.0)   # bien metido en la base donde pisa el niño, nunca flotando
	_incendio.scale = Vector2.ONE * 0.1
	_incendio.z_as_relative = false
	_incendio.z_index = 7            # delante de la mata que arde (queda adentro del fuego), detrás del pasto del camino (8)
	add_child(_incendio)
	var f := Fuego.new()
	f.alto = _alto * 1.15
	f.encendido = false
	f.radio_luz = 420.0
	_incendio.add_child(f)
	_fuegos.append(f)
	_sonido = Ambiente.tocar(self, "fuego", -4.0)


## Arde: el fuego corre por la mata, la consume hasta el suelo y abre el paso.
func _process(delta: float) -> void:
	if _t < 0.0:
		return
	_t += delta
	var come := clampf((_t - 1.2) / (ARDE - 1.2), 0.0, 1.0)
	for f in _fuegos:
		f.encender(_t < ARDE)
	var crece := smoothstep(0.0, CRECE, _t)              # de una chispa a todo el matorral
	var k := lerpf(0.1, 1.0, crece) * lerpf(1.0, 0.35, come)
	_incendio.scale = Vector2(k * ANCHO_FUEGO, k)     # una sola llama ancha, del ancho de la mata
	for s in _matas:
		s.scale.y = float(s.get_meta("k")) * (1.0 - come * 0.95)
		s.modulate.a = 1.0 - smoothstep(0.7, 1.0, come)
	if _t > QUEMA and _t < ARDE:
		var n := get_tree().get_first_node_in_group("nino") as Nino
		if n and Alcance.llega(n, position, _ancho * 0.5 + lerpf(65.0, 20.0, come), _alto):
			n.morir()
			n.atrapado(true)
	if _cuerpo and _t > ARDE - 1.0:   # ya casi no queda: se pasa
		_cuerpo.queue_free()
		_cuerpo = null
	if _sonido and _t > ARDE:
		Ambiente.apagar(_sonido, 2.5)
		_sonido = null
	if _t > ARDE + 5.0:
		queue_free()
