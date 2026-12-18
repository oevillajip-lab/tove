extends SceneTree
## Pone en escenas/mundo_02/mundo.tscn los eventos de la noche (yacarés, murciélagos,
## lechucitas, pecaríes, el Pombero y animales que cruzan) y las lianas de los charcos
## con yacaré. Se puede volver a correr: borra lo que puso antes y lo pone de nuevo.
## Después todo se mueve a mano en el editor (las líneas rojas de Eventos).
##   godot --headless --path . --script herramientas/poblar_mundo_02.gd

const MUNDO := "res://escenas/mundo_02/mundo.tscn"
const PIEZA_EVENTO := preload("res://scripts/editor/pieza_evento.gd")
const PIEZA_LIANA := preload("res://scripts/editor/pieza_liana.gd")

## [disparo_x, tipo, ajustes]
const EVENTOS := [
	[2000, "buho", {"x": 3473.0}],                       # sobre el tocón: avisa del primer yacaré
	[4300, "yacare", {"agua_x": 5690.0}],
	[9700, "animal", {"animal": "carpincho", "capa": "carril", "modo": "huir", "x": 11050.0, "direccion": 1.0, "velocidad_huir": 420.0}],
	[11500, "animal", {"animal": "venado", "capa": "lejos", "direccion": -1.0}],
	[13900, "murcielagos", {"zona": [14250.0, 16700.0], "retroceso_x": 13950.0, "cantidad": 5}],
	[16500, "pombero", {"x": 18420.0, "freno_x": 17820.0}],   # acostado tras la fogata de 18260; centra y acerca la cámara
	[20800, "buho", {"x": 21554.0}],                     # sobre la roca: avisa de los pecaríes
	[23400, "manada", {"animal": "pecari", "bebedero": [24990.0, 25520.0], "comedero": [26900.0, 27500.0],
		"cantidad": 6.0, "crias": 2.0, "se_van_tras": [45.0, 70.0], "desde_x": 26600.0}],
	[28000, "animal", {"animal": "carpincho", "capa": "frente", "direccion": -1.0}],
	[29700, "murcielagos", {"zona": [30050.0, 32350.0], "retroceso_x": 29850.0, "cantidad": 6}],
	[33300, "buho", {"x": 34696.0}],                     # sobre el tocón: avisa del segundo yacaré
	[34300, "yacare", {"agua_x": 35855.0}],
	[37000, "murcielagos", {"zona": [37400.0, 40600.0], "retroceso_x": 37150.0, "cantidad": 7}],
	[42000, "animal", {"animal": "tapir", "capa": "lejos", "direccion": 1.0}],
	[45500, "animal", {"animal": "carpincho", "capa": "frente", "direccion": 1.0}],
]

## Lianas para cruzar los charcos con yacaré: [x, y de donde cuelga, largo]. Dos por charco:
## la primera se alcanza saltando corriendo desde el borde; desde su vaivén se salta a la
## segunda, y de esa a la otra orilla. La punta queda ~175 px sobre el suelo: colgado, los
## pies no tocan el agua ni atraviesan la orilla.
const LIANAS := [[5560.0, -1143.0, 1821.0], [5835.0, -1143.0, 1821.0],
	[35730.0, -1159.0, 1821.0], [36000.0, -1159.0, 1821.0]]


func _init() -> void:
	var raiz: Node = load(MUNDO).instantiate()
	var eventos := raiz.get_node("Eventos")
	for e in eventos.get_children():
		if e.name.begins_with("noche_"):
			eventos.remove_child(e)
			e.free()
	for d in EVENTOS:
		var p: Node2D = PIEZA_EVENTO.new()
		p.name = "noche_%s_%d" % [d[1], d[0]]
		p.position = Vector2(d[0], 0)
		p.tipo = d[1]
		p.ajustes = d[2]
		eventos.add_child(p)
		p.owner = raiz
	var lianas := raiz.get_node("Lianas")
	for l in lianas.get_children():
		if l.name.begins_with("Liana_charco_"):
			lianas.remove_child(l)
			l.free()
	for l in LIANAS:
		var p: Node2D = PIEZA_LIANA.new()
		p.name = "Liana_charco_%d" % int(l[0])
		p.position = Vector2(l[0], l[1])
		p.largo = l[2]
		lianas.add_child(p)
		p.owner = raiz
	var empaque := PackedScene.new()
	empaque.pack(raiz)
	print("guardado: ", ResourceSaver.save(empaque, MUNDO))
	quit()
