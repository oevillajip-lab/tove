class_name Gestos
extends Control
## Controles táctiles sin botones, a una o dos manos. El primer dedo que avanza manda y solo se para al levantar ese;
## el otro salta y se sujeta. Cada dedo guarda lo que pide y _aplicar() junta los pedidos: uno nunca apaga lo del otro.
##   deslizar a un lado y mantener ......... correr hacia ese lado
##   mantener quieto (y luego deslizar) .... agacharse y sigilo (sin objeto) / apuntar y tirar para ese lado (con objeto)
##   deslizar arriba y soltar .............. saltar SIN agarrarse a nada
##   deslizar arriba y mantener (o tocar y mantener en el aire) .. agarrarse a liana, rama o borde
##   colgado de rama/borde: deslizar otra vez arriba = subir; soltar = caer
##   arriba de rama/borde: deslizar abajo y soltar = bajar y caer; mantener = bajar y quedar colgado
##   en liana: mantener = colgado; deslizar lados = balanceo; arriba/abajo = subir/bajar;
##             deslizar a un lado y soltar = saltar hacia ese lado; levantar todos los dedos = caer
##   nadando: el dedo apoyado marca hacia dónde nada
##   doble toque ... agarrar objeto / soltar piedra / golpear con leña / encender fogata / agarrarse a liana de ladera

const UMBRAL := 40.0          # px para que cuente como deslizar
const QUIETO := 0.22          # s apoyado sin mover para que cuente como "mantener"
const TEMBLOR := 10.0         # px que se puede mover un dedo "quieto"
const JUNTOS := 0.25          # s entre levantar un dedo y el otro para que cuenten como soltar a la vez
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
var _era_escalar := false
static var sin_tirar := false          # con la leña y rodeado: el dedo quieto no apunta, así deslizar siempre corre
static var tactil := false             # true cuando se juega con pantalla táctil
static var agarrando := false          # hay un dedo manteniendo el agarre (la mano del niño)
static var subir_colgado := false      # colgado de rama o borde: deslizó otra vez hacia arriba para subir
static var solto_liana_dir := 0.0      # al soltar en una liana, hacia qué costado deslizó (-1, 0, 1)
static var mira := Vector2.ZERO        # dónde soltó el dedo que apuntaba (pantalla)...
static var mira_dir := Vector2.ZERO    # ... y hacia dónde deslizó
static var mira_valida := false        # deslizó mientras apuntaba
var _rumbo := 0                # hacia dónde venía corriendo...
var _rumbo_t := 1.0            # ... y hace cuánto (s) levantó ese dedo; en el aire no corre el tiempo
var _lado := 0.0               # en la liana: hacia dónde deslizó el último dedo que se levantó...
var _lado_t := 1.0             # ... y hace cuánto (s)
var _dedos := {}              # índice -> {ini, pos, t, t_agarre, en_aire_ini, tras, rol, dir, lateral, y_ref, v_acc}
var _pulsos := {}             # acción -> segundos que le quedan apretada (saltar)
var _puestas := {}            # acciones apretadas ahora por los dedos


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
				"freno": e.position, "t_freno": 0.0, "tras": _otro_avanza(e.index), "lateral": false,      # tras: se apoyó con otro dedo ya avanzando
			}
			_actualizar_agarre()
		elif _dedos.has(e.index):
			_soltar(e.index)
	elif e is InputEventScreenDrag and _dedos.has(e.index):
		var d: Dictionary = _dedos[e.index]
		d.pos = e.position
		if d.pos.distance_to(d.freno) > TEMBLOR:
			d.freno = d.pos
			d.t_freno = 0.0
		_deslizar(e.index, d)
	else:
		return
	_aplicar()


## Junta lo que pide cada dedo y aprieta o suelta solo lo que cambió.
func _aplicar() -> void:
	var quiere := {}
	var dir := 0
	for d in _dedos.values():
		if d.dir != 0 and (dir == 0 or d.rol == "mover"):
			dir = d.dir
		if d.v_acc != "":
			quiere[d.v_acc] = true
		if d.rol in ["sigilo", "sigilo_mover"]:
			quiere["sigilo"] = true
		elif d.rol in ["bajar", "apuntar", "saltar"]:
			quiere[d.rol] = true
	if dir != 0:
		quiere["derecha" if dir > 0 else "izquierda"] = true
	quiere.merge(_pulsos)
	for a in _puestas:
		if not quiere.has(a):
			Input.action_release(a)      # soltar "apuntar" es lanzar
	for a in quiere:
		if not _puestas.has(a):
			Input.action_press(a)
	_puestas = quiere


## Reapareció: los dedos que quedaron apoyados no cuentan hasta que se levanten y vuelvan a deslizar.
func olvidar() -> void:
	_dedos.clear()
	_pulsos.clear()
	_rumbo_t = 1.0
	_aplicar()


func _otro_avanza(i: int) -> bool:
	return _dedos.keys().any(func(k): return k != i and _dedos[k].rol == "mover")


## Este dedo pasa a ser el que avanza: los demás dejan de hacerlo (el del sigilo lo sigue manteniendo).
func _mandar(i: int) -> void:
	for k in _dedos:
		if k != i:
			_dedos[k].dir = 0
			if _dedos[k].rol == "sigilo_mover":
				_dedos[k].rol = "sigilo"
				_dedos[k].ini = _dedos[k].pos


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
		_deslizar_liana(i, d, v)
		return
	if en_escalar:
		_deslizar_escalar(d, v)
		return
	var otro := _otro_avanza(i)
	if d.rol in ["mover", "agarre"]:   # el mismo dedo puede (volver a) saltar con un tirón hacia arriba; si sigue apoyado, se sujeta
		d.y_ref = maxf(d.y_ref, d.pos.y)
		if d.y_ref - d.pos.y > UMBRAL * 1.3 and (d.rol == "mover" or not en_aire and d.t_agarre > 0.25):
			_pulsar("saltar")
			d.salto_mov = d.rol == "mover"
			d.t_agarre = 0.0
			d.y_ref = d.pos.y
	var arriba: bool = d.rol == "" and v.y < -UMBRAL * 1.3 and absf(v.y) > absf(v.x) * (0.5 if otro else 1.0)   # con otro avanzando puede salir torcido
	if arriba:
		_pulsar("saltar")
		if not otro and _rumbo_t < SIGUE:      # levantó el dedo para saltar: sigue corriendo para el mismo lado
			d.dir = _rumbo
		d.rol = "agarre"         # solo activa agarre si sigue manteniendo >= DEMORA_AGARRE; si suelta, solo salta
		d.t_agarre = 0.0
		d.ini = d.pos
		d.y_ref = d.pos.y
	elif not otro and d.rol in ["", "mover", "sigilo", "sigilo_mover", "agarre"] and absf(v.x) > UMBRAL and absf(v.x) > absf(v.y):
		if d.rol == "":
			d.rol = "mover"
			_mandar(i)
		elif d.rol == "sigilo":
			d.rol = "sigilo_mover"   # mantiene sigilo y avanza despacito
			_mandar(i)
		d.dir = int(signf(v.x))
		d.ini = d.pos - Vector2(d.dir * UMBRAL, 0)
		d.y_ref = d.pos.y
	elif d.rol == "" and v.y > UMBRAL * 1.3 and absf(v.y) > absf(v.x):
		d.rol = "bajar"


## Nadando: cada eje por su cuenta, así también se nada en diagonal.
func _nadar(d: Dictionary, v: Vector2) -> void:
	d.dir = int(signf(v.x)) if absf(v.x) > 24.0 and absf(v.x) > absf(v.y) * 0.4 else 0
	d.v_acc = ("saltar" if v.y < 0.0 else "bajar") if absf(v.y) > 24.0 and absf(v.y) > absf(v.x) * 0.4 else ""
	d.ini = d.pos - v.limit_length(90.0)      # el dedo puede cambiar de rumbo sin volver al principio


func _deslizar_liana(i: int, d: Dictionary, v: Vector2) -> void:
	# En liana: prioridad al balanceo/salto lateral (umbral ágil de 22 px); solo trepa si el gesto es claramente vertical.
	if absf(v.x) > 22.0 and absf(v.x) >= absf(v.y) * 0.75:
		_mandar(i)
		d.dir = int(signf(v.x))
		d.lateral = true
		d.v_acc = ""
		d.ini = d.pos - Vector2(d.dir * 22.0, 0)
	elif absf(v.y) > UMBRAL and absf(v.y) > absf(v.x) * 1.35:
		d.v_acc = "saltar" if v.y < 0.0 else "bajar"
		d.dir = 0
		d.lateral = false
		d.ini = d.pos - Vector2(0, signf(v.y) * UMBRAL)


func _deslizar_escalar(d: Dictionary, v: Vector2) -> void:
	if d.rol != "":
		return
	if absf(v.x) > UMBRAL and absf(v.x) > absf(v.y):
		d.dir = int(signf(v.x))
		d.rol = "mover"
	elif absf(v.y) > UMBRAL and absf(v.y) > absf(v.x):
		d.rol = "saltar" if v.y < 0.0 else "bajar"


func _soltar(i: int) -> void:
	var d: Dictionary = _dedos[i]
	_dedos.erase(i)
	if d.rol in ["mover", "agarre"] and d.dir != 0:
		_rumbo = d.dir
		_rumbo_t = 0.0
	if en_liana:                   # salta para ese lado si deslizó estando colgado; si no, cae
		var lado := float(d.dir) if d.lateral else (signf(d.pos.x - d.ini.x) if absf(d.pos.x - d.ini.x) > 14.0 else 0.0)
		if lado != 0.0:
			_lado = lado
			_lado_t = 0.0
		if _dedos.is_empty() and _lado_t < JUNTOS:
			solto_liana_dir = _lado
	if d.rol == "" and d.t < QUIETO and d.pos.distance_to(d.ini) < (UMBRAL if con_objeto else 20.0):
		var es_doble := sin_tirar or _intervalo > 0.0 and _anterior.distance_to(d.pos) < 185.0      # rodeado, cada toque de cualquier dedo la sacude
		doble_toque = es_doble
		_intervalo = 0.42 if (not es_doble or con_objeto) else 0.0
		_anterior = d.pos
	_actualizar_agarre()


func _actualizar_agarre() -> void:
	if _dedos.is_empty() or en_liana or en_colgado:
		agarrando = not _dedos.is_empty()
		return
	agarrando = _dedos.values().any(func(d): return d.rol == "agarre" and d.t_agarre >= DEMORA_AGARRE \
			or d.rol == "mover" and d.salto_mov and en_aire and d.t_agarre >= 0.12 \
			or d.rol == "bajar" and d.t >= DEMORA_AGARRE or d.rol == "" and d.en_aire_ini)


func _reiniciar_origen_dedos() -> void:
	for d in _dedos.values():
		d.ini = d.pos
		d.lateral = false


## Un gesto corto aprieta la acción un instante (lo justo para que la física lo vea).
func _pulsar(accion: String) -> void:
	_pulsos[accion] = 0.08


func _process(delta: float) -> void:
	if en_colgado and not _era_colgado:
		_reiniciar_origen_dedos()
		subir_colgado = false
	if en_liana and not _era_liana:
		_reiniciar_origen_dedos()
		_lado_t = JUNTOS
	if en_escalar and not _era_escalar:      # el mismo dedo con el que se sujetó ya sube y baja
		_reiniciar_origen_dedos()
		for d in _dedos.values():
			d.rol = "bajar" if d.rol == "bajar" else ""       # el que ya venía bajando sigue
			d.dir = 0
	_era_escalar = en_escalar
	_era_colgado = en_colgado
	_era_liana = en_liana
	_intervalo = maxf(0.0, _intervalo - delta)
	_lado_t += delta
	for a in _pulsos.keys():
		_pulsos[a] -= delta
		if _pulsos[a] <= 0.0:
			_pulsos.erase(a)
	if not en_aire:
		_rumbo_t += delta
	for i in _dedos:
		var d: Dictionary = _dedos[i]
		d.t += delta
		d.t_freno += delta
		if d.rol == "" and d.en_aire_ini and not en_aire and _rumbo_t < SIGUE and d.t > 0.05 and not _otro_avanza(i) \
				and not (en_liana or en_colgado or en_escalar or en_nado):      # cayó con el dedo apoyado: sigue corriendo
			d.dir = _rumbo
			d.rol = "mover"
			d.ini = d.pos - Vector2(_rumbo * UMBRAL, 0)
			d.y_ref = d.pos.y
		if d.rol == "agarre" or d.salto_mov:
			d.t_agarre += delta
		if not en_aire and d.salto_mov and d.t_agarre > 0.25:
			d.salto_mov = false
		if d.rol == "" and d.t_freno > QUIETO and not d.tras and d.pos.distance_to(d.ini) < UMBRAL:
			if en_liana or en_colgado or en_escalar or en_aire or en_nado or con_objeto and sin_tirar:
				continue
			if con_objeto and not _otro_avanza(i):
				d.ini = d.pos
				mira_dir = Vector2.ZERO
				mira_valida = false
				d.rol = "apuntar"
			else:
				d.rol = "sigilo"
	_actualizar_agarre()
	_aplicar()
