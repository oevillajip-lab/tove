class_name Lanzar
## La velocidad para que algo tirado (gravedad de Objeto) pase justo por un punto o salga
## en la dirección elegida, con la fuerza natural de un niño (sin mira ni trayectoria).

const GRAVEDAD := 1800.0
const FUERZA := 1500.0         # px/s: tope; alcanza a los ka'i de lo alto del árbol (~550 px arriba de la mano)
const CONO := 0.45               # rad: cuánto puede desviarse el dedo del animal al que apunta
const LEJOS := 720.0           # px: más lejos no llega
const FUERZA_DIR := 920.0      # px/s: fuerza natural al lanzar en una dirección deslizada


static func hacia(desde: Vector2, destino: Vector2) -> Vector2:
	var t := clampf(desde.distance_to(destino) / 620.0, 0.45, 0.9)
	var v := (destino - desde) / t - Vector2(0.0, 0.5 * GRAVEDAD * t)
	return v.limit_length(FUERZA)


## Deslizando hacia un animal (las "dianas" de los blancos), la piedra va a él aunque el deslizón sea corto:
## elige el más cercano a esa dirección. Si no hay ninguno por ahí, sale en la dirección elegida.
static func apuntado(desde: Vector2, dir: Vector2, blancos: Array[Node]) -> Vector2:
	var mejor := CONO
	var v := en_direccion(dir)
	for b in blancos:
		if not b.has_method("dianas"):
			continue
		for p in b.dianas():
			var desvio := absf(dir.angle_to(p - desde))
			if desvio < mejor and desde.distance_to(p) < LEJOS:
				mejor = desvio
				v = hacia(desde, p)
	return v


## Lanza en la dirección del deslizamiento (adelante, atrás, arriba, abajo o diagonal).
static func en_direccion(dir: Vector2) -> Vector2:
	var n := dir.normalized()
	var fuerza := clampf(dir.length() * 5.0, 520.0, FUERZA_DIR)
	return n * fuerza
