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
			claros.append([float(o.get("x", 0)) - 130.0, float(o.get("x", 0)) + 130.0])
		elif o.get("tipo", "") == "frutal":   # debajo del frutal, pelado: se ven las frutas caídas
			claros.append([float(o.get("x", 0)) - 230.0, float(o.get("x", 0)) + 230.0])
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
				for cl in claros:
					if x >= float(cl[0]) and x <= float(cl[1]):
						return NAN
				return _sobre(borde, x)
			Matas.sembrar(self, c, borde[0].x, borde[borde.size() - 1].x, altura, _material(cfg),
				float(cfg.get("hundir", 0.12)))
	var al_paso := MatasAlPaso.new()   # las que el niño roza al pasar se mueven
	add_child(al_paso)
	al_paso.armar(self)


func _cfg_en(tramos: Array, x: float) -> Dictionary:
	for t in tramos:
		if x >= float(t[0]) and x < float(t[1]):
			return t[2]
	return {}


## La altura del borde en x (NAN fuera de él).
static func _sobre(borde: PackedVector2Array, x: float) -> float:
	for i in borde.size() - 1:
		var a := borde[i]
		var b := borde[i + 1]
		if x >= a.x and x <= b.x and b.x > a.x:
			return lerpf(a.y, b.y, (x - a.x) / (b.x - a.x))
	return NAN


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
