class_name CorridaY
extends RefCounted
## Mueve un mundo entero en alto, para que empiece a la altura donde termina el anterior sin
## tocar las posiciones guardadas en Godot. Lo usa Recorrido ("corrida_y" en escena.json).

## Listas con puntos [x, y] (las demás listas guardan medidas o posiciones en x).
const LISTAS_XY := ["piso", "suelo", "camino"]


static func aplicar(d: Dictionary, dy: float) -> void:
	if dy == 0.0:
		return
	for k in ["decorado", "arboles", "arboles_altos", "lianas", "aguas", "fogatas", "objetos", "eventos"]:
		if d.has(k):
			d[k] = d[k].map(func(o): return _pieza(o, dy))
	for p in d.get("suelo", []):
		var pts := PackedVector2Array()
		for v in p["puntos"]:
			pts.append(v + Vector2(0, dy))
		p["puntos"] = pts
	for k in ["puntos_control", "guardados", "hondo"]:
		for p in d.get(k, []):
			p[1] = float(p[1]) + dy
	if d.has("inicio"):
		d["inicio"][1] = float(d["inicio"][1]) + dy
	if d.has("prueba"):
		d["prueba"] += Vector2(0, dy)


static func _pieza(o: Dictionary, dy: float) -> Dictionary:
	var c: Dictionary = o.duplicate(true)
	for k in c:
		if k == "y" or String(k).ends_with("_y"):
			c[k] = c[k].map(func(v): return float(v) + dy) if c[k] is Array else float(c[k]) + dy
		elif c[k] is Dictionary:
			c[k] = _pieza(c[k], dy)
		elif k in LISTAS_XY and c[k] is Array:
			for p in c[k]:
				if p is Array and p.size() == 2:
					p[1] = float(p[1]) + dy
	return c
