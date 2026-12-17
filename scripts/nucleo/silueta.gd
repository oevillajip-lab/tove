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


## La forma que se pisa de una silueta (sus polígonos opacos), en las coordenadas del
## padre del sprite: posición, escala, giro y espejo incluidos.
static func formas(s: Sprite2D) -> Array[PackedVector2Array]:
	var res: Array[PackedVector2Array] = []
	var img := s.texture.get_image()
	if img.is_compressed():
		img.decompress()
	var bm := BitMap.new()
	bm.create_from_image_alpha(img, 0.5)
	for forma in bm.opaque_to_polygons(Rect2i(Vector2i.ZERO, img.get_size()), 2.0):
		if forma.size() < 3:
			continue
		var pts := PackedVector2Array()
		for p in forma:
			if s.flip_h:
				p.x = img.get_width() - p.x
			pts.append(s.position + ((p + s.offset) * s.scale).rotated(s.rotation))
		res.append(pts)
	return res

