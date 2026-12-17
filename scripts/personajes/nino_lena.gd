class_name NinoLena
extends Node2D
## La raja de leña encendida. El niño la enciende en una fogata (tocar cerca del fuego,
## animación antorcha_encender). Con ella en la mano salta pero no trepa ni se agarra
## de bordes, ramas ni lianas. Tocar = golpe (espanta murciélagos y pecaríes);
## mantener y soltar = la lanza hacia arriba (queda en el suelo, encendida, y se
## vuelve a tomar tocando cerca). La llama va en la punta de cada cuadro (anim.json "punta").

const GOLPE_RADIO := 280.0          # hasta dónde espanta un golpe
const MIEDO_RADIO := 300.0          # la llama encendida cerca: los pecaríes no se acercan
const LANZA := Vector2(240.0, -900.0)
const TOMAR := 90.0

var nino: Nino
var tiene := false
var fuego: Fuego
var _suelta: Node2D = null          # la leña en el suelo (tirada)
var _vel := Vector2.ZERO


func iniciar(n: Nino) -> void:
	nino = n
	fuego = Fuego.new()
	fuego.alto = 22.0
	fuego.con_humo = false
	fuego.radio_luz = 240.0
	fuego.encendido = false
	add_child(fuego)
	fuego.visible = false
	z_index = 2                     # delante del niño: la llama tapa la punta del palo


## La animación que corresponde con la leña en la mano.
func anim(nombre: String) -> String:
	if not tiene:
		return nombre
	match nombre:
		"quieto", "aterrizar_fuerte", "trastabillar": return "antorcha_quieto"
		"correr": return "antorcha_correr"
		"sigilo", "agachado_rama": return "antorcha_sigilo"
		"salto_quieto", "salto_corriendo": return "antorcha_salto"
	return nombre


func encendida() -> bool:
	return tiene or _suelta != null


## Dónde está la llama (en la mano o en el suelo).
func llama() -> Vector2:
	return fuego.global_position


func _process(delta: float) -> void:
	if _suelta:
		_volar(delta)
	elif tiene:
		var a := nino.animado
		var cfg: Dictionary = a.datos.get(a.animation, {})
		var puntas: Array = cfg.get("punta", [])
		if not puntas.is_empty():
			var p: Array = puntas[mini(a.frame, puntas.size() - 1)]
			var esc := float(cfg.get("escala", 1.0)) * a.tam
			fuego.global_position = nino.global_position + a.position + Vector2(float(p[0]) * esc * a.mirando, float(p[1]) * esc)
	if not nino.activo or nino.congelado or nino.manos.ocupado():
		return
	if Input.is_action_just_pressed("tocar"):
		_tocar()
	elif tiene and Input.is_action_just_released("apuntar"):
		nino.manos.hacer("antorcha_lanzar", _soltar_al_aire)


func _tocar() -> void:
	if nino.objeto_en_mano:   # con una piedra en la mano, tocar es soltarla (ObjetosMundo)
		return
	if tiene:
		nino.manos.hacer("antorcha_golpe", _golpe)
		return
	if _suelta and _suelta.global_position.distance_to(nino.global_position) < TOMAR:
		nino.manos.hacer("agarrar", _recoger)
		return
	for f in get_tree().get_nodes_in_group("fogatas"):
		if (f as Node2D).global_position.distance_to(nino.global_position) < 130.0:
			nino.mirando = signf(f.global_position.x - nino.global_position.x)
			nino.manos.hacer("antorcha_encender", func():
				_olvidar_suelta()          # una leña nueva: la tirada se apaga y queda
				tiene = true
				fuego.visible = true
				fuego.encender(true))
			return


## Espanta lo que esté cerca (murciélagos, pecaríes): todos los del grupo "miedo_fuego".
func _golpe() -> void:
	fuego.avivar(0.9)
	for b in get_tree().get_nodes_in_group("miedo_fuego"):
		b.espantar(llama(), GOLPE_RADIO)


func _soltar_al_aire() -> void:
	_olvidar_suelta()
	tiene = false
	_suelta = Line2D.new()             # el palo, negro, girando en el aire
	_suelta.points = PackedVector2Array([Vector2(-26, 0), Vector2(26, 0)])
	_suelta.width = 6.0
	_suelta.default_color = Color.BLACK
	_suelta.z_index = 9
	get_parent().get_parent().add_child(_suelta)
	_suelta.global_position = llama()
	_vel = Vector2(LANZA.x * nino.mirando, LANZA.y)


func _volar(delta: float) -> void:
	if _vel != Vector2.ZERO:
		_vel.y += Nino.GRAVEDAD * delta
		_suelta.global_position += _vel * delta
		_suelta.rotation += delta * 9.0 * signf(_vel.x + 0.01)
		var t: Terreno = get_tree().get_first_node_in_group("escena").terreno
		var y := t.altura_en(_suelta.global_position.x, _suelta.global_position.y - 40.0)
		if not is_nan(y) and _vel.y > 0.0 and _suelta.global_position.y >= y - 3.0:
			_suelta.global_position.y = y - 3.0
			_suelta.rotation = 0.15
			_vel = Vector2.ZERO
		elif _suelta.global_position.y > Nino.LIMITE_CAIDA:   # cayó a un pozo: se perdió
			_suelta.queue_free()
			_suelta = null
			fuego.encender(false)
			fuego.visible = false
			return
	fuego.global_position = _suelta.global_position + Vector2(24, -4).rotated(_suelta.rotation)


func _recoger() -> void:
	if _suelta == null:            # se cayó a un pozo mientras se agachaba
		return
	_suelta.queue_free()
	_suelta = null
	tiene = true


## La leña tirada deja de ser la del niño (se borra; la llama vuelve a la mano).
func _olvidar_suelta() -> void:
	if _suelta:
		_suelta.queue_free()
		_suelta = null
		_vel = Vector2.ZERO
