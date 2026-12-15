class_name Objeto
extends Node2D
## Objeto que el niño puede agarrar. Su dibujo es objetos/<tipo>.svg.
## La vela además da una luz cálida que titila.

var tipo := ""
var _brillo: Sprite2D
var _t := 0.0


func configurar(t: String) -> void:
	tipo = t
	var s := Sprite2D.new()
	s.texture = Carga.textura("res://objetos/%s.svg" % tipo)
	if s.texture:
		s.offset = Vector2(0, -s.texture.get_height() / 2.0)
	add_child(s)
	if tipo == "vela":
		_brillo = Sprite2D.new()
		var g := GradientTexture2D.new()
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(0.5, 0.0)
		var grad := Gradient.new()
		grad.set_color(0, Color(1.0, 0.75, 0.35, 0.5))
		grad.set_color(1, Color(1.0, 0.75, 0.35, 0.0))
		g.gradient = grad
		_brillo.texture = g
		_brillo.position = Vector2(0, -78)
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_brillo.material = m
		add_child(_brillo)


func _process(delta: float) -> void:
	if _brillo:
		_t += delta
		var f := 2.1 + sin(_t * 9.0) * 0.06 + sin(_t * 23.0) * 0.04
		_brillo.scale = Vector2(f, f)
