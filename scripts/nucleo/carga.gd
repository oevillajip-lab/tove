class_name Carga
extends RefCounted
## Carga de archivos del juego. Todo el arte se lee por ruta,
## así cambiar un archivo cambia lo que se ve, sin tocar código.

const ANCHO_MAX := 4096  # textura más ancha que esto se corta en tiras (teléfonos viejos)


static func texto(ruta: String) -> String:
	var f := FileAccess.open(ruta, FileAccess.READ)
	if f == null:
		push_warning("No se encontró: " + ruta)
		return ""
	return f.get_as_text()


static func json(ruta: String) -> Dictionary:
	if not FileAccess.file_exists(ruta):
		return {}
	var d = JSON.parse_string(texto(ruta))
	return d if d is Dictionary else {}


## PNG/JPG importados por Godot, o SVG leído en el momento.
static func textura(ruta: String) -> Texture2D:
	if ruta.ends_with(".svg"):
		return Svg.textura(ruta)
	if not ResourceLoader.exists(ruta):
		push_warning("No se encontró: " + ruta)
		return null
	return load(ruta)


## Un Node2D con la imagen; si es muy ancha, partida en tiras verticales.
static func en_tiras(ruta: String) -> Node2D:
	var raiz := Node2D.new()
	var tex := textura(ruta)
	if tex == null:
		return raiz
	if tex.get_width() <= ANCHO_MAX:
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		raiz.add_child(s)
		return raiz
	var img := tex.get_image()
	var x := 0
	while x < img.get_width():
		var w := mini(ANCHO_MAX, img.get_width() - x)
		var s := Sprite2D.new()
		s.texture = ImageTexture.create_from_image(img.get_region(Rect2i(x, 0, w, img.get_height())))
		s.centered = false
		s.position.x = x
		raiz.add_child(s)
		x += w
	return raiz


## Archivos de una carpeta (funciona también en el juego exportado).
static func archivos(carpeta: String, extension: String) -> PackedStringArray:
	var res := PackedStringArray()
	for f in ResourceLoader.list_directory(carpeta):
		if f.ends_with(extension):
			res.append(carpeta.path_join(f))
	res.sort()
	return res


## Carpetas dentro de una carpeta.
static func carpetas(carpeta: String) -> PackedStringArray:
	var res := PackedStringArray()
	for f in ResourceLoader.list_directory(carpeta):
		if f.ends_with("/"):
			res.append(f.trim_suffix("/"))
	res.sort()
	return res
