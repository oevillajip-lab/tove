class_name Lanzar
## La velocidad para que algo tirado (gravedad de Objeto) pase justo por un punto o salga
## en la dirección elegida, con la fuerza natural de un niño (sin mira ni trayectoria).

const GRAVEDAD := 1800.0
const FUERZA := 1500.0         # px/s: tope; alcanza a los ka'i de lo alto del árbol (~550 px arriba de la mano)
const FUERZA_DIR := 920.0      # px/s: fuerza natural al lanzar en una dirección deslizada


static func hacia(desde: Vector2, destino: Vector2) -> Vector2:
	var t := clampf(desde.distance_to(destino) / 620.0, 0.45, 0.9)
	var v := (destino - desde) / t - Vector2(0.0, 0.5 * GRAVEDAD * t)
	return v.limit_length(FUERZA)


## Lanza en la dirección del deslizamiento (adelante, atrás, arriba, abajo o diagonal).
static func en_direccion(dir: Vector2) -> Vector2:
	var n := dir.normalized()
	var fuerza := clampf(dir.length() * 5.0, 520.0, FUERZA_DIR)
	return n * fuerza
