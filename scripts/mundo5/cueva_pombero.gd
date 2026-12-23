class_name CuevaPombero
extends Node2D
## La cueva a oscuras: el niño entra, no se ve nada y se cortan los controles. Se oye un fuego que prende: es el Pombero,
## con una leña encendida en la mano. Se da vuelta y camina; el niño lo sigue solo. Afuera prende la fogata con su leña y se
## sienta al lado, como la primera vez. Ahí vuelve el control. Pasa una sola vez.
## cfg: {disparo_x, x (donde el niño se frena), boca_x y sale_x (dónde se entra y se sale de lo oscuro), pombero_x, fogata_x, siguiente_x (hasta dónde camina el niño)}

const CAMINA := 100.0
## Con la leña en la mano usa sus movimientos "_lena": va dibujada en el puño y la llama sigue su punta.
## Lo que hace antes de caminar: [animación, mira, segundos (0 = lo que dure)]
const ANTES := [["quieto_lena", -1.0, 2.0], ["girar_lena", -1.0, 0.0], ["quieto_lena", 1.0, 0.5]]
## Y al llegar a la fogata.
const LUEGO := [["quieto_lena", 1.0, 0.6], ["mostrar_lena", 1.0, 0.0], ["quieto", 1.0, 0.8]]

const NEGRO := preload("res://shaders/oscuridad_cueva.gdshader")

var nino: Nino
var animado: Animado
var fase := "espera"           # espera, oscuro, antes, camina, prende, rodea, mira, sienta, fin
var _cfg := {}
var _terreno: Terreno
var _fuego: Fuego
var _t := 0.0
var _i := 0
var _vel := 0.0
var _crepita: AudioStreamPlayer
var _negro: ColorRect          # adentro no se ve nada: solo alrededor del fuego
var _hueco := 0.0


func iniciar(cfg: Dictionary, n: Nino, esc: Escena) -> void:
	nino = n
	_cfg = cfg
	_terreno = esc.terreno
	z_index = 5
	animado = Animado.new()
	animado.cargar("res://personajes/pombero")
	animado.giro_suave = 0.0
	animado.mirando = -1.0
	add_child(animado)
	animado.poner("quieto_lena")
	_fuego = Fuego.new()
	_fuego.alto = 34.0
	_fuego.con_humo = false
	_fuego.radio_luz = 330.0
	_fuego.encendido = false
	add_child(_fuego)
	_fuego.visible = false
	if n.global_position.x > float(cfg["fogata_x"]):          # se entró más adelante
		_sentar_ya()
		return
	_poner_en(float(cfg["pombero_x"]))
	visible = false
	_negro = ColorRect.new()
	_negro.size = Vector2(8000, 8000)
	_negro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_negro.material = ShaderMaterial.new()
	_negro.material.shader = NEGRO
	_negro.z_index = 60
	_negro.top_level = true
	n.get_parent().add_child(_negro)


func _poner_en(x: float) -> void:
	position = Vector2(x, _terreno.apoyo(animado, x, nino.global_position.y - 90.0))


func _sentar_ya() -> void:
	_poner_en(float(_cfg["fogata_x"]) + 150.0)
	animado.poner("levantarse", 0)
	_fogata().encender()
	_soltar_palo()
	fase = "fin"


## Entrando se cierra el negro; el fuego abre un hueco; y afuera se va.
func _oscurecer(delta: float) -> void:
	var x := nino.global_position.x
	var cuanto := smoothstep(float(_cfg["boca_x"]), float(_cfg["x"]) - 60.0, x)
	if fase == "camina":
		cuanto = 1.0 - smoothstep(float(_cfg["sale_x"]) - 160.0, float(_cfg["sale_x"]) + 120.0, position.x)
	elif fase in ["prende", "rodea", "mira", "sienta", "fin"]:
		_negro.queue_free()
		_negro = null
		return
	_hueco = move_toward(_hueco, 1.0 if _fuego.encendido else 0.0, delta * 0.8)
	_negro.position = to_global(_fuego.position) - Vector2(4000, 4000)
	_negro.material.set_shader_parameter("cuanto", cuanto)
	_negro.material.set_shader_parameter("hueco", _hueco)


func _fogata() -> Fogata:
	var mejor: Fogata = null
	for f in get_tree().get_nodes_in_group("fogatas"):
		if absf(f.global_position.x - float(_cfg["fogata_x"])) < 60.0:
			mejor = f
	return mejor


func _pasar(f: String) -> void:
	fase = f
	_t = 0.0
	_i = 0


func _physics_process(delta: float) -> void:
	_t += delta
	if _fuego.visible:
		_fuego.position = animado.punta()
	if _negro:
		_oscurecer(delta)
	match fase:
		"espera":
			if nino.global_position.x > float(_cfg["x"]) and nino.is_on_floor() and nino.activo:
				nino.congelado = true
				_pasar("oscuro")
		"oscuro":                                     # nada. Y de golpe, un fuego
			if _t > 1.9 and _crepita == null:
				visible = true
				_fuego.visible = true
				_fuego.encender()
				_fuego.avivar(1.0)
				_fuego.add_to_group("luz_de_cueva")
				_crepita = Ambiente.tocar(self, "fuego", -5.0)
				(get_viewport().get_camera_2d() as Camara).encuadrar(self, 120.0, 1.12)
				_pasar("antes")
				_gesto(ANTES[0])
		"antes":
			if _gestos(ANTES):
				_pasar("camina")
		"camina":
			_caminar(delta, float(_cfg["fogata_x"]) - 62.0)
			if absf(position.x - float(_cfg["fogata_x"]) + 62.0) < 3.0:
				_pasar("prende")
				_gesto(LUEGO[0])
		"prende":
			if _i == 1 and animado.frame > animado.cantidad("mostrar_lena") * 0.45 and not _fogata().encendida:
				_fogata().encender()
				_fogata().avivar(1.0)
				_soltar_palo()
				var f := animado.frame                 # la deja en el fuego: sigue el gesto con la mano vacía
				animado.poner("mostrar", f)
				animado.play("mostrar")
				animado.frame = f
			if _gestos(LUEGO):
				_pasar("rodea")
		"rodea":                                      # pasa al otro lado del fuego y se da vuelta
			_caminar(delta, float(_cfg["fogata_x"]) + 150.0)
			if position.x > float(_cfg["fogata_x"]) + 147.0:
				animado.poner("girar")
				_pasar("mira")
		"mira":
			if not animado.is_playing():
				animado.mirando = -1.0
				animado.poner("levantarse", animado.cantidad("levantarse") - 1)
				_pasar("sienta")
		"sienta":                                     # se sienta: lo mismo que pararse, al revés
			var ult := animado.cantidad("levantarse") - 1
			animado.poner("levantarse", maxi(0, ult - int(_t * 18.0)))
			if _t * 18.0 > ult + 8:
				nino.congelado = false
				(get_viewport().get_camera_2d() as Camara).soltar(self)
				Ambiente.apagar(_crepita, 2.0)
				_pasar("fin")
	if fase != "espera" and fase != "oscuro" and fase != "fin":
		_seguir()


## El niño lo sigue solo, a su paso, unos metros atrás.
func _seguir() -> void:
	var meta := minf(position.x - 185.0, float(_cfg["siguiente_x"]))
	var falta := meta - nino.global_position.x
	nino.guion = clampf(falta / 60.0, 0.0, 1.0) * CAMINA * 1.15 / Nino.CORRER if fase in ["camina", "prende", "rodea"] and falta > 8.0 else 0.0
	nino.mirando = 1.0


func _soltar_palo() -> void:
	_fuego.remove_from_group("luz_de_cueva")
	_fuego.encender(false)
	_fuego.visible = false


func _gesto(g: Array) -> void:
	_t = 0.0
	animado.mirando = g[1]
	animado.poner(g[0])


## Los gestos de una lista, uno atrás del otro. true: terminó el último.
func _gestos(lista: Array) -> bool:
	var g: Array = lista[_i]
	if (animado.is_playing() if float(g[2]) == 0.0 else _t < float(g[2])):
		return false
	if _i + 1 == lista.size():
		return true
	_i += 1
	_gesto(lista[_i])
	return false


func _caminar(delta: float, hasta: float) -> void:
	animado.mirando = 1.0
	_vel = move_toward(_vel, CAMINA if hasta - position.x > 40.0 else 45.0, 130.0 * delta)
	var anda := "caminar_lena" if _fuego.visible else "caminar"
	animado.poner(anda, -1, _vel / animado.vel_natural("caminar_lena"))
	_poner_en(minf(hasta, position.x + _vel * delta))
