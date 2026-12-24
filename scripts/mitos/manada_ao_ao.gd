class_name ManadaAoAo
extends Node2D
## La manada de los Ao Ao: quién ataca, dónde se para cada uno y cuándo se van. Siempre por orden de cercanía, así nadie
## atraviesa a nadie. En un árbol cualquiera no se van nunca: el primero lo embiste y los demás lo rodean. Solo una palmera los
## vence: dan vueltas, miran, huelen y se alejan de a uno.

signal alcanzo
signal golpeo
signal se_fueron

const VOLVER := 5.0                 # s que rondan la palmera antes de aburrirse

var nino: Nino
var terreno: Terreno
var todos: Array[AoAo] = []
var palmera := 0.0
var _t := 0.0
var _colgado := 0.0                # s que el niño lleva colgado al alcance de ellos


func iniciar(n: Nino, t: Terreno, tamanos: Array) -> void:
	nino = n
	terreno = t
	for tam in tamanos:
		var a := AoAo.new()
		add_child(a)
		a.armar(n, t, float(tam), todos)
		a.alcanzo.connect(func(_c): alcanzo.emit())
		a.golpeo.connect(func(): golpeo.emit())
		todos.append(a)


func visibles() -> Array[AoAo]:
	return todos.filter(func(a): return a.visible)


## Los que se ven, del más cercano a x al más lejano.
func por_cercania(x: float) -> Array[AoAo]:
	var v := visibles()
	v.sort_custom(func(a, b): return absf(a.position.x - x) < absf(b.position.x - x))
	return v


## Un lugar con suelo a esa altura o más lejos, yendo para "dir".
func con_suelo(x: float, dir: float) -> float:
	while is_nan(terreno.altura_en(x, nino.global_position.y - 420.0)):
		x += dir * 30.0
	return x


## Hasta dónde llega la vista de ese lado, con lugar para uno entero (y para lo que la cámara se esté abriendo).
func afuera(dir: float) -> float:
	var cam := get_viewport().get_camera_2d()
	return cam.get_screen_center_position().x + dir * (Vista.medio(self) * 1.12 + 200.0)


## Entra uno más: siempre desde afuera de la pantalla, detrás del último.
func sumar(a: AoAo, dir := -1.0) -> void:
	var x := afuera(dir)
	for o in visibles():
		if (o.position.x - x) * dir > -AoAo.LUGAR * 1.1:
			x = o.position.x + dir * AoAo.LUGAR * 1.1
	a.soltar_en(con_suelo(x, dir))


func deja(cerca: float) -> void:
	for a in todos:
		a.cerca = cerca


func cazar(v: float) -> void:
	for a in todos:
		a.caza = v


func perseguir() -> void:
	for a in visibles():
		if not a.modo in [AoAo.Modo.PERSIGUE, AoAo.Modo.ESPERA, AoAo.Modo.GIRA]:
			a.perseguir()


func guardar() -> void:
	_colgado = 0.0
	for a in todos:
		a.visible = false
		a.gesto("quieto")


func ruge(db: float) -> void:
	Ambiente.tocar(self, "pecari_grunido", db, 0.5)
	Ambiente.tocar(self, "jaguar_rugido", db - 4.0, 0.62)


## ¿Se puede parar uno ahí entero, sin colgar de un borde?
func _firme(x: float) -> bool:
	for d in [-110.0, 0.0, 110.0]:
		if is_nan(terreno.altura_en(x + d, nino.pies_y() - 60.0)):
			return false
	return true


## Está en un árbol: el primero lo embiste, los otros esperan atrás.
func asediar(t: ArbolTumbado, delta: float) -> void:
	var fila := por_cercania(t.x)
	var lugar := t.x - 160.0 * (fila[0].animado.tam if not fila.is_empty() else 1.0)
	for i in fila.size():
		var a := fila[i]
		while i == 0 and not _firme(lugar) and lugar < t.x - 90.0:      # poco lugar: se acomoda contra la base
			lugar += 10.0
		while i > 0 and not _firme(lugar) and lugar > t.x - 3000.0:
			lugar -= 40.0
		if a.modo == AoAo.Modo.PERSIGUE or a.modo == AoAo.Modo.ESPERA:
			if a.position.x < lugar - 30.0 and i > 0 and a.modo == AoAo.Modo.ESPERA:
				pass                                          # del otro lado de un barranco: ahí se queda
			elif i == 0 or a.position.x > lugar - AoAo.LUGAR * 2.0:
				a.ir(lugar, 430.0, "escarbar" if i == 0 else ["encabritarse", "mirar_arriba", "escarbar"][i % 3])
		elif a.modo == AoAo.Modo.GESTO and not t.cayendo and a.position.x < lugar - 200.0 and (i == 0 or a.hace > 1.5):
			a.ir(lugar, 430.0, "escarbar")                    # el niño pasó a otro árbol
		elif i == 0 and a.llego() and absf(a.position.x - lugar) < 60.0 and not t.cayendo and not t.caido and a.animado.animation != "embestir" and a.hace > 0.3:
			if a.animado.mirando < 0.0:                       # se pasó y volvió: primero se da vuelta. Siempre con la cabeza
				a.encarar(1.0)
			else:
				a.gesto("embestir")
		elif i == 0 and (t.cayendo or t.caido) and a.animado.animation == "embestir" and a.animado.frame > 22:
			a.gesto("mirar_arriba")
		lugar -= AoAo.LUGAR * a.animado.tam
	var cerca := fila.any(func(a): return a.llego() and absf(a.position.x - nino.global_position.x) < 260.0 and a.position.y - nino.pies_y() < 70.0)
	_colgado = _colgado + delta if cerca and nino.esta_colgado() else 0.0
	if _colgado > 1.6:
		alcanzo.emit()


## En la palmera: llegan todos y la rodean, cada uno en su lugar.
func rodear(x: float) -> void:
	palmera = x
	_t = 0.0
	for a in todos:
		if not a.visible:
			sumar(a)
	var fila := visibles()
	fila.sort_custom(func(a, b): return a.position.x > b.position.x)
	var i := 0
	for d in [500.0, 190.0, -180.0, -430.0, -680.0, -930.0, -1190.0, -1450.0, -1710.0]:
		if i < fila.size() and _firme(x + d):
			fila[i].set_meta("lugar", x + d)
			fila[i].ir(x + d, 400.0, ["mirar_arriba", "oler", "encabritarse"][i % 3])
			i += 1
	for k in range(i, fila.size()):                               # no entran más: miran desde donde están
		fila[k].set_meta("lugar", fila[k].position.x)
		fila[k].esperar()


## Dan vueltas, cada uno por lo suyo, y se van de a uno por donde vinieron. Si el niño baja antes, vuelven a perseguirlo.
func rondar(delta: float) -> void:
	_t += delta
	var fila := visibles()
	fila.sort_custom(func(a, b): return a.position.x < b.position.x)
	if int(_t * 60.0) % 170 == 30:
		Ambiente.tocar(self, "pecari_grunido", -10.0, 0.6)
	for i in fila.size():
		var a := fila[i]
		if a.has_meta("se_va"):
			if a.position.x < afuera(-1.0):
				a.visible = false
				a.remove_meta("se_va")
				a.gesto("quieto")
		elif _t > VOLVER and i <= fila.filter(func(o): return o.has_meta("se_va")).size() and _t > float(get_meta("turno", 0.0)):
			if a.modo != AoAo.Modo.GIRA:
				set_meta("turno", _t + 0.5)                   # primero los de más afuera
				a.set_meta("se_va", true)
				a.ir(palmera - 3400.0, 330.0 * a.animado.tam)
		elif a.llego() and a.hace > 2.0 + 0.4 * i:
			_inquieto(a, signf(palmera - a.position.x), "mirar_arriba")
	if fila.is_empty():
		remove_meta("turno")
		se_fueron.emit()


## Uno que no se queda quieto: siempre mirando para ese lado, hace un gesto o da unos pasos sin salirse de su lugar.
func _inquieto(a: AoAo, hacia: float, mas: String) -> void:
	if hacia != a.animado.mirando:
		a.encarar(hacia)
	elif randf() < 0.5:
		a.gesto([mas, "oler", "encabritarse", "escarbar", mas][randi() % 5])
	else:
		a.ir(float(a.get_meta("lugar")) + randf_range(-60.0, 60.0), 118.0 * a.animado.tam, [mas, "oler", "encabritarse"][randi() % 3])


## Se plantan desde x para atrás, mirando hacia "dir". Solo se los llama con ese lugar fuera de la pantalla.
func apostar(x: float, dir: float) -> void:
	for a in todos:
		x = con_suelo(x, -dir)
		a.poner_en(x)
		a.animado.mirando = dir
		a.sentido = dir
		a.set_meta("lugar", x)
		a.visible = true
		a.gesto(["escarbar", "oler", "encabritarse"][randi() % 3])
		x -= dir * AoAo.LUGAR * 1.15


## Esperan plantados: resoplan, escarban y dan pasitos, sin venir.
func vigilar(delta: float, hacia: float) -> void:
	_t += delta
	var fila := visibles()
	for i in fila.size():
		if fila[i].llego() and fila[i].hace > 1.8 + 0.5 * i:
			_inquieto(fila[i], hacia, "escarbar")
	if int(_t * 60.0) % 200 == 40 and fila.any(func(a): return not Vista.fuera(self, a.position.x, 0.0)):
		Ambiente.tocar(self, "pecari_grunido", -10.0, 0.6)


## El niño bajó de la palmera con ellos ahí.
func olvidar_palmera() -> void:
	remove_meta("turno")
	for a in todos:
		a.remove_meta("se_va")
