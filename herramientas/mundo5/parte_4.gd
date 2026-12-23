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
	for x in [29650, 32440, 34020, 35340, 36560, 38600, 39900, 41430, 42380]:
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
	suelo("piso_cueva", [[35410, 1212], [35800, 1206], [36200, 1212], [36560, 1206], [36900, 1214]], FONDO, 5.0, {"gastado": false})
	roca("cerro", [[35452, 1010], [35432, 930], [35470, 830], [35446, 730], [35492, 640], [35530, 520], [35610, 430], [35700, 330],
		[35830, 270], [35960, 292], [36060, 380], [36150, 420], [36230, 540], [36290, 650], [36330, 770], [36372, 880], [36362, 985],
		[36330, 1010], [36260, 1000], [36180, 1022], [36090, 1004], [35990, 1016], [35900, 996], [35800, 1018], [35700, 1002], [35610, 1020], [35520, 1004]])


func _monte() -> void:
	suelo("fuego", [[36880, 1214], [37300, 1200], [37800, 1212], [38200, 1204]], FONDO, 9.0, {})
	suelo("monte_b", [[38530, 1212], [39000, 1200], [39400, 1210], [39815, 1206]], FONDO)
	var g := arbol("gigante_guapoy", 39060, 1500, false, 0.1, true, 700)
	g.z_index = 0
	liana(38362, 1204 - 85, 560, false)
	suelo("monte_c", [[39790, 1078], [39900, 1074], [40400, 1086], [41000, 1078]], FONDO)
	liana(41162, 1078 - 85, 560, false)
	suelo("monte_d", [[41330, 1090], [41720, 1078]], FONDO)
	suelo("monte_e", [[41700, 1079], [42100, 1084], [42500, 1092], [42800, 1082], [43100, 1080]], BAJO, 7.0, {"gastado": false})
	suelo("monte_f", [[43330, 1082], [43700, 1094], [44200, 1100]], 1168.0, 7.0, {"gastado": false})   # entre las dos: la tapa de Grieta
	var h := arbol("gigante_ramas", 41720, 1500)
	h.z_index = 0
	for t in [[42860, 58], [44010, 52]]:              # corriendo del fuego: hay que saltarlos
		planta("objetos/tronco_chico.png", t[0], t[1], 0.22, {"solido": true})


func _charcos() -> void:
	suelo("charco_1", [[44190, 1101], [44260, 1112], [44330, 1142], [44560, 1150], [44720, 1138], [44790, 1106], [44900, 1098], [44980, 1110],
		[45050, 1142], [45260, 1148], [45380, 1136], [45440, 1108], [45520, 1100]], BAJO, 3.0, {"gastado": false, "pasto": false})
	suelo("llano", [[45510, 1101], [45900, 1092], [46400, 1104], [48000, 1096], [49400, 1108]], BAJO, 7.0, {"gastado": false, "pasto": false})
