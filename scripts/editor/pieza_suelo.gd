@tool
class_name PiezaSuelo
extends Polygon2D
## Un pedazo de suelo del mundo: se edita en el editor moviendo sus puntos
## (seleccionalo y arrastrá los puntos; clic en una línea agrega uno).
## El juego arma la colisión, el borde rugoso y el pasto con esta misma forma.

@export var pasto := true       ## lleva pasto arriba
@export var dibujo := true:     ## se ve (si no, es solo colisión invisible)
	set(v):
		dibujo = v
		_pintar()
@export var resbala := false:   ## tronco liso: si corrés encima, resbalás
	set(v):
		resbala = v
		_pintar()
@export var empinado := false:  ## cuesta: en sigilo se sube lento; corriendo o saltando, resbalás hasta abajo
	set(v):
		empinado = v
		_pintar()
@export var desliza := false    ## con "empinado": el que llega de arriba resbala siempre hasta abajo
@export var escalable := false: ## pared que se escala: saltando contra ella se agarra, sube y baja
	set(v):
		escalable = v
		_pintar()


func _ready() -> void:
	_pintar()
	if not Engine.is_editor_hint():
		visible = false   # en el juego lo dibuja el Terreno (con bordes rugosos)


func _pintar() -> void:
	# medio transparente: encima se ve el suelo como en el juego (bordes y pasto)
	color = Color(0, 0, 0, 0.35) if dibujo else Color(0.2, 0.6, 1.0, 0.35)
	if resbala:
		color = Color(0.45, 0.25, 0.1, 0.8 if dibujo else 0.35)
	elif empinado:
		color = Color(0.55, 0.1, 0.45, 0.45)
	elif escalable:
		color = Color(0.1, 0.5, 0.2, 0.5)


func datos() -> Dictionary:
	var pts := PackedVector2Array()
	for p in polygon:
		pts.append(transform * p)
	return {"puntos": pts, "pasto": pasto, "dibujo": dibujo, "resbala": resbala, "empinado": empinado, "desliza": desliza, "escalable": escalable}
