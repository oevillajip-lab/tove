class_name ArbolAlto
extends Node2D
## Un árbol gigante para trepar, del alto que haga falta: tronco negro y ramas a los dos
## lados cada "paso" px (lo que el niño alcanza: salto + manos). Cada rama es una
## plataforma de un solo sentido (grupo "ramas"), con hojas en la punta que se mecen.
## Se arma igual en el juego y en el editor (PiezaArbolAlto), así se ve lo que se juega.
## cfg: {x, y (base), alto, paso (150), primera (a qué altura la primera rama),
##       largo (de cada rama), lado (1 derecha / -1 izquierda: la primera), sin: [índices sin rama]}

const TRONCO := "res://vegetacion/frente/tronco_2.png"
const HOJAS := ["res://vegetacion/monte/planta_03.png", "res://vegetacion/monte/planta_07.png", "res://vegetacion/monte/planta_11.png"]
const SHADER := preload("res://shaders/silueta.gdshader")

var ramas: Array[PackedVector2Array] = []   # cada rama: de la base a la punta (coordenadas locales)


func armar(cfg: Dictionary, con_fisica := true) -> void:
	position = Vector2(float(cfg["x"]), float(cfg["y"]))
	z_index = 2
	var alto := float(cfg.get("alto", 1500))
	var paso := float(cfg.get("paso", 150))
	var largo := float(cfg.get("largo", 200))
	var lado := float(cfg.get("lado", 1))
	var faltan: Array = cfg.get("sin", [])
	_tronco(alto)
	var y := -float(cfg.get("primera", paso))
	var i := 0
	while -y < alto - 40.0:
		if not (i in faltan):
			var r := _rama(y, lado, largo * (1.0 + 0.15 * sin(i * 2.3)))
			ramas.append(r)
		lado = -lado
		y -= paso
		i += 1
	_copa(alto)
	if con_fisica:
		_fisica()


func _tronco(alto: float) -> void:
	var s := Silueta.crear(TRONCO, alto * 1.04)
	s.scale.x = s.scale.y * 0.55                     # tronco esbelto
	s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height())
	s.position.y = alto * 0.04                       # las raíces, metidas en la tierra
	(s.material as ShaderMaterial).set_shader_parameter("arbol", true)
	(s.material as ShaderMaterial).set_shader_parameter("viento", 0.0)
	add_child(s)


## Una rama que sale del tronco, sube apenas y se afina; hojas en la punta.
func _rama(y: float, lado: float, largo: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 7:
		var f := k / 6.0
		pts.append(Vector2(lado * (18.0 + largo * f), y - 22.0 * f + 10.0 * f * f))
	var forma := PackedVector2Array()
	for k in pts.size():                             # contorno: grosor de 18 a 5 px
		forma.append(pts[k] + Vector2(0, -lerpf(9.0, 2.5, k / 6.0)))
	for k in range(pts.size() - 1, -1, -1):
		forma.append(pts[k] + Vector2(0, lerpf(9.0, 2.5, k / 6.0)))
	var p := Polygon2D.new()
	p.polygon = forma
	p.color = Color.BLACK
	add_child(p)
	var h := Silueta.crear(HOJAS[int(absf(y)) % HOJAS.size()], 95.0, Color.BLACK, 0.0, 9.0, y)
	h.offset = Vector2(-h.texture.get_width() / 2.0, -h.texture.get_height() * 0.8)
	h.position = pts[pts.size() - 1] + Vector2(lado * 10.0, 8.0)
	h.flip_h = lado < 0.0
	add_child(h)
	return pts


func _copa(alto: float) -> void:
	for k in 3:
		var h := Silueta.crear(HOJAS[k], 260.0, Color.BLACK, 0.0, 10.0, k * 3.0)
		h.offset = Vector2(-h.texture.get_width() / 2.0, -h.texture.get_height() * 0.75)
		h.position = Vector2((k - 1) * 120.0, -alto + 40.0 - (40.0 if k == 1 else 0.0))
		add_child(h)


func _fisica() -> void:
	var cuerpo := StaticBody2D.new()
	cuerpo.collision_layer = Nino.CAPA_RAMAS
	cuerpo.collision_mask = 0
	cuerpo.add_to_group("ramas")
	add_child(cuerpo)
	for r in ramas:
		for k in r.size() - 1:
			var seg := SegmentShape2D.new()
			seg.a = r[k] + Vector2(0, -8)
			seg.b = r[k + 1] + Vector2(0, -8)
			if seg.a.x > seg.b.x:
				var t := seg.a
				seg.a = seg.b
				seg.b = t
			var c := CollisionShape2D.new()
			c.shape = seg
			c.one_way_collision = true                # se atraviesa de abajo, se pisa de arriba
			cuerpo.add_child(c)
