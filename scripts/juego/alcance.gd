class_name Alcance
extends RefCounted
## Regla de todo el juego (Oscar, 23/12): lo que hace daño lo hace siempre que el niño esté a su alcance, esté haciendo lo que
## esté haciendo: agarrando algo, sacudiendo la leña o subiendo. Solo lo salva estar de verdad fuera de su alcance.

const CUERPO := 125.0          # de los pies a la cabeza
const ABAJO := 24.0            # colgado de un borde, las manos asoman: también lo agarra


## ¿Lo alcanza algo parado en `desde`, que llega a `ancho` para los costados y a `alto` para arriba?
static func llega(n: Nino, desde: Vector2, ancho: float, alto: float) -> bool:
	if not n.activo or n.congelado or absf(n.global_position.x - desde.x) > ancho:
		return false
	var pies := n.pies_y()
	return pies > desde.y - alto and pies - CUERPO < desde.y + ABAJO
