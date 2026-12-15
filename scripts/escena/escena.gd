class_name Escena
extends Node2D
## Arma un mundo a partir de su escena.json: capas de fondo, terreno,
## decorado del camino y la capa del frente. Cambiar el JSON cambia el mundo.

const SHADER_SILUETA := preload("res://shaders/silueta.gdshader")
const SHADER_FONDO := preload("res://shaders/fondo_hora.gdshader")
const SHADER_NIEBLA := preload("res://shaders/niebla.gdshader")

var datos := {}
var largo := 8000.0
var terreno: Terreno
var lejana: BaseLejana        # suelo lejano donde caminan los animales de fondo
var _fondos: Array[CanvasItem] = []
var _nieblas: Array[ColorRect] = []
var _z := -40


func cargar(ruta_json: String) -> void:
	datos = Carga.json(ruta_json)
	largo = float(datos.get("largo", 8000))
	for capa in datos.get("capas", []):
		_capa(capa)
	terreno = Terreno.new()
	add_child(terreno)
	terreno.armar(datos.get("terreno", ""), datos.get("pasto", {}), largo)
	_frente(datos.get("frente", {}))


## El decorado se apoya en el suelo, así que va después de que exista la física.
func decorar() -> void:
	for d in datos.get("decorado", []):
		var y := terreno.altura_en(float(d["x"]))
		if is_nan(y):
			continue
		var alto := float(d.get("alto", 80))
		var viento := float(d.get("viento", 5.0 if "/plantas/" in String(d["pieza"]) else 0.0))
		var s := _silueta(d["pieza"], alto, Color.BLACK, 0.0, viento, float(d["x"]))
		s.position = Vector2(float(d["x"]), y + alto * float(d.get("hundir", 0.06)))
		s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height())
		s.z_index = 3
		add_child(s)


func _capa(c: Dictionary) -> void:
	_z += 5
	var p := Parallax2D.new()
	p.z_index = _z
	add_child(p)
	match c.get("tipo", ""):
		"fondo_total":
			p.scroll_scale = Vector2(float(c.get("paralaje", 0.15)), 0.0)
			var n := Carga.en_tiras(c["archivo"])
			var m := ShaderMaterial.new()
			m.shader = SHADER_FONDO
			for s in n.get_children():
				s.material = m
			n.position.y = float(c.get("y", 0))
			_fondos.append(n)
			p.add_child(n)
		"silueta":
			p.scroll_scale = Vector2(float(c.get("paralaje", 0.5)), 0.0)
			var tex: Texture2D = Carga.textura(c["archivo"])
			for i in int(c.get("repetir", 1)):
				var s := _silueta(c["archivo"], tex.get_height(), Color(c.get("color", "#777777")), float(c.get("desenfoque", 0)))
				s.centered = false
				s.position = Vector2(i * (tex.get_width() - 40), float(c.get("y", 0)))
				p.add_child(s)
			if c.has("base"):
				lejana = BaseLejana.new()
				p.add_child(lejana)
				lejana.armar(c["base"], largo * p.scroll_scale.x + 3000.0, datos.get("pasto", {}))
		"niebla":
			p.scroll_scale = Vector2.ZERO
			var r := ColorRect.new()
			r.size = Vector2(4000, 1080)
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var m := ShaderMaterial.new()
			m.shader = SHADER_NIEBLA
			m.set_shader_parameter("fuerza", float(c.get("fuerza", 0.3)))
			m.set_shader_parameter("velocidad", float(c.get("velocidad", 0.2)))
			r.material = m
			p.add_child(r)
			_nieblas.append(r)


func _frente(f: Dictionary) -> void:
	if f.is_empty():
		return
	var p := Parallax2D.new()
	p.scroll_scale = Vector2(float(f.get("paralaje", 1.4)), 1.0)
	p.z_index = 20
	add_child(p)
	for d in f.get("piezas", []):
		var alto := float(d.get("alto", 500))
		var s := _silueta(d["pieza"], alto, Color.BLACK, float(d.get("desenfoque", 6)), float(d.get("viento", 12)), float(d["x"]))
		var arriba: bool = d.get("desde", "abajo") == "arriba"
		(s.material as ShaderMaterial).set_shader_parameter("ancla_arriba", arriba)
		s.position = Vector2(float(d["x"]), -60.0 if arriba else 1330.0)
		s.offset = Vector2(-s.texture.get_width() / 2.0, 0.0 if arriba else -s.texture.get_height())
		p.add_child(s)


## Sprite que dibuja una imagen como silueta de un color, escalado a una altura.
## viento: cuánto se mece la punta, en píxeles de pantalla (0 = quieto).
func _silueta(ruta: String, alto: float, color: Color, desenfoque: float, viento := 0.0, fase := 0.0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = Carga.textura(ruta)
	s.centered = false
	if s.texture:
		s.scale = Vector2.ONE * alto / s.texture.get_height()
	var m := ShaderMaterial.new()
	m.shader = SHADER_SILUETA
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("desenfoque", desenfoque / maxf(0.01, s.scale.x))
	m.set_shader_parameter("viento", viento / maxf(0.01, s.scale.x))
	m.set_shader_parameter("fase", fase * 0.013)
	s.material = m
	return s


## Se llama cada cuadro con la posición del niño y de la cámara.
func actualizar(x_nino: float, camara_x: float) -> void:
	var t := clampf(x_nino / largo, 0.0, 1.0)
	var h: Array = datos.get("hora", [0.0, 0.0])
	var hora := lerpf(float(h[0]), float(h[1]), t)
	for n in _fondos:
		for s in n.get_children():
			(s.material as ShaderMaterial).set_shader_parameter("hora", hora)
	for r in _nieblas:
		(r.material as ShaderMaterial).set_shader_parameter("desplazamiento", camara_x / 1920.0)


func en_sigilo(x: float) -> bool:
	for z in datos.get("zonas_sigilo", []):
		if x >= float(z[0]) and x <= float(z[1]):
			return true
	return false
