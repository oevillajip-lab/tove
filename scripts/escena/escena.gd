class_name Escena
extends Node2D
## Arma un mundo a partir de su escena.json: capas de fondo, terreno,
## decorado del camino y la capa del frente. Cambiar el JSON cambia el mundo.
## Lo de atrás toma los colores de la hora (Paleta); camino y frente, siempre negros.

const SHADER_FONDO := preload("res://shaders/fondo_hora.gdshader")
const SHADER_NIEBLA := preload("res://shaders/niebla.gdshader")

var datos := {}
var largo := 8000.0
var terreno: Terreno
var lejana: BaseLejana        # base 2: suelo lejano donde caminan los animales de fondo
var luna: Luna
var aguas: Array[Agua] = []
var hora := 0.0
var _monte: Monte
var _fondos: Array[ShaderMaterial] = []
var _arboles: Array[ShaderMaterial] = []
var _nieblas: Array[ShaderMaterial] = []
var _niebla_crece := []        # [material, [[x, fuerza], ...]]
var _z := -40


var _mundo: Node   # la escena editable (mundo.tscn): de ahí salen suelo, árboles, plantas y lianas


func cargar(ruta_json: String) -> void:
	add_to_group("escena")
	datos = Carga.json(ruta_json)
	var base := Carga.json("res://escenas/base.json")   # la base general: lo que el mundo no define
	for k in base:
		if not datos.has(k):
			datos[k] = base[k]
	var ruta_mundo := ruta_json.get_base_dir().path_join("mundo.tscn")
	if ResourceLoader.exists(ruta_mundo):
		_mundo = load(ruta_mundo).instantiate()
		datos["decorado"] = _piezas("Plantas")
		datos["arboles"] = _piezas("Arboles")
		datos["lianas"] = _piezas("Lianas")
		if _mundo.has_node("Eventos"):
			datos["eventos"] = _piezas("Eventos")
		_puntos()
	largo = float(datos.get("largo", 8000))
	for capa in datos.get("capas", []):
		_capa(capa)
	terreno = Terreno.new()
	add_child(terreno)
	terreno.armar(datos.get("terreno", ""), datos.get("pasto", {}), largo, _piezas("Suelo"))
	for a in datos.get("aguas", []):
		var agua := Agua.new()
		add_child(agua)
		agua.armar(a)
		aguas.append(agua)
	var f := Frente.new()
	add_child(f)
	f.armar(datos.get("frente", {}))


## El decorado se apoya en el suelo, así que va después de que exista la física.
func decorar() -> void:
	var camino := BaseCamino.new()
	add_child(camino)
	camino.armar(datos.get("matas_camino", {}), self)
	for d in datos.get("decorado", []):
		var alto := float(d.get("alto", 80))
		var viento := float(d.get("viento", 8.0 if "/plantas/" in String(d["pieza"]) else 0.0))
		var s := Silueta.crear(d["pieza"], alto, Color.BLACK, 0.0, viento, float(d["x"]))
		if d.has("ancho"):   # estirado a lo largo (el tronco gigante sobre el abismo)
			s.scale.x = float(d["ancho"]) / s.texture.get_width()
		var ancho := s.texture.get_width() * s.scale.x
		var y := float(d["y"]) if d.has("y") else _apoyo(float(d["x"]), ancho)
		if is_nan(y):
			continue
		var hundir := float(datos.get("hundir_solidos", 0.1)) if d.get("solido", false) else 0.1
		s.position = Vector2(float(d["x"]), y + alto * float(d.get("hundir", hundir)))   # bien metido en la base
		s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height())
		s.z_index = int(d.get("z", 7))   # las plantas delante del niño: entre arbustos nunca parece flotar
		s.rotation = float(d.get("rotacion", 0.0))
		s.flip_h = bool(d.get("espejo", false))
		add_child(s)
		if d.get("solido", false):
			_solido(s, bool(d.get("resbala", false)), bool(d.get("solo_arriba", false)))
	for l in datos.get("lianas", []):
		var liana := Liana.new()
		add_child(liana)
		liana.armar(l)
	for a in datos.get("arboles", []):
		var arbol := Arbol.new()
		add_child(arbol)
		var y := float(a["y"]) if a.has("y") else terreno.altura_en(float(a["x"]))
		arbol.armar(a, y, datos.get("copas", {}).get(a["pieza"], {}))


## Una roca o tronco sólido: la forma que se pisa sale del mismo dibujo (su silueta).
func _solido(s: Sprite2D, resbala: bool, solo_arriba: bool) -> void:
	var img := s.texture.get_image()
	if img.is_compressed():
		img.decompress()
	var bm := BitMap.new()
	bm.create_from_image_alpha(img, 0.5)
	var cuerpo := terreno.cuerpo
	if resbala:   # un cuerpo aparte: el niño lo reconoce como liso (y puede caerse a través)
		cuerpo = StaticBody2D.new()
		cuerpo.add_to_group("resbaloso")
		add_child(cuerpo)
	for forma in bm.opaque_to_polygons(Rect2i(Vector2i.ZERO, img.get_size()), 2.0):
		if forma.size() < 3:
			continue
		var pts := PackedVector2Array()
		for p in forma:
			if s.flip_h:
				p.x = img.get_width() - p.x
			pts.append(s.position + ((p + s.offset) * s.scale).rotated(s.rotation))
		var c := CollisionPolygon2D.new()
		c.polygon = pts
		c.one_way_collision = solo_arriba
		cuerpo.add_child(c)


## Los datos de cada pieza de un grupo del mundo editable (vacío si no hay).
func _piezas(grupo: String) -> Array:
	var res := []
	if _mundo and _mundo.has_node(grupo):
		for p in _mundo.get_node(grupo).get_children():
			if p.has_method("datos"):
				res.append(p.datos())
	return res


var prueba_inicio = null   # Vector2 si en el editor hay un punto de Prueba activo


## Puntos de control, inicio, prueba y cambios de luz puestos en el editor.
func _puntos() -> void:
	if not _mundo.has_node("Puntos"):
		return
	var control := []
	var luz := []
	for p in _mundo.get_node("Puntos").get_children():
		if not p is PiezaPunto:
			continue
		match p.clase:
			"Control": control.append([p.position.x, p.position.y])
			"Inicio": datos["inicio"] = [p.position.x, p.position.y]
			"Prueba":
				if p.activo:
					prueba_inicio = p.position
			"Luz": luz.append([p.position.x, p.valor])
	if not control.is_empty():
		control.sort_custom(func(a, b): return a[0] < b[0])
		datos["puntos_control"] = control
	if not luz.is_empty():
		luz.sort_custom(func(a, b): return a[0] < b[0])
		datos["hora"] = luz


func _exit_tree() -> void:
	if _mundo:
		_mundo.free()


## Dónde apoyar algo de este ancho: en lo más bajo del suelo debajo de él,
## así en una loma no queda un lado en el aire. NAN si cae en un pozo.
func _apoyo(x: float, ancho: float) -> float:
	var y := -INF
	for f in [-0.38, -0.2, 0.0, 0.2, 0.38]:
		var h := terreno.altura_en(x + ancho * f)
		if is_nan(h):
			return NAN
		y = maxf(y, h)
	return y


func agua_en(x: float) -> Agua:
	for a in aguas:
		if a.contiene(x):
			return a
	return null


func _capa(c: Dictionary) -> void:
	_z += 5
	var p := Parallax2D.new()
	p.z_index = _z
	add_child(p)
	match c.get("tipo", ""):
		"monte":
			p.scroll_scale = Vector2(c["paralaje"], c["vertical"])
			_monte = Monte.new()
			p.add_child(_monte)
			_monte.armar(c)
		"fondo_total":
			p.scroll_scale = Vector2(float(c.get("paralaje", 0.15)), float(c.get("vertical", 0.0)))
			var n := Carga.en_tiras(c["archivo"])
			var m := ShaderMaterial.new()
			m.shader = SHADER_FONDO
			for s in n.get_children():
				s.material = m
			n.position.y = float(c.get("y", 0))
			_fondos.append(m)
			p.add_child(n)
			if c.get("repetir", false):   # mundo largo: el fondo se repite sin fin
				var ancho := 0.0
				for s in n.get_children():
					ancho = maxf(ancho, s.position.x + s.texture.get_width())
				p.repeat_size = Vector2(ancho, 0.0)
				p.repeat_times = 3
		"luna":
			p.scroll_scale = Vector2(float(c.get("paralaje", 0.05)), float(c.get("vertical", 0.0)))
			luna = Luna.new()
			luna.armar(c)
			p.add_child(luna)
		"silueta":
			p.scroll_scale = Vector2(float(c.get("paralaje", 0.5)), float(c.get("vertical", 0.0)))
			var tex: Texture2D = Carga.textura(c["archivo"])
			for i in int(c.get("repetir", 1)):
				var s := Silueta.crear(c["archivo"], tex.get_height(), Color(c.get("color", "#777777")), float(c.get("desenfoque", 0)))
				s.centered = false
				s.position = Vector2(i * (tex.get_width() - 40), float(c.get("y", 0)))
				s.flip_h = i % 2 == 1   # cada copia espejada: no se nota que se repite
				var m: ShaderMaterial = s.material
				m.set_shader_parameter("viento", float(c.get("viento", 10.0)))
				m.set_shader_parameter("arbol", true)
				m.set_shader_parameter("copa", 0.5)
				m.set_shader_parameter("ondas_x", float(c.get("ondas", 7.0)))
				p.add_child(s)
				_arboles.append(m)
			if c.has("base"):
				lejana = BaseLejana.new()
				p.add_child(lejana)
				lejana.armar(c["base"], largo * p.scroll_scale.x + 3000.0, datos.get("pasto", {}))
		"niebla", "niebla_baja":
			p.scroll_scale = Vector2.ZERO
			var r := ColorRect.new()
			r.size = Vector2(4000, 1080)
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var m := ShaderMaterial.new()
			m.shader = SHADER_NIEBLA
			m.set_shader_parameter("fuerza", float(c.get("fuerza", 0.3)))
			m.set_shader_parameter("velocidad", float(c.get("velocidad", 0.2)))
			if c["tipo"] == "niebla_baja":   # franja pegada al suelo, entre la base 2 y el camino
				m.set_shader_parameter("banda", float(c.get("ancho", 60)) / 1080.0)
				m.set_shader_parameter("centro", float(c.get("y", 800)) / 1080.0)
			r.material = m
			p.add_child(r)
			_nieblas.append(m)
			if c.has("crece"):   # se espesa según dónde va el niño
				_niebla_crece.append([m, c["crece"]])


## Se llama cada cuadro con la posición del niño y de la cámara.
func actualizar(x_nino: float, camara_x: float) -> void:
	hora = maxf(hora, _hora_en(x_nino))   # una vez que oscureció, no vuelve la siesta
	var col := Paleta.en(hora)
	if _monte:
		_monte.pintar(col, hora)
	for m in _fondos:
		m.set_shader_parameter("cielo_arriba", col["cielo_arriba"])
		m.set_shader_parameter("cielo_abajo", col["cielo_abajo"])
		m.set_shader_parameter("monte", col["monte"])
	for m in _arboles:
		m.set_shader_parameter("color", col["arboles"])
	for m in _nieblas:
		m.set_shader_parameter("color_niebla", col["niebla"])
		m.set_shader_parameter("desplazamiento", camara_x / 1920.0)
	for nc in _niebla_crece:
		nc[0].set_shader_parameter("fuerza", _tramo(nc[1], x_nino))
	if lejana:
		lejana.pintar(col["base"])
	if luna:
		luna.mostrar(col["luna"])
	for a in aguas:
		a.pintar(col["niebla"])


## "hora" en el JSON: puntos [x, hora]; entre ellos la luz cambia de a poco.
func _hora_en(x: float) -> float:
	return _tramo(datos.get("hora", [[0, 0.0]]), x)


## Valor que cambia de a poco entre puntos [x, valor].
func _tramo(puntos: Array, x: float) -> float:
	if x <= float(puntos[0][0]):
		return float(puntos[0][1])
	for i in puntos.size() - 1:
		var a: Array = puntos[i]
		var b: Array = puntos[i + 1]
		if x <= float(b[0]):
			return lerpf(float(a[1]), float(b[1]), smoothstep(float(a[0]), float(b[0]), x))
	return float(puntos[puntos.size() - 1][1])

