class_name Lanzar
## La velocidad para que algo tirado (gravedad de Objeto) pase justo por un punto:
## vuela más rápido cuanto más cerca, nunca tarda más de un momento.

const GRAVEDAD := 1800.0


static func hacia(desde: Vector2, destino: Vector2) -> Vector2:
	var t := clampf(desde.distance_to(destino) / 950.0, 0.3, 0.7)
	return (destino - desde) / t - Vector2(0.0, 0.5 * GRAVEDAD * t)
