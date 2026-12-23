class_name Grabado
extends Sprite2D
## Un panel de grabados rupestres raspado en la pared de una cueva (objetos/grabados, los hace crear_grabados.py).
## Solo se ve donde llega la luz: la de la leña (LuzDeLena.alumbrar) o una fija, como la claridad de la salida.


## g: {panel, dx, dy: su centro desde "desde", escala, espejo}
static func crear(g: Dictionary, desde: Vector2) -> Grabado:
	var s := Grabado.new()
	s.texture = load("res://objetos/grabados/%d.png" % int(g["panel"]))
	s.position = desde + Vector2(float(g["dx"]), float(g["dy"]))
	s.scale = Vector2.ONE * float(g.get("escala", 1.0))
	s.flip_h = g.get("espejo", false)
	s.material = ShaderMaterial.new()
	s.material.shader = preload("res://shaders/grabado.gdshader")
	return s


func alumbrar(fuego: Vector2, alcance: float) -> void:
	material.set_shader_parameter("fuego", fuego)
	material.set_shader_parameter("alcance", alcance)
