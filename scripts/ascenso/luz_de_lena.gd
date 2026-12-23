class_name LuzDeLena
extends Sprite2D
## La luz de la leña encendida sobre la pared de una gruta oscura: un redondel cálido y
## tenue alrededor de la llama que titila con ella. Poca, pero alcanza para ver el piso,
## las grietas y los murciélagos (siluetas negras contra la pared alumbrada).
## Va dentro de la pared de la gruta (que la recorta: fuera de la cueva no pinta nada).

var radio := 360.0

var _lena: NinoLena
var _t := 0.0
var _grabados: Array[ShaderMaterial] = []


## Este grabado de la pared se ve con esta luz.
func alumbrar(m: ShaderMaterial) -> void:
	_grabados.append(m)


func _ready() -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([Color(0.42, 0.27, 0.14), Color(0.2, 0.12, 0.06), Color(0, 0, 0, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 256
	tex.height = 256
	texture = tex
	scale = Vector2.ONE * radio * 2.0 / 256.0
	visible = false


func _process(delta: float) -> void:
	if _lena == null:
		var n := get_tree().get_first_node_in_group("nino")
		if n == null:
			return
		_lena = n.get("lena")
	var f := _lena.fuego if _lena.encendida() else get_tree().get_first_node_in_group("luz_de_cueva") as Fuego   # otro que lleva fuego
	visible = f != null and f.visible
	if not visible:
		for m in _grabados:
			m.set_shader_parameter("alcance", 0.0)
		return
	_t += delta
	global_position = f.global_position
	var titila := 1.0 + sin(_t * 11.0) * 0.04 + sin(_t * 23.0 + 1.7) * 0.03
	scale = Vector2.ONE * radio * 2.0 / 256.0 * titila * f.scale.x
	for m in _grabados:
		m.set_shader_parameter("fuego", global_position)
		m.set_shader_parameter("alcance", radio * titila * f.scale.x)
