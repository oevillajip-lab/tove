extends SceneTree
## Lo común de los generadores de tramos: abre el mundo.tscn que ya está (con lo que Oscar movió) y le AGREGA piezas;
## no toca las que hay. Un tramo que ya fue agregado no se vuelve a agregar (sus piezas llevan su prefijo).

const SUELO := preload("res://scripts/editor/pieza_suelo.gd")
const ARBOL := preload("res://scripts/editor/pieza_arbol.gd")
const PLANTA := preload("res://scripts/editor/pieza_planta.gd")
const LIANA := preload("res://scripts/editor/pieza_liana.gd")
const PUNTO := preload("res://scripts/editor/pieza_punto.gd")
const MUNDO := preload("res://scripts/editor/mundo_editable.gd")
const GRUPOS := ["Suelo", "ArbolesAltos", "Plantas", "Arboles", "Lianas", "Eventos", "Puntos"]

var raiz: Node2D
var prefijo := ""
var _n := 0
var _pisos: Array[PackedVector2Array] = []


## nuevo: empieza el mundo de cero. rehacer (--rehacer): saca primero lo que este mismo tramo había puesto.
func abrir(ruta: String, tramo: String, nuevo := false) -> bool:
	prefijo = tramo
	if nuevo:
		raiz = MUNDO.new()
		raiz.name = "Mundo"
		raiz.json_escena = ruta.get_base_dir().path_join("escena.json")
		for g in GRUPOS:
			var n := Node2D.new()
			n.name = g
			raiz.add_child(n)
			n.owner = raiz
		return true
	raiz = load(ruta).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	for g in raiz.get_children():
		for p in g.get_children():
			if String(p.name).begins_with(tramo + "_"):
				if not "--rehacer" in OS.get_cmdline_user_args():
					push_error("El tramo %s ya está puesto (--rehacer lo saca y lo pone de nuevo)" % tramo)
					return false
				g.remove_child(p)
				p.free()
	for p in raiz.get_node("Suelo").get_children():
		_pisos.append(p.polygon)
	return true


func guardar(ruta: String) -> void:
	var e := PackedScene.new()
	e.pack(raiz)
	print("guardado ", ruta, " ", ResourceSaver.save(e, ruta), " · piezas ", _n)
	raiz.free()


func _poner(grupo: String, n: Node, nombre: String) -> void:
	_n += 1
	if n is Node2D and not n.position.is_finite():     # una pieza en el infinito rompe los choques de todo el juego
		push_error("%s no tiene suelo debajo: ponelo antes que la pieza" % nombre)
	n.name = "%s_%s_%d" % [prefijo, nombre, _n]
	raiz.get_node(grupo).add_child(n)
	n.owner = raiz


## Un pedazo de suelo: puntos [x, y] de arriba; entre ellos, curvas suaves y ondulaciones chicas (nunca recto).
## Un escalón (dos puntos con casi la misma x) queda como pared. fondo: hasta dónde baja la tierra.
func suelo(nombre: String, arriba: Array, fondo: float, onda := 9.0, opciones := {}) -> void:
	var pts := PackedVector2Array()
	var ini := float(arriba[0][0])
	var fin := float(arriba[-1][0])
	for i in arriba.size():
		var a := Vector2(arriba[i][0], arriba[i][1])
		pts.append(a)
		if i + 1 == arriba.size():
			break
		var b := Vector2(arriba[i + 1][0], arriba[i + 1][1])
		var largo := b.x - a.x
		if largo < 90.0:
			continue
		var pasos := int(largo / 48.0)
		for k in range(1, pasos):
			var f := float(k) / pasos
			var x := lerpf(a.x, b.x, f)
			var borde := minf(1.0, minf(x - ini, fin - x) / 120.0) * minf(1.0, minf(f, 1.0 - f) * largo / 90.0)
			pts.append(Vector2(x, lerpf(a.y, b.y, smoothstep(0.0, 1.0, f) if absf(b.y - a.y) > 40.0 else f)
				+ onda * borde * (sin(x * 0.0163) + 0.7 * sin(x * 0.0391 + 1.3) + 0.35 * sin(x * 0.083))))
	if opciones.get("gastado", true):         # bordes de barranco gastados: nunca una esquina viva
		pts.append_array([pts[-1] + Vector2(9, 11), pts[-1] + Vector2(14, 34)])
		pts = PackedVector2Array([pts[0] + Vector2(-14, 34), pts[0] + Vector2(-9, 11)]) + pts
	pts.append(Vector2(fin + 6, fondo))
	pts.append(Vector2(ini - 6, fondo))
	_pisos.append(pts)
	var s := Polygon2D.new()
	s.set_script(SUELO)
	s.polygon = pts
	for k in opciones:
		if k != "gastado":
			s.set(k, opciones[k])
	_poner("Suelo", s, nombre)


## Un pedazo de tierra de cualquier forma (un cerro, un techo, las paredes de una grieta).
func roca(nombre: String, puntos: Array, pasto := true) -> void:
	var s := Polygon2D.new()
	s.set_script(SUELO)
	s.polygon = PackedVector2Array(puntos.map(func(p): return Vector2(p[0], p[1])))
	s.pasto = pasto
	if Geometry2D.triangulate_polygon(s.polygon).is_empty():
		push_error("%s se cruza consigo misma" % nombre)
	_pisos.append(s.polygon)
	_poner("Suelo", s, nombre)


## La superficie en x (la más alta de las que pasan por ahí, por debajo de "desde").
func piso(x: float, desde := -INF) -> float:
	var y := INF
	for pts in _pisos:
		for i in pts.size():
			var a := pts[i]
			var b := pts[(i + 1) % pts.size()]
			if a.x < b.x and x >= a.x and x <= b.x:          # solo bordes de arriba (van a la derecha)
				var h := lerpf(a.y, b.y, (x - a.x) / (b.x - a.x))
				if h > desde:
					y = minf(y, h)
	return y


## Lo más bajo del suelo bajo una pieza de este ancho: ningún lado queda en el aire.
func apoyo(x: float, medio: float, desde := -INF) -> float:
	var y := -INF
	for f in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		var h := piso(x + medio * f, desde)
		if h < INF and h < piso(x, desde) + 90.0:
			y = maxf(y, h)
	return y


func arbol(pieza: String, x: float, alto: float, espejo := false, hundir := 0.1, ramas := true, desde := -INF) -> Sprite2D:
	var s := Sprite2D.new()
	s.set_script(ARBOL)
	s.texture = load("res://vegetacion/arboles/%s.png" % pieza)
	s.alto = alto
	s.espejo = espejo
	s.ramas = ramas
	s.scale = Vector2.ONE * alto / s.texture.get_height()
	s.position = Vector2(x, apoyo(x, alto * 0.08, desde) + alto * hundir)
	_poner("Arboles", s, pieza)
	return s


## opciones: solido, solo_arriba, escalable, viento, ancho, rotation, z_index, y (si va a mano).
func planta(ruta: String, x: float, alto: float, hundir := 0.12, opciones := {}, desde := -INF) -> Sprite2D:
	var s := Sprite2D.new()
	s.set_script(PLANTA)
	s.texture = load("res://" + ruta)
	s.alto = alto
	var k := alto / s.texture.get_height()
	s.scale = Vector2.ONE * k
	s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height())
	s.position = Vector2(x, apoyo(x, s.texture.get_width() * k * 0.4, desde) + alto * hundir)
	for o in opciones:
		if o == "y":
			s.position.y = opciones[o]
		else:
			s.set(o, opciones[o])
	_poner("Plantas", s, ruta.get_file().get_basename())
	return s


## punta: a qué altura termina la liana; el amarre queda "sube" px más arriba (fuera de cuadro si es largo).
func liana(x: float, punta: float, largo: float, trepable := true) -> void:
	var l := Node2D.new()
	l.set_script(LIANA)
	l.position = Vector2(x, punta - largo)
	l.largo = largo
	l.trepable = trepable
	_poner("Lianas", l, "liana")


func control(x: float, clase := "Control", y := INF) -> void:
	var p := Node2D.new()
	p.set_script(PUNTO)
	p.clase = clase
	p.position = Vector2(x, piso(x) if y == INF else y)
	_poner("Puntos", p, "control")


## Una palmera: x es donde está el pie de su tronco (el dibujo inclinado se corre solo).
func palmera(cual: int, x: float, alto: float, espejo := false) -> Sprite2D:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://vegetacion/arboles/pindo_%d.json" % cual))
	var tex: Texture2D = load("res://vegetacion/arboles/pindo_%d.png" % cual)
	var corre := (float(d["tronco"][-1][0]) - tex.get_width() / 2.0) * alto / tex.get_height()
	var s := arbol("pindo_%d" % cual, x, alto, espejo, 0.08)     # apoyada donde pisa el tronco
	s.position.x = x + (corre if espejo else -corre)
	return s
