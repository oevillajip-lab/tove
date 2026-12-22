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


## Lo que se agarra de una liana sobre la pared: su ancho real, en franjas de FRANJA px del dibujo.
## El contorno fino de tallos y hojas no sirve de colisión (Godot no lo puede partir y la pared
## quedaba sin agarre). Los costados van suavizados: el niño sube parejo, sin saltar con cada hoja.
const FRANJA := 40
const SUAVIZADO := 4   # franjas de cada lado que se promedian
static func franjas(s: Sprite2D) -> Array[PackedVector2Array]:
	var res: Array[PackedVector2Array] = []
	var img := s.texture.get_image()
	if img.is_compressed():
		img.decompress()
	var lados: Array[Vector3] = []   # (y, izquierda, derecha) del medio de cada franja
	for y in range(0, img.get_height(), FRANJA):
		var alto := mini(FRANJA, img.get_height() - y)
		var usado := img.get_region(Rect2i(0, y, img.get_width(), alto)).get_used_rect()
		if usado.size.x >= 2:
			lados.append(Vector3(y, usado.position.x, usado.end.x))
	var suaves: Array[Vector3] = []
	for i in lados.size():
		var suma := Vector3.ZERO
		var desde := maxi(0, i - SUAVIZADO)
		var hasta := mini(lados.size() - 1, i + SUAVIZADO)
		for k in range(desde, hasta + 1):
			suma += lados[k]
		suma /= hasta - desde + 1
		suaves.append(Vector3(lados[i].x, suma.y, suma.z))
	if suaves.is_empty():
		return res
	suaves.append(Vector3(minf(suaves[-1].x + FRANJA, img.get_height()), suaves[-1].y, suaves[-1].z))
	for i in suaves.size() - 1:
		var a := suaves[i]
		var b := suaves[i + 1]
		var pts := PackedVector2Array()
		for p in [Vector2(a.y, a.x), Vector2(a.z, a.x), Vector2(b.z, b.x), Vector2(b.y, b.x)]:
			if s.flip_h:
				p.x = img.get_width() - p.x
			pts.append(s.position + ((p + s.offset) * s.scale).rotated(s.rotation))
		res.append(pts)
	return res
