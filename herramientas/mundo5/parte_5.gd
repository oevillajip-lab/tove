extends "res://herramientas/armador.gd"
## Mundo 5, parte 5: la grieta (dibujo de Oscar: fuentes/mundo5/grieta_dibujo_oscar.png), la piedra y el barranco de abajo.
## Arma la tierra maciza con el tajo en zigzag y guarda su recorrido en escenas/mundo_05/grieta.json (lo usa Grieta).
## Cada pata del zigzag baja en escalones para un lado; la siguiente vuelve por debajo. Las caídas son siempre de menos
## de 180 px: el niño no trastabilla. Arriba siempre hay lugar para él y para la piedra.
## Después de moverla hay que volver a medir: probar_mundo5c.gd --solo=medir (reescribe "tiempos").
## godot --headless --path . --script res://herramientas/mundo5/parte_5.gd [-- --rehacer]

const RUTA := "res://escenas/mundo_05/mundo.tscn"
const DATOS := "res://escenas/mundo_05/grieta.json"
## [para qué lado, cuántos escalones] (la primera entrada es la caída derecha del dibujo)
const PATAS := [[1, 2], [-1, 3], [1, 3], [-1, 3], [1, 2], [-1, 2], [1, 3], [-1, 3], [1, 6], [-1, 4], [1, 2], [-1, 4], [1, 3],
	[-1, 2], [1, 5], [-1, 5]]
const BOCA := [43100.0, 43330.0]          # el tajo en la superficie
const ANCHO := 235.0                      # lo que queda para caer en cada vuelta
const ALTO := 240.0                       # lugar libre sobre los escalones
const SALVA := [6, 18, 31, 43]            # descansos: la piedra vuelve a venir con todo su margen
const MATAS := ["vegetacion/plantas/arbusto.png", "vegetacion/plantas/helecho_bajo.png", "vegetacion/plantas/hierbas.png", "vegetacion/plantas/arbusto_espinoso.png"]
const IZQ := 39000.0
const DER := 57600.0

var tramos: Array = []                    # [desde_x, hasta_x (la punta), y]
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_armar.call_deferred()


func _armar() -> void:
	if not abrir(RUTA, "P5"):
		quit(1)
		return
	_rng.seed = 2412
	_recorrido()
	var y_b: float = tramos[-1][2]
	var x_l: float = tramos[-1][0]
	_macizos(x_l, y_b)
	roca("saliente", [[x_l + 2165, y_b + 338], [x_l + 2210, y_b + 326], [x_l + 2280, y_b + 336], [x_l + 2380, y_b + 344], [x_l + 2380, y_b + 560],
			[x_l + 2290, y_b + 470], [x_l + 2200, y_b + 392]], false)   # donde se traba la piedra
	suelo("fondo_1", [[x_l - 30, y_b - 2], [x_l + 300, y_b + 6], [x_l + 640, y_b + 30], [x_l + 980, y_b + 44], [x_l + 1300, y_b + 66], [x_l + 1600, y_b + 78],
			[x_l + 1858, y_b + 90]], y_b + 1100, 8.0, {})
	suelo("fondo_2", [[x_l + 2370, y_b + 92], [x_l + 2700, y_b + 82], [x_l + 3200, y_b + 96]], y_b + 1100, 8.0, {})
	for q in [[250, 60, 0], [470, 74, 1], [760, 58, 2], [1010, 82, 3], [1210, 64, 1], [1490, 90, 0], [1660, 62, 2], [2480, 96, 3], [2650, 70, 0], [2900, 110, 1],
			[3080, 78, 2]]:
		planta(MATAS[q[2]], x_l + q[0], q[1], 0.15, {}, y_b - 60)
	liana(x_l + 1870 + 160, y_b - 40, 430)
	for i in [SALVA[2]]:                 # se guarda solo en el medio; en la entrada lo hace Grieta
		control((tramos[i][0] + tramos[i][1]) / 2.0, "Guardar", tramos[i][2])
	for p in [[x_l + 2500, y_b + 88]]:
		control(p[0], "Guardar", p[1])
	guardar(RUTA)
	var ya := _tiempos()
	var f := FileAccess.open(DATOS, FileAccess.WRITE)
	f.store_string(JSON.stringify({"nota": "lo escribe herramientas/mundo5/parte_5.gd; tiempos: los mide probar_mundo5c.gd --solo=medir",
		"boca": BOCA, "tramos": tramos, "fondo_x": x_l, "fondo_y": y_b, "salva": SALVA, "borde_x": x_l + 1870, "otro_x": x_l + 2370, "tiempos": ya}, "\t", false))
	f.close()
	print("fondo y ", y_b, " x ", x_l, " escalones ", tramos.size())
	quit(0)


func _recorrido() -> void:
	var x: float = BOCA[1]                   # la punta de donde se cae
	var y := 1082.0
	for p in PATAS:
		var dir: float = p[0]
		x -= dir * ANCHO                     # del otro lado del tajo está la pared: desde ahí vuelve
		for k in int(p[1]):
			y += roundf(_rng.randf_range(146.0, 172.0))
			var largo := ANCHO - 26.0 if k == 0 else roundf(_rng.randf_range(238.0, 322.0))
			if tramos.is_empty():
				largo = 142.0                    # la boca: que pase entero entre la punta y el borde
			tramos.append([x, x + dir * largo, y])
			x += dir * largo
	x -= ANCHO                               # el último descanso y, por debajo, el fondo: tierra firme
	y += 160.0
	tramos.append([x, x + ANCHO - 26.0, y])
	tramos.append([x + ANCHO - 26.0, x + ANCHO + 1700.0, y + 168.0])


func _macizos(x_l: float, y_b: float) -> void:
	var izq: Array = [[41690, 1225], [BOCA[0] - 4, 1225]]
	var der: Array = [[44240, 1225], [44186, 1152], [BOCA[1] + 4, 1152]]
	var i := 0
	for p in PATAS:
		var piso_de := izq if p[0] > 0 else der
		var techo_de := der if p[0] > 0 else izq
		for k in int(p[1]):
			var t: Array = tramos[i]
			var d: float = p[0]
			if k == 0:
				piso_de.append([t[0] - d * 3, t[2] - 60])
				if i > 0:                         # la punta de arriba, con su espesor (la primera es la boca)
					var ant: float = tramos[i - 1][2]
					techo_de.append([t[1] + d * 22, ant + 30])
					techo_de.append([t[1] + d * 44, ant + 66])
			else:
				techo_de.append([t[1] + d * _rng.randf_range(4, 30), maxf(1166.0, t[2] - ALTO - _rng.randf_range(0, 34))])
				techo_de.append([t[1] + d * 90, maxf(1172.0, t[2] - ALTO + _rng.randf_range(20, 46))])
			_piso(piso_de, t, d, k < int(p[1]) - 1)
			i += 1
	# el último techo de la izquierda baja hasta el descanso, y el fondo es suyo
	var d0: Array = tramos[-2]
	izq.append_array([[d0[0] - 26, d0[2] - 160], [d0[0] + 3, d0[2] - 60]])
	_piso(izq, d0, 1.0)
	izq.append([x_l, y_b])
	izq.append_array([[x_l + 1800, y_b + 150], [x_l + 1840, y_b + 600], [x_l + 1800, y_b + 1100]])
	izq.append_array([[IZQ, y_b + 1100], [IZQ, 2300], [41690, 2300]])
	roca("izquierda", _quebrar(izq), false)
	# por debajo de los últimos escalones: el techo de la salida, de roca hasta el final
	var e: Array = tramos[-3]
	der.append([e[1] + 12, e[2] + 56])
	der.append([maxf(e[0], e[1]) + 20, e[2] + 86])
	for q in [[560, -300], [700, -352], [860, -330], [980, -420], [1200, -398], [1380, -486], [1620, -450], [1760, -470], [1900, -425], [2050, -440], [2200, -480], [2360, -600],
			[2480, -720], [2700, -980], [2960, -1240], [3300, -1420], [3900, -1530], [4600, -1490], [5300, -1560], [6000, -1470], [6500, -1290],
			[6900, -1010], [7300, -900], [7900, -960], [8500, -880], [9200, -950], [9900, -860], [10500, -900], [11100, -700]]:
		der.append([x_l + q[0], y_b + q[1]])
	der.append_array([[x_l + 12200, y_b - 840], [DER, y_b - 900], [DER, 1225]])
	der.reverse()
	roca("derecha", _quebrar(der), false)


## Un escalón: gastado y ondulado, nunca a nivel. Si abajo sigue otro, la cara sale en panza hacia él.
func _piso(en: Array, t: Array, d: float, sigue := true) -> void:
	var largo := absf(t[1] - t[0])
	for f in [0.02, 0.17, 0.33, 0.49, 0.65, 0.81]:
		en.append([t[0] + d * largo * f, t[2] + _rng.randf_range(-8.0, 6.0)])
	en.append([t[1] - d * 17, t[2] + 2])
	en.append([t[1] - d * 4, t[2] + 13])
	en.append([t[1] + d * (3 if sigue else 0), t[2] + 34])
	if sigue:
		en.append([t[1] + d * _rng.randf_range(8, 24), t[2] + _rng.randf_range(66, 84)])
		en.append([t[1] + d * _rng.randf_range(2, 16), t[2] + _rng.randf_range(112, 128)])


## Los tramos largos y derechos (techos, paredes) se parten y se corren: roca, no cajas. Prueba hasta que no se cruce.
func _quebrar(puntos: Array) -> Array:
	for intento in 60:
		var res := []
		var cuanto := 13.0 - intento * 0.2
		for i in puntos.size():
			var a := Vector2(puntos[i][0], puntos[i][1])
			var b := Vector2(puntos[(i + 1) % puntos.size()][0], puntos[(i + 1) % puntos.size()][1])
			res.append([a.x, a.y])
			var n := int(a.distance_to(b) / 72.0)
			for k in range(1, mini(n, 40)):
				var p := a.lerp(b, float(k) / n) + (b - a).normalized().orthogonal() * _rng.randf_range(-cuanto, cuanto)
				res.append([p.x, p.y])
		if not Geometry2D.triangulate_polygon(PackedVector2Array(res.map(func(p): return Vector2(p[0], p[1])))).is_empty():
			return res
	push_error("no hay forma de quebrarlo sin que se cruce")
	return puntos


## Los tiempos ya medidos siguen valiendo si el recorrido no cambió.
func _tiempos() -> Array:
	var antes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATOS)) if FileAccess.file_exists(DATOS) else {}
	return antes.get("tiempos", []) if JSON.stringify(antes.get("tramos", [])) == JSON.stringify(tramos) else []
