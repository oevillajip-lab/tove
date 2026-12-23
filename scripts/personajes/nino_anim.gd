class_name NinoAnim
extends RefCounted
## Elige la animación del niño según lo que está haciendo, y le da una estela
## suave (bordes desenfocados en la dirección del movimiento) cuando se mueve rápido.

const CORRE_LENA := ["antorcha_correr", "antorcha_agitar_correr"]      # las mismas piernas, cuadro por cuadro
const ESTELA := 0.011            # cuánto se estira el desenfoque por px/s de velocidad

var _hundir := 0.0
var _piso_antes := false
var nino: Nino
var _salto := "salto_quieto"
var _aire := false
var _aterriza := 0.0


func _init(n: Nino) -> void:
	nino = n


func elegir(delta: float) -> void:
	_elegir(delta)
	_apoyar()


## Los pies de cada cuadro tocan el suelo (un poco hundidos en el pasto; en una rama, apenas).
func _apoyar() -> void:
	var a := nino.animado
	if not a.tiene(a.animation):
		return
	var hundir := (7.0 if nino.en_rama else (5.0 if nino.resbalando() else Nino.HUNDIR)) if nino.is_on_floor() else 0.0   # los pies se apoyan dentro de la rama
	# sin saltos: cuánto se hunden los pies cambia de a poco (si no, un cuadro raro hace temblar)
	if nino.is_on_floor() and _piso_antes:   # de rama a tierra (o al revés) con los pies apoyados: de a poco
		_hundir = move_toward(_hundir, hundir, 40.0 * nino.get_physics_process_delta_time())
	else:   # despega o aterriza: enseguida
		_hundir = hundir
	_piso_antes = nino.is_on_floor()
	a.position.y = _hundir - a.pies_en(a.animation, a.frame)


func _elegir(delta: float) -> void:
	var a := nino.animado
	a.mirando = nino.mirando
	var vx := absf(nino.velocity.x)
	if nino.resbala(delta):                  # tirado por la pendiente (o levantándose)
		_aire = false
		return
	if not nino.is_on_floor():
		if not _aire:
			_aire = true
			_salto = "salto_corriendo" if vx > 150.0 else "salto_quieto"
		var vy := nino.velocity.y
		a.rotation = 0.0
		if nino.estira_a_liana():                # los brazos arriba hacia la liana: se ve que llega
			_poner("agarrarse", 0)
			return
		_poner(_salto, cuadro_salto(vy))   # con leña, su versión
		return
	a.rotation = 0.0
	if _aire:
		_aire = false
		_aterriza = 0.12
	if nino.golpe > 0.0:                                   # cayó de alto: se agacha y se levanta
		var n := a.cantidad("aterrizar_fuerte")
		_poner("aterrizar_fuerte", mini(n - 1, int((0.7 - nino.golpe) / 0.7 * n)))
	elif nino.lento > Nino.TRASTABILLA - 0.6 and vx > 30.0:  # primeros pasos torpes
		var n := a.cantidad("trastabillar")
		_poner("trastabillar", mini(n - 1, int((Nino.TRASTABILLA - nino.lento) / 0.6 * n)))
	elif _aterriza > 0.0:
		_aterriza -= delta
		_poner(_salto, 5)
	elif vx < 15.0:
		if nino.en_rama:
			_poner("mirar_abajo" if Input.is_action_pressed("bajar") else "agachado_rama", 0)
		else:
			if nino.sigilo():
				_poner("agachado_rama", 0)
			else:
				_poner("quieto")       # respira, se mueve apenas
	elif nino.sigilo() or nino.en_rama:
		_poner("sigilo", -1, clampf(vx / Nino.SIGILO, 0.5, 1.3))
	else:
		_poner("correr", -1, clampf(vx / Nino.CORRER, 0.55, 1.1))


## Qué cuadro del salto va según si sube o cae (también lo usa la Apertura).
static func cuadro_salto(vy: float) -> int:
	return 1 if vy < -250.0 else (2 if vy < -80.0 else (3 if vy < 200.0 else 4))


## Pone la animación; con la leña en la mano, su versión con la leña (los cuadros
## del salto se reparten en los de antorcha_salto, que tiene más).
func _poner(nombre: String, cuadro := -1, velocidad := 1.0) -> void:
	var a := nino.animado
	var otra := nino.lena.anim(nombre)
	if otra != nombre and cuadro >= 0:
		var n := a.cantidad(nombre)
		cuadro = mini(a.cantidad(otra) - 1, int(float(cuadro) / maxf(1.0, n - 1) * (a.cantidad(otra) - 1))) if n > 0 else 0
	var iba := a.frame if cuadro < 0 and a.animation != otra and a.animation in CORRE_LENA and otra in CORRE_LENA else -1
	if otra == "antorcha_agitar" and a.animation != otra:
		iba = 1                              # con la leña ya levantada: arranca hacia adelante
	a.poner(otra, -1 if otra == "antorcha_agitar" else cuadro, velocidad)
	if iba >= 0:
		a.frame = iba                        # empieza a sacudirla sin perder el paso


## Bordes desenfocados en la dirección del movimiento (más al correr, saltar o caer).
func estela() -> void:
	var v := nino.velocity * ESTELA if nino.activo and not nino.trepando else Vector2.ZERO
	var m := nino.animado.material as ShaderMaterial
	m.set_shader_parameter("estela", v / maxf(0.01, absf(nino.animado.scale.y)))
