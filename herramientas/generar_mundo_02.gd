extends SceneTree
## Arma el mundo 2 (la noche después del urutau): escenas/mundo_02/mundo.tscn y escena.json.
## Uso: godot --headless --path . --script res://herramientas/generar_mundo_02.gd
## Siempre sale igual (semilla fija). Después se puede editar a mano en Godot, como el mundo 1;
## ojo: volver a correr esto pisa lo editado.
##
## Largo: el niño corre a 330 px/s; con saltos, sigilo, trepar y esperar a los animales
## avanza en promedio a la mitad: 50.000 px son unos 5 minutos (el doble del mundo 1).

const LARGO := 50000.0      # el doble del mundo 1 (25.000)
const CARPETA := "res://escenas/mundo_02/"
const FONDO := 1500.0                 # hasta dónde baja el suelo
const NIVEL_MIN := 700.0              # el camino nunca sube más que esto...
const NIVEL_MAX := 930.0              # ...ni baja más que esto (y = 900 es el suelo normal)
const FINAL := 4000.0                 # los últimos px: llano, para la fogata del Pombero
const CON_ANIMALES := false          # primero el recorrido; los animales van en un paso siguiente

const PLANTAS := ["arbusto", "arbusto_espinoso", "bromelia", "bromelia_2", "cardo", "costilla_adan",
	"helecho_1", "helecho_2", "helecho_arbol", "helecho_bajo", "helecho_redondo", "hierbas",
	"hojas_corazon", "hojas_elefante", "hojas_grandes", "juncos", "palmito", "pasto_1", "pasto_2",
	"pasto_3", "pasto_penacho", "planta_espigas", "tacuara", "enredadera"]
const PASTOS := ["pasto_1", "pasto_2", "pasto_3", "pasto_penacho", "hierbas", "helecho_bajo"]
const SUELTOS := ["ramas", "raiz_chica", "tocon_roto", "piedras"]
const ROCAS := [["roca_plana", 70, 110], ["tronco_caido", 70, 105], ["tocon", 90, 130]]   # piedras y tronco_hueco no: su silueta tiene huecos y la colisión falla
const FRENTE_ABAJO := ["arbusto", "mata_pasto", "helecho", "hojas_grandes", "matorral", "tacuara"]
const FRENTE_ARRIBA := ["hojas_colgando", "lianas", "rama"]
const FRENTE_TRONCOS := ["tronco_1", "tronco_2", "tronco_inclinado"]

var rng := RandomNumberGenerator.new()
var piezas: Array = []        # cada una: lista de puntos de arriba [Vector2...]
var actual: Array = []        # la pieza que se está armando
var x := 0.0
var nivel := 900.0
var controles: Array = []     # [x, y]
var rocas: Array = []         # [x, pieza, alto]
var arboles: Array = []       # [x, n, alto, espejo]
var lianas: Array = []        # [x, y_suelo]
var aguas: Array = []         # [x0, x1, y]
var sin_pasto: Array = []
var pozos: Array = []         # [x0, x1]: ahí no va decorado


func _init() -> void:
	rng.seed = 20261216
	_armar_suelo()
	var mundo := _escena()
	var ps := PackedScene.new()
	ps.pack(mundo)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CARPETA))
	var err := ResourceSaver.save(ps, CARPETA + "mundo.tscn")
	var f := FileAccess.open(CARPETA + "escena.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(_json(), "\t"))
	f.close()
	print("mundo 2: %d pedazos de suelo, %d rocas, %d árboles, %d lianas, %d charcos, %d puntos de control (guardar: %d)" % [
		piezas.size(), rocas.size(), arboles.size(), lianas.size(), aguas.size(), controles.size(), err])
	quit()


# ---------------- el suelo ----------------

## Puntos repetidos o tres en línea recta rompen la colisión (Godot no puede partir el polígono).
func _punto(px: float, py: float) -> void:
	var p := Vector2(px, py)
	var n := actual.size()
	if n > 0 and actual[n - 1].distance_to(p) < 1.0:
		return
	if n > 1 and absf(actual[n - 1].y - py) < 0.01 and absf(actual[n - 2].y - py) < 0.01:
		actual[n - 1] = p      # sigue derecho: se estira el último en vez de agregar otro
		return
	actual.append(p)


func _cortar(hasta: float) -> void:   # termina la pieza actual en "hasta" (un pozo empieza ahí)
	if actual.is_empty() or actual[actual.size() - 1].x < hasta - 0.5:
		_punto(hasta, nivel)
	piezas.append(actual)
	actual = []


func _armar_suelo() -> void:
	_punto(-300, nivel)
	_llano(1800.0, false)       # arranque tranquilo
	controles.append([300.0, nivel])
	var ultimo_control := 0.0
	var anterior := ""
	while x < LARGO - FINAL:
		if x - ultimo_control > 2600.0:   # un punto de control cada tanto, siempre en llano
			_llano(500.0, false)
			controles.append([x - 250.0, nivel])
			ultimo_control = x
		var tipo := _elegir(anterior)
		anterior = tipo
		match tipo:
			"llano": _llano(rng.randf_range(900, 1900), true)
			"corrida": _llano(rng.randf_range(2500, 3500), true)   # un tramo largo para correr
			"loma": _loma()
			"escalon": _escalon()
			"pozo": _pozo(rng.randf_range(120, 165))
			"liana": _pozo_liana()
			"roca": _roca()
			"arbol": _arbol()
			"charco": _charco()
	_llano(LARGO + 300.0 - x, false)
	_punto(LARGO + 300.0, nivel)
	piezas.append(actual)


## Se saca de una bolsa con todo lo del mundo 2, así cada tramo trae de todo (lianas, charcos,
## saltos, corridas) y no queda al azar. Nunca dos peligros seguidos: siempre un respiro entre medio.
const PELIGROS := ["pozo", "liana", "charco"]
const BOLSA := ["pozo", "pozo", "liana", "liana", "charco", "charco", "escalon", "escalon",
	"loma", "roca", "arbol", "llano", "corrida"]
var bolsa: Array = []


func _elegir(anterior: String) -> String:
	if bolsa.is_empty():
		bolsa = BOLSA.duplicate()
		for i in range(bolsa.size() - 1, 0, -1):   # mezclar con la semilla fija
			var j := rng.randi() % (i + 1)
			var t = bolsa[i]; bolsa[i] = bolsa[j]; bolsa[j] = t
	for i in bolsa.size():
		if not (anterior in PELIGROS and bolsa[i] in PELIGROS):
			return bolsa.pop_at(i)
	return "llano"   # solo quedan peligros: primero un respiro


func _llano(largo: float, ondula: bool) -> void:
	var fin := x + largo
	if ondula and largo > 800.0 and rng.randf() < 0.5:   # en los llanos largos, una piedra o tronco en el medio
		var r: Array = ROCAS[rng.randi() % ROCAS.size()]
		rocas.append([x + largo * rng.randf_range(0.35, 0.65), r[0], rng.randf_range(r[1], r[2])])
	while x < fin - 1.0:
		x = minf(x + rng.randf_range(140, 220), fin)
		if ondula:
			nivel = clampf(nivel + rng.randf_range(-22, 22), NIVEL_MIN, NIVEL_MAX)
		_punto(x, nivel)


func _loma() -> void:
	var sube := rng.randf_range(110, 240)
	if nivel - sube < NIVEL_MIN:
		sube = -sube   # ya estamos alto: una bajada y vuelve
	var y0 := nivel
	var cima := clampf(nivel - sube, NIVEL_MIN, NIVEL_MAX + 20.0)
	var largo := rng.randf_range(650, 1000)
	for i in 6:
		var k := float(i + 1) / 6.0
		_punto(x + largo * k, lerpf(y0, cima, smoothstep(0.0, 1.0, k)))
	x += largo
	nivel = cima
	_llano(rng.randf_range(300, 700), true)
	var baja := rng.randf_range(0.4, 1.0)   # no siempre vuelve a la misma altura
	var y1 := clampf(lerpf(nivel, y0, baja), NIVEL_MIN, NIVEL_MAX)
	for i in 6:
		var k := float(i + 1) / 6.0
		_punto(x + largo * k, lerpf(nivel, y1, smoothstep(0.0, 1.0, k)))
	x += largo
	nivel = y1


## Un escalón que se trepa: las manos alcanzan unos 200 px sobre los pies; 110-170 se sube con un salto.
func _escalon() -> void:
	var alto := rng.randf_range(110, 170)
	if nivel - alto < NIVEL_MIN:
		alto = -alto   # bajada (cae de menos de 180: aterriza normal)
	_llano(rng.randf_range(250, 450), false)
	_punto(x + 4.0, nivel - alto)
	x += 4.0
	nivel -= alto
	sin_pasto.append([x - 30.0, x + 30.0])
	_llano(rng.randf_range(600, 1300), true)
	if rng.randf() < 0.5 and nivel < NIVEL_MAX - 120.0:   # a veces vuelve a bajar por otro escalón
		var baja := rng.randf_range(110, 165)
		_punto(x + 4.0, nivel + baja)
		x += 4.0
		nivel += baja
		sin_pasto.append([x - 30.0, x + 30.0])
		_llano(rng.randf_range(300, 600), false)


## Un pozo que se salta corriendo (el salto llega a unos 200 px).
func _pozo(ancho: float) -> void:
	_llano(rng.randf_range(300, 500), false)
	_cortar(x)
	pozos.append([x - 40.0, x + ancho + 40.0])
	x += ancho
	_punto(x, nivel)


## Un abismo que solo se cruza con la liana (como en el mundo 1).
func _pozo_liana() -> void:
	_llano(rng.randf_range(400, 600), false)
	var ancho := rng.randf_range(520, 640)
	_cortar(x)
	pozos.append([x - 40.0, x + ancho + 40.0])
	lianas.append([x + ancho * 0.5, nivel])
	x += ancho
	_punto(x, nivel)
	_llano(rng.randf_range(400, 600), false)


func _roca() -> void:
	_llano(rng.randf_range(300, 500), false)
	var r: Array = ROCAS[rng.randi() % ROCAS.size()]
	rocas.append([x + 150.0, r[0], rng.randf_range(r[1], r[2])])
	_llano(rng.randf_range(500, 800), false)


func _arbol() -> void:
	_llano(rng.randf_range(400, 600), false)
	arboles.append([x + 200.0, 1 + rng.randi() % 3, rng.randf_range(520, 680), rng.randf() < 0.5])
	_llano(rng.randf_range(700, 1000), false)


## Un charco: el suelo baja un poco y el agua lo llena (corriendo se oye de lejos).
func _charco() -> void:
	_llano(rng.randf_range(300, 500), false)
	var y0 := nivel
	var hondo := minf(rng.randf_range(28, 40), NIVEL_MAX + 40.0 - nivel)
	var largo := rng.randf_range(600, 1000)
	var bajo := y0 + hondo
	_punto(x + 40.0, bajo)
	_punto(x + largo - 40.0, bajo)
	_punto(x + largo, y0)
	aguas.append([x + 20.0, x + largo - 20.0, bajo - 15.0])
	sin_pasto.append([x, x + largo])
	x += largo
	_llano(rng.randf_range(300, 500), false)


## Altura del suelo en px (NAN en un pozo).
func altura(px: float) -> float:
	for p in piezas:
		if px < p[0].x or px > p[p.size() - 1].x:
			continue
		for i in p.size() - 1:
			var a: Vector2 = p[i]
			var b: Vector2 = p[i + 1]
			if px >= a.x and px <= b.x:
				return a.y if b.x - a.x < 0.01 else lerpf(a.y, b.y, (px - a.x) / (b.x - a.x))
	return NAN


## Dónde apoyar algo de este ancho (igual que Escena._apoyo): en lo más bajo del suelo debajo
## de todo su ancho, así nada queda con un lado en el aire. NAN si una parte cae en un pozo o
## si queda a caballo de un escalón (un lado enterrado en la pared): ahí no se pone.
func apoyo(px: float, ancho: float, desnivel := 40.0) -> float:
	var bajo := -INF
	var alto := INF
	for f in [-0.5, -0.38, -0.2, 0.0, 0.2, 0.38, 0.5]:
		var h := altura(px + ancho * f)
		if is_nan(h):
			return NAN
		bajo = maxf(bajo, h)
		alto = minf(alto, h)
	return NAN if bajo - alto > desnivel else bajo


func _en_pozo(px: float, margen := 0.0) -> bool:
	for z in pozos:
		if px > z[0] - margen and px < z[1] + margen:
			return true
	return false


# ---------------- la escena editable ----------------

func _escena() -> Node2D:
	var mundo := Node2D.new()
	mundo.name = "Mundo"
	mundo.set_script(load("res://scripts/editor/mundo_editable.gd"))
	mundo.set("json_escena", CARPETA + "escena.json")
	var grupos := {}
	for g in ["Suelo", "Plantas", "Arboles", "Lianas", "Eventos", "Puntos"]:
		var n := Node2D.new()
		n.name = g
		mundo.add_child(n)
		n.owner = mundo
		grupos[g] = n

	var guion_suelo := load("res://scripts/editor/pieza_suelo.gd")
	for i in piezas.size():
		var p: Array = piezas[i]
		var s := Polygon2D.new()
		s.set_script(guion_suelo)
		s.name = "Suelo%d" % i
		var pts := PackedVector2Array(p)
		pts.append(Vector2(p[p.size() - 1].x, FONDO))
		pts.append(Vector2(p[0].x, FONDO))
		s.polygon = pts
		_poner(grupos["Suelo"], s, mundo)

	_plantas(grupos["Plantas"], mundo)

	var guion_arbol := load("res://scripts/editor/pieza_arbol.gd")
	for a in arboles:
		var s := Sprite2D.new()
		s.set_script(guion_arbol)
		s.name = "Arbol_%d" % int(a[0])
		s.texture = load("res://vegetacion/arboles/trepar_%d.png" % a[1])
		s.set("alto", a[2])
		s.set("espejo", a[3])
		var pie := apoyo(a[0], s.texture.get_width() * a[2] / s.texture.get_height() * 0.25)   # el ancho del tronco
		if is_nan(pie):
			continue
		s.position = Vector2(a[0], pie + 8.0)
		_poner(grupos["Arboles"], s, mundo)

	var guion_liana := load("res://scripts/editor/pieza_liana.gd")
	for l in lianas:
		var s := Node2D.new()
		s.set_script(guion_liana)
		s.name = "Liana_%d" % int(l[0])
		s.position = Vector2(l[0], l[1] - 1996.0)
		s.set("largo", 2000.0)
		_poner(grupos["Lianas"], s, mundo)

	if CON_ANIMALES:
		_eventos(grupos["Eventos"], mundo)

	var guion_punto := load("res://scripts/editor/pieza_punto.gd")
	var inicio := Node2D.new()
	inicio.set_script(guion_punto)
	inicio.name = "Inicio"
	inicio.set("clase", "Inicio")
	inicio.position = Vector2(300, altura(300) - 20.0)
	_poner(grupos["Puntos"], inicio, mundo)
	var luz := Node2D.new()
	luz.set_script(guion_punto)
	luz.name = "Luz_noche"
	luz.set("clase", "Luz")
	luz.set("valor", 1.0)
	luz.position = Vector2(0, 0)
	_poner(grupos["Puntos"], luz, mundo)
	var prueba := Node2D.new()
	prueba.set_script(guion_punto)
	prueba.name = "Prueba"
	prueba.set("clase", "Prueba")
	prueba.position = Vector2(1200, altura(1200) - 20.0)
	_poner(grupos["Puntos"], prueba, mundo)
	for c in controles:
		var s := Node2D.new()
		s.set_script(guion_punto)
		s.name = "Control_%d" % int(c[0])
		s.position = Vector2(c[0], c[1] - 10.0)
		_poner(grupos["Puntos"], s, mundo)
	return mundo


func _poner(padre: Node, n: Node, dueno: Node) -> void:
	padre.add_child(n)
	n.owner = dueno


func _planta(padre: Node, dueno: Node, ruta: String, px: float, alto: float, z: int, solido := false, viento := -1.0) -> void:
	var tex: Texture2D = load(ruta)
	var y := apoyo(px, tex.get_width() * alto / tex.get_height(), alto * 0.25)
	if is_nan(y):
		return
	var s := Sprite2D.new()
	s.set_script(load("res://scripts/editor/pieza_planta.gd"))
	s.name = "%s_%d" % [ruta.get_file().get_basename(), int(px)]
	s.texture = tex
	s.set("alto", alto)
	s.set("solido", solido)
	s.set("viento", viento)
	s.flip_h = rng.randf() < 0.5
	s.z_index = z
	s.position = Vector2(px, y + alto * 0.1)   # el pie hundido en el pasto
	_poner(padre, s, dueno)


func _plantas(padre: Node, dueno: Node) -> void:
	# Rocas y troncos que se trepan (sólidos, delante del niño no: z 5)
	for r in rocas:
		_planta(padre, dueno, "res://vegetacion/suelo/%s.png" % r[1], r[0], r[2], 5, true, 0.0)
	# Plantas a lo largo de todo el camino, sin tapar pozos ni el borde de los escalones
	var px := 200.0
	while px < LARGO:
		px += rng.randf_range(70, 230)
		if _en_pozo(px, 60.0) or _cerca_de_roca(px):
			continue
		var chica := rng.randf() < 0.55
		var nombre: String = PASTOS[rng.randi() % PASTOS.size()] if chica else PLANTAS[rng.randi() % PLANTAS.size()]
		var alto := rng.randf_range(35, 85) if chica else rng.randf_range(90, 230)
		var z := 7 if rng.randf() < 0.65 else 5    # unas delante del niño, otras detrás
		_planta(padre, dueno, "res://vegetacion/plantas/%s.png" % nombre, px, alto, z)
		if rng.randf() < 0.06:   # cada tanto, ramas o raíces sueltas en el piso
			_planta(padre, dueno, "res://vegetacion/suelo/%s.png" % SUELTOS[rng.randi() % SUELTOS.size()], px + 60.0, rng.randf_range(25, 45), 7, false, 0.0)


func _cerca_de_roca(px: float) -> bool:
	for r in rocas:
		if absf(px - r[0]) < 140.0:
			return true
	return false


func _eventos(padre: Node, dueno: Node) -> void:
	var guion := load("res://scripts/editor/pieza_evento.gd")
	var lista := []
	# Venados en el camino: pastan quietos y, cuando te acercás, huyen.
	var vx := 5000.0
	while vx < LARGO - FINAL - 2000.0:
		var donde := vx + 1100.0   # adelante, todavía fuera de la pantalla
		if not _en_pozo(donde, 500.0) and not is_nan(altura(donde)):
			lista.append(["venado_huye", vx, {"animal": "venado", "capa": "carril", "modo": "huir", "x": donde,
				"direccion": -1.0 if rng.randf() < 0.5 else 1.0}])
		vx += rng.randf_range(7000, 11000)
	# Animales lejanos que cruzan (de ambiente)
	var lx := 3000.0
	while lx < LARGO - FINAL:
		var animal: String = ["venado", "tapir", "aguara_guasu"][rng.randi() % 3]
		lista.append(["animal_lejos", lx, {"animal": animal, "capa": "lejos", "direccion": 1.0 if rng.randf() < 0.5 else -1.0}])
		lx += rng.randf_range(5000, 9000)
	for e in lista:
		var n := Node2D.new()
		n.set_script(guion)
		n.name = "%s_%d" % [e[0], int(e[1])]
		n.set("tipo", "animal")
		n.set("ajustes", e[2])
		n.position = Vector2(e[1], 0)
		_poner(padre, n, dueno)


# ---------------- escena.json ----------------

func _json() -> Dictionary:
	var m1: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://escenas/mundo_01/escena.json"))
	var capas: Array = m1["capas"].duplicate(true)
	for c in capas:
		match c["tipo"]:
			"fondo_total":
				c["repetir"] = true
			"luna":
				c["paralaje"] = 0.0    # la luna acompaña toda la noche
				c["x"] = 1500
			"silueta":
				c["repetir"] = int(ceil(LARGO * float(c.get("paralaje", 0.5)) / 3500.0)) + 2
			"niebla":
				if c.has("crece"):
					c.erase("crece")
					c["fuerza"] = 0.9
	var frente := []
	var fx := 900.0
	while fx < LARGO:
		var r := rng.randf()
		if r < 0.18:
			frente.append({"pieza": "res://vegetacion/frente/%s.png" % FRENTE_TRONCOS[rng.randi() % 3], "x": fx,
				"alto": 1600, "desde": "abajo", "desenfoque": 16, "viento": 4})
		elif r < 0.45:
			frente.append({"pieza": "res://vegetacion/frente/%s.png" % FRENTE_ARRIBA[rng.randi() % 3], "x": fx,
				"alto": rng.randf_range(380, 480), "desde": "arriba", "desenfoque": 10})
		else:
			frente.append({"pieza": "res://vegetacion/frente/%s.png" % FRENTE_ABAJO[rng.randi() % FRENTE_ABAJO.size()], "x": fx,
				"alto": rng.randf_range(330, 560), "desde": "abajo", "desenfoque": 13})
		fx += rng.randf_range(850, 1500)
	var lista_aguas := []
	for a in aguas:
		lista_aguas.append({"x0": a[0], "x1": a[1], "y": a[2]})
	var pasto: Dictionary = m1["pasto"].duplicate(true)
	pasto["sin"] = sin_pasto
	var fin := LARGO - 1500.0
	return {
		"nombre": "Mundo 2: la noche",
		"largo": LARGO,
		"capas": capas,
		"terreno": "",
		"pasto": pasto,
		"frente": {"paralaje": 1.4, "piezas": frente},
		"aguas": lista_aguas,
		"fogatas": [{"x": fin, "nota": "la fogata del Pombero (etapa 4)"}],
		"nota_mundo": "Generado por herramientas/generar_mundo_02.gd. Suelo, plantas, árboles, lianas, eventos y puntos están en mundo.tscn: se editan en Godot.",
	}
