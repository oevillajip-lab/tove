class_name Lanzar
## La velocidad para que algo tirado (gravedad de Objeto) pase justo por un punto, con la
## fuerza de un niño: un arco suave; si el punto queda más lejos de lo que alcanza, la
## piedra sale con su fuerza máxima en esa dirección y cae antes.

const GRAVEDAD := 1800.0
const FUERZA := 1500.0         # px/s: tope; alcanza a los ka'i de lo alto del árbol (~550 px arriba de la mano)


static func hacia(desde: Vector2, destino: Vector2) -> Vector2:
	var t := clampf(desde.distance_to(destino) / 620.0, 0.45, 0.9)
	var v := (destino - desde) / t - Vector2(0.0, 0.5 * GRAVEDAD * t)
	return v.limit_length(FUERZA)
