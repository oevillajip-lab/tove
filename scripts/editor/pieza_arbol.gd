@tool
class_name PiezaArbol
extends Sprite2D
## Un árbol para trepar. Arrastralo para moverlo: el punto del nodo es la base
## del tronco (bajalo para hundirlo en la tierra). "alto" lo agranda.
## Las ramas para pararse salen de su .json, igual que siempre.

@export var alto := 500.0:
	set(v):
		alto = v
		_ajustar()
@export var espejo := false:
	set(v):
		espejo = v
		flip_h = v
@export var ramas := true   ## si no, es solo de fondo (no se pisa)


func _ready() -> void:
	centered = false
	if texture and scale != Vector2.ONE:   # agrandado con las manijas: ese tamaño manda
		alto = texture.get_height() * absf(scale.y)
	_ajustar()
	if not Engine.is_editor_hint():
		visible = false


func _ajustar() -> void:
	if texture == null:
		return
	scale = Vector2.ONE * alto / texture.get_height()
	offset = Vector2(-texture.get_width() / 2.0, -texture.get_height())


func datos() -> Dictionary:
	return {"pieza": texture.resource_path.get_file().get_basename(), "x": position.x,
		"y": position.y, "alto": texture.get_height() * absf(scale.y), "espejo": espejo or scale.x < 0.0,
		"hundir": 0.0, "ramas": ramas, "rotacion": rotation}
