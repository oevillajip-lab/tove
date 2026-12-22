class_name ObjetosMundo
extends RefCounted
## Arma los objetos del mundo ("objetos" del escena.json) y maneja agarrar, soltar y sacar
## piedras de una pedrera. Tipos: cualquier objeto agarrable (vela, piedra...), "pedrera",
## "cae" (PiezaQueCae) y "espinal" (Espinal: se quema con la leña). "y" (opcional) = desde qué altura buscar el suelo (varios pisos).

var agarrables: Array[Objeto] = []
var _juego: Node2D
var _terreno: Terreno


func armar(lista: Array, juego: Node2D, terreno: Terreno) -> void:
	_juego = juego
	_terreno = terreno
	for o in lista:
		var x := float(o.get("x", 0))
		var desde := float(o.get("y", -200.0)) - 300.0
		match o.get("tipo", ""):
			"pedrera":
				var p := Pedrera.new()
				juego.add_child(p)
				p.armar(x, terreno, desde)
			"cae":
				var c := PiezaQueCae.new()
				juego.add_child(c)
				c.armar(o)
			"espinal":   # se abre quemándolo con la leña
				var e := Espinal.new()
				juego.add_child(e)
				e.armar(o, terreno)
			"gruta":
				var g := Gruta.new()
				juego.add_child(g)
				g.armar(o, juego.escena)
			"derrumbe":
				var d := Derrumbe.new()
				juego.add_child(d)
				d.iniciar(o, juego.nino)
			"kai":
				var k := Kai.new()
				juego.add_child(k)
				k.iniciar(o, juego.nino, terreno)
			"harpia":
				var h := Harpia.new()
				juego.add_child(h)
				h.iniciar(o, juego.nino)
			"rama_partida":
				var r := RamaPartida.new()
				juego.add_child(r)
				r.iniciar(o, juego.nino)
			"tronco_atado":
				var ta := TroncoAtado.new()
				juego.add_child(ta)
				ta.iniciar(o, juego.nino)
			"claro_luna":
				var cl := ClaroDeLuna.new()
				juego.add_child(cl)
				cl.iniciar(o, juego)
			"liana_fragil":
				var lf := LianaFragil.new()
				juego.add_child(lf)
				lf.armar(o)
			"chorro":
				var ch := Chorro.new()
				juego.add_child(ch)
				ch.iniciar(o, juego.nino, terreno)
			"colonia":
				var col := Colonia.new()
				juego.add_child(col)
				col.iniciar(o, juego.nino)
			"panal_tapir":
				var pt := PanalTapir.new()
				juego.add_child(pt)
				pt.iniciar(o, juego.nino, terreno)
			"piranas":
				var pi := CharcoPiranas.new()
				juego.add_child(pi)
				pi.iniciar(o, juego.nino, terreno)
			"cascada":
				var ca := CascadaFluida.new()
				juego.add_child(ca)
				ca.iniciar(o, juego.nino, terreno)
			"tapires_matorral":
				var tm := TapiresMatorral.new()
				juego.add_child(tm)
				tm.iniciar(o, juego.nino, terreno)
			"tronco_rio":
				var tr := TroncoRio.new()
				juego.add_child(tr)
				tr.iniciar(o, juego.nino, terreno)
			"roca_teju":
				var rt := RocaTeju.new()
				juego.add_child(rt)
				rt.iniciar(o, juego.nino, terreno)
			var tipo:
				var obj := _nuevo(tipo)
				obj.position = Vector2(x, terreno.altura_en(x, desde))


func _nuevo(tipo: String) -> Objeto:
	var obj := Objeto.new()
	obj.configurar(tipo)
	obj.z_index = 6
	obj.add_to_group("objetos")
	_juego.add_child(obj)
	agarrables.append(obj)
	return obj


## Doble toque: suelta lo que tiene en la mano, o agarra lo que tenga cerca (o una piedra de la pedrera).
func tocar(nino: Nino) -> bool:
	if nino.lena.tiene:       # con la leña en la mano, doble toque es el golpe (NinoLena)
		return false
	if nino.objeto_en_mano:   # se agacha y lo deja en el suelo
		var o := nino.objeto_en_mano
		nino.manos.hacer("soltar", func():
			nino.objeto_en_mano = null
			var x := nino.global_position.x + nino.mirando * 30.0
			o.global_position = Vector2(x, _terreno.altura_en(x, nino.global_position.y - 150.0)))
		return true
	agarrables.assign(agarrables.filter(func(o): return is_instance_valid(o)))   # las que se comieron los monos ya no están
	for o in agarrables:
		if not o.volando() and o.global_position.distance_to(nino.global_position) < 110.0:
			_agarrar(nino, o.global_position, func(): nino.objeto_en_mano = o)
			return true
	for p in _juego.get_tree().get_nodes_in_group("pedreras"):
		if (p as Node2D).global_position.distance_to(nino.global_position) < 120.0:
			_agarrar(nino, p.global_position, func(): nino.objeto_en_mano = _nuevo("piedra"))
			return true
	return false


func _agarrar(nino: Nino, donde: Vector2, al_momento: Callable) -> void:
	if donde.x != nino.global_position.x:   # se pone de frente
		nino.mirando = signf(donde.x - nino.global_position.x)
	nino.manos.hacer("agarrar", al_momento)
