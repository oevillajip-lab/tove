class_name NinoLena
extends Node2D
## La raja de leña encendida. El niño la enciende en una fogata (tocar cerca del fuego,
## animación antorcha_encender). Con ella en la mano salta pero no trepa ni se agarra
## de bordes, ramas ni lianas. Tocar = golpe (espanta murciélagos y pecaríes);
## mantener y soltar = la lanza hacia arriba (queda en el suelo, encendida, y se
## vuelve a tomar tocando cerca). La llama va en la punta de cada cuadro (anim.json "punta").

const GOLPE_RADIO := 460.0          # hasta dónde espanta sacudir la antorcha (pecaríes y murciélagos)
const MIEDO_RADIO := 300.0          # la llama encendida cerca: los pecaríes no se acercan
const LANZA := Vector2(370.0, -1060.0)
const TOMAR := 90.0

const PASO_ACOMODO := 0.55      # camina (no corre) hasta su lugar frente a la fogata
var _fogata: Node2D = null       # la fogata a la que se está acomodando para encender
var _en_fogata: Fogata = null    # la que está encendiendo: la llama nace en su fuego, no bajo tierra
var _acomodo := 0.0
var _moja := 0.0                 # cuánto la mojó la lluvia (0..1)
var nino: Nino
var tiene := false
var fuego: Fuego
var _suelta: Node2D = null          # la leña en el suelo (tirada)
var _vel := Vector2.ZERO
var _vel_lanza := Vector2.ZERO      # velocidad elegida al apuntar y lanzar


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
	n.murio.connect(_al_morir)


## Muere con la leña en la mano: la suelta (sigue ardiendo donde cae; en el agua se apaga).
func _al_morir() -> void:
	_fogata = null
	if not tiene:
		return
	_olvidar_suelta()
	tiene = false
	_suelta = _palo(llama())
	_vel = Vector2(90.0 * nino.mirando, -220.0)


## La animación que corresponde con la leña en la mano.
func anim(nombre: String) -> String:
	if not tiene:
		return nombre
	match nombre:
		"quieto": return "antorcha_quieto"
		"aterrizar_fuerte": return "antorcha_sigilo"
		"trastabillar": return "antorcha_caminar"   # tropieza caminando, no se agacha
		"correr": return "antorcha_correr"
		"sigilo", "agachado_rama": return "antorcha_sigilo"
		"salto_quieto", "salto_corriendo": return "antorcha_salto"   # el mismo salto, con la leña
	return nombre


func encendida() -> bool:
	return tiene or _suelta != null


## Dónde está la llama (en la mano o en el suelo).
func llama() -> Vector2:
	return fuego.global_position


func _process(delta: float) -> void:
	# cayendo a un pozo, la llama se pierde en la oscuridad del fondo (Terreno._profundidad)
	var hondo := nino.limite_caida - 750.0
	fuego.modulate.a = 1.0 - smoothstep(hondo - 15.0, hondo + 50.0, fuego.global_position.y)
	if _moja > 0.4:   # mojada: titila, a punto de apagarse
		fuego.modulate.a *= 1.0 - randf() * (_moja - 0.4)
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
			if _en_fogata and a.animation == "antorcha_encender":   # la punta se hunde: la llama, en el fuego
				fuego.global_position.y = minf(fuego.global_position.y, _en_fogata.fuego.global_position.y)
			elif a.animation != "antorcha_encender":
				_en_fogata = null
	if _fogata:
		_acomodarse(delta)
		return
	if not nino.activo or nino.congelado or nino.manos.ocupado():
		return
	if tiene and Input.is_action_just_released("apuntar"):
		_vel_lanza = Vector2(LANZA.x * nino.mirando, LANZA.y)
		if Gestos.mira_valida and Gestos.mira_dir.length() > Gestos.UMBRAL:
			if absf(Gestos.mira_dir.x) > 15.0:
				nino.mirando = signf(Gestos.mira_dir.x)
			_vel_lanza = Lanzar.en_direccion(Gestos.mira_dir)
			Gestos.mira_valida = false
			Gestos.mira_dir = Vector2.ZERO
		nino.manos.hacer("antorcha_lanzar", _soltar_al_aire)


## Doble toque: golpea con la leña, la recoge del suelo o la enciende en la fogata.
func tocar() -> bool:
	if not nino.activo or nino.congelado or nino.manos.ocupado() or _fogata:
		return false
	if nino.objeto_en_mano:   # con una piedra en la mano, doble toque es soltarla (ObjetosMundo)
		return false
	if tiene:
		_golpe()   # espanta al instante al sacudir la antorcha (sin esperar al final de la animación)
		nino.manos.hacer("antorcha_golpe", _golpe)
		return true
	if _suelta and _suelta.global_position.distance_to(nino.global_position) < TOMAR:
		nino.manos.hacer("agarrar", _recoger)
		return true
	for f in get_tree().get_nodes_in_group("fogatas"):
		if f.encendida and (f as Node2D).global_position.distance_to(nino.global_position) < 220.0:   # mojada no prende
			_fogata = f                    # primero camina hasta su lugar frente al fuego
			_acomodo = 0.0
			return true
	return false


## Camina normal hasta donde, agachado, la punta de la leña llega justo a la base de la llama;
## ahí se pone de frente al fuego y la enciende.
func _acomodarse(delta: float) -> void:
	_acomodo += delta
	var fx := _fogata.global_position.x
	var lado := signf(fx - nino.global_position.x)
	if lado == 0.0:
		lado = nino.mirando
	var meta := fx - lado * _alcance()
	var dx := meta - nino.global_position.x
	if absf(dx) > 3.0 and _acomodo < 3.0:
		nino.guion = signf(dx) * PASO_ACOMODO
		return
	nino.guion = 0.0
	nino.velocity.x = 0.0
	nino.mirando = lado
	_en_fogata = _fogata as Fogata
	_fogata = null
	# Se agacha SIN palo (agarrar 0..17); abajo toma la leña de la fogata y se levanta ya encendida (antorcha_encender 32..fin)
	nino.manos.hacer_tramo("agarrar", 0, 17, func():
		_olvidar_suelta()
		tiene = true
		fuego.visible = true
		fuego.encender(true)
		nino.manos.hacer_tramo("antorcha_encender", 32, -1))


## Reaparece con ella en la mano, encendida (en los tramos que sin leña no se pueden pasar).
func dar() -> void:
	_olvidar_suelta()
	tiene = true
	_moja = 0.0
	fuego.scale = Vector2.ONE
	fuego.visible = true
	fuego.encender(true)


## Cuánto adelante de los pies queda la punta de la leña cuando toca el fuego (el cuadro más bajo).
func _alcance() -> float:
	var a := nino.animado
	var cfg: Dictionary = a.datos.get("antorcha_encender", {})
	var mejor := [0.0, -INF]
	for p in cfg.get("punta", []):
		if float(p[1]) > mejor[1]:
			mejor = [float(p[0]), float(p[1])]
	return mejor[0] * float(cfg.get("escala", 1.0)) * a.tam


## Espanta lo que esté cerca (murciélagos, pecaríes): todos los del grupo "miedo_fuego".
func _golpe() -> void:
	fuego.avivar(0.9)
	for b in get_tree().get_nodes_in_group("miedo_fuego"):
		b.espantar(llama(), GOLPE_RADIO)


func _soltar_al_aire() -> void:
	_olvidar_suelta()
	tiene = false
	_suelta = _palo(llama())           # el palo, negro, girando en el aire
	_vel = _vel_lanza if _vel_lanza != Vector2.ZERO else Vector2(LANZA.x * nino.mirando, LANZA.y)
	_vel_lanza = Vector2.ZERO


## El palo de leña suelto (negro), puesto en el mundo.
func _palo(donde: Vector2) -> Line2D:
	var p := Line2D.new()
	p.points = PackedVector2Array([Vector2(-26, 0), Vector2(26, 0)])
	p.width = 6.0
	p.default_color = Color.BLACK
	p.z_index = 9
	get_parent().get_parent().add_child(p)
	p.global_position = donde
	return p


## La lluvia la moja: chisporrotea, se apaga y el palo apagado queda en el suelo
## (ya no sirve; para otra hay que volver a una fogata). Si está volando, espera a que caiga.
## (La llama es hija del niño: se oculta enseguida para que no lo siga mientras se apaga.)
func apagar() -> void:
	if not encendida() or (_suelta and _vel != Vector2.ZERO):
		return
	fuego.encender(false)
	fuego.visible = false
	_moja = 0.0
	fuego.scale = Vector2.ONE
	Ambiente.tocar(nino, "fuego", -16.0, 1.8)   # chisporrotea al mojarse
	if _suelta:
		Humo.en(_suelta, _suelta.global_position + Vector2(24, -4).rotated(_suelta.rotation), 5.0, 0.8)
		_suelta = null                 # queda tirada donde estaba, apagada y humeando
		return
	tiene = false
	var palo := _palo(llama())
	Humo.en(palo, palo.global_position + Vector2(24, -2), 5.0, 0.8)
	var t: Terreno = get_tree().get_first_node_in_group("escena").terreno
	var x := palo.global_position.x + nino.mirando * 30.0
	var y := t.altura_en(x, nino.global_position.y - 150.0)
	if is_nan(y):                      # sobre un pozo: se cae y se pierde
		palo.queue_free()
		return
	var tw := palo.create_tween()
	tw.tween_property(palo, "global_position", Vector2(x, y - 3.0), 0.35).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(palo, "rotation", 0.15, 0.35)


## La lluvia la va mojando (0 seca, 1 empapada): la llama se achica y titila cada vez más;
## empapada, se apaga y queda la brasa humeando.
func mojar(f: float) -> void:
	if not encendida():
		return
	_moja = f
	fuego.scale = Vector2.ONE * lerpf(1.0, 0.3, f)
	if f >= 1.0 and _suelta and _vel != Vector2.ZERO:   # volando (cruzó un chorro): se apaga ya y cae apagada
		if fuego.visible:
			fuego.encender(false)
			fuego.visible = false
			Ambiente.tocar(nino, "fuego", -16.0, 1.8)
			Humo.en(_suelta, _suelta.global_position, 3.0, 0.6)
	elif f >= 1.0:
		apagar()


func _volar(delta: float) -> void:
	if _vel != Vector2.ZERO:
		var antes := _suelta.global_position
		_vel.y += Nino.GRAVEDAD * delta
		var sig := antes + _vel * delta
		# colisión contra paredes y techos sólidos: nunca atraviesa roca
		var q := PhysicsRayQueryParameters2D.create(antes, sig)
		q.collision_mask = Nino.CAPA_SUELO
		q.exclude = [nino.get_rid()]
		var hit := nino.get_world_2d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			sig = hit.position + hit.normal * 4.0
			if absf(hit.normal.x) > 0.5:
				_vel.x = -_vel.x * 0.25
			elif hit.normal.y > 0.5:
				_vel.y = maxf(_vel.y * -0.15, 0.0)
			else:
				_suelta.global_position = sig
				_suelta.rotation = 0.15
				_vel = Vector2.ZERO
		_suelta.global_position = sig
		if _vel != Vector2.ZERO:
			_suelta.rotation += delta * 9.0 * signf(_vel.x + 0.01)
		var esc: Escena = get_tree().get_first_node_in_group("escena")
		# si cae al agua, chisporrotea y se apaga al instante
		var agua: Agua = esc.agua_en(_suelta.global_position.x) if esc else null
		if agua and _suelta.global_position.y >= agua.superficie - 4.0:
			agua.onda(_suelta.global_position.x, 0.8)
			var fx: Efectos = get_tree().get_first_node_in_group("efectos")
			if fx:
				fx.salpicar(Vector2(_suelta.global_position.x, agua.superficie), "chica", 0.8)
			_vel = Vector2.ZERO
			apagar()
			return
		var t: Terreno = esc.terreno
		var y := t.altura_en(_suelta.global_position.x, _suelta.global_position.y - 40.0)
		if not is_nan(y) and _vel.y > 0.0 and _suelta.global_position.y >= y - 3.0:
			_suelta.global_position.y = y - 3.0
			_suelta.rotation = 0.15
			_vel = Vector2.ZERO
			if _moja >= 1.0:          # se mojó en el aire (un chorro): al caer se apaga
				apagar()
				return
		elif _suelta.global_position.y > nino.limite_caida:   # cayó a un pozo: se perdió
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
