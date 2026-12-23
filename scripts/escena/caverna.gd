class_name Caverna
extends Polygon2D
## El fondo de roca de un lugar que queda adentro de la montaña. Va detrás de todo lo que se juega y delante del paisaje.

const TAM := Vector2(2700.0, 1560.0)

var _escena: Escena


func iniciar(esc: Escena, superficie: float) -> void:
	_escena = esc
	z_index = -1
	polygon = PackedVector2Array([-TAM / 2.0, Vector2(TAM.x, -TAM.y) / 2.0, TAM / 2.0, Vector2(-TAM.x, TAM.y) / 2.0])
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/caverna.gdshader")
	m.set_shader_parameter("sup", superficie)
	material = m


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	global_position = cam.get_screen_center_position()
	material.set_shader_parameter("cam", global_position)
	var col := Paleta.en(_escena.hora)
	material.set_shader_parameter("claro", (col["niebla"] as Color).lerp(col["monte"], 0.3))
	material.set_shader_parameter("oscuro", (col["monte"] as Color).lerp(Color.BLACK, 0.5))
