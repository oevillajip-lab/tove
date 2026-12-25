class_name AnimalHuye
extends Animado
## Un animal que huye corriendo, siempre de izquierda a derecha: cada especie con su paso, cada uno con su ritmo y su
## tamaño. Sirve en cualquier plano: "suelo" dice la altura del piso en x, en las coordenadas de su padre (NAN: un pozo).
## Los pozos los salta: despega con las manos en el borde, vuela estirado y cae del otro lado. Nunca corre por el aire.

const VEL := {"pecari": 440.0, "venado": 510.0, "tapir": 430.0, "nandu": 520.0, "aguara_guasu": 480.0, "oso_hormiguero": 395.0,
	"carpincho": 405.0, "coati": 420.0, "zorro": 465.0, "tatu": 385.0, "aguti": 430.0, "lagarto": 390.0, "tapiti": 445.0}

const GRAVEDAD := 2160.0
const ALCANZA := 1400.0    # hasta dónde busca la otra orilla
static var _estirado := {}  # especie -> su cuadro más largo: el del salto

var _salto := {}           # {de, a (x), y0, y1, alto}
var especie := ""
var vel := 0.0
var asoma := 1.0           # qué parte de su alto se ve por encima del suelo (los de adelante, solo el lomo)
var _anim := "huir"
var _suelo: Callable


func iniciar(cual: String, suelo: Callable, x: float, tamano := 1.0, color := Color.BLACK, desenfoque := 0.0, se_ve := 1.0) -> void:
	especie = cual
	asoma = se_ve
	_suelo = suelo
	cargar("res://animales/" + cual, color, desenfoque)
	_anim = "huir" if tiene("huir") else "correr"
	tam = tamano * randf_range(0.88, 1.12)
	vel = VEL[cual] * randf_range(0.93, 1.09)
	mirando = 1.0
	poner(_anim)
	frame = randi() % cantidad(_anim)
	speed_scale = vel / VEL[cual] / sqrt(tam / tamano)       # los más chicos dan pasos más seguidos
	position.x = x
	_pisar(1.0)


func _pisar(k: float) -> void:
	var y := apoyo(_suelo, position.x) if asoma == 1.0 else float(_suelo.call(position.x)) + medida().y * (1.0 - asoma)
	if not is_nan(y):
		position.y = lerpf(position.y, y - pies_en(_anim, frame), k)


## Corre; "escala" es la de su plano (lejos todo avanza menos).
func correr(delta: float, escala := 1.0) -> void:
	position.x += vel * escala * delta
	if _salto.is_empty():
		_mirar_adelante(vel * escala)
	if _salto.is_empty():
		_pisar(minf(1.0, delta * 16.0))
	else:
		_volar()


func saltando() -> bool:
	return not _salto.is_empty()


## ¿Se termina el suelo delante de sus manos? Salta hasta la otra orilla.
func _mirar_adelante(v: float) -> void:
	if asoma < 1.0:
		return
	var medio := medida().x * 0.36
	var borde := position.x + medio
	if not is_nan(_suelo.call(borde)):
		return
	var x := borde
	while is_nan(_suelo.call(x)):
		x += 12.0
		if x > borde + ALCANZA:
			return
	var hasta := x + medio + 12.0                       # las patas de atrás también caen en tierra
	var t := (hasta - position.x) / v
	var y1 := apoyo(_suelo, hasta)
	var y0 := y1 if is_nan(_suelo.call(position.x)) else position.y + pies_en(_anim, frame)     # nació sobre el pozo, fuera de pantalla
	_salto = {"de": position.x, "a": hasta, "y0": y0, "y1": y1,
		"alto": clampf(GRAVEDAD * t * t / 8.0, 30.0, 150.0)}


## El arco. Las patas siguen su paso hasta quedar estiradas, y así vuela.
func _volar() -> void:
	var f: float = (position.x - _salto["de"]) / (_salto["a"] - _salto["de"])
	if f >= 1.0:
		_salto = {}
		rotation = 0.0
		play(_anim)
		_pisar(1.0)
		return
	if frame == _cuadro_estirado() and f < 0.8:
		pause()
	elif not is_playing():
		play(_anim)
	var sube: float = _salto["alto"] * 4.0
	position.y = lerpf(_salto["y0"], _salto["y1"], f) - sube * f * (1.0 - f) - pies_en(_anim, frame)
	rotation = clampf(atan2(-sube * (1.0 - 2.0 * f), _salto["a"] - _salto["de"]), -0.6, 0.6) * 0.55


func _cuadro_estirado() -> int:
	if not _estirado.has(especie):
		var mejor := 0
		for i in cantidad(_anim):
			if sprite_frames.get_frame_texture(_anim, i).get_image().get_used_rect().size.x > mejor:
				mejor = sprite_frames.get_frame_texture(_anim, i).get_image().get_used_rect().size.x
				_estirado[especie] = i
	return _estirado[especie]


## Deja todo medido y en memoria antes de que empiece la corrida (así no se traba al aparecer la manada).
static func preparar(especies: Array) -> void:
	for e in especies:
		var a := AnimalHuye.new()
		a.iniciar(e, func(_x): return 0.0, 0.0)
		for i in a.cantidad(a._anim):
			a.pies_en(a._anim, i)
		a._cuadro_estirado()
		a.free()
