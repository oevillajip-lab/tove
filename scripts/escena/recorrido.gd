class_name Recorrido
extends RefCounted
## Junta varios mundos en un solo recorrido continuo: cada mundo empieza donde termina el
## anterior (sin cortes ni fundidos). Lee el escena.json y el mundo.tscn de cada uno y corre
## todas sus x. El fondo, la luna y las capas son las del primer mundo; la hora sigue de
## corrido (los puntos de Luz de cada mundo, corridos). Lo que un mundo no define lo toma
## de escenas/base.json.

## Claves de los eventos que son posiciones en x (se corren con el mundo).
const LISTAS_X := ["zona", "bebedero", "comedero", "zona_lena", "refuerzos_x", "refugios_x"]

var inicios: Array[float] = []      # dónde empieza cada mundo
var alturas: Array[float] = []      # cuánto se corrió cada mundo en y ("corrida_y")
var prueba_inicio = null            # Vector2 del punto de Prueba activo (el primero que haya)


func unir(rutas: Array) -> Dictionary:
	var base := Carga.json("res://escenas/base.json")
	var res := {}
	var corrida := 0.0
	var corrida_y := 0.0             # un mundo con "corrida_y" se mueve en alto con todos los que siguen
	for i in rutas.size():
		var d := _leer(rutas[i], base)
		_sin_pared_final(d, i < rutas.size() - 1)
		corrida_y += float(d.get("corrida_y", 0.0))
		CorridaY.aplicar(d, corrida_y)
		alturas.append(corrida_y)
		d["largo"] = maxf(float(d.get("largo", 8000)), _fin_del_suelo(d["suelo"]))   # el suelo manda
		inicios.append(corrida)
		if res.is_empty():
			res = d.duplicate(true)
			for k in ["decorado", "arboles", "lianas", "eventos", "suelo", "aguas", "fogatas",
					"objetos", "puntos_control", "hora", "matas_tramos", "guardados", "arboles_altos", "hondos",
					"cruces_frente", "arboles_frente", "yvy_lejos"]:
				res[k] = []
			res["pasto"] = d.get("pasto", {}).duplicate(true)
			res["pasto"]["sin"] = []
			res["copas"] = d.get("copas", {}).duplicate(true)
			res["frente"] = {"paralaje": d.get("frente", {}).get("paralaje", 1.4), "piezas": []}
		var fin_antes := _alto_en(res["suelo"], corrida - 100.0)
		_sumar(res, d, corrida)
		for h in d.get("hondo", [[0.0, Escena.HONDO]]):   # desde qué x y a qué altura empieza lo oscuro
			res["hondos"].append([corrida + float(h[0]), float(h[1])])
		if i > 0 and corrida_y == 0.0:   # los corridos ya vienen a la altura justa (o con su subida)
			_rampa(res, corrida, fin_antes, _alto_en(d["suelo"], 600.0))
		# las matas del camino son de cada mundo (uno puede no tenerlas: "matas_camino": {})
		# y suman las especies de flora de ese mundo ("flora": ["b02", ...], vegetacion/flora/<id>)
		var matas: Dictionary = d.get("matas_camino", {}).duplicate(true)
		if not matas.is_empty():
			matas["carpetas"] = matas.get("carpetas", ["res://vegetacion/plantas"]) + d.get("flora", []).map(
				func(e): return "res://vegetacion/flora/" + e)
		for z in d.get("matas_zonas", []):   # un pedazo del mundo con otras matas: [x0, x1, cambios]
			var otras: Dictionary = d.get("matas_camino", {}).duplicate(true)
			otras.merge(z[2], true)
			res["matas_tramos"].append([corrida + float(z[0]), corrida + float(z[1]), otras])
		res["matas_tramos"].append([corrida, corrida + float(d["largo"]), matas])
		corrida += float(d.get("largo", 8000))
	res["largo"] = corrida
	var alto := 0.0                      # hasta dónde sube la cámara: lo más alto del suelo y más
	for p in res["suelo"]:
		for v in p["puntos"]:
			alto = minf(alto, v.y)
	for a in res["arboles"] + res["arboles_altos"]:
		alto = minf(alto, float(a.get("y", 900)) - float(a.get("alto", 500)))
	res["arriba"] = alto - 700.0
	return res


## Un mundo: su escena.json, lo que falte de la base y las piezas de su mundo.tscn.
func _leer(ruta: String, base: Dictionary) -> Dictionary:
	var d := Carga.json(ruta)
	for k in base:
		if not d.has(k):
			d[k] = base[k]
	var ruta_mundo := ruta.get_base_dir().path_join("mundo.tscn")
	if not ResourceLoader.exists(ruta_mundo):
		return d
	var m: Node = load(ruta_mundo).instantiate()
	# Esta instancia es temporal. Al leer cada pieza incluimos también el
	# desplazamiento del grupo, por ejemplo al mover Arboles entero en Godot.
	for grupo in ["Suelo", "Plantas", "Arboles", "ArbolesAltos", "Lianas", "Eventos", "Puntos"]:
		var padre := m.get_node_or_null(grupo) as Node2D
		if padre == null or padre.position == Vector2.ZERO:
			continue
		for pieza in padre.get_children():
			if pieza is Node2D:
				pieza.position += padre.position
		padre.position = Vector2.ZERO
	d["decorado"] = _piezas(m, "Plantas")
	# solo árboles del arte: otra imagen puesta en Arboles por error no traba el juego (se avisa)
	d["arboles"] = _piezas(m, "Arboles").filter(func(a):
		var ok := ResourceLoader.exists("res://vegetacion/arboles/%s.png" % a["pieza"])
		if not ok:
			push_warning("En Arboles hay una imagen que no es un árbol (%s): pasala a Plantas" % a["pieza"])
		return ok)
	d["lianas"] = _piezas(m, "Lianas")
	d["suelo"] = _piezas(m, "Suelo")
	d["arboles_altos"] = _piezas(m, "ArbolesAltos")
	if m.has_node("Eventos"):
		var evs := _piezas(m, "Eventos")
		if not evs.is_empty():
			d["eventos"] = d.get("eventos", []) + evs
	_puntos(m, d)
	m.free()
	return d


## El suelo de un mundo, como lista de piezas (las del mundo.tscn o las del SVG).
## Si no es el último, se le saca la pared que cierra el final: el recorrido sigue.
func _sin_pared_final(d: Dictionary, sigue: bool) -> void:
	if d.get("suelo", []).is_empty() and d.get("terreno", "") != "":
		d["suelo"] = Svg.poligonos(d["terreno"])
	if not sigue:
		return
	var largo := float(d.get("largo", 8000))
	d["suelo"] = d["suelo"].filter(func(p):
		var arriba := INF
		var desde := INF
		for v in p["puntos"]:
			arriba = minf(arriba, v.y)
			desde = minf(desde, v.x)
		return not (arriba < 100.0 and desde > largo - 400.0))


## Hasta dónde llega el suelo de un mundo (a veces pasa del "largo" del JSON).
func _fin_del_suelo(suelo: Array) -> float:
	var x := 0.0
	for p in suelo:
		for v in p["puntos"]:
			x = maxf(x, v.x)
	return x


## La superficie del suelo en x: lo más alto de los bordes de las piezas que pasan por ahí.
func _alto_en(suelo: Array, x: float) -> float:
	var y := INF
	for p in suelo:
		var pts: PackedVector2Array = p["puntos"]
		for i in pts.size():
			var a := pts[i]
			var b := pts[(i + 1) % pts.size()]
			if a.x != b.x and x >= minf(a.x, b.x) and x <= maxf(a.x, b.x):
				var h := lerpf(a.y, b.y, (x - a.x) / (b.x - a.x))
				if h > 100.0:
					y = minf(y, h)
	return y


## Entre un mundo y el siguiente, si el suelo no queda a la misma altura: una loma que
## baja (o sube) suave, con pasto, para que el camino siga sin escalón.
func _rampa(res: Dictionary, x: float, y_antes: float, y_despues: float) -> void:
	if y_antes == INF or y_despues == INF or absf(y_antes - y_despues) < 20.0:
		return
	var largo := maxf(500.0, absf(y_despues - y_antes) * 1.8)   # pendiente que se camina (< 30°)
	var pts := PackedVector2Array()
	var pasos := 12
	for k in pasos + 1:
		var f := float(k) / pasos
		pts.append(Vector2(x - 120.0 + largo * f, lerpf(y_antes, y_despues, smoothstep(0.0, 1.0, f))))
	var fondo := maxf(1500.0, maxf(y_antes, y_despues) + 700.0)   # siempre por debajo de la loma
	pts.append(Vector2(x - 120.0 + largo, fondo))
	pts.append(Vector2(x - 120.0, fondo))
	res["suelo"].append({"puntos": pts, "pasto": true, "dibujo": true, "resbala": false})


func _piezas(m: Node, grupo: String) -> Array:
	var res := []
	if m.has_node(grupo):
		for p in m.get_node(grupo).get_children():
			if p.has_method("datos"):
				res.append(p.datos())
	return res


func _puntos(m: Node, d: Dictionary) -> void:
	if not m.has_node("Puntos"):
		return
	var control := []
	var luz := []
	for p in m.get_node("Puntos").get_children():
		if not p is PiezaPunto:
			continue
		match p.clase:
			"Control": control.append([p.position.x, p.position.y])
			"Inicio": d["inicio"] = [p.position.x, p.position.y]
			"Prueba":
				if p.activo and prueba_inicio == null:
					d["prueba"] = p.position
			"Luz": luz.append([p.position.x, p.valor])
			"Guardar": d.get_or_add("guardados", []).append([p.position.x, p.position.y])
	control.sort_custom(func(a, b): return a[0] < b[0])
	luz.sort_custom(func(a, b): return a[0] < b[0])
	if not control.is_empty():
		d["puntos_control"] = control
	if not luz.is_empty():
		d["hora"] = luz


## Agrega un mundo al recorrido, corrido en x.
func _sumar(res: Dictionary, d: Dictionary, dx: float) -> void:
	for p in d.get("decorado", []):
		var c: Dictionary = p.duplicate()
		c["x"] = float(c["x"]) + dx
		res["decorado"].append(c)
	for o in d.get("objetos", []):
		res["objetos"].append(_evento(o, dx))   # sus x (destino_x incluido) se corren
	for f in d.get("fogatas", []):
		res["fogatas"].append(_evento(f, dx))   # su zona_lena también se corre
	for k in ["arboles", "lianas", "arboles_altos"]:
		for p in d.get(k, []):
			var c: Dictionary = p.duplicate()
			c["x"] = float(c.get("x", 0)) + dx
			res[k].append(c)
	for p in d.get("suelo", []):
		var c: Dictionary = p.duplicate()
		var pts := PackedVector2Array()
		for v in c["puntos"]:
			pts.append(v + Vector2(dx, 0))
		c["puntos"] = pts
		res["suelo"].append(c)
	for a in d.get("aguas", []):
		var c: Dictionary = a.duplicate()
		c["x0"] = float(a["x0"]) + dx
		c["x1"] = float(a["x1"]) + dx
		res["aguas"].append(c)
	for e in d.get("eventos", []):
		res["eventos"].append(_evento(e, dx))
	for c in d.get("cruces_frente", []):
		res["cruces_frente"].append(_evento(c, dx))
	for x in d.get("arboles_frente", []):
		res["arboles_frente"].append(float(x) + dx)
	if d.has("talado"):
		res["talado"] = d["talado"].map(func(x): return float(x) + dx)
	for n in d.get("niebla", []):       # la niebla de la noche sigue creciendo: [x, fuerza]
		for c in res["capas"]:
			if c.has("crece"):
				c["crece"].append([float(n[0]) + dx, n[1]])
	for x in d.get("yvy_lejos", []):
		res["yvy_lejos"].append(float(x) + dx)
	for p in d.get("puntos_control", []):
		res["puntos_control"].append([float(p[0]) + dx, p[1]])
	for g in d.get("guardados", []):
		res["guardados"].append([float(g[0]) + dx, g[1]])
	for h in d.get("hora", []):
		res["hora"].append([float(h[0]) + dx, h[1]])
	for r in d.get("pasto", {}).get("sin", []):
		res["pasto"]["sin"].append([float(r[0]) + dx, float(r[1]) + dx])
	for e in d.get("eventos", []):
		if e.get("tipo", "") == "estacas":      # las puntas se ven: ahí no hay pasto que las tape
			for m in e["montones"]:
				var ex := float(e["x"]) + float(m) + dx
				res["pasto"]["sin"].append([ex - 120.0, ex + 95.0])
	var fr: Dictionary = d.get("frente", {})
	var k := float(res["frente"]["paralaje"]) / float(fr.get("paralaje", res["frente"]["paralaje"]))
	for p in fr.get("piezas", []):   # el frente se mueve con su paralaje: se corre en su espacio
		var c: Dictionary = p.duplicate()
		c["x"] = float(c["x"]) * k + dx * float(res["frente"]["paralaje"])
		res["frente"]["piezas"].append(c)
	for nombre in d.get("copas", {}):
		res["copas"][nombre] = d["copas"][nombre]
	if d.has("prueba") and prueba_inicio == null:
		prueba_inicio = d["prueba"] + Vector2(dx, 0)


func _evento(e: Dictionary, dx: float) -> Dictionary:
	var c: Dictionary = e.duplicate(true)
	for k in c:
		if k in LISTAS_X and c[k] is Array:
			c[k] = c[k].map(func(v): return float(v) + dx)
		elif k == "x" or String(k).ends_with("_x"):
			c[k] = float(c[k]) + dx
		elif k in ["sueltos", "arboles", "tierras"] and c[k] is Array and not c[k].is_empty() and c[k][0] is Dictionary:   # cada uno con su propia x
			c[k] = c[k].map(func(t): return _evento(t, dx))
		elif k == "cerco":
			c[k] = _evento(c[k], dx)
	return c
