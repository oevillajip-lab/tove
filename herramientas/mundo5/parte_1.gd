extends "res://herramientas/armador.gd"
## Mundo 5, parte 1 · La tierra talada (E1 a E7): ondulaciones chicas, árida, y se aprende a trepar la palmera.
##   E3: un peñasco de 300 px que no se alcanza: se trepa la palmera inclinada y se salta desde ella.
##   E5: un barranco ancho: de la palmera de este lado a la del otro.
## godot --headless --path . --script res://herramientas/mundo5/parte_1.gd

const RUTA := "res://escenas/mundo_05/mundo.tscn"
const FONDO := 2600.0


func _initialize() -> void:
	call_deferred("_armar")


func _armar() -> void:
	if not abrir(RUTA, "P1", true):
		quit(1)
		return
	suelo("entrada", [[-300, 900], [300, 902], [700, 884], [1150, 906], [1650, 890], [2100, 908], [2500, 894],
		[2770, 906], [2960, 900], [2985, 868], [2992, 790], [3004, 700], [3010, 632], [3032, 606], [3090, 598],
		[3260, 612], [3420, 668], [3600, 762], [3800, 852], [4010, 888], [4290, 884]], FONDO)
	suelo("llano", [[4652, 880], [5000, 896], [5500, 880], [6000, 904], [6500, 890], [6900, 900]], FONDO)
	# los últimos árboles del monte, cada vez más separados
	arbol("trepar_2", 420, 620)
	arbol("trepar_4", 1180, 560, true)
	arbol("trepar_1", 2130, 500)
	# palmeras
	palmera(1, 1650, 700)
	palmera(3, 2370, 820, true)
	palmera(2, 2785, 700)
	palmera(1, 3480, 640)
	palmera(2, 4262, 860)
	palmera(2, 4664, 860, true)
	palmera(3, 5210, 760)
	palmera(1, 5760, 820)
	palmera(2, 6020, 700, true)
	palmera(3, 6560, 740, true)
	control(220)
	control(2620)
	control(3950)
	control(5000)
	guardar(RUTA)
	quit(0)
