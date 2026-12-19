class_name EventoKurupi
extends Node2D
## Encuentro con el Kurupí (Mundo 4, El monte enredado). Los mitos no hacen daño:
## asusta y con un gesto despeja el camino. Al llegar el niño, se corta el control y
## la cámara se abre: el Kurupí aparece entre las copas, mira al niño, tira de la
## enredadera suelta y se la lleva, dejando al descubierto la senda entre las copas.
## Se aleja sin hacer daño y recién ahí vuelve el control. Si el niño muere, no
## vuelve a aparecer.
## cfg: {tipo: "kurupi", disparo_x, disparo_y, radio, x, y (entre las copas),
##       enredadera (grupo), senda (grupo opcional), direccion (1 o -1)}

const ENCUADRE_ADELANTE := 280.0
const ENCUADRE_ZOOM := 0.75          # se abre la cámara: copas, enredadera y senda
const ENCUADRE_SUBE := 240.0         # sube la vista hacia las copas
const ASOMA_Y := -140.0              # px más arriba entre las hojas al empezar
const T_APARECE := 1.1               # s asomando entre las copas
const MIRA := 1.5                    # s mirando al niño antes de tirar
const T_TIRA := 1.2                  # s tirando de la enredadera (si no hay cuadros)
const MIRA_2 := 0.8                  # pausa breve antes de irse
const VEL_SALIDA := 110.0            # px/s alejándose por las copas
const SUBE_SALIDA := 28.0            # px/s leve ascenso al perderse entre hojas
const CARPETA := "res://mitos/kurupi"

enum Paso { APARECE, MIRA, TIRA, PAUSA, SE_VA }

var nino: Nino
var animado: Animado
var paso := Paso.APARECE
var _t := 0.0
var _enredadera := "kurupi_enredadera"
var _senda := "kurupi_senda"
var _dir_salida := 1.0
var _reposo := Vector2.ZERO
var _tiro := false
var _nodo_enredadera: Node2D = null
var _enredadera_offset := Vector2.ZERO
var _con_arte := false


func iniciar(cfg: Dictionary, n: Nino, esc: Escena) -> void:
	nino = n
	_enredadera = String(cfg.get("enredadera", _enredadera))
	_senda = String(cfg.get("senda", _senda))
	_dir_salida = signf(float(cfg.get("direccion", 1.0)))
	if _dir_salida == 0.0:
		_dir_salida = 1.0
	var clave := "kurupi_visto_" + String(cfg.get("id", _enredadera))
	var enr := n.get_tree().get_first_node_in_group(_enredadera) as Node2D
	if esc.get_meta(clave, false) or (enr and (enr.get_meta("retirada", false) or not enr.visible)):
		set_physics_process(false)
		queue_free.call_deferred()
		return
	esc.set_meta(clave, true)
	var x := float(cfg.get("x", 0.0))
	var y: float
	if cfg.has("y") and float(cfg.get("y", 0.0)) != 0.0:
		y = float(cfg["y"])
	else:
		y = esc.terreno.altura_en(x) - 260.0
	_reposo = Vector2(x, y)
	global_position = _reposo + Vector2(0.0, ASOMA_Y)
	z_index = 3                          # detrás de hojas del frente y base 1
	animado = Animado.new()
	var carpeta := String(cfg.get("carpeta", CARPETA))
	if ResourceLoader.exists(carpeta.path_join("aparecer/00.png")):
		animado.cargar(carpeta)
		_con_arte = animado.tiene("aparecer")
	animado.mirando = -1.0 if x >= nino.global_position.x else 1.0
	add_child(animado)
	if _con_arte:
		animado.poner("aparecer")
	nino.congelado = true                # el mito entra en acción: sin control
	nino.velocity.x = 0.0
	var hacia := signf(x - nino.global_position.x)
	if hacia != 0.0:
		nino.mirando = hacia
	var cam := get_viewport().get_camera_2d() as Camara
	if cam:
		cam.encuadrar(self, ENCUADRE_ADELANTE, ENCUADRE_ZOOM, ENCUADRE_SUBE)
	Ambiente.tocar(self, "hojas", -6.0, 0.78)


func _physics_process(delta: float) -> void:
	_t += delta
	match paso:
		Paso.APARECE:
			var f := minf(1.0, _t / T_APARECE)
			global_position.y = lerpf(_reposo.y + ASOMA_Y, _reposo.y, f)
			var listo := (not animado.is_playing()) if _con_arte else true
			if listo and _t >= T_APARECE:
				_a(Paso.MIRA, "mirar")
		Paso.MIRA:
			if _t >= MIRA:
				_a(Paso.TIRA, "tirar")
		Paso.TIRA:
			var mitad := animado.frame >= maxi(1, animado.cantidad("tirar") / 2) if _con_arte and animado.tiene("tirar") else _t >= T_TIRA * 0.45
			if not _tiro and mitad:
				_tiro = true
				_retirar_enredadera()
				_revelar_senda()
			var termino := (not animado.is_playing()) if (_con_arte and animado.tiene("tirar")) else _t >= T_TIRA
			if termino:
				_a(Paso.PAUSA, "mirar")
		Paso.PAUSA:
			if _t >= MIRA_2:
				animado.mirando = _dir_salida
				_a(Paso.SE_VA, "irse")
				Ambiente.tocar(self, "hojas", -8.0, 0.9)
		Paso.SE_VA:
			global_position.x += VEL_SALIDA * _dir_salida * delta
			global_position.y -= SUBE_SALIDA * delta
			if is_instance_valid(_nodo_enredadera):
				_nodo_enredadera.global_position = global_position + _enredadera_offset
			if _fuera_de_cuadro():
				_cerrar()


func _a(p: Paso, anim: String) -> void:
	paso = p
	_t = 0.0
	if _con_arte and animado.tiene(anim):
		animado.poner(anim)


func _retirar_enredadera() -> void:
	Ambiente.tocar(self, "liana", -4.0, 0.85)
	Ambiente.tocar(self, "hojas", -8.0, 0.92)
	var enr := get_tree().get_first_node_in_group(_enredadera) as Node2D
	if enr == null:
		return
	enr.set_meta("retirada", true)
	if enr.is_in_group("lianas"):
		enr.remove_from_group("lianas")
	if enr.has_method("retirar"):
		enr.retirar(global_position, 0.5)
		return
	_nodo_enredadera = enr
	_enredadera_offset = Vector2(-24.0 * animado.mirando, -45.0)
	var tw := create_tween()
	tw.tween_property(enr, "global_position", global_position + _enredadera_offset, 0.45).set_trans(Tween.TRANS_SINE)


func _revelar_senda() -> void:
	for nodo in get_tree().get_nodes_in_group(_senda):
		if nodo.has_method("revelar"):
			nodo.revelar()
		elif nodo is CanvasItem and not (nodo as CanvasItem).visible:
			var ci := nodo as CanvasItem
			ci.modulate.a = 0.0
			ci.visible = true
			create_tween().tween_property(ci, "modulate:a", 1.0, 0.6)


func _fuera_de_cuadro() -> bool:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return _t > 8.0
	var medio := get_viewport_rect().size.x / cam.zoom.x / 2.0
	var centro := cam.get_screen_center_position().x
	if _dir_salida > 0.0:
		return global_position.x - 220.0 > centro + medio or _t > 14.0
	return global_position.x + 220.0 < centro - medio or _t > 14.0


func _cerrar() -> void:
	if is_instance_valid(_nodo_enredadera):
		_nodo_enredadera.visible = false
		_nodo_enredadera.set_process(false)
		_nodo_enredadera.set_physics_process(false)
	nino.congelado = false
	var cam := get_viewport().get_camera_2d() as Camara
	if cam:
		cam.soltar(self)
	queue_free()
