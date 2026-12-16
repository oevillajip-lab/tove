@tool
class_name PiezaPlanta
extends Sprite2D
## Una planta, arbusto, roca o tronco del camino. Arrastrala para moverla: el punto
## del nodo es su base (bajalo para que quede metida en la tierra).
## "alto" la agranda; "ancho" (si no es 0) la estira a lo largo.

@export var alto := 80.0:
	set(v):
		alto = v
		_ajustar()
@export var ancho := 0.0:
	set(v):
		ancho = v
		_ajustar()
@export var viento := -1.0   ## cuánto se mece (-1: las plantas sí, lo demás no)


func _ready() -> void:
	centered = false
	_ajustar()
	if not Engine.is_editor_hint():
		visible = false


func _ajustar() -> void:
	if texture == null:
		return
	var k := alto / texture.get_height()
	scale = Vector2(ancho / texture.get_width() if ancho > 0.0 else k, k)
	offset = Vector2(-texture.get_width() / 2.0, -texture.get_height())


func datos() -> Dictionary:
	var d := {"pieza": texture.resource_path, "x": position.x, "y": position.y,
		"alto": alto, "hundir": 0.0, "z": z_index}
	if ancho > 0.0:
		d["ancho"] = ancho
	if viento >= 0.0:
		d["viento"] = viento
	return d
