extends SceneTree
## Pasa el mundo 1 (escena.json + terreno.svg) a una escena editable: mundo.tscn.
## Una sola vez: después el mundo se edita en Godot y esto no se vuelve a usar.
## godot --headless --path . --script herramientas/hacer_mundo.gd

const JSON_RUTA := "res://escenas/mundo_01/escena.json"
const SALIDA := "res://escenas/mundo_01/mundo.tscn"


func _init() -> void:
	_hacer.call_deferred()


func _hacer() -> void:
	var e := Escena.new()
	root.add_child(e)
	e.cargar([JSON_RUTA])
	await physics_frame
	await physics_frame
	var mundo := Node2D.new()
	mundo.name = "Mundo"
	var suelo := _grupo(mundo, "Suelo")
	var arboles := _grupo(mundo, "Arboles")
	var plantas := _grupo(mundo, "Plantas")
	var lianas := _grupo(mundo, "Lianas")
	var i := 0
	for p in Svg.poligonos(e.datos.get("terreno", "")):
		var s := PiezaSuelo.new()
		s.name = "Suelo%d" % i
		s.polygon = p["puntos"]
		s.pasto = p["pasto"]
		s.dibujo = p["dibujo"]
		s.resbala = p["resbala"]
		_poner(suelo, s, mundo)
		i += 1
	for a in e.datos.get("arboles", []):
		var t := PiezaArbol.new()
		t.texture = load("res://vegetacion/arboles/%s.png" % a.get("pieza", "trepar_1"))
		t.alto = float(a.get("alto", 500))
		t.espejo = bool(a.get("espejo", false))
		t.ramas = bool(a.get("ramas", true))
		var y := float(a["y"]) if a.has("y") else e.terreno.altura_en(float(a["x"]))
		t.position = Vector2(float(a["x"]), y + float(a.get("hundir", t.alto * 0.07)))
		t.name = "%s_%d" % [a.get("pieza", "arbol"), int(a["x"])]
		_poner(arboles, t, mundo)
	for d in e.datos.get("decorado", []):
		var p := PiezaPlanta.new()
		p.texture = load(d["pieza"])
		p.alto = float(d.get("alto", 80))
		p.ancho = float(d.get("ancho", 0.0))
		p.viento = float(d.get("viento", -1.0))
		p.z_index = int(d.get("z", 7))
		var ancho: float = p.texture.get_width() * p.scale.x
		var y := float(d["y"]) if d.has("y") else e._apoyo(float(d["x"]), ancho)
		if is_nan(y):
			continue
		p.position = Vector2(float(d["x"]), y + p.alto * float(d.get("hundir", 0.1)))
		p.name = "%s_%d" % [String(d["pieza"]).get_file().get_basename(), int(d["x"])]
		_poner(plantas, p, mundo)
	for l in e.datos.get("lianas", []):
		var li := PiezaLiana.new()
		li.position = Vector2(float(l["x"]), float(l["y"]))
		li.largo = float(l.get("largo", 300))
		li.name = "Liana_%d" % int(l["x"])
		_poner(lianas, li, mundo)
	var ps := PackedScene.new()
	ps.pack(mundo)
	print("guardar: ", ResourceSaver.save(ps, SALIDA), " suelo ", suelo.get_child_count(), " arboles ", arboles.get_child_count(), " plantas ", plantas.get_child_count())
	quit()


func _grupo(mundo: Node2D, nombre: String) -> Node2D:
	var g := Node2D.new()
	g.name = nombre
	mundo.add_child(g)
	g.owner = mundo
	return g


func _poner(grupo: Node, n: Node, mundo: Node) -> void:
	grupo.add_child(n, true)
	n.owner = mundo
