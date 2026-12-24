extends "res://herramientas/armador.gd"
## Mundo 5, parte 4: otra vez los Yvy Póra, la cueva del Pombero, la leña, el cerco y el incendio. AGREGA; no toca lo que hay.
##   E29–35: vuelve el monte; corrida con barrancos, liana, deslizada y estacas.   E35–36: cueva a oscuras.   E36: fogata.
##   E37–41: monte de Yvy Póra: la leña se tira al otro lado (barranco con liana, escalón, barranco).
##   E42–44: rodeado, vendaval e incendio.   E44–45: charcos que se pasan caminando.
## godot --headless --path . --script res://herramientas/mundo5/parte_4.gd [-- --rehacer]

const RUTA := "res://escenas/mundo_05/mundo.tscn"
const FONDO := 2250.0
const BAJO := 1240.0           # debajo ya es la tierra maciza de la grieta (parte 5)


func _init() -> void:
	_armar.call_deferred()


func _armar() -> void:
	if not abrir(RUTA, "P4"):
		quit(1)
		return
	_corrida()
	_cueva()
	_monte()
	_charcos()
	for x in [29650, 32440, 34020, 35340, 38460, 40500, 41800, 43330, 44280]:
		control(x)
	guardar(RUTA)
	quit(0)


func _corrida() -> void:
	suelo("vuelve", [[29390, 946], [29900, 936], [30500, 954], [31180, 944]], FONDO, 9.0, {})
	suelo("corre_2", [[31305, 958], [31700, 946], [31960, 950]], FONDO)
	suelo("corre_3", [[32330, 962], [32700, 950], [33000, 956]], FONDO)
	var g := arbol("gigante_ramas", 32735, 1500)
	g.z_index = 0
	liana(32140, 950 - 85, 560, false)
	suelo("bajada", [[32985, 958], [33080, 978], [33400, 1078], [33700, 1172], [33860, 1210], [33960, 1212]], FONDO, 5.0,
		{"empinado": true, "desliza": true, "gastado": false})
	suelo("corre_4", [[33940, 1213], [34260, 1204], [34520, 1212]], FONDO)
	suelo("pozo", [[34500, 1330], [34590, 1336], [34680, 1330]], FONDO, 3.0, {"gastado": false})
	suelo("corre_5", [[34660, 1208], [35000, 1200], [35420, 1212]], FONDO)


## Un cerro que sigue hasta arriba; por abajo pasa la cueva.
func _cueva() -> void:
	suelo("piso_cueva", [[35410, 1212], [35800, 1206], [38100, 1212], [38460, 1206], [38800, 1214]], FONDO, 5.0, {"gastado": false})
	roca("cerro", [[35452, 1010], [35432, 930], [35470, 830], [35446, 730], [35492, 640], [35530, 520], [35610, 430], [35700, 330],
		[35830, 270], [35960, 292], [37960, 380], [38050, 420], [38130, 540], [38190, 650], [38230, 770], [38272, 880], [38262, 985],
		[38230, 1010], [38160, 1000], [38080, 1022], [37990, 1004], [35990, 1016], [35900, 996], [35800, 1018], [35700, 1002], [35610, 1020], [35520, 1004]])


func _monte() -> void:
	suelo("fuego", [[38780, 1214], [39200, 1200], [39700, 1212], [40100, 1204]], FONDO, 9.0, {})
	suelo("monte_b", [[40430, 1212], [40900, 1200], [41300, 1210], [41715, 1206]], FONDO)
	var g := arbol("gigante_guapoy", 40960, 1500, false, 0.1, true, 700)
	g.z_index = 0
	liana(40262, 1204 - 85, 560, false)
	suelo("monte_c", [[41690, 1078], [41800, 1074], [42300, 1086], [42900, 1078]], FONDO)
	liana(43062, 1078 - 85, 560, false)
	suelo("monte_d", [[43230, 1090], [43620, 1078]], FONDO)
	suelo("monte_e", [[43600, 1079], [44000, 1084], [44400, 1092], [44700, 1082], [45000, 1080]], BAJO, 7.0, {"gastado": false})
	suelo("monte_f", [[45230, 1082], [45600, 1094], [46100, 1100]], 1168.0, 7.0, {"gastado": false})   # entre las dos: la tapa de Grieta
	var h := arbol("gigante_ramas", 43620, 1500)
	h.z_index = 0
	for t in [[44760, 58], [45910, 52]]:              # corriendo del fuego: hay que saltarlos
		planta("objetos/tronco_chico.png", t[0], t[1], 0.22, {"solido": true})


func _charcos() -> void:
	suelo("charco_1", [[46090, 1101], [46160, 1112], [46230, 1142], [46460, 1150], [46620, 1138], [46690, 1106], [46800, 1098], [46880, 1110],
		[46950, 1142], [47160, 1148], [47280, 1136], [47340, 1108], [47420, 1100]], BAJO, 3.0, {"gastado": false, "pasto": false})
	suelo("llano", [[47410, 1101], [47800, 1092], [48300, 1104], [49900, 1096], [51300, 1108]], BAJO, 7.0, {"gastado": false, "pasto": false})
