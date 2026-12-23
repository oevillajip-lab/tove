extends "res://herramientas/armador.gd"
## Mundo 5, parte 3 · El Ao Ao (E16 a E29). Los lugares de los árboles que tumban van también en escena.json ("ao_ao_persigue").
##   E17-18: árbol 1, su rama pasa sobre el barranco.   E19: se cae a la ladera y se desliza al llano bajo.
##   E20-21: árbol 2, dos ramas y una liana.             E22: el pindó, donde no le hacen nada.
##   E23-27: seis barrancos seguidos y uno con liana.    E28: el árbol grande; del otro lado, a salvo.
## godot --headless --path . --script res://herramientas/mundo5/parte_3.gd [-- --rehacer]

const RUTA := "res://escenas/mundo_05/mundo.tscn"
const FONDO := 2900.0


func _initialize() -> void:
	call_deferred("_armar")


func _armar() -> void:
	if not abrir(RUTA, "P3"):
		quit(1)
		return
	suelo("silencio", [[15260, 895], [15300, 896], [15800, 902], [16300, 880], [16800, 906], [17200, 896], [17355, 894]], FONDO, 9.0, {})
	arbol("trepar_3", 17230, 580)
	suelo("cornisa", [[17595, 898], [18000, 886], [18460, 900]], FONDO)
	suelo("ladera", [[18440, 1010], [18520, 1016], [18760, 1110], [19000, 1196], [19120, 1214], [19260, 1210]], FONDO, 5.0,
		{"empinado": true, "desliza": true, "gastado": false})
	suelo("bajo", [[19240, 1211], [19620, 1204]], FONDO, 7.0, {})
	suelo("bajo_b", [[19735, 1206], [20050, 1196], [20305, 1200]], FONDO)
	arbol("trepar_1", 20200, 620, true)
	var guapoy := arbol_en("gigante_guapoy", 21015, 1500, 1200)
	guapoy.z_index = 0
	liana(20418, 1200 - 175, 385)
	suelo("pindo", [[20570, 1204], [20950, 1190], [21400, 1212], [21900, 1196], [22500, 1206], [22960, 1198]], FONDO)
	palmera(1, 21650, 820)
	palmera(3, 22080, 720, true)
	palmera(2, 22700, 700)
	# seis saltos: cada uno distinto
	suelo("salto_1", [[23070, 1204], [23520, 1192]], FONDO)
	suelo("salto_2", [[23640, 1214], [23960, 1228]], FONDO)
	suelo("salto_3", [[24065, 1210], [24330, 1186], [24620, 1200]], FONDO)
	suelo("salto_4", [[24750, 1236], [25010, 1226]], FONDO)
	suelo("salto_5", [[25125, 1214], [25600, 1200]], FONDO)
	suelo("salto_6", [[25715, 1206], [26080, 1192]], FONDO)
	var alto := arbol_en("gigante_ramas", 26770, 1500, 1200)
	alto.z_index = 0
	liana(26235, 1200 - 85, 560, false)
	suelo("grande", [[26450, 1202], [26800, 1214], [27200, 1194], [27595, 1200]], FONDO)
	arbol("trepar_4", 27470, 900)
	suelo("a_salvo", [[27880, 948], [28100, 940], [28500, 956], [28950, 938], [29400, 946]], FONDO)
	for x in [15480, 17000, 18200, 19860, 21280, 22420, 25300, 26900, 28150]:
		control(x)
	guardar(RUTA)
	quit(0)


## Un árbol cuyo pie está justo en el borde: "y" es la altura del suelo de su lado.
func arbol_en(pieza: String, x: float, alto: float, y: float) -> Sprite2D:
	var s := arbol(pieza, x, alto)
	s.position.y = y + alto * 0.1
	return s
