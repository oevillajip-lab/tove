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
var _haz: Polygon2D
var _mancha: Sprite2D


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
const LARGO_HAZ := 460.0
func _linterna() -> void:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_haz = Polygon2D.new()
	_haz.material = m
	_haz.z_index = -1
	_haz.z_as_relative = true
	add_child(_haz)
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.96, 0.85, 0.55))
	g.set_color(1, Color(1, 0.96, 0.85, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	_mancha = Sprite2D.new()
	_mancha.texture = tex
	_mancha.material = m
	_mancha.scale = Vector2(2.6, 1.2)
	add_child(_mancha)
	_haz.visible = false
	_mancha.visible = false


func _alumbrar(_delta: float) -> void:
	if _haz == null:
		return
	var cfg: Dictionary = animado.datos.get(animado.animation, {})
	var prendida := alumbra_a != Vector2.INF and _llego >= 0.0 and _t - _llego > 0.3 and cfg.has("punta")
	_haz.visible = prendida
	_mancha.visible = prendida
	if not prendida:
		return
	# la luz sale de la linterna y va hacia adelante, casi horizontal (parado o agachado)
	var punta := _punta(cfg)
	var eje := Vector2(animado.mirando, 0.08).normalized()
	var hacia := punta + eje * LARGO_HAZ
	var lado := Vector2(-eje.y, eje.x) * LARGO_HAZ * 0.22
	var tiembla := 0.92 + 0.08 * sin(_t * 23.0) * sin(_t * 7.0)
	_haz.polygon = PackedVector2Array([punta, hacia + lado, hacia - lado])
	_haz.vertex_colors = PackedColorArray([Color(1, 0.96, 0.85, 0.5 * tiembla), Color(1, 0.96, 0.85, 0.0), Color(1, 0.96, 0.85, 0.0)])
	_mancha.position = punta + eje * LARGO_HAZ * 0.55


## La punta de la linterna en esta pose (medida en el dibujo, guardada en anim.json).
func _punta(cfg: Dictionary) -> Vector2:
	var p: Array = cfg["punta"]
	var a: Array = cfg.get("ancla", [0, 0])
	var esc := float(cfg.get("escala", 1.0)) * animado.tam
	return animado.position + Vector2((float(p[0]) - float(a[0])) * esc * animado.mirando, (float(p[1]) - float(a[1])) * esc)
