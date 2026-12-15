class_name BaseLejana
extends Node2D
## Suelo lejano bajo la capa de árboles: una loma suave con pasto que se mece,
## del mismo color gris. Vive dentro de la capa de paralaje de los árboles,
## así se mueve con ellos, y ahí caminan los animales lejanos.

var y_base := 740.0
var ondulacion := 18.0
var color := Color("#5d5953")


## cfg: {y, ondulacion, color}. pasto: {archivo, alto} del camino; acá va más bajo.
func armar(cfg: Dictionary, ancho: float, pasto: Dictionary) -> void:
	y_base = float(cfg.get("y", y_base))
	ondulacion = float(cfg.get("ondulacion", ondulacion))
	color = Color(cfg.get("color", color.to_html()))
	var borde := PackedVector2Array()
	var x := -400.0
	while x <= ancho + 400.0:
		borde.append(Vector2(x, altura_en(x)))
		x += 40.0
	var forma := borde.duplicate()
	forma.append(Vector2(ancho + 400.0, 1600))
	forma.append(Vector2(-400.0, 1600))
	var relleno := Polygon2D.new()
	relleno.polygon = forma
	relleno.color = color
	add_child(relleno)
	if not pasto.is_empty():
		var lejos := pasto.duplicate()
		lejos["alto"] = float(cfg.get("pasto_alto", 42))
		var l := Pasto.linea(borde, lejos, color, 3.0)
		if l:
			add_child(l)


## Altura del suelo lejano en x (coordenadas de la capa).
func altura_en(x: float) -> float:
	return y_base + ondulacion * (sin(x * 0.0021 + 1.0) + 0.5 * sin(x * 0.0057 + 2.3) + 0.25 * sin(x * 0.013))
