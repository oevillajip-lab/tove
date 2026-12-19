class_name ArbolAlto
extends Node2D
## Un árbol gigante para trepar, del alto que haga falta: tronco negro y ramas que se trepan
## (lo que el niño alcanza: salto + manos, nunca más de 150 entre una y otra). Nada de
## escalera: cada rama tiene su largo, su curva y su inclinación (al azar, siempre igual para
## el mismo árbol), con ramitas y hojas pegadas a lo largo. Cada rama es una plataforma de un
## solo sentido (grupo "ramas"). Se arma igual en el juego y en el editor (PiezaArbolAlto).
## cfg: {x, y (base), alto, paso (150), primera (a qué altura la primera rama),
##       largo (de cada rama), lado (1 derecha / -1 izquierda: la primera), sin: [índices sin rama],
##       alturas: [h, ...] (opcional: las alturas exactas de cada rama, en vez de primera + paso)}

const TRONCO := "res://vegetacion/frente/tronco_2.png"
const HOJAS := ["res://vegetacion/monte/planta_03.png", "res://vegetacion/monte/planta_07.png", "res://vegetacion/monte/planta_11.png"]
const SHADER := preload("res://shaders/silueta.gdshader")

var ramas: Array[PackedVector2Array] = []   # cada rama: de la base a la punta (coordenadas locales)
var _rng := RandomNumberGenerator.new()


func armar(cfg: Dictionary, con_fisica := true) -> void:
	position = Vector2(float(cfg["x"]), float(cfg["y"]))
	z_index = 2
	var alto := float(cfg.get("alto", 1500))
	var paso := float(cfg.get("paso", 150))
	var largo := float(cfg.get("largo", 200))
	var lado := float(cfg.get("lado", 1))
	var faltan: Array = cfg.get("sin", [])
	_rng.seed = int(cfg.get("semilla", position.x * 3.0 + position.y))
	_tronco(alto)
	var alturas: Array = cfg.get("alturas", [])
	if alturas.is_empty():
		var h := float(cfg.get("primera", paso))
		while h < alto - 40.0:
			alturas.append(h)
			h += paso * _rng.randf_range(0.82, 1.0)   # nunca iguales, nunca más de "paso"
	for i in alturas.size():
		if not (i in faltan):
			ramas.append(_rama(-float(alturas[i]), lado, largo * _rng.randf_range(0.75, 1.25)))
		lado = -lado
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


## Una rama que sale del tronco: sube, se curva y se afina, con su inclinación propia; una o
## dos ramitas que salen hacia arriba y hojas pegadas a lo largo de la mitad de afuera.
func _rama(y: float, lado: float, largo: float) -> PackedVector2Array:
	var sube := _rng.randf_range(10.0, 40.0)        # cuánto sube hasta la punta
	var comba := _rng.randf_range(-12.0, 14.0)      # panza hacia abajo o arriba
	var pts := PackedVector2Array()
	var quiebre := _rng.randf_range(0.3, 0.6)       # donde la rama cambia de rumbo (un codo)
	var desvio := _rng.randf_range(-22.0, 22.0)
	for k in 11:
		var f := k / 10.0
		var codo := desvio * clampf((f - quiebre) / (1.0 - quiebre), 0.0, 1.0)
		pts.append(Vector2(lado * (16.0 + largo * f), y - sube * f + comba * sin(f * PI) - codo
			+ (_rng.randf_range(-4.0, 4.0) if k > 0 and k < 10 else 0.0)))
	add_child(_palo(pts, 12.0, 2.5))
	if _rng.randf() < 0.75:                         # una liana fina que cuelga de la rama
		var lia := Liana.new()
		add_child(lia)
		var de := pts[_rng.randi_range(5, 8)]
		lia.armar({"x": de.x, "y": de.y, "largo": _rng.randf_range(140.0, 300.0),
			"grosor": 0.35, "agarrable": false})
	for n in _rng.randi_range(1, 2):                  # ramitas
		var desde := pts[_rng.randi_range(3, 6)]
		var ramita := PackedVector2Array()
		var ang := _rng.randf_range(0.5, 1.1)
		var l := _rng.randf_range(45.0, 85.0)
		for k in 5:
			var g := k / 4.0
			ramita.append(desde + Vector2(lado * cos(ang) * l * g, -sin(ang) * l * g - 6.0 * g * g))
		add_child(_palo(ramita, 4.5, 1.5))
		_hoja(ramita[ramita.size() - 1], lado, 55.0)
	for k in [5, 7, 8]:                              # hojas pegadas a la rama, de la mitad a la punta
		_hoja(pts[k], lado, _rng.randf_range(60.0, 90.0))
	return pts


## Un palo que se afina (contorno de grueso a fino a lo largo de los puntos).
func _palo(pts: PackedVector2Array, base: float, punta: float) -> Polygon2D:
	var n := pts.size() - 1
	var forma := PackedVector2Array()
	for k in pts.size():
		forma.append(pts[k] + Vector2(0, -lerpf(base, punta, float(k) / n)))
	for k in range(n, -1, -1):
		forma.append(pts[k] + Vector2(0, lerpf(base, punta, float(k) / n)))
	var p := Polygon2D.new()
	p.polygon = forma
	p.color = Color.BLACK
	return p


func _hoja(donde: Vector2, lado: float, alto: float) -> void:
	var h := Silueta.crear(HOJAS[_rng.randi() % HOJAS.size()], alto, Color.BLACK, 0.0, 7.0, donde.y)
	h.offset = Vector2(-h.texture.get_width() / 2.0, -h.texture.get_height() * 0.62)   # el manojo envuelve la rama
	h.position = donde
	h.flip_h = lado < 0.0
	add_child(h)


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
