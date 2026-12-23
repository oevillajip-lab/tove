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
	if _salto.is_empty():
		animado.poner(p, 0 if p != "caminar" and p != "correr" else -1)


func rodear(x: float, mira: float) -> void:
	ir(x, 130.0, "caminar")
	animado.set_meta("mira_final", mira)


## ¿Hay suelo seguido (sin pozos ni paredes) de acá hasta x? Si no, no lo puede agarrar.
func llega_a(x: float) -> bool:
	var y := global_position.y
	var paso := 20.0 * signf(x - global_position.x)
	if paso == 0.0:
		return true
	var px := global_position.x
	while absf(x - px) > 20.0:
		px += paso
		var h := _suelo(px)
		if is_nan(h) or absf(h - y) > SUBE + 5.0:
			return false
		y = h
	return true


## Fuera de lo que se ve (con margen): recién ahí puede desaparecer.
func fuera_de_pantalla(margen := 150.0) -> bool:
	var vp := get_viewport()
	var r: Rect2 = vp.get_canvas_transform().affine_inverse() * vp.get_visible_rect()
	return global_position.x < r.position.x - margen or global_position.x > r.end.x + margen


func _process(delta: float) -> void:
	_t += delta
	if not _salto.is_empty():
		_saltando(delta)
	elif _meta != INF:
		var d := _meta - global_position.x
		if absf(d) > 3.0:
			animado.mirando = signf(d)
			bloqueado = not _paso(signf(d) * minf(_vel * delta, absf(d)))
			animado.poner(_anim if not bloqueado else "quieto", -1 if not bloqueado else 0)
		elif _llego < 0.0:
			_llego = _t
			animado.mirando = animado.get_meta("mira_final", animado.mirando)
		if _llego >= 0.0:
			var p := "quieto"
			for par in poses_rodeo:
				if _t - _llego > float(par[0]):
					p = par[1]
			animado.poner(p, 0)
	if _salto.is_empty():         # los pies, dentro del suelo
		var y := animado.apoyo(_suelo, global_position.x)
		animado.position.y = 10.0 if is_nan(y) else y - global_position.y
	_alumbrar(delta)


# ---------- física simple: caminar por el suelo, saltar pozos, frenar donde no se puede ----------
const SUBE := 45.0          # escalón que se sube caminando
const BAJA := 60.0          # escalón que se baja caminando
const SALTA_ARRIBA := 130.0 # lo más alto que salta corriendo
const SALTA_ABAJO := 220.0
const SALTO_MAX := 230.0    # el pozo más ancho que salta

var bloqueado := false      # llegó a un borde que no puede pasar
var puede_saltar := false   # (por ahora nadie salta pozos)
var _salto := {}            # {desde, hasta, t, dur}


func _suelo(x: float) -> float:
	var escena: Node = get_tree().get_first_node_in_group("escena")
	if escena == null:
		return global_position.y
	return escena.terreno.altura_en(x, global_position.y - 250.0)


## Avanza dx por el suelo. Si adelante hay un pozo o un escalón, salta si puede.
func _paso(dx: float) -> bool:
	var y0 := global_position.y
	var nx := global_position.x + dx
	var y1 := _suelo(nx)
	var punta := _suelo(nx + signf(dx) * 22.0)   # la punta del pie: se frena antes del borde, no encima del pozo
	if not is_nan(y1) and y1 - y0 < BAJA and y0 - y1 < SUBE and not is_nan(punta) and punta - y0 < BAJA:
		global_position = Vector2(nx, lerpf(y0, y1, 0.6))
		return true
	if not puede_saltar:   # los hombres no cruzan barrancos: se quedan en el borde mirando
		return false
	var dir := signf(dx)
	for s in range(50, int(SALTO_MAX) + 1, 10):   # ¿dónde caería saltando?
		var lx := global_position.x + dir * s
		var ly := _suelo(lx)
		if is_nan(ly) or ly - y0 > SALTA_ABAJO or y0 - ly > SALTA_ARRIBA:
			continue
		var cerca := _suelo(lx + dir * 12.0)   # que no sea el filo de una pared
		if is_nan(cerca) or absf(cerca - ly) > 20.0:
			continue
		_salto = {"desde": global_position, "hasta": Vector2(lx + dir * 10.0, ly), "t": 0.0,
			"dur": clampf(s / maxf(_vel, 200.0) * 1.1, 0.35, 0.75)}
		return true
	return false


func _saltando(delta: float) -> void:
	_salto["t"] += delta
	var f := minf(1.0, _salto["t"] / _salto["dur"])
	var a: Vector2 = _salto["desde"]
	var b: Vector2 = _salto["hasta"]
	var alto := 60.0 + maxf(0.0, a.y - b.y)
	global_position = Vector2(lerpf(a.x, b.x, f), lerpf(a.y, b.y, f) - sin(f * PI) * alto)
	animado.mirando = signf(b.x - a.x)
	animado.poner("correr", 2)   # el paso largo de la carrera: salta corriendo
	if f >= 1.0:
		_salto = {}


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
