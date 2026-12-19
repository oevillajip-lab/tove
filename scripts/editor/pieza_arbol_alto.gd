@tool
class_name PiezaArbolAlto
extends Node2D
## Un árbol gigante para trepar (ArbolAlto). El punto del nodo es la base del tronco
## (ponela sobre el suelo). "paso" es cada cuánto hay una rama: nunca más de 150
## (lo que alcanza el niño). En el editor se ve igual que en el juego.

## Mantiene la misma forma de las ramas aunque cambie de lugar o de mundo.
@export var semilla := 1:
	set(v):
		semilla = v
		_vista()
@export var alto := 1500.0:
	set(v):
		alto = v
		_vista()
@export var paso := 150.0:
	set(v):
		paso = v
		_vista()
@export var primera := 150.0:   ## a qué altura sobre la base está la primera rama
	set(v):
		primera = v
		_vista()
@export var largo := 200.0:
	set(v):
		largo = v
		_vista()
@export_enum("derecha:1", "izquierda:-1") var lado := 1:
	set(v):
		lado = v
		_vista()
@export var sin: Array[int] = []:   ## ramas que faltan (0 = la de más abajo)
	set(v):
		sin = v
		_vista()
@export var alturas: Array[float] = []:   ## opcional: la altura exacta de cada rama (en vez de primera + paso)
	set(v):
		alturas = v
		_vista()


func _ready() -> void:
	if Engine.is_editor_hint():
		_vista()
	else:
		visible = false


func datos() -> Dictionary:
	return {"x": position.x, "y": position.y, "alto": alto, "paso": paso, "primera": primera,
		"largo": largo, "lado": lado, "sin": sin, "alturas": alturas, "semilla": semilla}


func _vista() -> void:
	if not Engine.is_editor_hint() or not is_inside_tree():
		return
	for c in get_children():
		c.queue_free()
	var a := ArbolAlto.new()
	add_child(a)
	var d := datos()
	d["x"] = 0.0
	d["y"] = 0.0
	a.armar(d, false)
