class_name Silueta
## Sprite que dibuja una imagen como silueta de un color, escalado a una altura.
## desenfoque y viento en píxeles de pantalla (viento 0 = quieto).

const SHADER := preload("res://shaders/silueta.gdshader")


static func crear(ruta: String, alto: float, color := Color.BLACK, desenfoque := 0.0, viento := 0.0, fase := 0.0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = Carga.textura(ruta)
	s.centered = false
	if s.texture:
		s.scale = Vector2.ONE * alto / s.texture.get_height()
	var k := maxf(0.01, s.scale.x)
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("desenfoque", desenfoque / k)
	m.set_shader_parameter("viento", viento / k)
	m.set_shader_parameter("fase", fase * 0.013)
	s.material = m
	return s
