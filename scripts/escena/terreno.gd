class_name Terreno
extends Node2D
## El suelo de una escena: colisiones y relleno negro desde un SVG,
## con paredes irregulares, más el borde de pasto que sigue el terreno y se mece.

const PENDIENTE_MAX := 1.2   # más empinado que esto no lleva pasto (paredes)
const RUGOSIDAD := 14.0      # cuánto se deforman las paredes (px)
const PASO_RUGOSO := 16.0

var cuerpo: StaticBody2D


func armar(ruta_svg: String, pasto: Dictionary, largo: float) -> void:
	_profundidad(largo)
	cuerpo = StaticBody2D.new()
	add_child(cuerpo)
	for p in Svg.poligonos(ruta_svg):
		var col := CollisionPolygon2D.new()
		col.polygon = p["puntos"]
		cuerpo.add_child(col)
		var relleno := Polygon2D.new()
		relleno.polygon = _rugoso(p["puntos"])
		relleno.color = Color.BLACK
		relleno.z_index = 4
		add_child(relleno)
		if p["pasto"] and not pasto.is_empty():
			for tramo in _tramos_de_arriba(p["puntos"]):
				var l := Pasto.linea(tramo, pasto)
				if l:
					l.z_index = 7
					add_child(l)


## Oscuridad que sube desde abajo: los pozos se ven profundos, no huecos.
func _profundidad(largo: float) -> void:
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0, 0, 0, 1))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	var r := TextureRect.new()
	r.texture = tex
	r.position = Vector2(-200, 990)
	r.size = Vector2(largo + 400, 150)
	r.z_index = 3
	add_child(r)
	var fondo := ColorRect.new()
	fondo.color = Color.BLACK
	fondo.position = Vector2(-200, 1138)
	fondo.size = Vector2(largo + 400, 800)
	fondo.z_index = 3
	add_child(fondo)


## Borde superior del polígono, partido donde hay paredes.
func _tramos_de_arriba(puntos: PackedVector2Array) -> Array[PackedVector2Array]:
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
			if absf(d.x) < 1.0 or absf(d.y / d.x) > PENDIENTE_MAX:
				if actual.size() > 1:
					res.append(actual)
				actual = PackedVector2Array()
		actual.append(v)
	if actual.size() > 1:
		res.append(actual)
	return res


## Paredes y bordes de abismo irregulares: solo el dibujo, la colisión sigue recta.
## Cerca del borde de arriba la irregularidad se achica para que el niño no flote.
func _rugoso(puntos: PackedVector2Array) -> PackedVector2Array:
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
		rng.seed = int(a.x * 13.0 + a.y * 7.0)
		var desvio := 0.0
		var n := int(d.length() / PASO_RUGOSO)
		for k in range(1, n):
			var p := a.lerp(b, float(k) / n)
			var fuerza := RUGOSIDAD * clampf((p.y - arriba) / 70.0, 0.15, 1.0)
			desvio = clampf(desvio * 0.5 + rng.randf_range(-1.0, 0.6) * fuerza, -fuerza * 1.5, fuerza * 0.6)
			res.append(p + Vector2(afuera * desvio, 0))
	return res


## Altura del suelo en x (busca hacia abajo con un rayo). NAN si no hay suelo.
func altura_en(x: float, desde := -500.0) -> float:
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, desde), Vector2(x, 3000))
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	while hit and hit.collider != cuerpo:   # solo el suelo, no el niño ni animales
		q.exclude = q.exclude + [hit.rid]
		hit = get_world_2d().direct_space_state.intersect_ray(q)
	return hit.position.y if hit else NAN
