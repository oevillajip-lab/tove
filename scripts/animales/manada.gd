class_name Manada
extends Node2D
## Una manada (pecaríes) que llega a tomar agua y vigila. Si el niño hace ruido cerca,
## lo persiguen; si lo alcanzan, avisa con "atrapo". Cuánto se acercan depende del ruido:
##   corriendo ........ te oyen de lejos (900 px por cada unidad de ruido)
##   sigilo ........... hasta 3 cuerpos de pecarí
##   quieto ........... solo si te pasan al lado
## Desde una rama, arriba de ellos, solo te notan con mucho ruido (un chapuzón).
## Después de un rato tomando agua se van a comer a otro lugar ("comedero", antes del
## próximo pozo) y se quedan ahí: te tapan el regreso. Si te quedás cerca de ellos un
## rato (CANSANCIO), se cansan: saltan los pozos y se van del juego para siempre.
## Nunca se caen a un pozo: siempre lo saltan.
## Con "ya_estan" están comiendo desde antes de verse, no llegan caminando, y el rato para irse
## corre recién cuando el niño los ve. "oido" achica desde dónde oyen, "huyen_a" fija el lado y
## "vel_huida" el paso de la huida.
## Con "por_arriba" saltan también las cuestas y con "cueva_x" se meten en el cerro al llegar ahí.
## cfg: {cantidad, crias, desde_x, bebedero: [x0, x1], comedero: [x0, x1], se_van_tras: [min, max]}

signal atrapo(captores: Array)

const ARRIBA := 95.0            # los pies más alto que esto sobre ellos (una rama): no lo alcanzan; más bajo, con la cabeza levantada sí
const CANSANCIO := 30.0         # segundos con el niño cerca hasta que se van del todo
const CERCA := 650.0
const OTRO_PISO := 260.0        # más abajo que esto es otro piso (al pie de un paredón): ni lo oyen ni bajan
const A_LA_VISTA := 900.0
const FUERA := 2400.0           # huyendo: recién acá se borran, ya del otro lado de los pozos y fuera de la pantalla

var ida := false                # ya se fueron del juego (los hombres pueden volver)
var _cerca := 0.0
var _huyen := false             # el fuego los espantó: se van para siempre

var nino: Nino
var miembros: Array[Pecari] = []
var cfg := {}
var _alarma := -1.0
var _t := 0.0
var _arriba := 0.0
var _se_van := INF            # cuándo se van del bebedero (3-5 s)
var _se_van_final := INF      # tras la segunda parada en el comedero, corren y se van solos
var _terreno: Terreno
var _agua: Agua


func iniciar(datos: Dictionary, n: Nino, t: Terreno, a: Agua) -> void:
	cfg = datos
	nino = n
	add_to_group("miedo_fuego")   # solo huyen al sacudir la leña (espantar), nunca por llevarla quieta
	add_to_group("peligros")
	add_to_group("oyentes")       # si les tirás piedras, vienen a atacar directo
	_terreno = t
	_agua = a
	var adultos: Array[Pecari] = []
	for i in int(cfg.get("cantidad", 6)):
		adultos.append(_nuevo(null, i))
	for j in int(cfg.get("crias", 2)):
		_nuevo(adultos[(j * 3) % adultos.size()], j)
	adultos[mini(2, adultos.size() - 1)].sigue = false   # al menos uno nunca persigue


func _nuevo(madre: Pecari, i: int) -> Pecari:
	var p := Pecari.new()
	add_child(p)
	p.iniciar(madre != null, madre, _terreno, _agua)
	var beb: Array = cfg.get("bebedero", [0, 0])
	p.global_position = Vector2(float(cfg.get("desde_x", 0)) + i * 70.0 + randf_range(0, 40), float(beb[0]) * 0)
	p.bebe_x = randf_range(float(beb[0]), float(beb[1]))
	p.meta_x = p.bebe_x
	p.vel_huida = float(cfg.get("vel_huida", 0.0))
	p.por_arriba = bool(cfg.get("por_arriba", false))
	p.cueva_x = float(cfg.get("cueva_x", INF))
	if cfg.get("ya_estan", false):
		p.empezar_comiendo()
		p.reponer(p.bebe_x if madre == null else madre.bebe_x - 30.0)
	miembros.append(p)
	return p


func _physics_process(delta: float) -> void:
	_t += delta
	if not nino.activo:
		return
	if _huyen:
		_borrar_lejanos()
		return
	_irse()
	_grunir(delta)
	if _alarma < 0.0:
		if _lo_notan():
			_alarma = _t
			Ambiente.tocar(self, "pecari_alarma", -8.0)
		return
	var arriba := _niño_arriba()
	_arriba = _arriba + delta if arriba else 0.0
	var captores := []
	for p in miembros:
		if p.es_cria() or _t < _alarma + p.reaccion:
			continue
		if not p.sigue:
			p.estado = Pecari.Estado.ALERTA
		elif arriba:
			p.estado = Pecari.Estado.ESPERA        # se quedan abajo gruñendo
		else:
			p.perseguir(nino.global_position.x, delta)
			if absf(p.global_position.x - nino.global_position.x) < 55.0:
				captores.append(p)
	if not captores.is_empty():
		atrapo.emit(miembros.filter(func(p): return not p.es_cria()))
	elif _arriba > 4.0 or _lejos() > 1800.0:
		calmar()


## Cuando tomaron agua un rato se van a comer al comedero. Si el niño se queda cerca,
## se cansan y huyen lejos (saltando pozos); se borran al quedar lejos de todo.
func _irse() -> void:
	if _se_van == INF and (not cfg.get("ya_estan", false) or _a_la_vista()) and miembros.any(func(p): return p.estado == Pecari.Estado.BEBE):
		var r: Array = cfg.get("se_van_tras", [3.0, 5.0])
		_se_van = _t + minf(randf_range(float(r[0]), float(r[1])), 5.0)
	if _alarma >= 0.0:
		return
	if _t >= _se_van and cfg.has("comedero") and _se_van_final == INF:
		var c: Array = cfg["comedero"]
		var movio := false
		for p in miembros:
			if p.estado == Pecari.Estado.BEBE and not p.es_cria() and absf(p.bebe_x - float(c[0])) > 1.0:
				p.estado = Pecari.Estado.SE_VA
				p.meta_x = randf_range(float(c[0]), float(c[1]))
				movio = true
		for p in miembros:   # las crías se van con su madre (no quedan escondidas en el agua)
			if p.es_cria() and p.madre.estado == Pecari.Estado.SE_VA and p.estado != Pecari.Estado.SE_VA:
				p.estado = Pecari.Estado.SE_VA
				p.meta_x = p.madre.meta_x - 30.0
		if movio:
			_se_van_final = _t + 9.0   # tras parar un rato en el comedero, corren y se van solos
	elif _t >= _se_van and not cfg.has("comedero"):
		_huir_del_fuego()
		return
	if _t >= _se_van_final:
		_huir_del_fuego()
		return
	_cerca = _cerca + get_physics_process_delta_time() if _lejos() < CERCA else maxf(0.0, _cerca - get_physics_process_delta_time())
	if _cerca > CANSANCIO:   # se cansaron: se van para siempre hacia donde hay camino libre
		_huir_del_fuego()
	_borrar_lejanos()


func _a_la_vista() -> bool:
	return not miembros.is_empty() and _lejos() < A_LA_VISTA and not _en_otro_piso()


## Al pie del paredón, o colgado de su borde o de su liana: no llegan hasta él.
func _en_otro_piso() -> bool:
	if nino.escalando() or nino.colgado_de_borde():
		return true
	return not miembros.is_empty() and nino.pies_y() > miembros[0].global_position.y + OTRO_PISO


func _borrar_lejanos() -> void:
	for p in miembros.duplicate():
		var huye: bool = p.estado == Pecari.Estado.HUYE or (p.es_cria() and p.madre.estado == Pecari.Estado.HUYE)
		var se_fue: bool = p.estado == Pecari.Estado.SE_VA   # ya se fueron a comer: fuera de la vista, no vuelven
		if huye or se_fue:
			if p.global_position.x > p.cueva_x + 260.0 or absf(p.global_position.x - nino.global_position.x) > (FUERA if huye else Vista.medio(self) + 500.0):
				if p.global_position.x < p.cueva_x and _se_ve(p.global_position.x):
					continue
				if miembros.any(func(c): return c.madre == p):
					continue   # la madre no se va sin sus crías
				miembros.erase(p)
				p.queue_free()
	if miembros.is_empty() and not ida:
		ida = true


## Salió de la pantalla de verdad (en cualquier teléfono y con la cámara abierta): nadie lo ve borrarse.
func _se_ve(x: float) -> bool:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return false
	return absf(x - cam.get_screen_center_position().x) < get_viewport_rect().size.x / cam.zoom.x / 2.0 + 350.0


var _grunido := 3.0


## Cada tanto alguno gruñe; más fuerte cuanto más cerca está el niño.
func _grunir(delta: float) -> void:
	_grunido -= delta
	if _grunido > 0.0 or miembros.is_empty():
		return
	_grunido = randf_range(2.5, 7.0) if _alarma < 0.0 else randf_range(0.6, 1.4)
	var d := _lejos()
	if d < 1600.0:
		Ambiente.tocar(self, "pecari_grunido", lerpf(-12.0, -30.0, d / 1600.0), randf_range(0.9, 1.1))


func _centro() -> float:
	var x := 0.0
	for p in miembros:
		x += p.global_position.x
	return x / maxf(1.0, miembros.size())


func _lo_notan() -> bool:
	if _en_otro_piso():
		return false
	var r := nino.ruido() * float(cfg.get("oido", 1.0))
	var x := nino.global_position.x
	for p in miembros:
		if p.es_cria():
			continue
		var d := absf(p.global_position.x - x)
		if _niño_arriba() and r < 2.5:
			continue
		var radio := minf(900.0 * r, 1050.0) if nino.ruido() >= 0.9 else (3.0 * Pecari.CUERPO * p.tam if r > 0.0 else 1.1 * Pecari.CUERPO * p.tam)
		# si ya se fueron al comedero o están lejos del bebedero, no vuelven por un chapuzón fuera de vista
		if p.estado == Pecari.Estado.SE_VA or p.estado == Pecari.Estado.HUYE:
			radio = minf(radio, 520.0)
		if d < radio:
			return true
	return false


## Se mide contra el que está más cerca del niño (no contra uno que toma agua en el fondo del charco).
func _niño_arriba() -> bool:
	if _en_otro_piso():
		return true
	var cerca: Node2D = null
	for p in miembros:
		if cerca == null or absf(p.global_position.x - nino.global_position.x) < absf(cerca.global_position.x - nino.global_position.x):
			cerca = p
	if cerca == null:
		return true
	return nino.pies_y() < cerca.global_position.y - ARRIBA   # colgado bajo de una rama: los pies están a su alcance


func _lejos() -> float:
	var d := INF
	for p in miembros:
		d = minf(d, absf(p.global_position.x - nino.global_position.x))
	return d


## Sacudir la antorcha cerca: todos (las crías con su madre) huyen hacia donde hay salida libre.
func _huir_del_fuego() -> void:
	if _huyen or miembros.is_empty():
		return
	_huyen = true
	Ambiente.tocar(self, "pecari_alarma", -6.0)
	var lado := _direccion_huida()
	for p in miembros:
		if not p.es_cria():
			p.estado = Pecari.Estado.HUYE
			p.meta_x = p.global_position.x + lado * 8000.0


## Si les tirás una piedra cerca, NO huyen: se alertan y vienen a atacar directo.
func oir(pos: Vector2, _fuerza: float) -> void:
	if _huyen or not nino.activo or miembros.is_empty():
		return
	if _lejos_de(pos) < 650.0:
		_alarma = _t - 0.5
		_arriba = 0.0
		Ambiente.tocar(self, "pecari_alarma", -6.0)


## Elige hacia qué lado huir sin chocar ni atravesar muros; si hay comedero a la izquierda (Mundo 1), sale a la izquierda.
func _direccion_huida() -> float:
	if cfg.has("huyen_a"):
		return float(cfg["huyen_a"])
	var cx := _centro()
	var cy := nino.global_position.y
	if not miembros.is_empty():
		cy = miembros[0].global_position.y
	var libre_izq := _camino_libre(cx, cy, -1.0)
	var libre_der := _camino_libre(cx, cy, 1.0)
	if libre_izq and not libre_der:
		return -1.0
	if libre_der and not libre_izq:
		return 1.0
	if cfg.has("comedero") and cfg.has("bebedero"):
		var com: Array = cfg["comedero"]
		var beb: Array = cfg["bebedero"]
		if float(com[0]) < float(beb[0]):
			return -1.0
	var lado := signf(cx - nino.global_position.x)
	return lado if lado != 0.0 else -1.0


func _camino_libre(x0: float, y0: float, dir: float) -> bool:
	var y_prev := _terreno.altura_en(x0, y0 - 160.0)
	for paso in range(1, 28):
		var x := x0 + dir * paso * 60.0
		var y := _terreno.altura_en(x, (y0 if is_nan(y_prev) else y_prev) - 160.0)
		if is_nan(y):
			continue   # los pozos los saltan
		if not is_nan(y_prev) and y_prev - y > 130.0:
			return false   # muro o pared alta que bloquea el paso
		y_prev = y
	return true


func espantar(desde: Vector2, radio: float) -> void:
	if _lejos_de(desde) < radio:
		_huir_del_fuego()


func _lejos_de(p: Vector2) -> float:
	var d := INF
	for m in miembros:
		d = minf(d, m.global_position.distance_to(p))
	return d


## Lo están corriendo: mientras tanto no se guarda el punto de control (Peligros).
func acecha() -> bool:
	return _alarma >= 0.0 and not _huyen and not ida


## El niño ya los había pasado: "donde" (donde reaparece) queda del otro lado del agua, a la misma altura.
func _ya_paso(donde: Vector2) -> bool:
	return miembros.any(func(p): return absf(p.position.y - donde.y) < 700.0) and miembros.all(func(p): return donde.x > p.bebe_x)


## Después de atraparlo: cada uno vuelve a su lugar para tomar agua. Si reaparece más allá, ya no están.
func reiniciar(donde: Vector2) -> void:
	if _huyen or _ya_paso(donde):   # ya se habían ido: no vuelven
		for p in miembros:
			p.queue_free()
		miembros.clear()
		ida = true
		return
	calmar()
	_se_van = INF
	_cerca = 0.0
	for p in miembros:
		if not p.es_cria():
			p.reponer(p.bebe_x)
	for p in miembros:
		if p.es_cria():
			p.reponer(p.madre.bebe_x - 30.0)


## Vuelven a tomar agua como si nada.
func calmar() -> void:
	_alarma = -1.0
	_arriba = 0.0
	var ya_se_fueron := _t >= _se_van and cfg.has("comedero")
	var com: Array = cfg.get("comedero", [0, 0])
	for p in miembros:
		if ya_se_fueron:
			p.estado = Pecari.Estado.SE_VA
			p.meta_x = randf_range(float(com[0]), float(com[1]))
		else:
			p.estado = Pecari.Estado.LLEGA
			p.meta_x = p.bebe_x
		p.animado.position.x = 0.0
