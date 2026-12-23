class_name AnimalHuye
extends Animado
## Un animal que huye corriendo, siempre de izquierda a derecha: cada especie con su paso, cada uno con su ritmo y su
## tamaño. Sirve en cualquier plano: "suelo" dice la altura del piso en x, en las coordenadas de su padre.

const VEL := {"pecari": 440.0, "venado": 510.0, "tapir": 430.0, "nandu": 520.0, "aguara_guasu": 480.0, "oso_hormiguero": 395.0,
	"carpincho": 405.0, "coati": 420.0, "zorro": 465.0, "tatu": 385.0, "aguti": 430.0, "lagarto": 390.0, "tapiti": 445.0}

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
	_pisar(minf(1.0, delta * 16.0))


## Deja todo medido y en memoria antes de que empiece la corrida (así no se traba al aparecer la manada).
static func preparar(especies: Array) -> void:
	for e in especies:
		var a := AnimalHuye.new()
		a.iniciar(e, func(_x): return 0.0, 0.0)
		for i in a.cantidad(a._anim):
			a.pies_en(a._anim, i)
		a.free()
