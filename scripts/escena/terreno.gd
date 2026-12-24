class_name Terreno
extends Node2D
## El suelo de una escena: colisiones y relleno negro desde un SVG,
## con paredes irregulares, más el borde de pasto que sigue el terreno y se mece.

const PENDIENTE_MAX := 1.2   # más empinado que esto no lleva pasto (paredes)
const RUGOSIDAD := 20.0      # cuánto se deforman las paredes (px)
const PASO_RUGOSO := 9.0

var cuerpo: StaticBody2D


## piezas: el suelo de la escena editable; si no hay, se lee el SVG.
func armar(ruta_svg: String, pasto: Dictionary, largo: float, piezas := [], hondos := []) -> void:
	for i in hondos.size():
		var hasta: float = hondos[i + 1][0] if i + 1 < hondos.size() else largo + 200.0
		_profundidad(float(hondos[i][0]) - (200.0 if i == 0 else 0.0), hasta, float(hondos[i][1]))
	cuerpo = StaticBody2D.new()
	add_child(cuerpo)
	for p in (piezas if not piezas.is_empty() else Svg.poligonos(ruta_svg)):
		var col := CollisionPolygon2D.new()
		col.polygon = p["puntos"]
		# un tronco liso (corriendo resbalás y caés) o una cuesta empinada (corriendo resbalás
		# hasta abajo): un cuerpo aparte, en su grupo, así Nino lo reconoce
		var grupo := "resbaloso" if p["resbala"] else ("empinado" if p.get("empinado", false) else "")
		if grupo != "":
			var aparte := StaticBody2D.new()
			aparte.add_to_group(grupo)
			if grupo == "empinado" and p.get("desliza", false):
				aparte.add_to_group("desliza")
			add_child(aparte)
			aparte.add_child(col)
		else:
			cuerpo.add_child(col)
		if p["dibujo"]:
			dibujar(self, p, pasto)


## Lo que se ve de un pedazo de suelo: el relleno negro con bordes rugosos y el pasto.
## (También lo usa el editor, para mostrar el suelo igual que en el juego.)
static func dibujar(en: Node, p: Dictionary, pasto: Dictionary) -> void:
	var relleno := Polygon2D.new()
	relleno.polygon = _borde(p["puntos"])
	relleno.color = Color.BLACK
	relleno.z_index = 4
	en.add_child(relleno)
	if p["pasto"] and not pasto.is_empty():
		for tramo in _sin_pasto(_tramos_de_arriba(p["puntos"]), pasto.get("sin", [])):
			var l := Pasto.linea(tramo, pasto)
			if l:
				l.z_index = 8   # el pasto, delante del niño, los animales y el agua
				en.add_child(l)


## Oscuridad que sube desde abajo: los pozos se ven profundos, no huecos. Va delante de todo
## (niño, leña, animales): lo que cae en un pozo se pierde en lo negro, no cae al infinito.
## y: por debajo de todo el suelo que se pisa en ese tramo (Escena.HONDO o el "hondo" del mundo).
func _profundidad(x0: float, x1: float, y: float) -> void:
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0, 0, 0, 1))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	var r := TextureRect.new()
	r.texture = tex
	Tramado.poner(r, tex)
	r.position = Vector2(x0, y)
	r.size = Vector2(x1 - x0, 90)
	r.z_as_relative = false
	r.z_index = 40
	add_child(r)
	var fondo := ColorRect.new()
	fondo.color = Color.BLACK
	fondo.position = Vector2(x0, y + 88)
	fondo.size = Vector2(x1 - x0, 1200)
	fondo.z_as_relative = false
	fondo.z_index = 40
	add_child(fondo)


## Borde superior del polígono, partido donde hay paredes.
static func _tramos_de_arriba(puntos: PackedVector2Array) -> Array[PackedVector2Array]:
	var fondo := 0.0
	for v in puntos:
		fondo = maxf(fondo, v.y)
	var res: Array[PackedVector2Array] = []
	var actual := PackedVector2Array()
	for i in puntos.size():
		var v := puntos[i]
		if v.y >= fondo - 1.0:
			continue
		if actual.size() > 0:
			var d := v - actual[actual.size() - 1]
			if d.x < 1.0 or absf(d.y / d.x) > PENDIENTE_MAX:   # solo bordes de arriba yendo a la derecha (si va al revés, el pasto saldría colgando)
				if actual.size() > 1:
					res.append(actual)
				actual = PackedVector2Array()
		actual.append(v)
	if actual.size() > 1:
		res.append(actual)
	return res


## El borde rugoso, siempre dibujable: si en una punta fina se cruza consigo mismo (no se vería nada), se prueba con otro
## azar y, si no hay caso, va el contorno tal cual.
static func _borde(puntos: PackedVector2Array) -> PackedVector2Array:
	for otra in 4:
		var r := _rugoso(puntos, otra)
		if not Geometry2D.triangulate_polygon(r).is_empty():
			return r
	return puntos


## Paredes y bordes de abismo irregulares y porosos: solo el dibujo, la colisión sigue recta.
## Un desvío que deambula, más muescas sueltas; cerca del borde de arriba se achica
## para que el niño no parezca flotar.
static func _rugoso(puntos: PackedVector2Array, otra := 0) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	var res := PackedVector2Array()
	for i in puntos.size():
		var a := puntos[i]
		var b := puntos[(i + 1) % puntos.size()]
		res.append(a)
		var d := b - a
		if d.length() < 30.0 or (absf(d.x) >= 1.0 and absf(d.y / d.x) <= PENDIENTE_MAX):
			continue
		var medio := (a + b) / 2.0
		var afuera := -1.0 if Geometry2D.is_point_in_polygon(medio + Vector2(6, 0), puntos) else 1.0
		var arriba := minf(a.y, b.y)
		rng.seed = int(a.x * 13.0 + a.y * 7.0) + otra * 101
		# ondas lentas de distinto largo: tierra que se desmorona, nunca dientes parejos
		var f1 := rng.randf_range(0.018, 0.03)
		var f2 := rng.randf_range(0.05, 0.08)
		var f3 := rng.randf_range(0.11, 0.17)
		var fase := rng.randf() * TAU
		var poro := 0
		var hondo := 0.0
		var n := int(d.length() / PASO_RUGOSO)
		for k in range(1, n):
			var p := a.lerp(b, float(k) / n)
			var hondo_borde := p.y - arriba
			var fuerza := RUGOSIDAD * clampf(hondo_borde / 110.0, 0.25, 1.0)
			var y := p.y + fase * 40.0
			var desvio := fuerza * (0.55 * sin(y * f1) + 0.3 * sin(y * f2 + 1.7) + 0.15 * sin(y * f3 + 4.1))
			if hondo_borde < 150.0:   # donde el niño se cuelga, la pared casi no se mete: la toca
				desvio = maxf(desvio, -3.0)
			if poro == 0 and hondo_borde > 150.0 and rng.randf() < 0.08:   # un poro: hueco redondeado de 3 pasos
				poro = 3
				hondo = rng.randf_range(5.0, 11.0)
			var muesca := 0.0
			if poro > 0:
				muesca = -hondo * (0.6 if poro != 2 else 1.0)
				poro -= 1
			res.append(p + Vector2(afuera * (desvio + muesca), 0))
	return res


## Corta los tramos donde no va pasto (el fondo de un charco, por ejemplo).
static func _sin_pasto(tramos: Array[PackedVector2Array], rangos: Array) -> Array[PackedVector2Array]:
	var res: Array[PackedVector2Array] = []
	for t in tramos:
		var actual := PackedVector2Array()
		for v in t:
			var fuera := rangos.any(func(r): return v.x > float(r[0]) and v.x < float(r[1]))
			if fuera:
				if actual.size() > 1:
					res.append(actual)
				actual = PackedVector2Array()
			else:
				actual.append(v)
		if actual.size() > 1:
			res.append(actual)
	return res


## Altura del suelo en x (busca hacia abajo con un rayo). NAN si no hay suelo.
func altura_en(x: float, desde := -500.0) -> float:
	var hit := _suelo_en(x, desde)
	return hit.position.y if hit else NAN


## Dónde se apoya un personaje, con las patas metidas en el suelo (Animado.apoyo).
func apoyo(a: Animado, x: float, desde := -500.0) -> float:
	return a.apoyo(altura_en.bind(desde), x)


## ¿El suelo en x es una cuesta "empinado"? (se baja corriendo: no es un pozo)
func es_cuesta(x: float, desde: float) -> bool:
	var hit := _suelo_en(x, desde)
	return not hit.is_empty() and (hit.collider as Node).is_in_group("empinado")


func _suelo_en(x: float, desde: float) -> Dictionary:
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, desde), Vector2(x, maxf(6000.0, desde + 2500.0)))
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	while hit and hit.collider != cuerpo and not (hit.collider as Node).is_in_group("empinado"):   # solo el suelo (las cuestas también), no el niño ni animales
		q.exclude = q.exclude + [hit.rid]
		hit = get_world_2d().direct_space_state.intersect_ray(q)
	return hit
