class_name Ramerio
extends Node2D
## Un enredo de ramas y troncos secos que cierra el paso (se ven las ramas, no un montículo).
## Nadie lo pasa hasta que lo rompen: cada rama se parte, los pedazos saltan, caen con su peso y
## quedan tirados en el suelo para siempre, junto con las matas aplastadas.

const SECO := "res://vegetacion/frente/arbol_seco.png"
const TRONCO := "res://objetos/tronco_chico.png"
const RECORTE := {SECO: Rect2(125, 112, 310, 1028), TRONCO: Rect2(6, 6, 375, 212)}   # la rama dentro de su imagen
const GRAVEDAD := 1500.0
## [imagen, x, y del medio, largo, grados, espejo]: apoyadas unas en otras, cruzadas a distinto alto
const RAMAS := [
	[TRONCO, -70.0, -26.0, 190.0, 6.0, false], [TRONCO, 85.0, -30.0, 170.0, -10.0, true],
	[SECO, -95.0, -105.0, 330.0, 38.0, false], [SECO, 95.0, -110.0, 340.0, -36.0, true],
	[SECO, -20.0, -125.0, 360.0, 12.0, true], [SECO, 40.0, -120.0, 330.0, -17.0, false],
	[SECO, -30.0, -70.0, 370.0, 74.0, false], [SECO, 30.0, -115.0, 340.0, -68.0, true],
	[SECO, -120.0, -80.0, 250.0, -22.0, true], [SECO, 130.0, -80.0, 260.0, 24.0, false],
	[SECO, 0.0, -170.0, 270.0, 58.0, true], [SECO, -60.0, -160.0, 230.0, -48.0, false],
]
const MATAS := [["res://vegetacion/frente/matorral.png", -110.0, 95.0], ["res://vegetacion/frente/arbusto.png", 5.0, 85.0], ["res://vegetacion/frente/matorral.png", 120.0, 100.0]]

var _terreno: Terreno
var _cuerpo: StaticBody2D
var _matas: Array[Sprite2D] = []
var _ramas: Array[Sprite2D] = []
var _pedazos: Array[Dictionary] = []


func armar(x: float, y: float, terreno: Terreno) -> void:
	_terreno = terreno
	var piso := terreno.altura_en(x, y - 200.0)
	position = Vector2(x, y if is_nan(piso) else piso)
	for r in RAMAS:
		_ramas.append(_rama(String(r[0]), RECORTE[r[0]], Vector2(r[1], r[2]), float(r[3]), deg_to_rad(float(r[4])), bool(r[5])))
	for m in MATAS:
		var s := Silueta.crear(String(m[0]), float(m[2]), Color.BLACK, 0.0, 4.0, float(m[1]))
		s.offset = Vector2(-s.texture.get_width() * 0.5, -s.texture.get_height() * 0.88)
		s.position = Vector2(float(m[1]), 8.0)
		add_child(s)
		_matas.append(s)
	_cuerpo = StaticBody2D.new()
	_cuerpo.collision_layer = Nino.CAPA_SUELO
	var forma := RectangleShape2D.new()
	forma.size = Vector2(230.0, 640.0)   # alto hasta arriba: nunca es un borde del que agarrarse
	var col := CollisionShape2D.new()
	col.shape = forma
	col.position.y = -320.0
	_cuerpo.add_child(col)
	add_child(_cuerpo)
	set_physics_process(false)


## Una rama (o un pedazo: solo esa parte de la imagen), centrada en su medio.
func _rama(imagen: String, parte: Rect2, donde: Vector2, largo: float, giro: float, espejo: bool) -> Sprite2D:
	var s := Silueta.crear(imagen, 1.0)
	s.region_enabled = true
	s.region_rect = parte
	s.offset = -parte.size * 0.5
	s.scale = Vector2.ONE * largo / maxf(parte.size.x, parte.size.y)
	s.position = donde
	s.rotation = giro
	s.flip_h = espejo
	add_child(s)
	return s


## Los animales lo atraviesan corriendo hacia la derecha.
func romper() -> void:
	_cuerpo.queue_free()
	for i in _ramas.size():
		_partir(_ramas[i], String(RAMAS[i][0]), float(RAMAS[i][3]))
	_ramas.clear()
	for m in _matas:                     # aplastadas, no desaparecen
		var tw := create_tween()
		tw.tween_property(m, "scale:y", m.scale.y * 0.42, 0.25).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(m, "skew", 0.35, 0.25)
	set_physics_process(true)


func _partir(rama: Sprite2D, imagen: String, largo: float) -> void:
	var todo: Rect2 = RECORTE[imagen]
	var a_lo_alto := todo.size.y > todo.size.x
	var cortes: Array = [0.0, randf_range(0.42, 0.6), 1.0] if largo < 280.0 or not a_lo_alto else [0.0, randf_range(0.28, 0.38), randf_range(0.62, 0.72), 1.0]
	for i in cortes.size() - 1:
		var f0: float = cortes[i]
		var f1: float = cortes[i + 1]
		var parte := Rect2(todo.position + (Vector2(0, todo.size.y * f0) if a_lo_alto else Vector2(todo.size.x * f0, 0)),
			Vector2(todo.size.x, todo.size.y * (f1 - f0)) if a_lo_alto else Vector2(todo.size.x * (f1 - f0), todo.size.y))
		var corre := ((f0 + f1) * 0.5 - 0.5) * largo
		var eje := (Vector2(0, corre) if a_lo_alto else Vector2(corre * (-1.0 if rama.flip_h else 1.0), 0)).rotated(rama.rotation)
		var p := _rama(imagen, parte, rama.position + eje, largo * (f1 - f0), rama.rotation, rama.flip_h)
		p.scale = rama.scale
		var acostado := PI / 2.0 if a_lo_alto else 0.0
		var inclina: float = randf_range(0.08, 0.5) * [-1.0, 1.0].pick_random() if a_lo_alto else randf_range(-0.15, 0.15)
		_pedazos.append({
			"nodo": p,
			"vel": Vector2(randf_range(60.0, 430.0), randf_range(-560.0, -160.0)),
			"giro": randf_range(-9.0, 9.0),
			"acostado": acostado + inclina,
			"medio": 5.0 + absf(sin(inclina)) * largo * (f1 - f0) * 0.38 if a_lo_alto else 16.0,   # una punta clavada en la tierra
			"rebota": 1,
		})
	rama.queue_free()


func _physics_process(delta: float) -> void:
	for d in _pedazos.duplicate():
		var p: Sprite2D = d["nodo"]
		d["vel"].y += GRAVEDAD * delta
		p.position += d["vel"] * delta
		p.rotation += d["giro"] * delta
		var piso := _terreno.altura_en(global_position.x + p.position.x, global_position.y - 260.0)
		if is_nan(piso):
			continue
		piso -= global_position.y + float(d["medio"])
		if p.position.y < piso or d["vel"].y < 0.0:
			continue
		p.position.y = piso
		if d["rebota"] > 0:
			d["rebota"] -= 1
			d["vel"] = Vector2(d["vel"].x * 0.45, d["vel"].y * -0.25)
			continue
		_pedazos.erase(d)                # quedó: se acuesta en el suelo y ahí se queda
		var giro: float = d["acostado"] + roundf((p.rotation - d["acostado"]) / PI) * PI
		create_tween().tween_property(p, "rotation", giro, 0.18).set_ease(Tween.EASE_OUT)
	if _pedazos.is_empty():
		set_physics_process(false)
