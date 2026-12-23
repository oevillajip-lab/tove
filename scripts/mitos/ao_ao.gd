class_name AoAo
extends Corredor
## Un Ao Ao: jabalí enorme de cuernos de carnero, caníbal. Andan en manada, cada uno con su tamaño y su paso. Persigue por
## el suelo y salta los barrancos; no trepa: embiste el árbol. Al pindó no lo toca. Si alcanza al niño, lo mata.
## Nunca se enciman: ataca uno solo y los demás guardan su lugar atrás. A un lugar chico pasa uno por vez; los otros esperan en
## el borde, zapateando como toros. La mente de todos juntos es ManadaAoAo.

signal golpeo                      # un cabezazo contra el árbol

enum Modo { QUIETO, PERSIGUE, ESPERA, VA, GESTO, GIRA }

const LUGAR := 265.0               # px que ocupa uno, de hocico a cola
const SUELTO := 1.3                # corriendo van más abiertos
const LEJOS_ALTO := 115.0          # más arriba que esto el niño está fuera de su alcance
const NO_ENCIMA := 400.0            # no salta un barranco si va a caer a menos de esto del niño...
const DUDA := 2.2                  # ... salvo que se quede ahí parado estos segundos
const IMPACIENTE := ["escarbar", "encabritarse", "escarbar", "encabritarse", "oler", "quieto"]

var modo := Modo.QUIETO
var limite := INF                  # más allá no pasa (un barranco que no puede saltar)
var rumbo := 1.0                   # de qué lado queda ese límite
var cerca := 330.0                 # lo que le deja al niño el que va primero
var manada: Array[AoAo] = []
var _meta := 0.0
var _paso_vel := 400.0
var _veces := 0
var _luego := "quieto"
var _pego := false
var hace := 0.0                    # s que lleva en este modo
var _trabado := 0.0
var _mira := 0.0                   # s hasta volver a fijarse si puede seguir
var _iba := false                  # esperando para seguir hacia su lugar (no para perseguir)
var _tras_giro := Callable()
var _reloj := 0.0
var _desde := INF                  # desde cuándo duda en saltar
var ataque := AtaqueAoAo.new(self)


func armar(n: Nino, t: Terreno, tamano: float, todos: Array[AoAo]) -> void:
	iniciar("res://mitos/ao_ao", n, t, n.global_position.x - 3000.0)
	manada = todos
	animado.tam = tamano
	velocidad = 385.0 * tamano
	alto_salto = 70.0
	ritmo = randf_range(0.5, 1.1)
	vaiven = 45.0
	visible = false
	corriendo = false
	animado.poner("quieto", -1, randf_range(0.8, 1.2))


## Aparece corriendo hacia el niño.
func soltar_en(x: float) -> void:
	poner_en(x)
	visible = true
	animado.mirando = signf(nino.global_position.x - x)
	perseguir()


func perseguir() -> void:
	var dir := signf(nino.global_position.x - position.x)
	sentido = dir if dir != 0.0 else sentido
	if animado.mirando != sentido and _salto.is_empty():
		_girar(perseguir)
		return
	_trabado = 0.0
	corriendo = true
	_pasar(Modo.PERSIGUE)


## No puede seguir: se queda en su lugar, impaciente, hasta que se haga espacio.
func esperar() -> void:
	corriendo = false
	_iba = false
	_vel = 0.0
	_mira = randf_range(0.25, 0.5)
	_otro_gesto()
	_pasar(Modo.ESPERA)


func _otro_gesto() -> void:
	var cual: String = "mirar_arriba" if _arriba_mio() and randf() < 0.5 else IMPACIENTE[randi() % IMPACIENTE.size()]
	animado.desde_cero(cual)
	_veces = randi_range(20, 45) if animado.datos[cual].get("bucle", true) else 0      # cuadros, si es de los que no terminan
	if cual == "encabritarse" and randf() < 0.5:
		Ambiente.tocar(self, "pecari_grunido", -12.0, randf_range(0.5, 0.65))


## Va hasta x, al trote o caminando según la velocidad, y al llegar hace "luego" (en bucle si lo es).
func ir(x: float, vel: float, luego := "quieto") -> void:
	if modo == Modo.VA and absf(_meta - x) < 1.0:
		return
	corriendo = false
	_meta = x
	_paso_vel = vel
	_luego = luego
	var dir := signf(x - position.x)
	if absf(x - position.x) > 40.0 and dir != animado.mirando and _salto.is_empty():
		_girar(func(): _pasar(Modo.VA))
	else:
		_pasar(Modo.VA)


## Un gesto en el lugar, "veces" veces seguidas (0 = queda en bucle).
func gesto(cual: String, veces := 0) -> void:
	corriendo = false
	_luego = cual
	_veces = veces
	_pego = false
	_pasar(Modo.GESTO)
	animado.desde_cero(cual)


## Mira hacia ese lado (se da vuelta de verdad, a pasitos).
func encarar(dir: float) -> void:
	if animado.mirando != dir and modo != Modo.GIRA:
		var sigue := _luego
		_girar(func(): gesto(sigue))


func _girar(despues: Callable) -> void:
	corriendo = false
	_tras_giro = despues
	_pasar(Modo.GIRA)
	animado.desde_cero("girar")


func _pasar(m: Modo) -> void:
	modo = m
	hace = 0.0


## El niño está justo encima, donde no llega (un árbol, una rama).
func _arriba_mio() -> bool:
	return absf(nino.global_position.x - position.x) < 200.0 and position.y - nino.pies_y() > LEJOS_ALTO


func llego() -> bool:
	return modo in [Modo.GESTO, Modo.QUIETO]


func _physics_process(delta: float) -> void:
	hace += delta
	_reloj += delta
	if ataque.falta >= 0.0:
		_pisar(delta)
		if ataque.paso(delta):
			alcanzo.emit(self)
		return
	if ataque.toca():
		ataque.empezar()
		_pego = true                       # este golpe es para él, no para el árbol
		return
	if modo in [Modo.GIRA, Modo.GESTO, Modo.QUIETO]:
		_pisar(delta)
	match modo:
		Modo.QUIETO: animado.poner("quieto")
		Modo.PERSIGUE: _perseguir(delta)
		Modo.ESPERA: _esperar(delta)
		Modo.VA: _ir(delta)
		Modo.GIRA:
			if not animado.is_playing():
				animado.mirando = -animado.mirando
				animado.poner("quieto")
				_tras_giro.call()
		Modo.GESTO:
			var golpe := int(animado.datos.get(_luego, {}).get("golpe", -1))
			if golpe >= 0 and animado.frame >= golpe and not _pego:
				_pego = true
				golpeo.emit()
			if not animado.is_playing():
				_pego = false
				_veces -= 1
				if _veces == 0:
					modo = Modo.QUIETO
				else:
					animado.play(_luego)


func _agarra(_gap: float) -> bool:      # ya lo mira AtaqueAoAo
	return false


func _perseguir(delta: float) -> void:
	var gap := (nino.global_position.x - position.x) * sentido
	if gap < -90.0 and _salto.is_empty() and not _arriba_mio():      # lo pasó: se da vuelta
		perseguir()
		return
	if _en_el_limite():
		esperar()
		return
	deja = cerca + manada.filter(_entre).size() * LUGAR * SUELTO
	super._physics_process(delta)
	if modo != Modo.PERSIGUE:
		return
	_trabado = _trabado + delta if _vel < 45.0 and _salto.is_empty() else 0.0
	if _trabado > 0.12:
		esperar()


func _esperar(delta: float) -> void:
	_pisar(delta)
	_veces -= 1
	if not animado.is_playing() or _veces == 0:
		_otro_gesto()
	_mira -= delta
	if _mira > 0.0:
		return
	_mira = 0.2
	if _iba:
		if _se_puede_pasar():
			_pasar(Modo.VA)
		return
	if nino.activo and not _en_el_limite() and _tope(400.0) > 230.0 and _se_puede_pasar():
		perseguir()


func _en_el_limite() -> bool:
	return sentido == rumbo and (limite - position.x) * sentido < 60.0


## Lo más rápido que puede ir sin encimarse con el que tiene adelante, ni pasar por abajo del niño si está en un árbol.
func _tope(v: float) -> float:
	if _arriba_mio():
		return 0.0
	var a := _delante()
	if a == null:
		return v
	var libre := absf(a.position.x - position.x) - LUGAR * (SUELTO if modo == Modo.PERSIGUE else 1.0) * (animado.tam + a.animado.tam) * 0.5
	return clampf(libre * 3.0 + (a._vel if a.modo in [Modo.PERSIGUE, Modo.VA] else 0.0), 0.0, v)


func _entre(a: AoAo) -> bool:
	var d := (a.position.x - position.x) * sentido
	return a != self and a.visible and (d > 0.0 or (d == 0.0 and manada.find(a) < manada.find(self)))


func _delante() -> AoAo:
	var res: AoAo = null
	for a in manada:
		if _entre(a) and (res == null or absf(a.position.x - position.x) < absf(res.position.x - position.x)):
			res = a
	return res


## Si está en un borde: ¿del otro lado hay lugar para uno más?
func _se_puede_pasar() -> bool:
	var arriba := position.y - 200.0
	if not is_nan(terreno.altura_en(position.x + 60.0 * animado.mirando, arriba)):
		return true
	var b := otro_lado(terreno, position.x, animado.mirando, arriba)
	return is_nan(b) or _puede_saltar(b)


## En un pedazo de tierra chico entra uno solo; en los grandes, los que quepan con lugar de sobra.
func _puede_saltar(b: float) -> bool:
	if nino.en_liana() and (b - nino.global_position.x) * animado.mirando > -60.0:      # cuelga sobre el barranco: no le ganan de mano
		return false
	if not nino.activo or absf(b - nino.global_position.x) > NO_ENCIMA:
		_desde = INF
	else:                                              # recién cruzó: no le cae encima, le deja arrancar
		_desde = minf(_desde, _reloj)
		if _reloj - _desde < DUDA:
			return false
	var lados := [b, b]
	for k in 2:
		var dir := -1.0 if k == 0 else 1.0
		while absf(lados[k] - b) < 1500.0 and not is_nan(terreno.altura_en(lados[k] + 60.0 * dir, position.y - 260.0)):
			lados[k] += 60.0 * dir
	var hay := 0
	for a in manada:
		if a == self or not a.visible:
			continue
		var x: float = a.position.x if a._salto.is_empty() else a._salto["b"].x
		if absf(x - b) < LUGAR * 0.9:                     # justo donde caería
			return false
		if x > lados[0] - 30.0 and x < lados[1] + 30.0:
			hay += 1
	return modo == Modo.VA or _iba or hay < maxi(1, int((lados[1] - lados[0]) / (LUGAR * 1.9)))


func _no_salta() -> void:
	var iba := modo == Modo.VA
	esperar()
	_iba = iba


func _ir(delta: float) -> void:
	var falta := _meta - position.x
	if absf(falta) < maxf(6.0, _paso_vel * delta) and _salto.is_empty():
		gesto(_luego)
		return
	_vel = move_toward(_vel, _paso_vel, 700.0 * delta)
	_avanzar(delta, signf(falta) if _salto.is_empty() else animado.mirando)


## Despacio camina y rápido galopa (con margen, para no ir y venir). El paso avanza justo lo que pisan las patas.
func _andar() -> void:
	if _vel > (190.0 if animado.animation == "caminar" else 230.0) * animado.tam:
		super._andar()
	else:
		animado.poner("caminar", -1, _vel / animado.vel_natural("caminar"))


func _pisar(delta: float) -> void:
	var y := terreno.apoyo(animado, position.x, position.y - 200.0)
	if not is_nan(y):
		position.y = lerpf(position.y, y, minf(1.0, delta * 14.0))
