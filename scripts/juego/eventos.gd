class_name Eventos
extends Node
## Dispara los eventos de la escena (siluetas, animales, algo frente a la luna) cuando el niño
## llega a su punto. Cada evento ocurre una sola vez.

var pendientes: Array = []
var juego: Juego
var capa_pantalla: CanvasLayer


func iniciar(lista: Array, j: Juego, capa: CanvasLayer) -> void:
	pendientes = lista.duplicate(true)
	juego = j
	capa_pantalla = capa


func revisar(x_nino: float, nino: Nino, escena: Escena) -> void:
	for e in pendientes.duplicate():
		if e.get("tipo") == "kurupi" and (not nino.is_on_floor() or not nino.activo or not escena.get_tree().has_group("lianas")):
			continue
		if e.has("disparo_y"):   # puesto a una altura: al llegar cerca de ese lugar
			var lugar := Vector2(float(e["disparo_x"]), float(e["disparo_y"]))
			if nino.global_position.distance_to(lugar) > float(e.get("radio", 450)):
				continue
		elif x_nino < float(e.get("disparo_x", 0)) - (1800.0 if e.get("tipo", "") in ["buho", "yacare"] else 0.0):
			continue
		var fauna_lejana: bool = e.get("tipo") == "animal" and e.get("capa") == "lejos"
		if escena.fondo_vivo and (fauna_lejana or e.get("tipo") == "caza"):
			if escena.fondo_vivo.esperar_evento(e.get("tipo") == "caza"):
				continue
		pendientes.erase(e)
		match e.get("tipo", ""):
			"silueta":
				var s := EventoSilueta.new()
				capa_pantalla.add_child(s)
				s.iniciar(e, juego.get_viewport_rect().size.x)
			"apertura":
				var a := Apertura.new()
				juego.add_child(a)
				a.iniciar(e, nino, juego, escena.terreno)
				juego.registrar_apertura(a)
			"manada":
				var m := Manada.new()
				juego.add_child(m)
				var beb: Array = e.get("bebedero", [0, 0])
				m.iniciar(e, nino, escena.terreno, escena.agua_en((float(beb[0]) + float(beb[1])) / 2.0))
				juego.registrar_manada(m)
			"caza":
				if escena.lejana:
					var c := EventoCaza.new()
					escena.lejana.animales.add_child(c)
					c.iniciar(e, escena.lejana)
			"tala":
				if escena.lejana and not (escena.fondo_vivo and escena.fondo_vivo.is_processing()):
					var t := EventoTala.new()
					escena.lejana.add_child(t)
					t.iniciar(e, escena.lejana)
			"jaguar":
				var j := EventoJaguar.new()
				juego.add_child(j)
				j.iniciar(e, nino, escena.terreno)
				juego.registrar_jaguar(j)
			"arbol_cae":
				var a := ArbolQueCae.new()
				juego.add_child(a)
				a.iniciar(e, nino, escena.terreno.altura_en(float(e["x"])))
			"luna":
				var l := EventoLuna.new()
				juego.add_child(l)
				l.iniciar(e, escena)
			"animal":
				var a := Animal.new()
				if e.get("capa", "") == "lejos" and escena.lejana:
					escena.lejana.animales.add_child(a)   # entre las matas y el pasto de la base 2
				else:
					juego.add_child(a)
				a.iniciar(e, nino, escena)
			"murcielagos":
				var m := Murcielagos.new()
				juego.add_child(m)
				m.iniciar(e, nino)
			"yvy_pora", "estacas":
				var b = {"yvy_pora": YvyPersecucion, "estacas": Estacas}[e["tipo"]].new()
				juego.add_child(b)
				b.iniciar(e, nino, escena.terreno)
			"monos_gigantes":
				var b := MonosGigantes.new()
				juego.add_child(b)
				b.iniciar(e, nino)
			"yacare", "buho", "pombero", "lluvia", "kurupi", "kurupi_persigue", "mboi_tui", "ao_ao", "rio_hondo", "estampida", "ao_ao_persigue", "cueva_pombero", "yvy_monte", "grieta", "tramo_lianas", "monai", "pollitos":
				var cls: Dictionary = {
					"kurupi": EventoKurupi, "mboi_tui": EventoMboiTui, "ao_ao": EventoAoAo,
					"yacare": Yacare, "buho": Buho, "pombero": EventoPombero,
					"lluvia": Lluvia, "kurupi_persigue": PersecucionKurupi, "rio_hondo": RioHondo, "estampida": Estampida, "ao_ao_persigue": PersecucionAoAo,
					"cueva_pombero": CuevaPombero, "yvy_monte": YvyMonte, "grieta": Grieta,
					"tramo_lianas": TramoLianas, "monai": CuevaMonai, "pollitos": Pollitos
				}
				var b = cls[e["tipo"]].new()
				juego.add_child(b)
				b.iniciar(e, nino, escena)
