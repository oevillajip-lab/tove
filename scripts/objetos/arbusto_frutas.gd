class_name ArbustoFrutas
extends Node2D
## Un ñangapiry con frutas que se ven colgando. Tocando cerca, el niño junta un puñado de
## frutas (un objeto "frutas" en la mano); tocando otra vez las deja en el suelo. Nunca se acaba.
## cfg (en "objetos" del escena.json): {tipo: "frutal", x, y (opcional: varios pisos), alto}

const DIBUJO := "res://objetos/arbusto_frutas.png"
const FRUTAS := ["res://objetos/frutas/fruta_1.png", "res://objetos/frutas/fruta_2.png", "res://objetos/frutas/fruta_3.png"]


func armar(cfg: Dictionary, terreno: Terreno) -> void:
	add_to_group("frutales")
	var x := float(cfg.get("x", 0))
	var alto := float(cfg.get("alto", 150.0))
	_alto = alto
	position = Vector2(x, terreno.altura_en(x, float(cfg.get("y", -200.0)) - 300.0) + alto * 0.08)
	z_index = 6
	var s := Silueta.crear(DIBUJO, alto, Color.BLACK, 0.0, 3.0)
	s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height())
	add_child(s)
	# frutas colgando por fuera de la copa, para que se vean
	for k in [[-0.38, 0.55], [-0.2, 0.78], [0.05, 0.86], [0.24, 0.7], [0.4, 0.5], [-0.05, 0.6]]:
		var f := Silueta.crear(FRUTAS[randi() % FRUTAS.size()], 24.0, Color.BLACK, 0.0, 3.0)
		f.offset = Vector2(-f.texture.get_width() / 2.0, 0.0)
		f.position = Vector2(float(k[0]) * alto * 1.1, -float(k[1]) * alto)
		add_child(f)


## Cada tanto se suelta una fruta: cae balanceándose, rebota y queda un rato en el suelo
## pelado de abajo. Es el indicio de que ahí hay algo para juntar.
var _cae := 1.5
var _alto := 150.0


func _process(delta: float) -> void:
	_cae -= delta
	if _cae > 0.0:
		return
	_cae = randf_range(3.0, 5.5)
	var f := Silueta.crear(FRUTAS[randi() % FRUTAS.size()], 30.0)
	f.offset = Vector2(-f.texture.get_width() / 2.0, -f.texture.get_height())
	var dx := randf_range(-0.4, 0.4) * _alto
	f.position = Vector2(dx, -_alto * randf_range(0.55, 0.85))
	f.z_index = 3                            # delante del arbusto y del pasto: se ve caer
	add_child(f)
	var lado := randf_range(70.0, 150.0) * (1.0 if dx >= 0.0 else -1.0)
	var piso := -_alto * 0.08 + 2.0          # el arbusto está hundido: el suelo queda más arriba
	var tw := create_tween()
	tw.tween_property(f, "position", Vector2(dx + lado * 0.8, piso), 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(f, "rotation", lado * 0.02, 0.55)
	tw.tween_property(f, "position", Vector2(dx + lado, piso - 12.0), 0.15).set_ease(Tween.EASE_OUT)
	tw.tween_property(f, "position", Vector2(dx + lado * 1.1, piso), 0.15).set_ease(Tween.EASE_IN)
	tw.tween_interval(4.0)
	tw.tween_property(f, "modulate:a", 0.0, 1.0)
	tw.tween_callback(f.queue_free)
