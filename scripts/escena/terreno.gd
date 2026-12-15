class_name Terreno
extends Node2D
## El suelo de una escena: colisiones y relleno negro desde un SVG,
## más el borde de pasto que sigue la forma del terreno y se mece.

const SHADER_PASTO := preload("res://shaders/pasto_viento.gdshader")
const PENDIENTE_MAX := 1.2   # más empinado que esto no lleva pasto (paredes)
const PASO_PASTO := 24.0     # cada cuánto un vértice del pasto (para que se mezca suave)


func armar(ruta_svg: String, pasto: Dictionary, largo: float) -> void:
	_profundidad(largo)
	var cuerpo := StaticBody2D.new()
	add_child(cuerpo)
	for p in Svg.poligonos(ruta_svg):
		var col := CollisionPolygon2D.new()
		col.polygon = p["puntos"]
		cuerpo.add_child(col)
		var relleno := Polygon2D.new()
		relleno.polygon = p["puntos"]
		relleno.color = Color.BLACK
		relleno.z_index = 4
		add_child(relleno)
		if p["pasto"] and not pasto.is_empty():
			for tramo in _tramos_de_arriba(p["puntos"]):
				_borde_pasto(tramo, pasto)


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


func _borde_pasto(tramo: PackedVector2Array, cfg: Dictionary) -> void:
	var tex: Texture2D = Carga.textura(cfg["archivo"])
	if tex == null:
		return
	var info := Carga.json(String(cfg["archivo"]).get_basename() + ".json")
	var base_uv := float(info.get("base", tex.get_height() * 0.74)) / tex.get_height()
	var alto := float(cfg.get("alto", 100))
	var linea := Line2D.new()
	linea.texture = tex
	linea.texture_mode = Line2D.LINE_TEXTURE_TILE
	linea.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	linea.width = alto
	linea.z_index = 7
	var subir := Vector2(0, -(base_uv - 0.5) * alto)
	for i in tramo.size() - 1:
		var a := tramo[i]
		var b := tramo[i + 1]
		var n := maxi(1, int(a.distance_to(b) / PASO_PASTO))
		for k in n:
			linea.add_point(a.lerp(b, float(k) / n) + subir)
	linea.add_point(tramo[tramo.size() - 1] + subir)
	var m := ShaderMaterial.new()
	m.shader = SHADER_PASTO
	m.set_shader_parameter("base_uv", base_uv)
	linea.material = m
	add_child(linea)


## Altura del suelo en x (busca hacia abajo con un rayo). NAN si no hay suelo.
func altura_en(x: float, desde := -500.0) -> float:
	var q := PhysicsRayQueryParameters2D.create(Vector2(x, desde), Vector2(x, 3000))
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	return hit.position.y if hit else NAN
