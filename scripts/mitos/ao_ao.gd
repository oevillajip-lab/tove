class_name AoAo
extends Corredor
## Un Ao Ao: jabalí enorme de cuernos de carnero, caníbal. Andan en manada, cada uno con su tamaño y su paso. Persigue por
## el suelo y salta los barrancos; no trepa: embiste el árbol hasta tumbarlo. Al pindó no lo toca.
## La mente es de quien lo lleva (PersecucionAoAo): perseguir(), ir() a un lugar, gesto() en el lugar.

signal golpeo                      # un cabezazo contra el árbol

enum Modo { QUIETO, PERSIGUE, VA, GESTO, GIRA }

var modo := Modo.QUIETO
var limite := INF                  # más allá no pasa (un barranco que no puede saltar)
var _meta := 0.0
var _paso_vel := 400.0
var _veces := 0
var _luego := "quieto"
var _pego := false
var _hace := 0.0                   # s que lleva en este modo
var _tras_giro := Callable()


func armar(n: Nino, t: Terreno, tamano: float) -> void:
	iniciar("res://mitos/ao_ao", n, t, n.global_position.x - 3000.0)
	animado.tam = tamano
	velocidad = 385.0 * tamano     # a esta velocidad el galope no patina (avance de anim.json)
	alto_salto = 70.0
	visible = false
	corriendo = false
	animado.poner("quieto", -1, randf_range(0.8, 1.2))


## Aparece corriendo detrás del niño.
func soltar_en(x: float) -> void:
	poner_en(x)
	visible = true
	perseguir()


func perseguir() -> void:
	modo = Modo.PERSIGUE
	corriendo = true
	animado.mirando = sentido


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
	animado.stop()
	animado.poner(cual, 0)
	animado.poner(cual)
	animado.play(cual)


## Mira hacia ese lado (se da vuelta de verdad, a pasitos).
func encarar(dir: float) -> void:
	if animado.mirando != dir and modo != Modo.GIRA:
		var sigue := _luego
		_girar(func(): gesto(sigue))


func _girar(despues: Callable) -> void:
	_tras_giro = despues
	_pasar(Modo.GIRA)
	animado.stop()
	animado.poner("girar", 0)
	animado.play("girar")


func _pasar(m: Modo) -> void:
	modo = m
	_hace = 0.0


func llego() -> bool:
	return modo in [Modo.GESTO, Modo.QUIETO]


func tiempo() -> float:
	return _hace


func _physics_process(delta: float) -> void:
	_hace += delta
	match modo:
		Modo.PERSIGUE:
			if (limite - position.x) * sentido < 60.0:           # el barranco no se salta: frena en el borde
				gesto("escarbar")
				return
			super(delta)
		Modo.VA:
			_ir(delta)
		Modo.GIRA:
			_pisar(delta)
			if not animado.is_playing():
				animado.mirando = -animado.mirando
				animado.poner("quieto")
				_tras_giro.call()
		Modo.GESTO:
			_pisar(delta)
			var golpe := int(animado.datos.get(_luego, {}).get("golpe", -1))
			if golpe >= 0 and animado.frame >= golpe and not _pego:
				_pego = true
				golpeo.emit()
			if not animado.is_playing():
				_pego = false
				_veces -= 1
				if _veces == 0:
					modo = Modo.QUIETO
					animado.poner("quieto")
				else:
					animado.play(_luego)
		Modo.QUIETO:
			_pisar(delta)
			animado.poner("quieto")


func _ir(delta: float) -> void:
	var falta := _meta - position.x
	if absf(falta) < maxf(6.0, _paso_vel * delta) and _salto.is_empty():
		gesto(_luego)
		return
	_vel = move_toward(_vel, _paso_vel, 700.0 * delta)
	if falta * sentido > 0.0 and _paso_vel > 200.0:
		_avanzar(delta)
		return
	position.x += signf(falta) * _vel * delta
	_pisar(delta)
	var anda := "caminar" if _paso_vel < 200.0 else "correr"
	animado.poner(anda, -1, _vel / ((148.0 if anda == "caminar" else 385.0) * animado.tam))


func _pisar(delta: float) -> void:
	var y := terreno.apoyo(animado, position.x, position.y - 200.0)
	if not is_nan(y):
		position.y = lerpf(position.y, y, minf(1.0, delta * 14.0))
