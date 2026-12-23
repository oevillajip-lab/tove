class_name Vista
extends RefCounted
## Lo que se ve en pantalla, sea cual sea el teléfono y el acercamiento de la cámara. Regla de Oscar (23/12): nada aparece ni
## desaparece a la vista; todo entra desde afuera y sale caminando, corriendo o volando.


## Medio ancho de lo que se ve, en px del juego.
static func medio(n: CanvasItem) -> float:
	var cam := n.get_viewport().get_camera_2d()
	return n.get_viewport_rect().size.x * 0.5 / (cam.zoom.x if cam else 1.0)


## El medio de la pantalla en las coordenadas de "capa" (las capas del fondo se corren distinto).
static func centro(capa: Node2D) -> float:
	var cam := capa.get_viewport().get_camera_2d()
	return capa.to_local(cam.get_screen_center_position()).x if cam else 0.0


## ¿Está entero fuera de la pantalla? x: en las coordenadas de "capa"; margen: lo que ocupa.
static func fuera(capa: Node2D, x: float, margen: float) -> bool:
	return absf(x - centro(capa)) > medio(capa) + margen
