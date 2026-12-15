class_name Svg
extends RefCounted
## Lectura de SVG en tiempo de ejecución: siluetas simples y polígonos de terreno.


static func textura(ruta: String, escala: float = 1.0) -> ImageTexture:
	var texto := Carga.texto(ruta)
	if texto == "":
		return null
	var img := Image.new()
	if img.load_svg_from_string(texto, escala) != OK:
		push_warning("SVG inválido: " + ruta)
		return null
	return ImageTexture.create_from_image(img)


## Polígonos con data-colision="1". Devuelve [{puntos: PackedVector2Array, pasto: bool}].
static func poligonos(ruta: String) -> Array[Dictionary]:
	var res: Array[Dictionary] = []
	var texto := Carga.texto(ruta)
	if texto == "":
		return res
	var p := XMLParser.new()
	p.open_buffer(texto.to_utf8_buffer())
	while p.read() == OK:
		if p.get_node_type() != XMLParser.NODE_ELEMENT or p.get_node_name() != "polygon":
			continue
		if not p.has_attribute("data-colision") or p.get_named_attribute_value("data-colision") != "1":
			continue
		var nums := p.get_named_attribute_value("points").replace(",", " ").split(" ", false)
		var puntos := PackedVector2Array()
		for i in range(0, nums.size() - 1, 2):
			puntos.append(Vector2(nums[i].to_float(), nums[i + 1].to_float()))
		var pasto := not p.has_attribute("data-pasto") or p.get_named_attribute_value("data-pasto") != "0"
		if puntos.size() >= 3:
			res.append({"puntos": puntos, "pasto": pasto})
	return res
