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


var inicios: Array[float] = []   # dónde empieza cada mundo dentro del recorrido
var prueba_inicio = null          # Vector2 si en el editor hay un punto de Prueba activo


## Arma el recorrido: uno o varios mundos seguidos, sin cortes (Recorrido los junta).
func cargar(rutas: Array) -> void:
	add_to_group("escena")
	var r := Recorrido.new()
	datos = r.unir(rutas)
	inicios = r.inicios
	prueba_inicio = r.prueba_inicio
	largo = float(datos.get("largo", 8000))
	for capa in datos.get("capas", []):
		_capa(capa)
	terreno = Terreno.new()
	add_child(terreno)
	terreno.armar("", datos.get("pasto", {}), largo, datos.get("suelo", []))
	for a in datos.get("aguas", []):
		var agua := Agua.new()
		add_child(agua)
		agua.armar(a, terreno)
		aguas.append(agua)
	var f := Frente.new()
	add_child(f)
	f.armar(datos.get("frente", {}))


## El decorado se apoya en el suelo, así que va después de que exista la física.
func decorar() -> void:
	var camino := BaseCamino.new()
	add_child(camino)
	camino.armar(datos.get("matas_tramos", []), self)
	for d in datos.get("decorado", []):
		var alto := float(d.get("alto", 80))
		if d.get("solido", false) and float(d.get("hundir_solidos", 0.1)) > 0.1:
			# obstáculos pequeños más visibles (al menos +50 %; rocas planas conservan tope trepable)
			var es_plana := "roca_plana" in String(d["pieza"])
			if alto < 110.0 and not es_plana:
				alto = minf(alto * 1.5, 155.0)
			elif es_plana and alto < 95.0:
				alto = minf(alto * 1.25, 118.0)
		var viento := float(d.get("viento", 8.0 if "/plantas/" in String(d["pieza"]) else 0.0))
		var s := Silueta.crear(d["pieza"], alto, Color.BLACK, 0.0, viento, float(d["x"]))
		if d.has("ancho"):   # estirado a lo largo (el tronco gigante sobre el abismo)
			s.scale.x = float(d["ancho"]) / s.texture.get_width()
		var ancho := s.texture.get_width() * s.scale.x
		var y := float(d["y"]) if d.has("y") else _apoyo(float(d["x"]), ancho)
		if is_nan(y):
			continue
		var hundir := maxf(float(d.get("hundir", 0.1)), 0.1)
		if d.get("solido", false) and float(d.get("hundir_solidos", 0.1)) > 0.1:
			# roca, tocón o tronco: apoyado en lo más bajo bajo todo su ancho y bien metido en la base
			var suelo := _apoyo(float(d["x"]), ancho * 1.25, y - alto * 0.6)   # el piso de abajo de donde está
			y = y if is_nan(suelo) else maxf(y, suelo)
			hundir = float(d["hundir_solidos"])
		elif d.get("escalable", false):
			hundir = 0.0   # una liana sobre la pared: queda donde se puso
		elif d.has("y") and not "/colgantes/" in String(d["pieza"]):
			# lo puesto a mano en el editor baja a la base que tiene debajo (nunca queda hueco);
			# si está muy arriba es a propósito (otro piso, una rama) y se respeta; lo que cuelga, no
			var piso := _apoyo(float(d["x"]), ancho, y - alto * 0.6)
			if not is_nan(piso) and piso > y and piso - y < maxf(120.0, alto):
				y = piso
		s.position = Vector2(float(d["x"]), y + alto * hundir)
		s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height())
		s.z_index = int(d.get("z", 7))   # las plantas delante del niño: entre arbustos nunca parece flotar
		s.rotation = float(d.get("rotacion", 0.0))
		s.flip_h = bool(d.get("espejo", false))
		add_child(s)
		if d.get("solido", false):
			_solido(s, bool(d.get("resbala", false)), bool(d.get("solo_arriba", false)), bool(d.get("escalable", false)))
		elif d.get("escalable", false):
			_escalable(s)
	var al_paso := MatasAlPaso.new()   # las plantas que roza el niño se mueven
	add_child(al_paso)
	al_paso.armar(self)
	for a in datos.get("arboles_altos", []):
		var arbol := ArbolAlto.new()
		add_child(arbol)
		arbol.armar(a)
	for l in datos.get("lianas", []):
		var liana := Liana.new()
		add_child(liana)
		liana.armar(l)
	for a in datos.get("arboles", []):
		var arbol := Arbol.new()
		add_child(arbol)
		var ax := float(a["x"])
		var alto_a := float(a.get("alto", 500))
		var en_agua := agua_en(ax) != null
		var desde_a := float(a["y"]) - 200.0 if a.has("y") else -500.0
		var y: float
		if a.has("y"):
			var piso := _apoyo(ax, alto_a * 0.24, desde_a)
			y = float(a["y"]) if is_nan(piso) else maxf(float(a["y"]), piso)
		else:
			y = terreno.altura_en(ax) if en_agua else _apoyo(ax, alto_a * 0.24)
		if is_nan(y):
			arbol.queue_free()
			continue
		var cfg_a: Dictionary = a.duplicate()
		if not cfg_a.has("hundir") or float(cfg_a["hundir"]) <= 0.0:
			# en tierra firme hunde las raíces para que nunca parezca flotar; en agua se ven los tallos
			# (sin ramas para trepar, hasta donde terminan sus raíces abiertas: ninguna queda a la vista)
			var raiz := 0.16 if a.get("ramas", true) else maxf(0.16, Arbol.raices(a["pieza"]))
			cfg_a["hundir"] = alto_a * (0.06 if en_agua else raiz)
		arbol.armar(cfg_a, y, datos.get("copas", {}).get(a["pieza"], {}))


## Una roca o tronco sólido: la forma que se pisa sale del mismo dibujo (su silueta).
func _solido(s: Sprite2D, resbala: bool, solo_arriba: bool, escalable := false) -> void:
	var cuerpo := terreno.cuerpo
	if escalable and not resbala:   # un cuerpo aparte: el niño reconoce la pared que se escala
		cuerpo = StaticBody2D.new()
		cuerpo.add_to_group("escalable")
		add_child(cuerpo)
	if resbala:   # un cuerpo aparte: el niño lo reconoce como liso (y puede caerse a través)
		cuerpo = StaticBody2D.new()
		cuerpo.add_to_group("resbaloso")
		var r := s.get_global_transform() * s.get_rect()   # de dónde a dónde va (las puntas no resbalan)
		cuerpo.set_meta("x0", r.position.x)
		cuerpo.set_meta("x1", r.end.x)
		add_child(cuerpo)
	for pts in Silueta.formas(s):
		var c := CollisionPolygon2D.new()
		c.polygon = pts
		c.one_way_collision = solo_arriba
		cuerpo.add_child(c)


## Una liana (o lo que sea) sobre la pared que se escala sin chocar con ella: su forma, en
## una capa que el niño no pisa; NinoEscalar la busca para agarrarse y seguirla.
func _escalable(s: Sprite2D) -> void:
	var cuerpo := StaticBody2D.new()
	cuerpo.collision_layer = Nino.CAPA_ESCALAR
	cuerpo.collision_mask = 0
	cuerpo.add_to_group("escalable")
	add_child(cuerpo)
	for pts in Silueta.formas(s):
		var c := CollisionPolygon2D.new()
		c.polygon = pts
		cuerpo.add_child(c)


## Dónde apoyar algo de este ancho: en lo más bajo del suelo debajo de él,
## así en una loma no queda un lado en el aire. NAN si cae en un pozo.
## desde: la altura desde donde se busca hacia abajo (varios pisos en la misma x).
func _apoyo(x: float, ancho: float, desde := -500.0) -> float:
	var y := -INF
	for f in [-0.38, -0.2, 0.0, 0.2, 0.38]:
		var h := terreno.altura_en(x + ancho * f, desde)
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
			var ancho := 0.0
			for s in n.get_children():
				ancho = maxf(ancho, s.position.x + s.texture.get_width())
			if c.get("repetir", false) or largo * p.scroll_scale.x > ancho - 2000.0:   # recorrido largo: se repite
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
			var veces := maxi(int(c.get("repetir", 1)), ceili((largo * p.scroll_scale.x + 4000.0) / (tex.get_width() - 40.0)))
			for i in veces:   # copias espejadas hasta cubrir todo el recorrido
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
			var r := ColorRect.new()   # enorme: con la cámara abierta o alta nunca se le ve el borde
			r.position = Vector2(-6000, -4000)
			r.size = Vector2(16000, 9000)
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
	RenderingServer.set_default_clear_color(col["cielo_arriba"])   # arriba de todo, subiendo: cielo, nunca un vacío
	if _monte:
		_monte.pintar(col, hora)
	for m in _fondos:
		m.set_shader_parameter("cielo_arriba", col["cielo_arriba"])
		m.set_shader_parameter("cielo_abajo", col["cielo_abajo"])
		m.set_shader_parameter("monte", col["monte"])
	for m in _arboles:
		m.set_shader_parameter("color", col["arboles"])
	var cam := get_viewport().get_camera_2d()
	var abierta := clampf((1.0 - cam.zoom.x) / 0.25, 0.0, 1.0) if cam else 0.0
	for m in _nieblas:
		m.set_shader_parameter("color_niebla", col["niebla"])
		m.set_shader_parameter("desplazamiento", camara_x / 1920.0)
		m.set_shader_parameter("arriba", abierta)   # cámara abierta: mucha niebla arriba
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

