class_name KaiHuida
extends RefCounted
## Cómo se escapa un mono (ka'i o carayá) cuando lo espantan: no desaparece en el aire.
## Grita, salta de la copa a las salientes del cerro, se sujeta/apoya un instante en cada
## saliente (soltando polvo) y vuelve a saltar hasta subir la cima y salir corriendo bien
## fuera de pantalla antes de liberarse.
## Cada tramo según hacia dónde va: largo y llano, corre por el suelo; derecho hacia abajo,
## se descuelga (por una liana o una pared); lo demás, salta.

const SALTO := 0.28               # salto rápido y ágil de mono huyendo
const BAJA := 380.0               # px/s descolgándose
const CORRE := 440.0              # px/s corriendo rápido por la cima hasta salir de cuadro


## Los puntos por donde escapa, cada mono con su pequeña diferencia (no van en fila exacta).
static func camino(desde: Vector2, huida: Array[Vector2], nino: Vector2, suelo: float) -> Array[Vector2]:
	var r: Array[Vector2] = []
	if huida.is_empty():                  # sin camino de huida: hacia arriba y afuera
		var lado := signf(desde.x - nino.x + 0.1)
		return [desde + Vector2(lado * 160.0, -110.0), desde + Vector2(lado * 900.0, -300.0)]
	if suelo - desde.y < 60.0:            # estaba en el pasto: primero trepa por las ramas bajas
		r.append(desde + Vector2(70.0, -262.0))
	for p in huida:
		r.append(p + Vector2(randf_range(-14, 14), 0.0))
	return r


static func huir(a: Animado, espera: float, grita: bool, camino: Array[Vector2], hacia_nino: float) -> void:
	var tw := a.create_tween()
	tw.tween_interval(espera)
	if grita:
		tw.tween_callback(func():
			a.mirando = hacia_nino
			a.poner("sacudir" if a.datos.has("sacudir") else "aullar", -1, 0.7))
		tw.tween_interval(0.45)
	var desde := a.position
	var n := camino.size()
	for i in n:
		var hasta: Vector2 = camino[i] - a.get_parent().global_position
		var ultimo := i == n - 1
		var d0 := desde
		var dif := hasta - d0
		var corre := ultimo or (absf(dif.x) > 250.0 and absf(dif.y) < 25.0)
		var baja := not corre and dif.y > 200.0 and absf(dif.x) < 60.0
		tw.tween_callback(func():
			a.mirando = signf(dif.x + 0.01)
			a.rotation = PI / 2.0 * a.mirando if baja else 0.0        # se descuelga cabeza abajo
			a.poner(("correr" if a.datos.has("correr") else "caminar") if corre or baja else "saltar"))
		if corre or baja:
			tw.tween_property(a, "position", hasta, maxf(0.2, d0.distance_to(hasta) / (CORRE if corre else BAJA)))
		else:                     # salto en arco hacia la saliente del cerro
			var alto := clampf(d0.distance_to(hasta) * 0.35, 45.0, 145.0)
			tw.tween_method(func(t: float):
				a.position = d0.lerp(hasta, t) + Vector2(0, -sin(t * PI) * alto), 0.0, 1.0, SALTO)
			# se impulsa un instante agarrándose a la rama/liana (nunca "sentado" flotando)
			tw.tween_callback(func():
				a.poner("trepar" if a.datos.has("trepar") else ("correr" if a.datos.has("correr") else "saltar"))
				PiedrasQueCaen.polvo(a, a.global_position + Vector2(0, 6.0), 22.0, 5))
			tw.tween_interval(0.06)
		desde = hasta
	tw.tween_callback(a.queue_free)
