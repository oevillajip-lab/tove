class_name KaiHuida
extends RefCounted
## Cómo se escapa un mono (ka'i o carayá) cuando lo espantan: no desaparece en el aire.
## Grita, salta de la copa a la repisa de roca que solo ellos alcanzan, sube por los bultos
## del peñasco hasta arriba y se va corriendo por encima, hacia atrás (lejos de donde avanza
## el niño). Recién cuando ya salió de la pantalla se lo saca.
## camino: puntos del mundo (el primero, en la copa; después repisa, bultos, cima, lejos).

const SALTO := 0.42               # s por salto
const CORRE := 260.0              # px/s corriendo por arriba


static func huir(a: Animado, espera: float, grita: bool, camino: Array[Vector2], hacia_nino: float) -> void:
	var tw := a.create_tween()
	tw.tween_interval(espera)
	if grita:
		tw.tween_callback(func():
			a.mirando = hacia_nino
			a.poner("sacudir" if a.datos.has("sacudir") else "aullar", -1, 0.7))
		tw.tween_interval(0.5)
	var desde := a.position
	var n := camino.size()
	for i in n:
		var hasta: Vector2 = camino[i] - a.get_parent().global_position
		var ultimo := i == n - 1
		var d0 := desde
		tw.tween_callback(func():
			a.mirando = signf(hasta.x - d0.x + 0.01)
			a.poner(("correr" if a.datos.has("correr") else "caminar") if ultimo else "saltar"))
		if ultimo:                # el último tramo, corriendo por encima del peñasco
			tw.tween_property(a, "position", hasta, d0.distance_to(hasta) / CORRE)
		else:                     # salto en arco: más alto cuanto más lejos
			var alto := clampf(d0.distance_to(hasta) * 0.35, 40.0, 140.0)
			tw.tween_method(func(t: float):
				a.position = d0.lerp(hasta, t) + Vector2(0, -sin(t * PI) * alto), 0.0, 1.0, SALTO)
			tw.tween_interval(randf_range(0.05, 0.2))
		desde = hasta
	tw.tween_callback(a.queue_free)
