class_name Apertura
extends Node
## La apertura: la escena está quieta, el niño entra corriendo y se frena jadeando.
## Al rato aparecen los hombres por la izquierda; uno llama y salen a buscarlo.
## - Si corrés a tiempo, los dejás atrás: se frenan y buscan.
## - Si te quedás quieto (o vas hacia ellos), te rodean de pie.
## - Si corrés pero ya los tenés encima, tropezás y te rodean en el suelo.
## cfg: {entrada_x, parada_x, aparecen_tras, retirada_x, personas: [nombres]}

signal atrapo(captores: Array, cae: bool)

const VELOCIDAD := 270.0      # menos que el niño corriendo: corriendo bien, se los deja atrás
const CERCA := 100.0          # a medio cuerpo: te quedás sin control y te rodean

var cfg := {}
var nino: Nino
var mundo: Node2D
var terreno: Terreno
var personas: Array[Persona] = []
var _t := 0.0
var _fase := "entra"
var _parado := 0.0
var _buscando := 0.0         # cuánto llevan buscando sin verlo
var _dist0 := 0.0            # a qué distancia aparecieron


## Para probar otras partes del mundo sin pasar por la apertura.
func saltear() -> void:
	_fase = "fin"
	nino.guion = 0.0
	nino.activo = true


func activa() -> bool:
	return _fase != "fin"


func retirada() -> float:
	return float(cfg.get("retirada_x", 2500))


## Hasta dónde llega su tierra: nunca pasan de acá (el primer barranco).
func _limite() -> float:
	return retirada() - 170.0


func iniciar(datos: Dictionary, n: Nino, m: Node2D, t: Terreno) -> void:
	cfg = datos
	nino = n
	mundo = m
	terreno = t
	comenzar()


func comenzar() -> void:
	_dijo.clear()
	for p in personas:
		p.queue_free()
	personas.clear()
	_t = 0.0
	_buscando = 0.0
	_fase = "entra"
	var x := float(cfg.get("entrada_x", 300)) - 500.0
	var y := terreno.altura_en(x)                       # siempre sobre el suelo, nunca donde cayó
	nino.reaparecer(Vector2(x, (y if not is_nan(y) else 900.0) - 4.0))
	nino.activo = false
	nino.guion = 1.0


func _physics_process(delta: float) -> void:
	_t += delta
	match _fase:
		"entra":
			if nino.global_position.x >= float(cfg.get("parada_x", 700)):
				nino.guion = 0.0
				nino.activo = true
				_fase = "espera"
				_parado = _t
		"espera":
			if _t - _parado > float(cfg.get("aparecen_tras", 2.5)):
				_aparecen()
				_fase = "buscan"
		"buscan":
			_buscar(delta)
		"fin":   # se fueron; si el niño vuelve a pisar su tierra, aparecen otra vez
			if nino.activo and not nino.congelado and nino.global_position.x < _limite() - 60.0 and nino.is_on_floor():
				_dijo.clear()
				_buscando = 0.0
				_aparecen()
				_fase = "buscan"


func _aparecen() -> void:
	var cam := mundo.get_viewport().get_camera_2d()
	var vp := mundo.get_viewport()
	var r: Rect2 = vp.get_canvas_transform().affine_inverse() * vp.get_visible_rect()
	var borde := r.position.x - 160.0   # fuera de la pantalla, en cualquier teléfono
	_dist0 = nino.global_position.x - borde
	var i := 0
	for n in cfg.get("personas", ["hombre_machete", "hombre_linterna", "hombre_viejo"]):
		var p := Persona.new()
		mundo.add_child(p)
		p.iniciar(n)
		var px := borde - i * 110.0
		var py := terreno.altura_en(maxf(px, 12.0))
		p.global_position = Vector2(px, nino.global_position.y if is_nan(py) else py)
		p.set_meta("t0", _t + i * 0.7)
		personas.append(p)
		i += 1


var _dijo := {}


## Cada frase se dice una sola vez por persecución; bajito (con auriculares se oyen bien).
func _decir(frase: String, db := -12.0) -> void:
	if _dijo.has(frase):
		return
	_dijo[frase] = true
	Ambiente.tocar(mundo, frase, db)


const VISTA := 950.0      # más lejos que esto, lo perdieron de vista (ya no se los ve en la pantalla)
const ESPERAN := 6.0      # parados en un borde que no pueden pasar, después se van


func _buscar(delta: float) -> void:
	var x := nino.global_position.x
	var cerca := INF
	var visto := INF   # el que está más cerca decide si lo siguen viendo (van en grupo)
	for p in personas:
		if _t >= float(p.get_meta("t0")) and not p.get_meta("se_va", false):
			visto = minf(visto, absf(x - p.global_position.x))
	var alcanzables := 0
	var trabados := 0
	for p in personas:
		var e := _t - float(p.get_meta("t0"))
		if e < 0.0:
			continue
		if p.get_meta("se_va", false):
			if p.llega_a(x) and absf(x - p.global_position.x) < VISTA:   # volvió a su lado: lo persiguen otra vez
				p.set_meta("se_va", false)
				_buscando = 0.0
			else:   # se vuelven caminando; desaparecen fuera de la pantalla
				p.ir(p.global_position.x - 2000.0, 140.0, "caminar")
				continue
		if e < 0.8:
			p.ir(p.global_position.x + 60.0, 70.0, "caminar")
		elif e < 1.3 and p.nombre == "hombre_machete":
			p.pose("llamar")
			_decir("hombres_lejos", -14.0)
		elif visto > maxf(VISTA, _dist0 + 150.0):   # recién entran desde fuera: todavía no lo perdieron
			p.pose({"hombre_machete": "buscar", "hombre_viejo": "senalar"}.get(p.nombre, "quieto"))
			trabados += 1
		else:
			var i := personas.find(p)
			var jefe := personas[0]
			if i > 0 and jefe.bloqueado:   # el primero se frenó en el borde: los otros, detrás
				p.ir(jefe.global_position.x - signf(x - jefe.global_position.x) * 75.0 * i, VELOCIDAD, "correr")
				trabados += 1
			else:
				p.ir(minf(x - 40.0, _limite()), VELOCIDAD, "correr")
				if p.bloqueado:
					trabados += 1
		var d := absf(x - p.global_position.x)
		if not p.bloqueado and absf(nino.global_position.y - p.global_position.y) < 90.0 and p.llega_a(x):
			cerca = minf(cerca, d)
			alcanzables += 1
	_retirarse(delta, trabados)
	if cerca < 450.0:
		_decir("hombres_encuentran", -12.0)
	if cerca < CERCA:
		_fase = "atrapado"
		_poses(false)
		atrapo.emit(personas.duplicate(), false)   # no lo golpean: se queda sin control y lo rodean de pie
		mundo.get_tree().create_timer(1.1).timeout.connect(func(): Ambiente.tocar(mundo, "hombres_que_le_pasa", -12.0))


## No lo alcanzan (un barranco, una pared, o los dejó atrás): se quedan un rato
## y después se vuelven. Recién desaparecen cuando ya no se los ve.
func _retirarse(delta: float, trabados: int) -> void:
	var activos := personas.filter(func(p): return _t >= float(p.get_meta("t0")) + 1.3)
	if activos.is_empty():
		return
	if trabados >= activos.size():
		_buscando += delta
	else:
		_buscando = 0.0
	if _buscando > 0.3:
		_decir("hombres_se_quedan", -14.0)
	if _buscando > ESPERAN * 0.6:   # se dan vuelta: "ahí ya no entramos" (si está grabada) o la de siempre
		_decir("hombres_no_entran" if ResourceLoader.exists("res://sonidos/hombres_no_entran.ogg") else "hombres_se_pierde", -15.0)
	if _buscando > ESPERAN:
		for p in personas:
			if not p.get_meta("se_va", false):
				p.set_meta("se_va", true)
				p.set_meta("x_niño", nino.global_position.x)
	for p in personas.duplicate():
		if p.get_meta("se_va", false) and p.fuera_de_pantalla():
			personas.erase(p)
			p.queue_free()
	if personas.is_empty():
		_fase = "fin"


## Cómo quedan al rodearlo: si cayó, se agachan; si está de pie, se inclinan.
func _poses(cae: bool) -> void:
	for p in personas:
		match p.nombre:
			"hombre_machete":
				p.poses_rodeo = [[0.4, "inclinarse"], [1.0, "cuclillas"]] if cae else [[0.6, "inclinarse"]]
			"hombre_linterna":
				p.poses_rodeo = [[0.5, "agachado"]] if cae else []
				p.alumbra_a = nino.global_position + (Vector2(20, -10) if cae else Vector2(0, -80))
			"hombre_viejo":
				p.poses_rodeo = [[0.5, "inclinarse"], [1.1, "arrodillado"]] if cae else [[0.6, "inclinarse"]]
