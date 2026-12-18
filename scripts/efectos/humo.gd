class_name Humo
extends CPUParticles2D
## Un hilo de humo gris que sube y se deshace: una brasa o una leña que se acaba de apagar
## (por la lluvia o en el agua), una fogata mojada. Dura `dura` segundos (0 = sigue siempre)
## y después se va sola.

static var _mancha: Texture2D

var dura := 4.0
var _t := 0.0


static func en(padre: Node, donde: Vector2, segundos := 4.0, tam := 1.0) -> Humo:
	var h := Humo.new()
	h.dura = segundos
	h.scale = Vector2.ONE * tam
	padre.add_child(h)
	h.global_position = donde
	return h


func _ready() -> void:
	if _mancha == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.55))
		g.set_color(1, Color(1, 1, 1, 0))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 48
		t.height = 48
		_mancha = t
	texture = _mancha
	amount = 14
	lifetime = 2.6
	direction = Vector2(0.15, -1.0)
	spread = 14.0
	gravity = Vector2(10.0, -14.0)
	initial_velocity_min = 14.0
	initial_velocity_max = 26.0
	scale_amount_min = 0.25
	scale_amount_max = 0.5
	var crece := Curve.new()
	crece.add_point(Vector2(0, 0.4))
	crece.add_point(Vector2(1, 1.6))
	scale_amount_curve = crece
	var se_va := Gradient.new()
	se_va.set_color(0, Color(0.55, 0.55, 0.58, 0.0))
	se_va.add_point(0.15, Color(0.55, 0.55, 0.58, 0.45))
	se_va.set_color(1, Color(0.4, 0.4, 0.44, 0.0))
	color_ramp = se_va
	z_index = 3
	emitting = true


func _process(delta: float) -> void:
	if dura <= 0.0:
		return
	_t += delta
	if _t > dura:
		emitting = false
	if _t > dura + lifetime:
		queue_free()
