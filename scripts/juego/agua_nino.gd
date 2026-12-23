class_name AguaNino
extends Node
## El niño y el agua, igual en todos los mundos: chapuzón al entrar (cayendo, saltando o
## deslizándose), pasos que salpican, la ola que abre al avanzar, el goteo al salir y ahogarse
## donde es honda.

const HONDO := 105.0          # px bajo la superficie: más que esto, se ahoga
const HUNDE := 190.0          # px/s con que se hunde: el agua lo frena
const ESTELA := 0.13          # s entre ola y ola al avanzar corriendo
const GOTEA := 1.8            # s que sigue goteando al salir

var nino: Nino
var escena: Escena
var efectos: Efectos
var _adentro: Agua
var _antes := Vector2.ZERO    # la velocidad del cuadro anterior: al tocar el fondo ya es cero
var _envion := 0.0            # lo más rápido que venía hace un instante (deslizándose por una ladera)
var _ola := 0.0
var _gotea := 0.0
var _gota := 0.0


func iniciar(n: Nino, e: Escena, fx: Efectos) -> void:
	nino = n
	escena = e
	efectos = fx
	process_physics_priority = 10          # después que el niño
	nino.piso_agua.connect(_paso)


func _physics_process(delta: float) -> void:
	var p := nino.global_position
	var agua := escena.agua_en(p.x, p.y)         # solo si los pies la tocan (no desde una rama)
	if agua and p.y <= agua.superficie - 6.0:
		agua = null
	nino.en_agua = agua != null
	if agua and _adentro == null and not nino.trepando:
		_entrar(agua, p)
	elif agua == null and _adentro:
		_salir(p)
	_adentro = agua
	if agua:
		_avanzar(agua, p, delta)
	elif _gotea > 0.0:
		_gotear(p, delta)
	_antes = nino.velocity
	_envion = maxf(_envion - 900.0 * delta, _antes.length())


## Rompe la superficie: cuanto más rápido viene, más grande; deslizándose, el agua salta hacia adelante.
func _entrar(agua: Agua, p: Vector2) -> void:
	_gotea = 0.0
	var golpe := maxf(_antes.y, nino.velocity.y)
	if _envion > Nino.CORRER * 1.1:         # más rápido que corriendo: viene de una deslizada
		golpe = maxf(golpe, _envion)
	if golpe < 140.0:                       # entra caminando por la orilla
		_paso(p, not nino.sigilo())
		return
	var f := clampf(golpe / 520.0, 0.6, 1.5)
	nino.ruido_extra = 3.0
	Ambiente.tocar(self, "chapuzon", lerpf(-12.0, -5.0, clampf(f, 0.0, 1.0)), randf_range(0.9, 1.1))
	var hacia := _antes.x * 0.8
	efectos.salpicar(Vector2(p.x, agua.superficie), "grande", f, hacia)
	agua.onda(p.x, 0.9 + f * 0.8)
	for k in [[0.16, 0.7], [0.36, 0.45]]:   # el agua que se levantó vuelve a caer
		get_tree().create_timer(k[0]).timeout.connect(func():
			agua.onda(p.x + randf_range(-26.0, 26.0) + hacia * float(k[0]), f * float(k[1]))
			efectos.salpicar(Vector2(p.x + hacia * float(k[0]), agua.superficie), "chica", f * 0.6))


func _salir(p: Vector2) -> void:
	_gotea = GOTEA
	if nino.velocity.y < -80.0:             # salta fuera del agua
		efectos.salpicar(Vector2(p.x, _adentro.superficie), "chica", 0.9)
		_adentro.onda(p.x, 0.9)


## Dentro: la ola que empuja el cuerpo; si es honda se hunde frenado y se ahoga.
func _avanzar(agua: Agua, p: Vector2, delta: float) -> void:
	var v := absf(nino.velocity.x)
	_ola += delta * clampf(v / 200.0, 0.0, 1.2)
	if _ola > ESTELA:
		_ola = 0.0
		agua.onda(p.x + signf(nino.velocity.x) * 18.0, 0.25 if nino.sigilo() else 0.5)
	if nino.trepando:
		return
	if not nino.is_on_floor() and nino.velocity.y > HUNDE:
		nino.velocity.y = move_toward(nino.velocity.y, HUNDE, 4200.0 * delta)
	if nino.activo and p.y > agua.superficie + HONDO:
		agua.onda(p.x, 0.8)
		nino.morir()


## Cada paso dentro del agua.
func _paso(p: Vector2, fuerte: bool) -> void:
	var agua := escena.agua_en(p.x, p.y)
	if agua == null:
		return
	Ambiente.tocar(self, "paso_agua", -14.0 if fuerte else -24.0)
	efectos.salpicar(Vector2(p.x, agua.superficie), "chica", 0.9 if fuerte else 0.4, nino.velocity.x * 0.35)
	agua.onda(p.x, 0.8 if fuerte else 0.4)


func _gotear(p: Vector2, delta: float) -> void:
	_gotea -= delta
	_gota -= delta
	if _gota <= 0.0:
		_gota = randf_range(0.05, 0.1) * (1.0 + (GOTEA - _gotea) * 1.6)
		efectos.gota(p + Vector2(randf_range(-14.0, 14.0), randf_range(-90.0, -20.0)), escena.color_agua(p.x))
