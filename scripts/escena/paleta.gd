class_name Paleta
## Colores del fondo según la hora, mezclando entre las paradas de escenas/paleta.json.
## Lo de atrás (cielo, monte, árboles, base lejana, niebla) cambia junto;
## el camino, el niño y el frente quedan siempre negros.

const RUTA := "res://escenas/paleta.json"

static var _paradas: Array = []


## Devuelve {clave: Color o float} para una hora entre 0 y 1.
static func en(hora: float) -> Dictionary:
	if _paradas.is_empty():
		_paradas = Carga.json(RUTA).get("paradas", [])
	var a: Dictionary = _paradas[0]
	var b: Dictionary = _paradas[_paradas.size() - 1]
	for i in _paradas.size() - 1:
		if hora <= float(_paradas[i + 1]["hora"]):
			a = _paradas[i]
			b = _paradas[i + 1]
			break
	var t := clampf(inverse_lerp(float(a["hora"]), float(b["hora"]), hora), 0.0, 1.0)
	var res := {}
	for k in a:
		if k == "hora":
			continue
		if a[k] is String:
			res[k] = Color(a[k]).lerp(Color(b[k]), t)
		else:
			res[k] = lerpf(float(a[k]), float(b[k]), t)
	return res
