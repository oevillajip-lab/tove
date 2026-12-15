class_name Bolsa
extends RefCounted
## Saca elementos al azar sin repetir hasta usarlos todos; después vuelve a mezclar.
## Sirve para hojas, matas, sonidos: nada se repite seguido.

var _todos: Array = []
var _resto: Array = []


func _init(elementos: Array) -> void:
	_todos = elementos


func sacar():
	if _resto.is_empty():
		_resto = _todos.duplicate()
		_resto.shuffle()
	return _resto.pop_back()
