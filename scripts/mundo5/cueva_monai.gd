class_name CuevaMonai
extends Node2D
## La cueva de Moñái, el final del mundo 5. Las lomas suaves del piso son su cuerpo y los dos troncos secos del fondo, sus
## cuernos. Cuando el niño ya camina por encima, el piso se desliza y lo lleva; la cabeza se levanta, baja y lo mira de cerca.
## No le hace nada: se estira, lo deja en el suelo, se desenrosca y sube por la pared. Lo que tapaba era la salida.
## Los lugares están en montana.json. cfg: {disparo_x, x, y (0: el lugar del mundo)}

const EMPIEZA := 800.0            # del comienzo del cuerpo: el niño ya pasó la primera loma
const CAMINO := 1190.0            # lo que se desliza hasta tener la cabeza delante de él
const ESPERA := 2.0               # s que se ven los dos troncos quietos antes de que se mueva
const LLEVA := 7.0
const LEVANTADA := 38.0           # despierta: la cabeza a nivel, mirándolo (grados)
const MIRA := 6.4
const RUGE := 2.6                 # s de mirarlo de cerca hasta que le ruge en la cara...
const DURA_RUGIDO := 2.3          # ... y lo que dura
const ESTIRA := 5.0
const TUNEL := 1500.0             # largo del pasadizo
const GRABADOS := [{"panel": 9, "dx": 400, "dy": -152, "escala": 0.74}, {"panel": 10, "dx": 905, "dy": -150, "escala": 0.74}]
const SUBE := 1150.0              # px/s por la pared

var nino: Nino
var monai: Monai
var fase := "duerme"              # duerme, lleva, mira, estira, sube, fin
var _t := 0.0
var _o := Vector2.ZERO
var _pared := 0.0
var _parte := 0.0                 # en qué parte del cuerpo va parado
var _solido: StaticBody2D
var _tapon: StaticBody2D
var _luz: Sprite2D
var _grabados := Node2D.new()
var _cam: Camara
var _polvo := 0.0


func iniciar(cfg: Dictionary, n: Nino, _esc: Escena) -> void:
	nino = n
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TramoLianas.DATOS))
	_o = Vector2(float(cfg["x"]) + d["monai_x"], float(cfg["y"]) + d["suelo_y"])
	_pared = float(cfg["x"]) + d["pared_x"]
	_poner_luz()
	if n.global_position.x > _pared:              # ya había pasado
		_terminar()
		return
	_aclarar(0.0)
	monai = Monai.new()
	monai.position = _o
	add_child(monai)
	monai.iniciar()
	_solido = _cuerpo(monai.relieve(Monai.ANCHO * Monai.LOMAS.size() - 200.0))
	_tapon = _cuerpo(PackedVector2Array([Vector2(3120, -800), Vector2(3700, -800)]))


func _cuerpo(borde: PackedVector2Array) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.position = _o
	b.collision_layer = Nino.CAPA_SUELO
	var c := CollisionPolygon2D.new()
	borde.append(Vector2(borde[-1].x, 300))
	borde.append(Vector2(borde[0].x, 300))
	c.polygon = borde
	b.add_child(c)
	add_child(b)
	return b


## El pasadizo a oscuras y, al final, la claridad de afuera.
func _poner_luz() -> void:
	var fondo := Polygon2D.new()
	fondo.polygon = PackedVector2Array([Vector2(60, -420), Vector2(1500, -500), Vector2(1500, 40), Vector2(-70, 40), Vector2(-34, -30),
			Vector2(8, -62), Vector2(-6, -118), Vector2(38, -160), Vector2(30, -214), Vector2(74, -250), Vector2(66, -310)])
	fondo.position = Vector2(_pared, _o.y)
	fondo.color = Color(0.045, 0.055, 0.08)
	fondo.z_index = -1
	add_child(fondo)
	_luz = Sprite2D.new()
	var g := GradientTexture2D.new()
	g.width = 256
	g.height = 4
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(0.6, 0.68, 0.8, 0.0), Color(0.68, 0.75, 0.86, 0.42), Color(0.88, 0.92, 0.97, 1.0), Color(0.95, 0.97, 1.0, 1.0)])
	g.gradient.offsets = PackedFloat32Array([0.0, 0.27, 0.5, 1.0])
	_luz.texture = g
	Tramado.poner(_luz, g)
	_luz.centered = false
	_luz.scale = Vector2(TUNEL * 2.1 / 256.0, 1500.0 / 4.0)
	_luz.position = Vector2(_pared + 60.0, _o.y - 1400.0)
	_luz.z_index = -1
	add_child(_luz)
	for cfg in GRABADOS:                          # la claridad de la salida les pega de costado
		var grabado := Grabado.crear(cfg, Vector2(_pared, _o.y))
		grabado.material.set_shader_parameter("brillo", Vector3(0.62, 0.7, 0.82))
		grabado.alumbrar(Vector2(_pared + TUNEL, _o.y - 200.0), 1900.0)
		grabado.z_index = -1
		_grabados.add_child(grabado)
	add_child(_grabados)


## Cuánto entra la claridad de la salida (0 a 1): sin ella tampoco se ven los grabados.
func _aclarar(cuanto: float) -> void:
	_luz.modulate.a = cuanto
	_grabados.modulate.a = cuanto


func _ir(f: String) -> void:
	fase = f
	_t = 0.0


func _physics_process(delta: float) -> void:
	_t += delta
	_cam = get_viewport().get_camera_2d() as Camara
	match fase:
		"duerme":
			Ambiente.callado = nino.global_position.x > _o.x - 700.0
			if nino.activo and nino.is_on_floor() and nino.global_position.x > _o.x + EMPIEZA:
				_despertar()
		"lleva":
			_cam.encuadrar(self, 900.0 if _t < ESPERA + 1.0 else 330.0, 0.74, 60.0)
			if _t > ESPERA and monai.avance == 0.0:
				Ambiente.tocar(self, "terremoto", -9.0, 0.62)
			monai.avance = CAMINO * smoothstep(0.0, 1.0, clampf((_t - ESPERA) / LLEVA, 0.0, 1.0))
			monai.inclina = lerpf(Monai.DORMIDA, LEVANTADA, smoothstep(ESPERA + 0.5, ESPERA + 4.0, _t))
			_llevar()
			if _t > ESPERA:
				_temblar(delta, 5.0)
			if _t > LLEVA + ESPERA:
				_ir("mira")
		"mira":
			_cam.encuadrar(self, 190.0, 1.05, 20.0)
			monai.inclina = LEVANTADA - 12.0 * smoothstep(0.4, 1.8, _t) + 8.0 * smoothstep(RUGE + DURA_RUGIDO, MIRA, _t)
			_rugir(delta)
			_llevar()
			if _t > MIRA:
				monai.empatar(_parte)
				_solido.queue_free()
				_ir("estira")
		"estira":
			_cam.encuadrar(self, 520.0, 0.72, 80.0)
			monai.mezcla = smoothstep(0.0, 1.0, _t / ESTIRA)
			monai.respira = 1.0 - monai.mezcla
			_llevar()
			_temblar(delta, 5.0)
			if _t > ESTIRA:
				_ir("sube")
		"sube":
			monai.avance_2 += SUBE * minf(1.0, _t / 1.6) * delta
			_temblar(delta, 6.0)
			var cola := monai.punto(0.12)
			_aclarar(smoothstep(900.0, 2600.0, -cola.y - 300.0 + cola.x - 1500.0) if cola.x > 0.0 else 0.0)
			if nino.congelado and _t > 2.4:
				_soltar()
			if monai.punto(0.0).y < -1500.0:
				_terminar()


## Abre la boca despacio, le ruge en la cara (no le hace nada) y la cierra.
func _rugir(delta: float) -> void:
	var fin := RUGE + DURA_RUGIDO
	var ruge := smoothstep(RUGE - 0.1, RUGE + 0.35, _t) * (1.0 - smoothstep(fin - 0.4, fin, _t))
	monai.boca = 0.2 * smoothstep(1.4, RUGE - 0.3, _t) * (1.0 - smoothstep(fin, fin + 0.9, _t)) + ruge * (0.74 + 0.06 * sin(_t * 23.0))
	monai.inclina += 9.0 * ruge
	if _t - delta < RUGE and _t >= RUGE:
		Ambiente.tocar(self, "monai_rugido", 0.0)
	if ruge > 0.3:
		_temblar(delta, 4.0)


func _despertar() -> void:
	_parte = monai.parte_en(nino.global_position.x)
	nino.soltar_todo()
	nino.congelado = true
	nino.trepando = true
	nino.mirando = 1.0
	Ambiente.tocar(self, "rama_cruje", -8.0, 0.5)
	_ir("lleva")


## Va parado sobre el lomo, haciendo equilibrio; cuando el lomo se hunde, queda en el suelo.
func _llevar() -> void:
	if not nino.trepando:
		return
	var l := monai.lomo(_parte)
	nino.velocity = Vector2.ZERO
	nino.mirando = 1.0
	nino.global_position = Vector2(l.x, minf(l.y, _o.y) + 6.0)
	if fase == "lleva" and _t > ESPERA and _t < LLEVA + ESPERA - 0.6 or fase == "mira" and _t > RUGE and _t < RUGE + DURA_RUGIDO:      # se agacha del susto
		nino.animado.poner("agachado_rama", 0)
	else:
		nino.animado.poner("quieto")
	if l.y >= _o.y and fase == "estira":
		nino.trepando = false
		nino.global_position.y = _o.y - 2.0


func _soltar() -> void:
	nino.trepando = false
	nino.congelado = false
	_cam.soltar(self)


func _temblar(delta: float, fuerza: float) -> void:
	_polvo -= delta
	if _polvo > 0.0:
		return
	_polvo = 0.55
	_cam.temblar(fuerza, 0.5)
	PiedrasQueCaen.polvo(self, Vector2(monai.position.x + randf_range(600.0, 3300.0), _o.y - 10.0), 260.0, 14, false)


func _terminar() -> void:
	fase = "fin"
	Ambiente.callado = false
	if monai:
		_aclarar(1.0)
		monai.queue_free()
		_tapon.queue_free()
	set_physics_process(false)
