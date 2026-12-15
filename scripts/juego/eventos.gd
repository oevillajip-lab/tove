class_name Eventos
extends Node
## Dispara los eventos de la escena (siluetas y animales) cuando el niño
## llega a su punto. Cada evento ocurre una sola vez.

var pendientes: Array = []
var juego: Node2D
var capa_pantalla: CanvasLayer


func iniciar(lista: Array, j: Node2D, capa: CanvasLayer) -> void:
	pendientes = lista.duplicate(true)
	juego = j
	capa_pantalla = capa


func revisar(x_nino: float, nino: Nino, terreno: Terreno) -> void:
	for e in pendientes.duplicate():
		if x_nino < float(e.get("disparo_x", 0)):
			continue
		pendientes.erase(e)
		match e.get("tipo", ""):
			"silueta":
				var s := EventoSilueta.new()
				capa_pantalla.add_child(s)
				s.iniciar(e, juego.get_viewport_rect().size.x)
			"animal":
				var a := Animal.new()
				juego.add_child(a)
				a.iniciar(e, nino, terreno)
