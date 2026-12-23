class_name Ambiente
extends Node
## Los sonidos de fondo de la selva. Nunca constantes:
##   selva: siempre de fondo, sube y baja de a poco cada tanto.
##   cigarra: aparece de vez en cuando, baja y agradable, y se apaga sola.
## De noche (hora alta) la selva de siesta se apaga despacio.

const SELVA := preload("res://sonidos/selva_siesta.ogg")
const CIGARRA := preload("res://sonidos/cigarra.ogg")

static var callado := false    # silencio total: solo se oyen los pasos del niño

var escena: Escena
var _selva: AudioStreamPlayer
var _cigarra: AudioStreamPlayer
var _meta_selva := -16.0
var _cambia := 8.0
var _espera_cigarra := 25.0
var _cigarra_meta := -60.0
var _cigarra_dura := 0.0
var _variantes := {}      # nombre -> Bolsa de sonidos
var _noche: AudioStreamPlayer
var _aves: AudioStreamPlayer
var _aves_espera := 15.0
var _aves_dura := 0.0
var _canto := 12.0           # un pájaro suelto que canta cada tanto


func iniciar(e: Escena) -> void:
	callado = false
	escena = e
	add_to_group("ambiente")
	_selva = _reproductor(SELVA, -30.0)
	_cigarra = _reproductor(CIGARRA, -60.0)
	_noche = _reproductor(load("res://sonidos/selva_noche.ogg"), -60.0)
	_aves = _reproductor(load("res://sonidos/aves.ogg"), -60.0)
	_selva.play()
	_noche.play()


func _reproductor(stream: AudioStream, db: float) -> AudioStreamPlayer:
	var s := stream.duplicate()
	if s is AudioStreamOggVorbis:
		s.loop = true
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = db
	add_child(p)
	return p


func _process(delta: float) -> void:
	if callado:
		for p in [_selva, _noche, _aves, _cigarra]:
			p.volume_db = move_toward(p.volume_db, -60.0, delta * 14.0)
		return
	var dia := 1.0 - clampf((escena.hora - 0.15) / 0.25, 0.0, 1.0)   # se apaga al oscurecer
	_cambia -= delta
	if _cambia <= 0.0:   # la selva sube y baja cada tanto
		_cambia = randf_range(12.0, 30.0)
		_meta_selva = randf_range(-23.0, -12.0)
	_selva.volume_db = lerpf(_selva.volume_db, _meta_selva + linear_to_db(maxf(dia, 0.001)), delta * 0.25)
	_noche.volume_db = lerpf(_noche.volume_db, -16.0 + linear_to_db(maxf(1.0 - dia, 0.001)), delta * 0.25)
	_aves_espera -= delta   # bandadas de pájaros, de día, cada tanto
	if _aves_espera <= 0.0 and not _aves.playing and dia > 0.5:
		_aves.play(randf() * 40.0)
		_aves_dura = randf_range(8.0, 18.0)
	if _aves.playing:
		_aves_dura -= delta
		_aves.volume_db = lerpf(_aves.volume_db, -20.0 if _aves_dura > 0.0 else -60.0, delta * 0.4)
		if _aves_dura < -8.0:
			_aves.stop()
			_aves_espera = randf_range(25.0, 60.0)
	_canto -= delta
	if _canto <= 0.0:
		_canto = randf_range(18.0, 45.0)
		if dia > 0.5:
			uno("ave_%d" % randi_range(1, 2), randf_range(-26.0, -18.0), randf_range(0.95, 1.08))
	_espera_cigarra -= delta
	if _espera_cigarra <= 0.0 and not _cigarra.playing and dia > 0.5:
		_cigarra.play(randf() * 20.0)
		_cigarra_dura = randf_range(10.0, 22.0)
		_cigarra_meta = randf_range(-26.0, -20.0)
	if _cigarra.playing:
		_cigarra_dura -= delta
		var meta := _cigarra_meta if _cigarra_dura > 0.0 and dia > 0.5 else -60.0
		_cigarra.volume_db = lerpf(_cigarra.volume_db, meta, delta * 0.35)
		if _cigarra_dura < -8.0:
			_cigarra.stop()
			_espera_cigarra = randf_range(40.0, 90.0)


## Atajo para cualquier nodo: Ambiente.tocar(self, "jaguar_rugido", -6)
static func tocar(desde: Node, nombre: String, db := 0.0, tono := 1.0) -> AudioStreamPlayer:
	var a := desde.get_tree().get_first_node_in_group("ambiente") if desde.is_inside_tree() else null
	return a.uno(nombre, db, tono) if a else null


## Apaga un sonido de a poco (el árbol ya cayó: no sigue sonando).
static func apagar(p, segundos := 0.35) -> void:
	if p == null or not is_instance_valid(p):
		return
	var tw: Tween = (p as Node).create_tween()
	tw.tween_property(p, "volume_db", -60.0, segundos)
	tw.tween_callback(p.queue_free)


## Un sonido por su nombre (sonidos/<nombre>.ogg). Si hay variantes (<nombre>_1, _2...)
## elige una al azar, nunca la misma dos veces seguidas. Cualquiera puede llamarlo:
##   get_tree().get_first_node_in_group("ambiente").uno("paso_tierra", -16)
func uno(nombre: String, db := 0.0, tono := 1.0) -> AudioStreamPlayer:
	if not _variantes.has(nombre):
		var lista: Array = []
		var i := 1
		while ResourceLoader.exists("res://sonidos/%s_%d.ogg" % [nombre, i]):
			lista.append(load("res://sonidos/%s_%d.ogg" % [nombre, i]))
			i += 1
		if lista.is_empty() and ResourceLoader.exists("res://sonidos/%s.ogg" % nombre):
			lista.append(load("res://sonidos/%s.ogg" % nombre))
		_variantes[nombre] = Bolsa.new(lista) if not lista.is_empty() else null
	var b: Bolsa = _variantes[nombre]
	return sonar(b.sacar(), db, tono * randf_range(0.95, 1.05)) if b else null


## Un sonido suelto (el silbido del Jasy Jateré): lejos suena bajo y apagado.
func sonar(stream: AudioStream, db := 0.0, tono := 1.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	p.pitch_scale = tono
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	return p
