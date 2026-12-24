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


var _listo := false   # antes de _ready, poner "alto" no toca la escala: si no, pisaba el tamaño dado con las manijas


func _ready() -> void:
	_preparar()
	if not Engine.is_editor_hint():
		visible = false


## Lo mismo que ve el editor al abrir la escena (también lo usa el juego, que lee la escena sin abrirla).
func _preparar() -> void:
	centered = false
	_listo = true
	if texture and scale != Vector2.ONE:   # agrandado con las manijas: ese tamaño manda
		alto = texture.get_height() * absf(scale.y)
	_ajustar()


func _ajustar() -> void:
	if texture == null or not _listo:   # al cargar la escena, la escala guardada manda (ver _ready)
		return
	scale = Vector2.ONE * alto / texture.get_height()
	offset = Vector2(-texture.get_width() / 2.0, -texture.get_height())


func datos() -> Dictionary:
	if not _listo:
		_preparar()
	return {"pieza": texture.resource_path.get_file().get_basename(), "x": position.x,
		"y": position.y, "alto": texture.get_height() * absf(scale.y), "espejo": espejo or scale.x < 0.0,
		"hundir": 0.0, "ramas": ramas, "rotacion": rotation}
