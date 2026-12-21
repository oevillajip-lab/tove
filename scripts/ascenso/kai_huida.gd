class_name KaiHuida
extends RefCounted
## Cómo se escapa un mono (ka'i o carayá) cuando lo espantan: no desaparece en el aire.
## Grita, salta de la copa a las salientes del cerro, se sujeta/apoya un instante en cada
## saliente (soltando polvo) y vuelve a saltar hasta subir la cima y salir corriendo bien
## fuera de pantalla antes de liberarse.

const SALTO := 0.28               # salto rápido y ágil de mono huyendo
const CORRE := 440.0              # px/s corriendo rápido por la cima hasta salir de cuadro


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
		tw.tween_callback(func():
			a.mirando = signf(hasta.x - d0.x + 0.01)
			a.poner(("correr" if a.datos.has("correr") else "caminar") if ultimo else "saltar"))
		if ultimo:                # corre por la cima bien lejos, fuera de cámara
			tw.tween_property(a, "position", hasta, maxf(0.4, d0.distance_to(hasta) / CORRE))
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
