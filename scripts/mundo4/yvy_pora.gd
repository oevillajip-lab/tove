class_name YvyPora
extends Node2D
## Un Yvy Póra: parece una mata más del camino. Escondido no se le ve el cuerpo (hundido en la
## tierra, detrás de la mata); se mueve raro cuando el niño ya pasó, se levanta y lo corre.
## Al volver a esconderse se achica y es un arbusto otra vez. Lo maneja YvyPersecucion.

enum Estado { ARBUSTO, LEVANTA, CORRE, ESCONDE, AGARRA, CAE }

const MATA := "res://vegetacion/frente/arbusto.png"
const MATA_ALTO := 128.0
const HUNDIDO := 62.0         # px bajo tierra mientras es arbusto: solo asoma la punta de su copa
const LEVANTA := 0.62         # s que tarda en levantarse...
const ESCONDE := 0.5          # ... y en volver a ser arbusto

var estado := Estado.ARBUSTO
var animado: Animado
var x_inicial := 0.0
var _mata: Sprite2D
var _escala := Vector2.ONE
var _terreno: Terreno
var _t := 0.0
var _pies := 0.0              # lo que entran sus pies en el suelo
var _fuego: Fuego            # solo cuando se prende
var _raro := 0.0              # cuánto se está moviendo la mata, sin viento


## Una mata como las que son él: para que haya varias iguales y no se sepa cuál es.
static func mata(x: float, y: float) -> Sprite2D:
	var s := Silueta.crear(MATA, MATA_ALTO, Color.BLACK, 0.0, 5.0, x)
	s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height())
	s.position = Vector2(x, y + 16.0)
	s.flip_h = int(absf(x)) % 2 == 0
	s.z_as_relative = false
	s.z_index = 7
	return s


func iniciar(x: float, terreno: Terreno, tam := 1.0) -> void:
	_terreno = terreno
	scale = Vector2.ONE * tam
	x_inicial = x
	animado = Animado.new()
	animado.cargar("res://mitos/yvy_pora")
	animado.z_index = 5
	add_child(animado)
	_mata = mata(0.0, 0.0)
	_mata.flip_h = false
	_escala = _mata.scale
	add_child(_mata)
	reiniciar()


func reiniciar() -> void:
	estado = Estado.ARBUSTO
	position.x = x_inicial
	animado.rotation = 0.0
	animado.speed_scale = 1.0
	if _fuego:
		_fuego.queue_free()
		_fuego = null
	_apoyar()
	_poner(0.0)
	_raro = 0.0


func _apoyar() -> void:
	var y := _terreno.altura_en(position.x)
	if not is_nan(y):
		position.y = y
		_pies = _terreno.apoyo(animado, position.x) - y
		if estado == Estado.CORRE:
			animado.position.y = _pies


func es_arbusto() -> bool:
	return estado == Estado.ARBUSTO


## Se mueve raro (el niño lo acaba de pasar): sin viento, desde adentro.
func inquietar(cuanto := 1.0) -> void:
	_raro = maxf(_raro, cuanto)


func levantarse(hacia: float) -> void:
	if estado != Estado.ARBUSTO:
		return
	estado = Estado.LEVANTA
	_t = 0.0
	animado.mirando = hacia
	Ambiente.tocar(self, "hojas", -3.0, 0.65)
	_hojas(10)


func esconderse() -> void:
	if estado in [Estado.ARBUSTO, Estado.ESCONDE]:
		return
	estado = Estado.ESCONDE
	_t = 0.0
	Ambiente.tocar(self, "hojas", -6.0, 0.8)
	_hojas(8)


## Corre hacia `dir` (sin pasar de `desde` ni `hasta`).
func correr(dir: float, vel: float, desde: float, hasta: float, delta: float) -> void:
	if estado != Estado.CORRE:
		return
	animado.mirando = dir
	var antes := position.x
	position.x = clampf(position.x + dir * vel * delta, desde, hasta)
	_apoyar()
	var v := absf(position.x - antes) / maxf(delta, 0.001)
	if vel < 160.0:
		animado.poner("caminar", -1, clampf(v / 70.0, 0.25, 1.6) / scale.x)
	else:
		animado.poner("correr", -1, clampf(v / 300.0, 0.4, 1.35) / scale.x)


## Se corre de lugar sin dejar de parecer una mata.
func arrastrar(dx: float) -> void:
	position.x += dx
	_apoyar()
	inquietar(0.5)


## Es madera seca: arde, y en el agua o al consumirse cae.
func arder(alto := 105.0) -> void:
	if _fuego:
		return
	_fuego = Fuego.new()
	_fuego.alto = alto
	_fuego.solo_llama = true
	_fuego.con_humo = false
	_fuego.position = Vector2(0, -28.0)
	_fuego.encendido = false
	_fuego.encender()
	_fuego.z_index = 6
	add_child(_fuego)


## El viento le sacude las ramas de la cabeza (0 nada, 1 un vendaval).
func agitar(k: float) -> void:
	var m := animado.material as ShaderMaterial
	m.set_shader_parameter("copa", 0.5)
	m.set_shader_parameter("fase", x_inicial)
	m.set_shader_parameter("viento", 7.0 * k)
	m.set_shader_parameter("sacudida", 0.9 * k)


## Se tira hacia alguien: f, de 0 a 1.
func saltar(f: float, x: float) -> void:
	estado = Estado.AGARRA
	position.x = x
	_apoyar()
	animado.poner("zarpazo", int(f * (animado.cantidad("zarpazo") - 1) * 0.6))
	animado.position.y = _pies - sin(f * PI) * 70.0


func caer() -> void:
	if estado == Estado.CAE:
		return
	estado = Estado.CAE
	_t = 0.0
	animado.speed_scale = 0.0
	if _fuego:
		_fuego.z_as_relative = false
		_fuego.z_index = 3               # el pie de la llama, detrás del suelo
	Ambiente.tocar(self, "aterrizar", -9.0, 0.8)


func agarrar() -> void:
	estado = Estado.AGARRA
	animado.poner("zarpazo", 4)
	animado.play("zarpazo")
	animado.speed_scale = 1.6


func _hojas(cuantas: int) -> void:
	var fx := get_tree().get_first_node_in_group("efectos") as Efectos
	if fx:
		fx.hojitas(global_position + Vector2(0, -60), cuantas, 0.8)


## k: 0 = arbusto, 1 = de pie. El cuerpo sale de la tierra y la mata se le va quedando chica.
func _poner(k: float) -> void:
	var n := animado.cantidad("levantarse") - 1
	animado.poner("levantarse", int(round(k * n)))
	animado.position.y = _pies + HUNDIDO * (1.0 - smoothstep(0.0, 0.7, k))
	animado.visible = k > 0.0 or _raro > 0.0
	_mata.visible = k < 0.98
	_mata.scale = _escala * Vector2(lerpf(1.0, 0.75, k), lerpf(1.0, 0.12, smoothstep(0.1, 1.0, k)))


func _process(delta: float) -> void:
	_t += delta
	match estado:
		Estado.LEVANTA:
			_poner(minf(1.0, _t / LEVANTA))
			_mata.rotation = sin(_t * 31.0) * 0.07 * (1.0 - _t / LEVANTA)
			if _t >= LEVANTA:
				_mata.rotation = 0.0
				estado = Estado.CORRE
		Estado.ESCONDE:
			_poner(maxf(0.0, 1.0 - _t / ESCONDE))
			if _t >= ESCONDE:
				estado = Estado.ARBUSTO
				_raro = 0.0
				_poner(0.0)
		Estado.CAE:                          # se dobla, queda tirado y el fuego se le va
			var k := smoothstep(0.0, 0.55, _t)
			animado.rotation = 1.42 * animado.mirando * k
			animado.position.y = _pies + 12.0 * k
			if _fuego:
				_fuego.position = Vector2(60.0 * animado.mirando * k, lerpf(-28.0, 24.0, k))
				_fuego.scale = Vector2.ONE * lerpf(1.0, 0.3, smoothstep(0.4, 4.0, _t))
				if _t > 4.0 and _fuego.encendido:
					_fuego.encender(false)
					Humo.en(self, global_position + Vector2(60.0 * animado.mirando, -10), 9.0, 0.9)
		Estado.ARBUSTO:
			if _raro > 0.0:                  # tiembla a tirones, y la punta de su copa sube y mira
				_raro = maxf(0.0, _raro - delta * 0.7)
				_mata.rotation = sin(_t * 23.0) * 0.05 * _raro
				_mata.scale.y = _escala.y * (1.0 + 0.1 * _raro * absf(sin(_t * 9.0)))
				animado.visible = _raro > 0.0
