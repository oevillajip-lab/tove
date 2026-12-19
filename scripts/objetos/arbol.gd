class_name Arbol
extends Node2D
## Árbol para trepar: su dibujo (la copa se mece, el tronco no) y sus ramas como
## plataformas de un solo sentido, sacadas de vegetacion/arboles/<pieza>.json.
## cfg: {pieza, x, alto, espejo, y (base; si falta, el suelo), hundir}

const SHADER := preload("res://shaders/silueta.gdshader")

var _materiales: Array[ShaderMaterial] = []
var _sacudida := 0.0


func armar(cfg: Dictionary, base_y: float, copa: Dictionary = {}) -> void:
	var ruta := "res://vegetacion/arboles/%s" % cfg.get("pieza", "trepar_1")
	var tex: Texture2D = Carga.textura(ruta + ".png")
	var k := float(cfg.get("alto", 500)) / tex.get_height()
	var espejo := bool(cfg.get("espejo", false))
	# la imagen tiene margen abajo y las raíces se abren: se hunde un poco para que no flote
	position = Vector2(float(cfg["x"]), base_y + float(cfg.get("hundir", float(cfg.get("alto", 500)) * 0.07)))
	add_to_group("arboles")
	z_index = 2   # detrás de las plantas del camino: queda medio escondido entre arbustos
	rotation = float(cfg.get("rotacion", 0.0))   # inclinado, como quedó en el editor
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.flip_h = espejo
	s.scale = Vector2.ONE * k
	s.offset = Vector2(-tex.get_width() / 2.0, -tex.get_height())
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("arbol", true)
	m.set_shader_parameter("viento", 7.0 / k)
	m.set_shader_parameter("copa", 0.42)          # solo se mueve la copa
	m.set_shader_parameter("fase", float(cfg["x"]) * 0.01)
	s.material = m
	add_child(s)
	_materiales.append(m)
	_materiales.append_array(CopaTrepable.montar(self, copa, tex.get_size(), k, espejo))
	if cfg.get("ramas", true):   # un árbol solo de fondo (el de la liana) no tiene ramas para pararse
		_ramas(Carga.json(ruta + ".json").get("ramas", []), tex.get_size(), k, espejo)


func _ramas(ramas: Array, tam: Vector2, k: float, espejo: bool) -> void:
	var cuerpo := StaticBody2D.new()
	cuerpo.collision_layer = Nino.CAPA_RAMAS
	cuerpo.collision_mask = 0
	cuerpo.add_to_group("ramas")
	add_child(cuerpo)
	for r in ramas:
		for i in r.size() - 1:
			var seg := SegmentShape2D.new()
			seg.a = _punto(r[i], tam, k, espejo)
			seg.b = _punto(r[i + 1], tam, k, espejo)
			if seg.a.x > seg.b.x:
				var t := seg.a
				seg.a = seg.b
				seg.b = t
			var c := CollisionShape2D.new()
			c.shape = seg
			c.one_way_collision = true             # se atraviesa desde abajo, se pisa desde arriba
			cuerpo.add_child(c)


func _punto(p: Array, tam: Vector2, k: float, espejo: bool) -> Vector2:
	var x := float(p[0]) - tam.x / 2.0
	return Vector2(-x if espejo else x, float(p[1]) - tam.y) * k


## Alguien se colgó o cayó en una rama: la copa se sacude, se calma sola y caen unas hojas.
func sacudir(punto: Vector2, fuerza := 1.0) -> void:
	_sacudida = maxf(_sacudida, fuerza)
	Ambiente.tocar(self, "rama_cruje", -12.0)
	var ef := get_tree().get_first_node_in_group("efectos")
	if ef:
		ef.hojitas(punto + Vector2(0, -30), int(3 + fuerza * 3), 0.5, 0.0)


func _process(delta: float) -> void:
	if _sacudida > 0.0:
		_sacudida = maxf(0.0, _sacudida - delta * 0.9)
		for mat in _materiales:
			mat.set_shader_parameter("sacudida", _sacudida * _sacudida)
