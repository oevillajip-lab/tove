class_name AnclajeFalso
extends Node2D
## Una liana tensa entre dos puntos: de verdad está arraigada en un extremo ("hasta", la
## raíz) y en el otro (x, y) solo está trabada, mal atada. Mientras está tensa queda derecha
## y es base: el arco de otra liana que la cruza choca contra ella (NinoLiana._choca rebota
## contra todo StaticBody2D de la capa del suelo). El niño no la pisa ni se choca caminando:
## solo frena a quien se balancea. Si el niño llega a su extremo flojo y se queda ahí, la
## tironea: avisa (tiembla, cruje, caen hojitas), cede y queda colgando suelta de la raíz.
## Ya suelta no frena nada. Queda cedida aunque el niño muera: el mundo cambió.
## Con el niño cerca del extremo flojo, cada tanto tiembla y suelta una hojita: está floja.
## cfg: {tipo: "anclaje_falso", x, y (extremo flojo), hasta: [x, y] (raíz),
##       largo_suelta (opcional: cuánto cuelga ya suelta), radio (opcional, 70: alcance del tirón),
##       grupo (opcional, para que un evento la encuentre, p. ej. el Kurupí)}

signal cedio

const AVISO := 0.9                 # s temblando antes de ceder
const TIRON := 0.35                # s parado en el extremo hasta que la tironea
const CERCA := 380.0               # desde acá el niño ve que está floja

var cedida := false
var liana: Liana                   # la que se ve: amarrada a la raíz, apuntando al extremo flojo
var _flojo := Vector2.ZERO         # el extremo trabado (global)
var _cuerpo: StaticBody2D
var _radio := 70.0
var _largo_suelta := 0.0
var _t := -1.0                     # -1 tensa y quieta; 0.. avisando
var _parado := 0.0
var _aviso := 1.0


func armar(cfg: Dictionary) -> void:
	var h: Array = cfg["hasta"]
	position = Vector2(float(h[0]), float(h[1]))          # el nodo vive en la raíz: lo que no se suelta
	_flojo = Vector2(float(cfg["x"]), float(cfg["y"]))
	_radio = float(cfg.get("radio", 70.0))
	var tramo := _flojo - position
	_largo_suelta = float(cfg.get("largo_suelta", tramo.length()))
	if cfg.has("grupo"):
		add_to_group(String(cfg["grupo"]))
	liana = Liana.new()
	add_child(liana)
	liana.armar({"x": 0.0, "y": 0.0, "largo": tramo.length(), "agarrable": false})
	liana.angulo = atan2(-tramo.x, tramo.y)              # punto(d) = (-sin, cos) * d: hacia el extremo
	liana.ocupada = true                                  # tensa: derecha, sin mecerse
	_cuerpo = StaticBody2D.new()
	_cuerpo.collision_layer = 0                           # solo es base para quien se balancea
	_cuerpo.collision_mask = 0
	var seg := SegmentShape2D.new()
	seg.a = Vector2.ZERO
	seg.b = tramo
	var c := CollisionShape2D.new()
	c.shape = seg
	_cuerpo.add_child(c)
	add_child(_cuerpo)


func _process(_delta: float) -> void:
	if not cedida:
		return
	# ya suelta cuelga del borde: nunca pasa del lado de la roca (choca y rebota apenas)
	var lado := signf(-(_flojo - global_position).x) if _flojo.x != global_position.x else 1.0
	if liana.angulo * lado < 0.04:
		liana.angulo = 0.04 * lado
		liana.vel_ang = -liana.vel_ang * 0.2


func _physics_process(delta: float) -> void:
	if cedida:
		return
	var nino: Nino = get_tree().get_first_node_in_group("nino")
	if nino == null:
		return
	_cuerpo.collision_layer = Nino.CAPA_SUELO if _colgado(nino) else 0
	if _t >= 0.0:
		_avisando(delta)
		return
	if _en_el_extremo(nino):
		_parado += delta
		if _parado >= TIRON:
			_tironear(nino)
	else:
		_parado = 0.0
		_floja(nino, delta)


## ¿El niño está colgado de otra liana? Solo ahí la tensa es base (no lo frena caminando).
func _colgado(nino: Nino) -> bool:
	var nl = nino.get("_liana")
	return nl != null and nl.colgado()


## Parado (sobre la rama) justo donde está trabada, con las manos a su alcance.
func _en_el_extremo(nino: Nino) -> bool:
	if not nino.activo or not nino.is_on_floor():
		return false
	var d := nino.global_position - _flojo
	return absf(d.x) < _radio and d.y > -40.0 and d.y < Nino.MANOS + 20.0


## Se agacha a agarrarla (si tiene la animación) y tira: arranca el aviso.
func _tironear(nino: Nino) -> void:
	_t = 0.0
	if nino.global_position.x != _flojo.x:
		nino.mirando = signf(_flojo.x - nino.global_position.x)
	nino.manos.hacer("agarrar", func() -> void: pass)
	Ambiente.tocar(self, "rama_cruje", -6.0, 0.7)
	_hojitas(_flojo, 6)


## Tiembla cada vez más, cruje y suelta hojitas; al final cede.
func _avisando(delta: float) -> void:
	_t += delta
	var f := minf(1.0, _t / AVISO)
	liana.position = Vector2(randf_range(-2.0, 2.0), randf_range(-1.5, 1.5)) * f
	if randf() < delta * 6.0:
		_hojitas(_flojo.lerp(global_position, randf_range(0.0, 0.4)), 2)
	if _t >= AVISO:
		ceder()


## Se suelta del extremo trabado y cae colgando de la raíz (la gravedad de la liana la
## trae: un péndulo que se apaga solo). Desde acá el arco de la otra liana queda libre.
func ceder() -> void:
	if cedida:
		return
	cedida = true
	_t = -1.0
	_cuerpo.collision_layer = 0
	_cuerpo.queue_free()
	liana.position = Vector2.ZERO
	if _largo_suelta != liana.largo:                      # colgando, que no se meta en la roca
		var a := liana.angulo
		remove_child(liana)
		liana.queue_free()
		liana = Liana.new()
		add_child(liana)
		liana.armar({"x": 0.0, "y": 0.0, "largo": _largo_suelta, "agarrable": false})
		liana.angulo = a
	liana.ocupada = false
	liana.vel_ang = 0.0
	Ambiente.tocar(self, "liana", -4.0, 0.7)
	_hojitas(_flojo, 12)
	cedio.emit()


## Mientras está tensa, con el niño cerca, cada tanto tiembla y se le cae una hojita.
func _floja(nino: Nino, delta: float) -> void:
	if nino.global_position.distance_to(_flojo) > CERCA:
		return
	_aviso -= delta
	if _aviso > 0.0:
		return
	_aviso = randf_range(1.8, 3.4)
	var tw := create_tween()
	for k in 4:
		tw.tween_property(liana, "position", Vector2(randf_range(-1.5, 1.5), randf_range(-1.0, 1.0)), 0.05)
	tw.tween_property(liana, "position", Vector2.ZERO, 0.05)
	_hojitas(_flojo, 1)


## Hojitas que caen (casi sin envión: se desprenden y bajan).
func _hojitas(donde: Vector2, cuantas: int) -> void:
	var ef := get_tree().get_first_node_in_group("efectos")
	if ef and ef.has_method("hojitas"):
		ef.hojitas(donde, cuantas, 0.25)
