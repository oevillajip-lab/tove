class_name BaseCamino
extends Node2D
## La base del camino de cada mundo (escenas/base.json o su escena.json, "matas_camino"):
## matas negras bajas sobre el borde de arriba de cada pedazo de suelo (también los pisos
## de arriba: salientes, terrazas), delante de personajes y animales. Tapan patas y buena
## parte del cuerpo. No se ponen en pozos ni en el agua.

const SHADER := preload("res://shaders/silueta.gdshader")


## tramos: [[x0, x1, cfg], ...], uno por mundo del recorrido.
func armar(tramos: Array, escena: Escena) -> void:
	z_index = 8                         # como el pasto: delante del niño y los animales
	# despejar matas delante de pedreras y obstáculos sólidos para que se vean claros
	var claros: Array = []
	for o in escena.datos.get("objetos", []):
		if o.get("tipo", "") == "pedrera":
			claros.append([float(o.get("x", 0)) - 260.0, float(o.get("x", 0)) + 260.0])   # pocas matas: se ven las piedritas
		elif o.get("tipo", "") == "tronco_atado":   # lo que se empuja, a la vista
			claros.append([float(o["x"]) - 110.0, float(o["x"]) + 60.0])
		elif o.get("tipo", "") == "tapires_matorral":   # el ramerío y sus restos en el suelo
			claros.append([float(o["matorral_x"]) - 130.0, float(o["matorral_x"]) + 300.0])
		elif o.get("tipo", "") == "tronco_rio":
			claros.append([float(o["inicio_x"]) - 250.0, float(o["x"])])
		elif o.get("tipo", "") == "roca_teju":   # la liana de la que se tira y el lugar donde cae la roca
			claros.append([float(o["arbol_x"]) - 240.0, float(o["x"]) + 60.0])
	for e in escena.datos.get("eventos", []):
		if e.get("tipo", "") == "apertura":   # donde cae el niño al comienzo: se lo ve tirado
			claros.append([470.0, 680.0])
		elif e.get("tipo", "") == "estacas":   # las puntas, a la vista
			for m in e["montones"]:
				claros.append([float(e["x"]) + float(m) - 170.0, float(e["x"]) + float(m) + 130.0])
	for d in escena.datos.get("decorado", []):
		if d.get("solido", false) and not d.get("resbala", false):
			var dx := float(d.get("x", 0))
			var radio := maxf(55.0, float(d.get("alto", 80)) * 0.6)
			claros.append([dx - radio, dx + radio])
	var n := 0
	for p in escena.datos.get("suelo", []):
		if not p.get("pasto", true):
			continue
		for borde in Terreno._tramos_de_arriba(p["puntos"]):
			var cfg := _cfg_en(tramos, borde[0].x)
			if cfg.is_empty():
				continue
			var c := cfg.duplicate()
			c["semilla"] = int(cfg.get("semilla", 7)) + n   # cada borde, sus propias matas
			n += 1
			var altura := func(x: float) -> float:
				if escena.agua_en(x) != null:
					return NAN
				return NAN if _en_claro(claros, x) else _sobre(borde, x)
			Matas.sembrar(self, c, borde[0].x, borde[borde.size() - 1].x, altura, _material(cfg),
				float(cfg.get("hundir", 0.12)))
	_al_pie_de_arboles(tramos, escena, claros)
	var al_paso := MatasAlPaso.new()   # las que el niño roza al pasar se mueven
	add_child(al_paso)
	al_paso.armar(self)


func _cfg_en(tramos: Array, x: float) -> Dictionary:
	for t in tramos:
		if x >= float(t[0]) and x < float(t[1]):
			return t[2]
	return {}


static func _en_claro(claros: Array, x: float) -> bool:
	return claros.any(func(cl): return x >= float(cl[0]) and x <= float(cl[1]))


## La altura del borde en x (NAN fuera de él).
static func _sobre(borde: PackedVector2Array, x: float) -> float:
	for i in borde.size() - 1:
		var a := borde[i]
		var b := borde[i + 1]
		if x >= a.x and x <= b.x and b.x > a.x:
			return lerpf(a.y, b.y, (x - a.x) / (b.x - a.x))
	return NAN


## Árboles que se trepan con raíces grandes: no se entierran más (bajarían sus ramas), así que
## matas más altas al pie tapan las raíces que asoman.
func _al_pie_de_arboles(tramos: Array, escena: Escena, claros: Array) -> void:
	for a in escena.datos.get("arboles", []):
		var frac := Arbol.raices(a["pieza"])
		if not a.get("ramas", true) or frac <= 0.18:
			continue
		var cfg := _cfg_en(tramos, float(a["x"]))
		if cfg.is_empty():
			continue
		var alto := float(a.get("alto", 500))
		var asoma := (frac - 0.16) * alto + 25.0
		var c := cfg.duplicate()
		c["alto"] = [asoma * 1.2, asoma * 1.8]
		c["separacion"] = [35, 70]
		c["semilla"] = int(a["x"])
		var desde := float(a.get("y", -200.0)) - 300.0
		var x := float(a["x"])
		var altura := func(mx: float) -> float:   # en un claro, solo pegadas al tronco
			if absf(mx - x) > alto * 0.12 and _en_claro(claros, mx):
				return NAN
			return escena.terreno.altura_en(mx, desde)
		Matas.sembrar(self, c, x - alto * 0.22, x + alto * 0.22, altura, _material(cfg), 0.1)


var _materiales := {}


func _material(cfg: Dictionary) -> ShaderMaterial:
	var v := float(cfg.get("viento", 8.0))
	if not _materiales.has(v):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("color", Color.BLACK)
		m.set_shader_parameter("viento", v)
		m.set_shader_parameter("ondas_x", 1.0)
		_materiales[v] = m
	return _materiales[v]
