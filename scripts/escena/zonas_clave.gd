class_name ZonasClave
extends RefCounted
## Los lugares del camino donde el jugador tiene que ver bien: árboles que se trepan, lianas, charcos, pozos y
## escalones, rocas y troncos que se saltan, puzles y encuentros. Lo gigante y desenfocado de adelante (Frente) nunca
## se pone ahí: se corre al claro más cercano, aunque Oscar mueva las piezas en Godot. Regla de Oscar (23/12).

const PASO := 40.0
const ESCALON := 24.0            # px de desnivel en PASO: más que eso ya no es suelo parejo
const DESNIVEL := 170.0          # px entre lo más alto y lo más bajo de un tramo parejo
const DE_AMBIENTE := ["animal", "caza", "tala", "lluvia", "estampida"]      # no piden ver nada en un lugar

var _zonas: Array[Vector2] = []  # desde, hasta (x del camino)
var _escena: Escena


func armar(esc: Escena) -> void:
	_escena = esc
	var d := esc.datos
	for a in d.get("arboles", []) + d.get("arboles_altos", []):
		_sumar(float(a["x"]), clampf(float(a.get("alto", 500)) * 0.4, 200.0, 900.0))
	for l in d.get("lianas", []):
		_sumar(float(l["x"]), 200.0)
	for a in d.get("aguas", []):
		_zonas.append(Vector2(float(a["x0"]) - 80.0, float(a["x1"]) + 80.0))
	for p in d.get("decorado", []):
		if p.get("solido", false) or p.get("escalable", false):
			_sumar(float(p["x"]), 90.0)
	for f in d.get("fogatas", []):
		_sumar(float(f["x"]), 300.0)
	for e in d.get("objetos", []) + d.get("eventos", []):
		if e.get("tipo", "") in DE_AMBIENTE:
			continue
		for k in e:
			if (k == "x" or String(k).ends_with("_x")) and k != "disparo_x" and e[k] is float and e[k] > 0.0:
				_sumar(e[k], 300.0)
	var antes := NAN
	for i in int(esc.largo / PASO):
		var y := esc.terreno.altura_en(i * PASO, -4000.0)
		if is_nan(y) or absf(y - antes) > ESCALON:
			_sumar(i * PASO, 120.0)
		antes = y


func _sumar(x: float, medio: float) -> void:
	_zonas.append(Vector2(x - medio, x + medio))


## Desde ahora ese lugar está ocupado (para que lo de adelante no se amontone).
func ocupar(x: float) -> void:
	_sumar(x, 150.0)


## ¿No hay nada importante a menos de `margen` de x?
func libre(x: float, margen: float) -> bool:
	return _zonas.all(func(z): return x + margen < z.x or x - margen > z.y)


## El lugar libre más cercano a x (NAN si no hay hasta `lejos`).
func cerca(x: float, margen: float, lejos: float) -> float:
	for i in int(lejos / PASO) + 1:
		for lado in [1.0, -1.0]:
			if libre(x + lado * i * PASO, margen):
				return x + lado * i * PASO
	return NAN


## ¿De x0 a x1 es todo suelo parejo, sin pozos, barrancos ni agua? desde: por encima de qué altura mirar.
func parejo(x0: float, x1: float, desde: float) -> bool:
	var antes := NAN
	var alto := INF
	var bajo := -INF
	for i in range(floori(x0 / PASO), ceili(x1 / PASO) + 1):
		var x := i * PASO
		var y := _escena.terreno.altura_en(x, desde)
		alto = minf(alto, y)
		bajo = maxf(bajo, y)
		if is_nan(y) or absf(y - antes) > ESCALON or bajo - alto > DESNIVEL or _escena.agua_en(x, y) != null:
			return false
		antes = y
	return true
