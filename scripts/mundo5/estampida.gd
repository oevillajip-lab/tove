class_name Estampida
extends Node2D
## Los animales del monte huyen de algo, todos de izquierda a derecha, en tres planos a la vez. En el fondo y adelante no
## paran; por el carril del niño vienen en tandas, con claros. Antes de cada una vibra el piso y crece el tropel.
## Un animal solo lo tira al suelo; una manada lo mata: hay que estar arriba de un árbol. Al final dejan de pasar y queda
## el silencio. Cada tanda sale cuando el niño llega a su x, así siempre hay un árbol a mano.
## cfg: {disparo_x, x (hasta dónde corre el primer plano), silencio_x,
##       tandas: [{x, aviso (s), mata, animales: {especie: cuántos}, largo (px de punta a punta)}]}

const GRANDES := ["tapir", "nandu", "venado", "aguara_guasu", "pecari", "oso_hormiguero"]
const TODOS := ["pecari", "venado", "tapir", "nandu", "aguara_guasu", "oso_hormiguero", "carpincho", "coati", "zorro", "tatu", "aguti", "lagarto", "tapiti"]
const TAM_FRENTE := 2.8
const DEBAJO := 46.0           # px que el suelo del frente va por debajo del camino: el niño se sigue viendo
const PASO := 16.0
const CADA_CAZA := [8.0, 6.0, 9.5]

var nino: Nino
var escena: Escena
var _cfg := {}
var _tandas: Array = []        # cada una: su cfg + {estado: "espera" | "avisa" | "pasa" | "paso", t, animales}
var _frente: PlanoHuida
var _fondos: Array[PlanoHuida] = []
var _tropel: AudioStreamPlayer
var _fuerza := 0.0             # 0..1: cuánto se oye y vibra
var _t := 0.0
var _vibra := 0.0
var _murio := false
var _fin := false
var _caza := 5.0               # s hasta la próxima cacería del fondo
var _cazas := 0
var _alturas := {}


func iniciar(cfg: Dictionary, n: Nino, esc: Escena) -> void:
	nino = n
	escena = esc
	_cfg = cfg
	z_index = 5
	AnimalHuye.preparar(TODOS)
	for t in cfg["tandas"]:
		var d: Dictionary = t.duplicate()
		d["estado"] = "paso" if float(t["x"]) < n.global_position.x - 300.0 else "espera"
		d["vivos"] = []
		_tandas.append(d)
	_tropel = AudioStreamPlayer.new()
	var s: AudioStreamOggVorbis = load("res://sonidos/tropel.ogg").duplicate()
	s.loop = true
	_tropel.stream = s
	_tropel.volume_db = -60.0
	add_child(_tropel)
	_tropel.play()
	_armar_frente()
	if escena.fondo_vivo:
		for o: Orilla in escena.fondo_vivo.planos:
			var p := PlanoHuida.new()
			o.add_child(p)
			o.move_child(p, o.primer_matorral)
			p.iniciar(o.altura, func(): return o.centro, GRANDES + ["carpincho", "zorro"], 0.34 if _fondos.is_empty() else 0.58, 1.0)
			p.tono = func(): return o.tono               # el color de su plano, siempre: son siluetas de esa capa
			p.al_pasar = o.rozar
			_fondos.append(p)


func _armar_frente() -> void:
	var capa := Parallax2D.new()
	capa.scroll_scale = Vector2(1.4, 1.0)
	capa.z_index = 20
	escena.add_child(capa)
	var medio := get_viewport_rect().size.x * 0.5
	var y_ref := _alto(float(_cfg["disparo_x"]) + 200.0)
	var camino := func(x: float) -> float:
		var y := _alto((x + 0.4 * medio) / 1.4)
		return y_ref if is_nan(y) else y
	_frente = PlanoHuida.new()               # detrás de su tierra: solo se les ve el lomo (la regla de CruceFrente)
	capa.add_child(_frente)
	var base := BaseFrente.new()
	capa.add_child(base)
	var x0 := float(_cfg["disparo_x"]) * 1.4 - 0.4 * medio - 300.0
	var x1 := float(_cfg["x"]) * 1.4 - 0.4 * medio
	base.armar(x0, x1, 900.0, DEBAJO, camino, y_ref + 1500.0)
	_frente.iniciar(func(x): return base.suelo(x) - DEBAJO, func(): return capa.to_local(get_viewport().get_camera_2d().get_screen_center_position()).x, GRANDES, TAM_FRENTE, 5.0)
	_frente.asoma = CruceFrente.LOMO
	var x := x0 + 1000.0
	while x < x1 - 1000.0:                   # matas en su borde: se nota que corren sobre algo
		var m := Silueta.crear("res://vegetacion/frente/%s.png" % ["arbusto", "matorral", "helecho"][randi() % 3], randf_range(130, 210), Color.BLACK, 9.0, 8.0, x)
		m.offset = Vector2(-m.texture.get_width() * 0.5, -m.texture.get_height())
		m.position = Vector2(x, base.suelo(x) + 40.0)
		capa.add_child(m)
		x += randf_range(420.0, 1100.0)


## La altura del camino en x, medida una vez cada PASO px (son muchas patas para preguntarle a la física cada cuadro).
func _alto(x: float) -> float:
	var i := floori(x / PASO)
	for k in [i, i + 1]:
		if not _alturas.has(k):
			_alturas[k] = escena.terreno.altura_en(k * PASO, float(_cfg.get("y", nino.global_position.y)) - 420.0)
	return lerpf(_alturas[i], _alturas[i + 1], x / PASO - i)


func _izquierda() -> float:
	return get_viewport().get_camera_2d().get_screen_center_position().x - get_viewport_rect().size.x * 0.5


func _largar(t: Dictionary) -> void:
	t["estado"] = "pasa"
	var cola: Array = []
	for e in t["animales"]:
		for i in int(t["animales"][e]):
			cola.append(e)
	cola.shuffle()
	var x := _izquierda() - 170.0
	for i in cola.size():
		var a := AnimalHuye.new()
		add_child(a)
		a.iniciar(cola[i], _alto, x)
		a.z_index = randi() % 2
		(t["vivos"] as Array).append(a)
		x -= float(t.get("largo", 1400)) / cola.size() * randf_range(0.45, 1.55)
	if "pecari" in t["animales"]:
		Ambiente.tocar(self, "pecari_alarma", -9.0)


func _physics_process(delta: float) -> void:
	_t += delta
	var x := nino.global_position.x
	if not nino.activo and not nino.derribo.activo:
		_murio = true
	elif _murio:
		_murio = false
		_reponer()
	var cerca := 0.0
	var quedan := 0
	for t in _tandas:
		match t["estado"]:
			"espera":
				quedan += 1
				if x > float(t["x"]) and nino.activo:
					t["estado"] = "avisa"
					t["t"] = 0.0
			"avisa":
				quedan += 1
				t["t"] += delta
				cerca = maxf(cerca, float(t["t"]) / float(t["aviso"]) * (0.7 if t.get("mata", false) else 0.15))
				if t["t"] >= float(t["aviso"]):
					_largar(t)
			"pasa":
				quedan += 1
				cerca = maxf(cerca, 1.0 if t.get("mata", false) else 0.2)
				_pasar(t, delta)
	var hay := quedan > 0 and x < float(_cfg["silencio_x"])
	var lento := smoothstep(-1.0, 4.0, _t) * (1.0 if quedan > 2 else 0.5)
	_frente.ritmo = 0.9 * lento if hay else 0.0
	for p in _fondos:
		p.ritmo = 2.2 * lento if hay else 0.0
	_cazar(delta, hay)
	_sonar(maxf(cerca, 0.3 * lento if hay else 0.0), delta)
	if not hay and not _fin and _frente.cuantos() == 0 and _fondos.all(func(p): return p.cuantos() == 0):
		_fin = true
	if _fin or x > float(_cfg["silencio_x"]):
		Ambiente.callado = true
		Viento.callado = true


## De qué huyen: en el fondo, un Ao Ao salta sobre uno y lo tumba. Una vez en cada plano.
func _cazar(delta: float, hay: bool) -> void:
	_caza -= delta
	if not hay or _caza > 0.0 or _fondos.is_empty():
		return
	var i := (_cazas + 1) % _fondos.size()
	var o := _fondos[i].get_parent() as Orilla
	var c := CazaFondo.new()
	o.add_child(c)
	o.move_child(c, o.primer_matorral)
	c.iniciar(o, _fondos[i].tamano)
	_caza = CADA_CAZA[_cazas % CADA_CAZA.size()]
	_cazas += 1


func _pasar(t: Dictionary, delta: float) -> void:
	var vivos: Array = t["vivos"]
	for a: AnimalHuye in vivos.duplicate():
		a.correr(delta)
		if a.position.x > _izquierda() + get_viewport_rect().size.x + 260.0:
			vivos.erase(a)
			a.queue_free()
			continue
		var m := a.medida()
		var sobre := a.position.y - nino.pies_y()       # cuánto más arriba que sus patas van los pies del niño
		if nino.activo and absf(a.position.x - nino.global_position.x) < m.x * 0.3 + 10.0 and sobre < m.y * 0.62 and sobre > -90.0:
			if t.get("mata", false):
				nino.morir()
				nino.atrapado(true)
				nino.animado.speed_scale = 1.8
			else:
				nino.derribo.tirar(1.0)
	if vivos.is_empty():
		t["estado"] = "paso"


## El tropel crece, y el piso vibra apenas: se siente antes de verlos.
func _sonar(quiere: float, delta: float) -> void:
	_fuerza = move_toward(_fuerza, quiere, delta * (0.22 if quiere > _fuerza else 0.3))
	_tropel.volume_db = linear_to_db(maxf(0.001, pow(_fuerza, 1.3))) - 3.0
	_vibra -= delta
	if _vibra <= 0.0 and _fuerza > 0.12:
		_vibra = 0.12
		(get_viewport().get_camera_2d() as Camara).temblar(1.0 + 4.0 * _fuerza, 0.4)


## Reapareció: las tandas que le quedan por delante vuelven a esperar.
func _reponer() -> void:
	for t in _tandas:
		if t["estado"] in ["avisa", "pasa"] or float(t["x"]) > nino.global_position.x:
			t["estado"] = "espera"
			for a in t["vivos"]:
				a.queue_free()
			t["vivos"] = []


func termino() -> bool:
	return _fin
