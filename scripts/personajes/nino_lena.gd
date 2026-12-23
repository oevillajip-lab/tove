class_name NinoLena
extends Node2D
## La raja de leña encendida. El niño la enciende en una fogata (tocar cerca del fuego,
## animación antorcha_encender). Con ella en la mano salta pero no trepa ni se agarra
## de bordes, ramas ni lianas. Tocar = sacudirla (espanta murciélagos y pecaríes), parado, corriendo o en el aire: nunca lo frena;
## mantener y soltar = la lanza hacia arriba (queda en el suelo, encendida, y se
## vuelve a tomar tocando cerca). La llama va en la punta de cada cuadro (anim.json "punta").

const GOLPE_RADIO := 460.0          # hasta dónde espanta sacudir la antorcha (pecaríes y murciélagos)
const MIEDO_RADIO := 300.0          # la llama encendida cerca: los pecaríes no se acercan
const LANZA := Vector2(370.0, -1060.0)
const TOMAR := 110.0
const PASO_ACOMODO := 0.55      # camina (no corre) hasta su lugar frente a la fogata...
const PASO_RECOGER := 1.0       # ... y a la leña tirada va de un tranco
const SACUDE := 1.0 / 3.0       # s de una sacudida (una vuelta de antorcha_agitar)
const ENCENDER := "antorcha_encender"
const RECOGER := "antorcha_recoger"

var _va := {}                    # a dónde se está acomodando: {x, mira, luego}
var _en_fogata: Fogata = null    # la que está encendiendo: la llama nace en su fuego, no bajo tierra
var _acomodo := 0.0
var _sacude := 0.0               # s que le quedan de sacudirla
var _moja := 0.0                 # cuánto la mojó la lluvia (0..1)
var nino: Nino
var tiene := false
var fuego: Fuego
var _suelta: LenaSuelta = null          # la leña en el suelo (tirada)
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
	_va = {}
	if tiene:
		_soltar_con(Vector2(90.0 * nino.mirando, -220.0))


## La animación que corresponde con la leña en la mano.
func anim(nombre: String) -> String:
	if not tiene:
		return nombre
	if _sacude > 0.0:
		match nombre:
			"quieto", "agachado_rama": return "antorcha_agitar"
			"correr", "sigilo", "trastabillar": return "antorcha_agitar_correr"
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
	_sacude = maxf(0.0, _sacude - delta)
	# cayendo a un pozo, la llama se pierde en la oscuridad del fondo (Terreno._profundidad)
	var hondo := nino.limite_caida - 750.0
	fuego.modulate.a = 1.0 - smoothstep(hondo - 15.0, hondo + 50.0, fuego.global_position.y)
	if _moja > 0.4:   # mojada: titila, a punto de apagarse
		fuego.modulate.a *= 1.0 - randf() * (_moja - 0.4)
	if _suelta:
		_volar(delta)
	elif tiene:
		var a := nino.animado
		if a.datos.get(a.animation, {}).has("punta"):
			fuego.global_position = nino.global_position + a.punta()
			if _en_fogata and a.animation == ENCENDER:   # la punta se hunde: la llama, en el fuego
				fuego.global_position.y = minf(fuego.global_position.y, _en_fogata.fuego.global_position.y)
			elif a.animation != ENCENDER:
				_en_fogata = null
	if not _va.is_empty():
		_acomodarse(delta)
		return
	if not nino.activo or nino.congelado or nino.manos.ocupado():
		return
	if tiene and Input.is_action_just_released("apuntar") and not Gestos.sin_tirar:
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
	if not nino.activo or nino.congelado or not nino.manos.listo() or not _va.is_empty():
		return false
	if nino.objeto_en_mano:   # con una piedra en la mano, doble toque es soltarla (ObjetosMundo)
		return false
	if tiene:
		_sacude = minf(_sacude + SACUDE, SACUDE * 1.5)      # toques seguidos: la sigue sacudiendo, sin parar
		_golpe()
		return true
	if _suelta and _suelta.quieta() and _suelta.global_position.distance_to(nino.global_position) < TOMAR:
		_ir_a_recoger()
		return true
	for f in get_tree().get_nodes_in_group("fogatas"):
		if f.encendida and (f as Node2D).global_position.distance_to(nino.global_position) < 220.0:   # mojada no prende
			var lado := signf(f.global_position.x - nino.global_position.x)     # primero camina hasta su lugar frente al fuego
			lado = lado if lado != 0.0 else nino.mirando
			_acomodo = 0.0
			_va = {"x": f.global_position.x - lado * _alcance(), "mira": lado, "luego": _encender.bind(f)}
			return true
	return false


## Camina normal hasta el lugar justo; ahí se pone de frente y hace lo suyo.
func _acomodarse(delta: float) -> void:
	_acomodo += delta
	var dx: float = _va["x"] - nino.global_position.x
	var paso: float = _va.get("paso", PASO_ACOMODO)
	if absf(dx) > 3.0 * paso / PASO_ACOMODO and _acomodo < 3.0:
		nino.guion = signf(dx) * paso
		return
	nino.guion = 0.0
	nino.velocity.x = 0.0
	nino.mirando = _va["mira"]
	var luego: Callable = _va["luego"]
	_va = {}
	luego.call()


## Se agacha SIN palo (agarrar 0..17); abajo toma la leña de la fogata, con la punta justo en la base de la llama, y se
## levanta ya encendida (antorcha_encender 32..fin).
func _encender(f: Fogata) -> void:
	_en_fogata = f
	nino.manos.hacer_tramo("agarrar", 0, 17, func():
		_olvidar_suelta()
		tiene = true
		fuego.visible = true
		fuego.encender(true)
		nino.manos.hacer_tramo(ENCENDER, 32, -1))


## La leña está acostada en el suelo: se para del lado que no arde, donde al agacharse la mano cae justo sobre ella.
func _ir_a_recoger() -> void:
	var p := _de_la_mano(RECOGER, "punta")
	var medio := absf(p.x + _de_la_mano(RECOGER, "cola").x) / 2.0
	var mira := _suelta.lado()
	var t: Terreno = get_tree().get_first_node_in_group("escena").terreno
	var y := t.altura_en(_suelta.global_position.x - mira * medio, nino.global_position.y - 90.0)
	if is_nan(y) or absf(y - _suelta.global_position.y) > 40.0:      # ahí no hay dónde pararse: del otro lado
		mira = -mira
	_acomodo = 1.5
	_va = {"x": _suelta.global_position.x - mira * medio, "mira": mira, "luego": _agacharse, "paso": PASO_RECOGER}


func _agacharse() -> void:
	if _suelta == null:
		return
	var a := nino.animado
	var en := a.orden(RECOGER).find(a.datos[RECOGER]["momento"]) / a.fps(RECOGER)
	_suelta.a_la_mano(nino.global_position + _de_la_mano(RECOGER, "punta"), nino.global_position + _de_la_mano(RECOGER, "cola"), en)
	nino.manos.hacer(RECOGER, _recoger)


## Dónde queda la punta (o la otra punta, "cola") de la leña en el cuadro "momento" de esa animación.
func _de_la_mano(cual: String, que: String) -> Vector2:
	var cfg: Dictionary = nino.animado.datos[cual]
	var p: Array = cfg["cola"] if que == "cola" else cfg["punta"][int(cfg["momento"])]
	return Vector2(float(p[0]) * nino.mirando, float(p[1])) * float(cfg["escala"]) * nino.animado.tam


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
	var baja: Array = (nino.animado.datos[ENCENDER]["punta"] as Array).reduce(func(a, b): return b if b[1] > a[1] else a)
	return float(baja[0]) * float(nino.animado.datos[ENCENDER]["escala"]) * nino.animado.tam


## Espanta lo que esté cerca (murciélagos, pecaríes): todos los del grupo "miedo_fuego".
func _golpe() -> void:
	fuego.avivar(0.9)
	for b in get_tree().get_nodes_in_group("miedo_fuego"):
		b.espantar(llama(), GOLPE_RADIO)


func _soltar_al_aire() -> void:
	_soltar_con(_vel_lanza if _vel_lanza != Vector2.ZERO else Vector2(LANZA.x * nino.mirando, LANZA.y))
	_vel_lanza = Vector2.ZERO


## Sale de la mano, desde donde la tenía.
func _soltar_con(vel: Vector2) -> void:
	_olvidar_suelta()
	tiene = false
	var cola := llama() + Vector2(-0.35 * nino.mirando, 1.0).normalized() * LenaSuelta.LARGO
	if nino.animado.animation == "antorcha_lanzar":
		cola = nino.global_position + _de_la_mano("antorcha_lanzar", "cola")
	_suelta = LenaSuelta.crear(nino.get_parent(), llama(), cola, vel)


## La lluvia la moja: chisporrotea, se apaga y el palo apagado queda en el suelo
## (ya no sirve; para otra hay que volver a una fogata). Si está volando, espera a que caiga.
## (La llama es hija del niño: se oculta enseguida para que no lo siga mientras se apaga.)
func apagar() -> void:
	if not encendida() or (_suelta and not _suelta.quieta()):
		return
	fuego.encender(false)
	fuego.visible = false
	_moja = 0.0
	fuego.scale = Vector2.ONE
	Ambiente.tocar(nino, "fuego", -16.0, 1.8)   # chisporrotea al mojarse
	if _suelta:
		Humo.en(_suelta, _suelta.punta(), 5.0, 0.8)
		_suelta = null                 # queda tirada donde estaba, apagada y humeando
		return
	tiene = false
	Humo.en(nino.get_parent(), llama(), 5.0, 0.8)
	var palo := LenaSuelta.crear(nino.get_parent(), llama(), llama() + Vector2(0, LenaSuelta.LARGO), Vector2(40.0 * nino.mirando, 0.0))
	while palo.mover(get_physics_process_delta_time(), nino) == LenaSuelta.Paso.VUELA:      # cae sola, apagada; en un pozo se pierde
		await get_tree().physics_frame
	if palo.global_position.y > nino.limite_caida:
		palo.queue_free()


## La lluvia la va mojando (0 seca, 1 empapada): la llama se achica y titila cada vez más;
## empapada, se apaga y queda la brasa humeando.
func mojar(f: float) -> void:
	if not encendida():
		return
	_moja = f
	fuego.scale = Vector2.ONE * lerpf(1.0, 0.3, f)
	if f >= 1.0 and _suelta and not _suelta.quieta():   # volando (cruzó un chorro): se apaga ya y cae apagada
		if fuego.visible:
			fuego.encender(false)
			fuego.visible = false
			Ambiente.tocar(nino, "fuego", -16.0, 1.8)
			Humo.en(_suelta, _suelta.global_position, 3.0, 0.6)
	elif f >= 1.0:
		apagar()


func _volar(delta: float) -> void:
	if not _suelta.quieta():
		match _suelta.mover(delta, nino):
			LenaSuelta.Paso.AGUA:                # se apaga al instante
				apagar()
				return
			LenaSuelta.Paso.QUIETA:
				if _moja >= 1.0:                 # se mojó en el aire (un chorro): al caer se apaga
					apagar()
					return
			LenaSuelta.Paso.POZO:
				_olvidar_suelta()
				fuego.encender(false)
				fuego.visible = false
				return
	fuego.global_position = _suelta.punta()


func _recoger() -> void:
	if _suelta == null:            # se cayó a un pozo mientras se agachaba
		return
	_olvidar_suelta()
	tiene = true


## La leña tirada deja de ser la del niño (se borra; la llama vuelve a la mano).
func _olvidar_suelta() -> void:
	if _suelta:
		_suelta.queue_free()
		_suelta = null
