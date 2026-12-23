class_name FinalLaguna
extends Node2D
## El final del mundo 4: acorralado contra la laguna, todos se frenan. El agua tiembla, los yacarés huyen y sale
## Mbói Tu'ĩ, enorme. Los jaguares se van corriendo, los Yvy Póra vuelven a ser arbustos y queda Kurupí solo: ella
## lo amenaza, él baja la lanza, se da vuelta y se va. Después lleva al niño al otro lado (PaseoMboi) y el Jasy se
## deshace en polvo de luna.

var p: PersecucionKurupi
var nino: Nino
var _cam: Camara
var _x := 0.0                  # la orilla
var _serpiente: MboiTui
var _fase := "frena"          # frena, sale, amenaza, paseo
var _t := 0.0


func iniciar(persecucion: PersecucionKurupi, orilla: float) -> void:
	p = persecucion
	nino = p.nino
	_x = orilla
	_cam = get_viewport().get_camera_2d() as Camara
	nino.congelado = true
	nino.apuro = 1.0
	nino.mirando = 1.0
	_serpiente = MboiTui.new()
	add_child(_serpiente)
	_serpiente.iniciar(p.escena, _x + PaseoMboi.DELANTE, -1.0)
	for c in p.todos():
		c.corriendo = false
	if _cam:
		_cam.encuadrar(self, 40.0, 0.7, 40.0)


func _ir(f: String) -> void:
	_fase = f
	_t = 0.0


func _pasa(s: float, delta: float) -> bool:
	return _t >= s and _t - delta < s


func _physics_process(delta: float) -> void:
	_t += delta
	match _fase:
		"frena":                             # unos pasos más, y todo se detiene
			nino.guion = 0.4 if nino.global_position.x < _x - 250.0 else 0.0
			_frenar(delta)
			if _pasa(1.5, delta):
				Ambiente.tocar(self, "jaguar_rugido", -8.0, 0.42)
				if _cam:
					_cam.temblar(6.0, 1.8)
				for y in get_tree().get_nodes_in_group("yacares"):
					y.irse()
			if _t > 3.0 and nino.guion == 0.0:
				_serpiente.poner("alta", 3.6)
				Ambiente.tocar(self, "chapuzon", 0.0, 0.45)
				if _cam:
					_cam.encuadrar(self, 60.0, 0.6, 190.0)
					_cam.temblar(7.0, 2.2)
				_ir("sale")
		"sale":
			_frenar(delta)
			if _pasa(1.2, delta):
				p.asustar()
			_huir(delta)
			if _t > 4.4:
				_serpiente.poner("amenaza", 1.5)
				p.kurupi().animado.play("lanzazo")    # él le muestra la lanza
				_ir("amenaza")
		"amenaza":
			_huir(delta)
			if _pasa(1.7, delta):
				_serpiente.poner("ataque", 0.6)
				Ambiente.tocar(self, "jaguar_rugido", 2.0, 0.45)
				if _cam:
					_cam.temblar(12.0, 0.9)
			if _pasa(3.6, delta):
				_serpiente.poner("alta", 2.0)
			if _t > 3.0:
				_kurupi_se_va(delta)
			if _t > 6.6:
				var paseo := PaseoMboi.new()
				add_child(paseo)
				paseo.iniciar(nino, p.escena, _serpiente, _x, _x + _ancho())
				paseo.subido.connect(p.jasy().desvanecerse)
				paseo.termino.connect(p.terminar)
				_ir("paseo")
		"paseo":
			_kurupi_se_va(delta)


func _ancho() -> float:
	var x := _x + 400.0
	while is_nan(p.escena.terreno.altura_en(x, nino.global_position.y - 300.0)):
		x += 20.0
	return x - _x


## Cada uno se frena donde le toca, a su paso, sin amontonarse.
func _frenar(delta: float) -> void:
	var lugar := _x - 640.0
	for c in p.todos():
		if not c.visible or c.get_meta("huye", false):
			continue
		var falta: float = lugar - c.position.x
		if falta > 6.0:
			var v := clampf(falta * 1.5, 90.0, 430.0)
			c.poner_en(c.position.x + minf(falta, v * delta))
			c.animado.poner("correr" if v > 200.0 else "caminar", -1, clampf(v / (c.velocidad if v > 200.0 else 118.0), 0.5, 1.2))
		elif c == p.kurupi():
			c.animado.poner("lanzazo", 0)
		else:
			c.animado.poner("agachado", 0)
		lugar -= 190.0


func _huir(delta: float) -> void:
	for c in p.todos():
		if c.visible and c.get_meta("huye", false):
			c.animado.mirando = -1.0
			var y: float = c.position.y
			c.poner_en(c.position.x - 470.0 * delta)
			if is_nan(p.escena.terreno.altura_en(c.position.x, y - 200.0)) or c.position.x < nino.global_position.x - 1700.0:
				c.visible = false


## Kurupí se da vuelta y se va, despacio, sin perder la postura.
func _kurupi_se_va(delta: float) -> void:
	var k := p.kurupi()
	if not k.visible:
		return
	k.animado.mirando = -1.0
	k.animado.poner("caminar", -1, 1.0)
	k.poner_en(k.position.x - 118.0 * delta)
	if k.position.x < nino.global_position.x - 1700.0 or is_nan(p.escena.terreno.altura_en(k.position.x - 60.0, k.position.y - 200.0)):
		k.visible = false
