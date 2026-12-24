class_name YvyPora
extends Node2D
## Un Yvy Póra: parece una mata más del camino. Escondido no se le ve el cuerpo (hundido en la
## tierra, detrás de la mata); se mueve raro cuando el niño ya pasó, se levanta y lo corre.
## Al volver a esconderse se achica y es un arbusto otra vez. Lo maneja YvyPersecucion.

enum Estado { ARBUSTO, LEVANTA, CORRE, ESCONDE, AGARRA, CAE }

const MATA := "res://vegetacion/frente/arbusto.png"
const MATA_ALTO := 128.0
const ALTO := 150.0           # hasta dónde llega con los brazos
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
var _fuego: YvyArde          # solo cuando se prende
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
	animado.z_as_relative = true
	animado.z_index = 5
	if _fuego:
		_fuego.queue_free()
		_fuego = null
		(animado.material as ShaderMaterial).set_shader_parameter("consume", 0.0)
		show()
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


## De pie, quieto, mirándolo. Apenas se mece.
func esperar(hacia: float) -> void:
	if estado != Estado.CORRE:
		return
	animado.mirando = hacia
	animado.poner("levantarse", animado.cantidad("levantarse") - 1)
	animado.position.y = _pies


## Otra vez de pie, después de haberlo agarrado.
func de_pie() -> void:
	estado = Estado.CORRE
	animado.speed_scale = 1.0
	esperar(animado.mirando)


## Se corre de lugar sin dejar de parecer una mata.
func arrastrar(dx: float) -> void:
	position.x += dx
	_apoyar()
	inquietar(0.5)


## Es madera seca: arde desde donde lo tocó el fuego, y se consume (YvyArde).
func arder(donde: Vector2) -> void:
	if _fuego == null:
		_fuego = YvyArde.en(animado, donde)


## El viento le sacude las ramas de la cabeza y lo empuja (0 nada, 1 un vendaval).
func agitar(k: float) -> void:
	var m := animado.material as ShaderMaterial
	m.set_shader_parameter("copa", 0.55)
	m.set_shader_parameter("fase", x_inicial)
	m.set_shader_parameter("viento", 11.0 * k)
	m.set_shader_parameter("sacudida", 1.1 * k)
	animado.rotation = 0.13 * k + 0.03 * k * sin(_t * 5.0 + x_inicial)


func caer() -> void:
	if estado == Estado.CAE:
		return
	estado = Estado.CAE
	_t = 0.0
	animado.speed_scale = 0.0
	animado.z_as_relative = false      # detrás del suelo, que tapa lo que queda hundido
	animado.z_index = 3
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
		Estado.CAE:                          # se dobla, queda tirado y se termina de consumir
			var k := smoothstep(0.0, 0.55, _t)
			animado.rotation = 1.42 * animado.mirando * k
			animado.position.y = _pies + 12.0 * k
			if _fuego and visible and _fuego.consumido():
				Humo.en(get_parent(), global_position + Vector2(60.0 * animado.mirando, -10), 9.0, 0.9)
				hide()
		Estado.ARBUSTO:
			if _raro > 0.0:                  # tiembla a tirones, y la punta de su copa sube y mira
				_raro = maxf(0.0, _raro - delta * 0.7)
				_mata.rotation = sin(_t * 23.0) * 0.05 * _raro
				_mata.scale.y = _escala.y * (1.0 + 0.1 * _raro * absf(sin(_t * 9.0)))
				animado.visible = _raro > 0.0
