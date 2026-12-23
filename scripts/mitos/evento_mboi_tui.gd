class_name EventoMboiTui
extends Node2D
## Mundo 5: Mbói Tu'ĩ vuelve a buscar al niño y lo cruza sobre su lomo (PaseoMboi).
## cfg: {tipo: "mboi_tui", disparo_x, disparo_y, radio, x (orilla de acá), ancho}

var _serpiente: MboiTui


func iniciar(cfg: Dictionary, n: Nino, esc: Escena) -> void:
	var x0 := float(cfg["x"])
	n.congelado = true
	n.velocity.x = 0.0
	n.mirando = 1.0
	_serpiente = MboiTui.new()
	get_parent().add_child(_serpiente)
	_serpiente.iniciar(esc, x0 + PaseoMboi.DELANTE, -1.0)
	_serpiente.poner("alta", 3.2)
	Ambiente.tocar(self, "chapuzon", -4.0, 0.55)
	var cam := get_viewport().get_camera_2d() as Camara
	if cam:
		cam.encuadrar(self, 260.0, 0.66, 130.0)
		cam.temblar(5.0, 1.4)
	await get_tree().create_timer(4.2, true, true).timeout
	var p := PaseoMboi.new()
	get_parent().add_child(p)
	p.iniciar(n, esc, _serpiente, x0, x0 + float(cfg["ancho"]))
	queue_free()
