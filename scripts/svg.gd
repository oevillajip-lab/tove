class_name Svg
extends RefCounted
## Carga archivos SVG en tiempo de ejecución.
## Así cualquier capa, silueta u objeto se cambia reemplazando su archivo,
## sin pasos de importación.

const ANCHO_TIRA := 2048


static func leer_texto(ruta: String) -> String:
	var f := FileAccess.open(ruta, FileAccess.READ)
	if f == null:
		push_warning("No se encontró: " + ruta)
		return ""
	return f.get_as_text()


static func imagen(ruta: String, escala: float = 1.0) -> Image:
	var texto := leer_texto(ruta)
	if texto == "":
		return null
	var img := Image.new()
	if img.load_svg_from_string(texto, escala) != OK:
		push_warning("SVG inválido: " + ruta)
		return null
	return img


static func textura(ruta: String, escala: float = 1.0) -> ImageTexture:
	var img := imagen(ruta, escala)
	return ImageTexture.create_from_image(img) if img else null


## Crea un Node2D con el SVG cortado en tiras verticales.
## Sirve para capas muy largas (más de 4000 px) que algunos teléfonos
## no aceptan como una sola textura. `escala` < 1 lo dibuja más chico
## y lo estira: queda suave, como fuera de foco.
static func capa_en_tiras(ruta: String, escala: float = 1.0) -> Node2D:
	var raiz := Node2D.new()
	var img := imagen(ruta, escala)
	if img == null:
		return raiz
	var x := 0
	while x < img.get_width():
		var w := mini(ANCHO_TIRA, img.get_width() - x)
		var tira := img.get_region(Rect2i(x, 0, w, img.get_height()))
		var s := Sprite2D.new()
		s.centered = false
		s.texture = ImageTexture.create_from_image(tira)
		s.position = Vector2(x / escala, 0)
		s.scale = Vector2.ONE / escala
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		raiz.add_child(s)
		x += w
	return raiz


## Lee los polígonos marcados con data-colision="1".
## Devuelve una lista de PackedVector2Array en coordenadas del SVG.
static func poligonos_colision(ruta: String) -> Array[PackedVector2Array]:
	var res: Array[PackedVector2Array] = []
	var texto := leer_texto(ruta)
	if texto == "":
		return res
	var p := XMLParser.new()
	p.open_buffer(texto.to_utf8_buffer())
	while p.read() == OK:
		if p.get_node_type() != XMLParser.NODE_ELEMENT:
			continue
		if p.get_node_name() != "polygon" or not p.has_attribute("data-colision"):
			continue
		if p.get_named_attribute_value("data-colision") != "1":
			continue
		var nums := p.get_named_attribute_value("points").replace(",", " ").split(" ", false)
		var poli := PackedVector2Array()
		for i in range(0, nums.size() - 1, 2):
			poli.append(Vector2(nums[i].to_float(), nums[i + 1].to_float()))
		if poli.size() >= 3:
			res.append(poli)
	return res
