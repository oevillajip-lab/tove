class_name TapiresMatorral
extends Node2D
## Lámina 1 del Mundo 3: pareja de tapires + cría comiendo tranquilos frente a un matorral
## cerrado que impide el paso. Si el niño se acerca no hacen nada; si les tira una piedra,
## se asustan, corren hacia la derecha y rompen el matorral abriendo el camino. Papá, cría y mamá
## están separados, cada uno en su lugar: se ven los tres desde el principio.
## La barrera (Ramerio) es un enredo de ramas secas; lo que rompen salta y queda en el suelo.
## cfg: {tipo: "tapires_matorral", x, y, matorral_x}

const PASEO := 22.0               # cuánto se mueve cada uno de su lugar: nunca se enciman

var nino: Nino
var _terreno: Terreno
var _tapires: Array[Dictionary] = []
var _matorral: Ramerio
var _matorral_x := 0.0
var _huyendo := false
var _roto := false
var _t := 0.0


func iniciar(cfg: Dictionary, n: Nino, terreno: Terreno) -> void:
	nino = n
	_terreno = terreno
	var x0 := float(cfg["x"])
	var y0 := float(cfg.get("y", terreno.altura_en(x0)))
	_matorral_x = float(cfg.get("matorral_x", x0 + 360.0))
	position = Vector2.ZERO
	z_index = 5
	add_to_group("oyentes")
	add_to_group("blancos")

	# Pareja de tapires bien separados + cría comiendo tranquilos
	var familia := [
		{"dx": -200.0, "tam": 1.08, "mir": 1.0, "fase": 0.0},
		{"dx": 200.0, "tam": 1.0, "mir": -1.0, "fase": 2.1},
		{"dx": 10.0, "tam": 0.66, "mir": 1.0, "fase": 4.0},   # cría entre ambos
	]
	for f in familia:
		var a := Animado.new()
		a.cargar("res://animales/tapir")
		a.tam = float(f["tam"])
		a.mirando = float(f["mir"])
		var tx := x0 + float(f["dx"])
		var ty := terreno.altura_en(tx, y0 - 200.0)
		a.position = Vector2(tx, y0 if is_nan(ty) else ty)
		a.poner("caminar", 0)
		add_child(a)
		_tapires.append({
			"nodo": a,
			"base_x": tx,
			"fase": float(f["fase"]),
			"vel": randf_range(390.0, 445.0),
			"comiendo": true,
			"prox": randf_range(1.4, 3.2),
		})

	_matorral = Ramerio.new()
	_matorral.z_index = 6
	add_child(_matorral)
	_matorral.armar(_matorral_x, y0, terreno)


func oir(pos: Vector2, _fuerza: float) -> void:
	if _huyendo:
		return
	for t in _tapires:
		var a: Animado = t["nodo"]
		if a.global_position.distance_to(pos) < 340.0:
			_asustar()
			return


func golpeado(pos: Vector2) -> bool:
	if _huyendo:
		return false
	for t in _tapires:
		var a: Animado = t["nodo"]
		if a.global_position.distance_to(pos) < 120.0:
			_asustar()
			return true
	return false


func _asustar() -> void:
	_huyendo = true
	remove_from_group("oyentes")
	remove_from_group("blancos")
	Ambiente.tocar(self, "pecari_alarma", -4.0, 0.72)
	for t in _tapires:
		var a: Animado = t["nodo"]
		a.rotation = 0.0
		a.mirando = 1.0
		a.poner("correr", -1, 1.35)


func _physics_process(delta: float) -> void:
	_t += delta
	if not _huyendo:
		# Comportamiento natural: caminan un poquito, bajan la cabeza a comer y levantan a mirar
		for t in _tapires:
			var a: Animado = t["nodo"]
			t["prox"] = float(t["prox"]) - delta
			if float(t["prox"]) <= 0.0:
				t["prox"] = randf_range(1.6, 3.4)
				t["comiendo"] = not bool(t["comiendo"])
				if not bool(t["comiendo"]):
					a.mirando = -a.mirando if randf() < 0.45 else a.mirando
			if bool(t["comiendo"]):
				a.poner("caminar", 0)
				a.rotation = lerpf(a.rotation, deg_to_rad(8.0 * a.mirando), delta * 4.0)
			else:
				a.poner("caminar", -1, 0.45)
				a.rotation = lerpf(a.rotation, 0.0, delta * 5.0)
				a.position.x = clampf(a.position.x + a.mirando * 26.0 * delta, float(t["base_x"]) - PASEO, float(t["base_x"]) + PASEO)
				var hy := _terreno.altura_en(a.position.x, a.position.y - 160.0)
				if not is_nan(hy):
					a.position.y = lerpf(a.position.y, hy, delta * 10.0)
		return

	# Huyendo hacia la derecha: al chocar con el matorral lo rompen y abren el paso
	var todos_fuera := true
	for t in _tapires:
		if not is_instance_valid(t["nodo"]):
			continue
		var a: Animado = t["nodo"]
		a.position.x += float(t["vel"]) * delta
		var hy := _terreno.altura_en(a.position.x, a.position.y - 220.0)
		if not is_nan(hy):
			a.position.y = lerpf(a.position.y, hy, delta * 14.0)
		if not _roto and a.position.x >= _matorral_x - 150.0:
			_romper_matorral()
		if a.position.x < _matorral_x + 1500.0:
			todos_fuera = false
		else:
			a.queue_free()
	if todos_fuera:
		set_physics_process(false)


func _romper_matorral() -> void:
	_roto = true
	_matorral.romper()
	Ambiente.tocar(self, "arbol_cae", -6.0, 1.45)
	Ambiente.tocar(self, "rama_cruje", 0.0, 1.1)
	var fx := get_tree().get_first_node_in_group("efectos") as Efectos
	if fx:
		fx.hojitas(_matorral.position + Vector2(0, -60), 22, 1.6, 220.0)
	PiedrasQueCaen.polvo(self, _matorral.position + Vector2(0, -40), 110.0, 16)
	var cam := get_viewport().get_camera_2d()
	if cam and cam.has_method("temblar"):
		cam.temblar(5.0, 0.35)
