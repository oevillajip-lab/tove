class_name Gestos
extends Control
## Controles táctiles sin botones. El dedo representa la mano del niño:
##   deslizar a un lado y mantener ......... correr hacia ese lado
##   mantener quieto ....................... agacharse (sin objeto) / apuntar (con objeto)
##   mantener quieto y luego deslizar ...... sigilo (sin objeto) / tirar en esa dirección (con objeto)
##   deslizar arriba y soltar .............. saltar SIN agarrarse a nada
##   deslizar arriba y mantener (o tocar y mantener en el aire) .. agarrarse a liana, rama o borde
##   colgado de rama/borde: deslizar otra vez arriba = subir; soltar = caer
##   arriba de rama/borde: deslizar abajo y soltar = bajar y caer; mantener = bajar y quedar colgado
##   en liana: mantener = colgado; deslizar lados = balanceo; arriba/abajo = subir/bajar;
##             deslizar a un lado y soltar = saltar hacia ese lado
##   nadando: el dedo apoyado marca hacia dónde nada (adelante, abajo se hunde, arriba sale)
##   doble toque ........................... agarrar objeto / soltar piedra / golpear con leña /
##                                           encender fogata / agarrarse a liana de ladera

const UMBRAL := 40.0          # px para que cuente como deslizar
const QUIETO := 0.22          # s apoyado sin mover para que cuente como "mantener"
const SIGUE := 0.5            # s para volver a apoyar el dedo sin dejar de correr (saltar levantando el dedo)
const DEMORA_AGARRE := 0.16   # s manteniendo tras deslizar arriba para confirmar que quiere sujetarse

var con_objeto := false
var en_liana := false
var en_colgado := false
var en_escalar := false
var en_aire := false
var en_nado := false
var doble_toque := false
var _intervalo := 0.0
var _anterior := Vector2.ZERO
var _era_colgado := false
var _era_liana := false
static var sin_tirar := false          # con la leña y rodeado: el dedo quieto no apunta, así deslizar siempre corre
static var tactil := false             # true cuando se juega con pantalla táctil
static var agarrando := false          # hay un dedo manteniendo el agarre (la mano del niño)
static var subir_colgado := false      # colgado de rama o borde: deslizó otra vez hacia arriba para subir
static var solto_liana_dir := 0.0      # al soltar en una liana, hacia qué costado deslizó (-1, 0, 1)
static var mira := Vector2.ZERO        # dónde soltó el dedo que apuntaba (pantalla)
static var mira_dir := Vector2.ZERO    # dirección de deslizamiento al apuntar
static var mira_valida := false        # deslizó mientras apuntaba
var _rumbo := 0                # hacia dónde venía corriendo...
var _rumbo_t := 1.0            # ... y hace cuánto (s) levantó ese dedo; en el aire no corre el tiempo
var _dedos := {}              # índice -> {ini, pos, t, t_agarre, en_aire_ini, rol, dir, y_ref, v_acc}
var _pulsos := {}             # acción -> segundos que le quedan apretada (saltar)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed:
		tactil = false
	elif e is InputEventScreenTouch:
		tactil = true
		if e.pressed:
			_dedos[e.index] = {
				"ini": e.position, "pos": e.position, "t": 0.0, "t_agarre": 0.0,
				"en_aire_ini": en_aire, "salto_mov": false, "rol": "", "dir": 0, "y_ref": e.position.y, "v_acc": "",
			}
			_actualizar_agarre()
		elif _dedos.has(e.index):
			_soltar(e.index)
	elif e is InputEventScreenDrag and _dedos.has(e.index):
		var d: Dictionary = _dedos[e.index]
		d.pos = e.position
		_deslizar(e.index, d)


func _deslizar(i: int, d: Dictionary) -> void:
	var v: Vector2 = d.pos - d.ini
	if d.rol == "apuntar":
		mira = d.pos
		mira_dir = v
		mira_valida = v.length() > UMBRAL
		return
	if en_nado:
		_nadar(d, v)
		return
	if en_colgado:
		if v.y < -UMBRAL and absf(v.y) > absf(v.x):
			subir_colgado = true
			d.ini = d.pos
		return
	if en_liana:
		_deslizar_liana(d, v)
		return
	if en_escalar:
		_deslizar_escalar(i, d, v)
		return
	if d.rol == "mover":   # el mismo dedo que corre puede saltar con un tirón hacia arriba (y si sigue apoyado, se sujeta)
		d.y_ref = maxf(d.y_ref, d.pos.y)
		if d.y_ref - d.pos.y > UMBRAL * 1.3:
			_pulsar("saltar")
			d.salto_mov = true
			d.t_agarre = 0.0
			d.y_ref = d.pos.y
	if d.rol == "sigilo" and absf(v.x) > UMBRAL and absf(v.x) > absf(v.y):
		d.rol = "sigilo_mover"   # mantiene sigilo y avanza despacito
	if d.rol in ["", "mover", "sigilo_mover", "agarre"] and absf(v.x) > UMBRAL and absf(v.x) > absf(v.y):
		var dir := int(signf(v.x))
		_correr(d, dir)
		if d.rol == "":
			d.rol = "mover"
		d.ini = d.pos - Vector2(dir * UMBRAL, 0)
		d.y_ref = d.pos.y
	elif d.rol == "" and v.y < -UMBRAL * 1.3 and absf(v.y) > absf(v.x):
		_pulsar("saltar")
		if d.dir == 0 and _rumbo_t < SIGUE:      # levantó el dedo para saltar: sigue corriendo para el mismo lado
			_correr(d, _rumbo)
		d.rol = "agarre"         # solo activa agarre si sigue manteniendo >= DEMORA_AGARRE; si suelta, solo salta
		d.t_agarre = 0.0
		d.ini = d.pos
	elif d.rol == "" and v.y > UMBRAL * 1.3 and absf(v.y) > absf(v.x):
		_poner(i, "bajar")


func _correr(d: Dictionary, dir: int) -> void:
	if d.dir != dir:
		_soltar_eje(d.dir)
		Input.action_press("derecha" if dir > 0 else "izquierda")
		d.dir = dir


## Nadando: cada eje por su cuenta, así también se nada en diagonal.
func _nadar(d: Dictionary, v: Vector2) -> void:
	var dir := int(signf(v.x)) if absf(v.x) > 24.0 and absf(v.x) > absf(v.y) * 0.4 else 0
	if d.dir != dir:
		_soltar_eje(d.dir)
		if dir != 0:
			Input.action_press("derecha" if dir > 0 else "izquierda")
		d.dir = dir
	var acc := ("saltar" if v.y < 0.0 else "bajar") if absf(v.y) > 24.0 and absf(v.y) > absf(v.x) * 0.4 else ""
	if d.v_acc != acc:
		_soltar_vertical(d)
		if acc != "":
			Input.action_press(acc)
		d.v_acc = acc
	d.ini = d.pos - v.limit_length(90.0)      # el dedo puede cambiar de rumbo sin volver al principio


func _deslizar_liana(d: Dictionary, v: Vector2) -> void:
	# En liana: prioridad al balanceo/salto lateral (umbral ágil de 22 px); solo trepa si el gesto es claramente vertical.
	if absf(v.x) > 22.0 and absf(v.x) >= absf(v.y) * 0.75:
		var dir := int(signf(v.x))
		if d.dir != dir:
			_soltar_eje(d.dir)
			Input.action_press("derecha" if dir > 0 else "izquierda")
			d.dir = dir
		_soltar_vertical(d)
		d.ini = d.pos - Vector2(dir * 22.0, 0)
	elif absf(v.y) > UMBRAL and absf(v.y) > absf(v.x) * 1.35:
		var acc := "saltar" if v.y < 0.0 else "bajar"
		if d.v_acc != acc:
			_soltar_vertical(d)
			Input.action_press(acc)
			d.v_acc = acc
		if d.dir != 0:
			_soltar_eje(d.dir)
			d.dir = 0
		d.ini = d.pos - Vector2(0, signf(v.y) * UMBRAL)


func _deslizar_escalar(i: int, d: Dictionary, v: Vector2) -> void:
	if d.rol != "":
		return
	if absf(v.x) > UMBRAL and absf(v.x) > absf(v.y):
		var dir := int(signf(v.x))
		d.dir = dir
		d.rol = "mover"
		Input.action_press("derecha" if dir > 0 else "izquierda")
	elif v.y < -UMBRAL and absf(v.y) > absf(v.x):
		_poner(i, "saltar")
	elif v.y > UMBRAL and absf(v.y) > absf(v.x):
		_poner(i, "bajar")


func _poner(i: int, accion: String) -> void:
	_dedos[i].rol = accion
	Input.action_press(accion)


func _soltar(i: int) -> void:
	var d: Dictionary = _dedos[i]
	_dedos.erase(i)
	if d.rol in ["mover", "agarre"] and d.dir != 0:
		_rumbo = d.dir
		_rumbo_t = 0.0
	if en_liana:
		if d.dir != 0:
			solto_liana_dir = float(d.dir)
		elif absf(d.pos.x - d.ini.x) > 14.0:
			solto_liana_dir = signf(d.pos.x - d.ini.x)
	_soltar_eje(d.dir)
	_soltar_vertical(d)
	match d.rol:
		"sigilo_mover":
			Input.action_release("sigilo")
		"sigilo", "bajar", "apuntar", "saltar":
			Input.action_release(d.rol)   # soltar "apuntar" es lanzar
		"":
			if d.t < QUIETO and d.pos.distance_to(d.ini) < 20.0:
				var es_doble := _intervalo > 0.0 and _anterior.distance_to(d.pos) < 185.0
				doble_toque = es_doble
				_intervalo = 0.42 if (not es_doble or con_objeto) else 0.0
				_anterior = d.pos
	_actualizar_agarre()


func _soltar_eje(dir: int) -> void:
	if dir != 0:
		Input.action_release("derecha" if dir > 0 else "izquierda")


func _soltar_vertical(d: Dictionary) -> void:
	if d.v_acc != "":
		Input.action_release(d.v_acc)
		d.v_acc = ""


func _actualizar_agarre() -> void:
	if _dedos.is_empty():
		agarrando = false
		return
	if en_liana or en_colgado:
		agarrando = true
		return
	for d in _dedos.values():
		if d.rol == "agarre" and d.t_agarre >= DEMORA_AGARRE:
			agarrando = true
			return
		if d.rol == "mover" and d.salto_mov and en_aire and d.t_agarre >= 0.12:
			agarrando = true
			return
		if d.rol == "bajar" and d.t >= DEMORA_AGARRE:
			agarrando = true
			return
		if d.rol == "" and d.en_aire_ini:
			agarrando = true
			return
	agarrando = false


func _reiniciar_origen_dedos() -> void:
	for d in _dedos.values():
		d.ini = d.pos


func _alguno(rol: String) -> bool:
	for d in _dedos.values():
		if d.rol == rol:
			return true
	return false


## Un gesto corto aprieta la acción un instante (lo justo para que la física lo vea).
func _pulsar(accion: String) -> void:
	Input.action_press(accion)
	_pulsos[accion] = 0.08


func _process(delta: float) -> void:
	if en_colgado and not _era_colgado:
		_reiniciar_origen_dedos()
		subir_colgado = false
	if en_liana and not _era_liana:
		_reiniciar_origen_dedos()
	_era_colgado = en_colgado
	_era_liana = en_liana
	_intervalo = maxf(0.0, _intervalo - delta)
	for a in _pulsos.keys():
		_pulsos[a] -= delta
		if _pulsos[a] <= 0.0:
			Input.action_release(a)
			_pulsos.erase(a)
	if not en_aire:
		_rumbo_t += delta
	for i in _dedos:
		var d: Dictionary = _dedos[i]
		d.t += delta
		if d.rol == "" and d.en_aire_ini and not en_aire and _rumbo_t < SIGUE and d.t > 0.05 \
				and not (en_liana or en_colgado or en_escalar or en_nado):      # cayó con el dedo apoyado: sigue corriendo
			_correr(d, _rumbo)
			d.rol = "mover"
			d.ini = d.pos - Vector2(_rumbo * UMBRAL, 0)
			d.y_ref = d.pos.y
		if d.rol == "agarre" or d.salto_mov:
			d.t_agarre += delta
		if not en_aire and d.salto_mov and d.t_agarre > 0.25:
			d.salto_mov = false
		if d.rol == "" and d.t > QUIETO and d.pos.distance_to(d.ini) < 20.0:
			if en_liana or en_colgado or en_escalar or en_aire or en_nado:
				continue
			if con_objeto and sin_tirar:
				continue
			if con_objeto and not _alguno("mover"):
				d.ini = d.pos
				mira_dir = Vector2.ZERO
				mira_valida = false
				_poner(i, "apuntar")
			else:
				_poner(i, "sigilo")
	_actualizar_agarre()
