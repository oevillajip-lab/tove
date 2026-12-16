class_name Persona
extends Node2D
## Una persona en silueta (los hombres de la apertura). Camina o corre hacia un lugar,
## hace poses, y al rodear al niño se inclina o se agacha. Si tiene linterna, alumbra.
## Su arte: personajes/<nombre>/ (caminar, correr, quieto, llamar, buscar, inclinarse...).

var nombre := ""
var animado: Animado
var poses_rodeo: Array = []    # [[segundos, pose], ...] después de llegar a rodear
var alumbra_a := Vector2.INF   # adónde apunta la linterna (INF = apagada)

var _meta := INF
var _vel := 0.0
var _anim := "quieto"
var _llego := -1.0
var _t := 0.0
var _luz: Linterna


func iniciar(n: String) -> void:
	nombre = n
	animado = Animado.new()
	animado.cargar("res://personajes/" + n)
	add_child(animado)
	animado.position.y = 10.0
	z_index = 5
	if n == "hombre_linterna":
		_linterna()


func ir(x: float, vel: float, anim: String) -> void:
	_meta = x
	_vel = vel
	_anim = anim
	_llego = -1.0


func pose(p: String) -> void:
	_meta = INF
	_vel = 0.0
	animado.poner(p, 0 if p != "caminar" and p != "correr" else -1)


func rodear(x: float, mira: float) -> void:
	ir(x, 130.0, "caminar")
	animado.set_meta("mira_final", mira)


func _process(delta: float) -> void:
	_t += delta
	if _meta != INF:
		var d := _meta - global_position.x
		if absf(d) > 3.0:
			animado.mirando = signf(d)
			global_position.x += signf(d) * minf(_vel * delta, absf(d))
			animado.poner(_anim)
		elif _llego < 0.0:
			_llego = _t
			animado.mirando = animado.get_meta("mira_final", animado.mirando)
		if _llego >= 0.0:
			var p := "quieto"
			for par in poses_rodeo:
				if _t - _llego > float(par[0]):
					p = par[1]
			animado.poner(p, 0)
	_alumbrar(delta)


# ---------- linterna ----------
func _linterna() -> void:
	_luz = Linterna.new()
	add_child(_luz)


func _alumbrar(delta: float) -> void:
	if _luz == null:
		return
	var cfg: Dictionary = animado.datos.get(animado.animation, {})
	var escena: Node = get_tree().get_first_node_in_group("escena")
	var de_noche: bool = escena != null and float(escena.get("hora")) > 0.3   # a la siesta no se prende
	var prendida := de_noche and alumbra_a != Vector2.INF and _llego >= 0.0 and _t - _llego > 0.3 and cfg.has("punta")
	if not prendida:
		_luz.apagar()
		return
	# parado apunta al niño (girando la muñeca, no más de 40°); agachado, derecho
	var punta := to_global(_punta(cfg))
	var eje := Vector2(animado.mirando, 0.08).normalized()
	var agachado := "agach" in String(animado.animation) or "cucl" in String(animado.animation)
	var nino: Node2D = get_tree().get_first_node_in_group("nino")
	if nino and not agachado:
		var al_nino := (nino.global_position + Vector2(0, -60) - punta).normalized()
		if al_nino.x * animado.mirando > 0.0:
			eje = eje.rotated(clampf(eje.angle_to(al_nino), -0.7, 0.7))
	_luz.encender(punta, eje, delta)


## La punta de la linterna en esta pose (medida en el dibujo, guardada en anim.json).
func _punta(cfg: Dictionary) -> Vector2:
	var p: Array = cfg["punta"]
	var a: Array = cfg.get("ancla", [0, 0])
	var esc := float(cfg.get("escala", 1.0)) * animado.tam
	return animado.position + Vector2((float(p[0]) - float(a[0])) * esc * animado.mirando, (float(p[1]) - float(a[1])) * esc)
