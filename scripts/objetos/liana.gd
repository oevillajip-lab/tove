class_name Liana
extends Node2D
## Una liana que cuelga de lo alto. Sola se mece apenas con el viento; con el niño
## colgado es un péndulo (NinoLiana la maneja). Se dibuja como una cuerda vegetal
## negra que se afina hacia abajo, con algunas hojitas.

const GRAVEDAD := 2160.0

var largo := 300.0
var angulo := 0.0               # 0 = colgando derecho; positivo = la punta hacia la izquierda
var vel_ang := 0.0
var ocupada := false
var _cuerda: Line2D
var _t := 0.0


## cfg: {x, y (de dónde cuelga), largo}
func armar(cfg: Dictionary) -> void:
	position = Vector2(float(cfg["x"]), float(cfg["y"]))
	largo = float(cfg.get("largo", 300))
	z_index = 3
	add_to_group("lianas")
	_cuerda = Line2D.new()
	_cuerda.default_color = Color.BLACK
	_cuerda.width = 11.0
	var ancho := Curve.new()
	ancho.add_point(Vector2(0, 1.0))
	ancho.add_point(Vector2(1, 0.45))
	_cuerda.width_curve = ancho
	_cuerda.joint_mode = Line2D.LINE_JOINT_ROUND
	_cuerda.end_cap_mode = Line2D.LINE_CAP_ROUND
	add_child(_cuerda)
	_dibujar()


## Dónde queda un punto de la liana a cierta distancia del amarre.
func punto(dist: float) -> Vector2:
	return global_position + Vector2(-sin(angulo), cos(angulo)) * dist


func _process(delta: float) -> void:
	_t += delta
	if not ocupada:   # suelta: vuelve a colgar derecha y se mece con el viento
		var viento := (0.02 + Viento.ahora * 0.06) * sin(_t * 1.3)
		vel_ang += (-GRAVEDAD / largo * sin(angulo - viento)) * delta
		vel_ang *= 1.0 - 1.2 * delta
		angulo += vel_ang * delta
	_dibujar()


func _dibujar() -> void:
	var puntos := PackedVector2Array()
	for i in 13:   # toda entera, del amarre a la punta, con una curva apenas
		var f := float(i) / 12.0
		var p := Vector2(-sin(angulo), cos(angulo)) * largo * f
		# una cuerda pesada: la parte del medio se queda atrás del movimiento
		p += Vector2(cos(angulo), sin(angulo)) * sin(f * PI) * (6.0 * sin(_t * 0.8) + clampf(vel_ang, -0.6, 0.6) * largo * 0.05)
		puntos.append(p)
	_cuerda.points = puntos
