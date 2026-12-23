extends "res://herramientas/armador.gd"
## Mundo 5, parte 2 · La estampida (E7 a E15): el carril va sin pozos, con lomas, y a mano siempre hay algo distinto a qué
## subirse: árbol de ramas, árbol chico que lleva al samu'ũ, palmeras y una liana. Las tandas están en escena.json ("estampida").
## godot --headless --path . --script res://herramientas/mundo5/parte_2.gd [-- --rehacer]

const RUTA := "res://escenas/mundo_05/mundo.tscn"


func _initialize() -> void:
	call_deferred("_armar")


func _armar() -> void:
	if not abrir(RUTA, "P2"):
		quit(1)
		return
	suelo("estampida", [[6860, 899], [6900, 900], [7300, 872], [7700, 906], [8050, 866], [8450, 912], [8900, 890], [9300, 902],
		[9700, 878], [10150, 918], [10600, 896], [11050, 904], [11400, 860], [11750, 868], [12100, 906], [12500, 884],
		[12850, 930], [13300, 900], [13700, 912], [14100, 872], [14600, 900], [15300, 896]], 2600.0, 9.0, {"gastado": false})
	arbol("trepar_3", 9330, 580)
	palmera(3, 9720, 780, true)
	arbol("trepar_4", 10640, 800)
	arbol("gigante_samuu", 11200, 1150)
	palmera(1, 11990, 800)
	palmera(2, 12290, 720, true)
	var grande := arbol("gigante_ramas", 13260, 1250)
	liana(13260 + 262, piso(13522) - 105, 430)
	liana(13260 - 170, piso(13090) - 90, 470)
	grande.z_index = 0
	palmera(3, 14020, 760)
	palmera(1, 14900, 820, true)
	for x in [6980, 8560, 9960, 11330, 12600, 13800]:
		control(x)
	guardar(RUTA)
	quit(0)
