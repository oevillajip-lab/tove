extends SceneTree
## Agrega a mundo.tscn los eventos, puntos de control, inicio, prueba y luz que
## estaban en escena.json. Una sola vez. godot --headless --path . --script herramientas/hacer_eventos.gd

const JSON_RUTA := "res://escenas/mundo_01/escena.json"
const MUNDO := "res://escenas/mundo_01/mundo.tscn"
# qué valores de cada evento son lugares (se vuelven marcas para arrastrar)
const MARCAS := {
	"apertura": ["entrada_x", "parada_x", "retirada_x"],
	"manada": ["desde_x", "bebedero.0", "bebedero.1", "comedero.0", "comedero.1"],
	"jaguar": ["jasy_x"],
	"luna": ["arbol_x"],
	"arbol_cae": ["x", "pared"],
}
const VISTAS := {
	"jaguar/jasy_x": ["res://personajes/jasy_jatere/aparecer/41.png", 118.0],
	"luna/arbol_x": ["res://vegetacion/frente/arbol_seco.png", 650.0],
}
const SOBRAN := {"jaguar": ["arbol_x", "pared_x"]}   # valores viejos que ya no se usan


func _init() -> void:
	_hacer.call_deferred()


func _hacer() -> void:
	var e := Escena.new()
	root.add_child(e)
	e.cargar([JSON_RUTA])
	await physics_frame
	await physics_frame
	var datos := Carga.json(JSON_RUTA)
	var mundo: Node2D = load(MUNDO).instantiate()
	for viejo in ["Eventos", "Puntos"]:
		if mundo.has_node(viejo):
			mundo.get_node(viejo).free()
	var eventos := _grupo(mundo, "Eventos")
	var puntos := _grupo(mundo, "Puntos")
	for ev in datos.get("eventos", []):
		var tipo := String(ev["tipo"])
		var p := PiezaEvento.new()
		p.tipo = tipo
		p.position = Vector2(float(ev.get("disparo_x", 0)), 0)
		var aj: Dictionary = ev.duplicate(true)
		for k in ["tipo", "disparo_x"] + MARCAS.get(tipo, []) + SOBRAN.get(tipo, []):
			aj.erase(k)
		if tipo == "arbol_cae":
			aj.erase("pared_x")
			aj.erase("pared_y")
		p.ajustes = aj
		p.name = "%s_%d" % [tipo, int(p.position.x)]
		_poner(eventos, p, mundo)
		for clave in MARCAS.get(tipo, []):
			var m := PiezaMarca.new()
			m.clave = clave
			var gx: float
			var gy := NAN
			if clave == "pared":
				gx = float(ev["pared_x"])
				gy = float(ev["pared_y"])
			elif "." in clave:
				var partes: PackedStringArray = clave.split(".")
				gx = float(ev[partes[0]][int(partes[1])])
			else:
				gx = float(ev[clave])
			if is_nan(gy):
				gy = e.terreno.altura_en(gx)
				if is_nan(gy):
					gy = 900.0
			m.position = Vector2(gx, gy) - p.position
			var vk := "%s/%s" % [tipo, clave]
			if tipo == "arbol_cae" and clave == "x":
				m.vista = load("res://vegetacion/arboles/%s.png" % ev.get("pieza", "gigante"))
				m.vista_alto = float(ev.get("alto", 2000))
			elif VISTAS.has(vk):
				m.vista = load(VISTAS[vk][0])
				m.vista_alto = VISTAS[vk][1]
			m.name = clave.replace(".", "_")
			p.add_child(m)
			m.owner = mundo
	for c in datos.get("puntos_control", []):
		_punto(puntos, mundo, "Control", Vector2(c[0], c[1]))
	var ini: Array = datos.get("inicio", [700, 900])
	_punto(puntos, mundo, "Inicio", Vector2(ini[0], ini[1]))
	var pr := _punto(puntos, mundo, "Prueba", Vector2(18000, 890))
	pr.activo = false
	for h in datos.get("hora", []):
		var l := _punto(puntos, mundo, "Luz", Vector2(h[0], 300))
		l.valor = float(h[1])
	mundo.set_script(load("res://scripts/editor/mundo_editable.gd"))   # el cielo claro detrás, en el editor
	var ps := PackedScene.new()
	ps.pack(mundo)
	print("guardar: ", ResourceSaver.save(ps, MUNDO), " eventos ", eventos.get_child_count(), " puntos ", puntos.get_child_count())
	quit()


func _punto(grupo: Node, mundo: Node, clase: String, pos: Vector2) -> PiezaPunto:
	var p := PiezaPunto.new()
	p.clase = clase
	p.position = pos
	p.name = "%s_%d" % [clase, int(pos.x)]
	_poner(grupo, p, mundo)
	return p


func _grupo(mundo: Node2D, nombre: String) -> Node2D:
	var g := Node2D.new()
	g.name = nombre
	mundo.add_child(g)
	g.owner = mundo
	return g


func _poner(grupo: Node, n: Node, mundo: Node) -> void:
	grupo.add_child(n, true)
	n.owner = mundo
