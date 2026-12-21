class_name EventoPombero
extends Node2D
## El Pombero junto a la fogata. Está acostado apenas después del fuego. Cuando el niño
## llega a `freno_x` se corta el control: el Pombero se levanta mirando al niño, espera,
## gira, da tres pasos, vuelve a mirarlo y hace el gesto (se agacha, toma una leña
## imaginaria y muestra qué hacer con la mano vacía), espera mirándolo, gira y se va
## caminando lento. El control vuelve en cuanto su silueta sale entera de la pantalla:
## el niño ya puede encender su leña en la fogata (NinoLena).
## Mientras dura, la cámara centra al niño y se acerca un poco (ENCUADRE_*): el Pombero
## entra entero en cuadro y, al irse, sale en ~4–6 s a su paso lento. Al volver el control
## la cámara vuelve de a poco a lo normal; el Pombero ya no está.
## cfg: {x (donde está acostado), freno_x (donde se corta el control)}

enum Paso { ACOSTADO, LEVANTA, GUION, SE_VA }

## Lo que hace después de levantarse. Entre cada movimiento (pararse, girar 3D real, caminar, el gesto)
## siempre hay una pausa quieto. [qué hace, mira (-1 al niño), segundos]
## Nota: "girar" (Left_Turn 3D) gira de perfil mirando en `mirando` hacia el lado opuesto (180° reales).
const GUION := [
	["quieto", -1.0, 1.0],     # se levantó: pausa quieto mirándolo
	["girar", -1.0, 0.0],      # giro 3D real (izquierda -> derecha)
	["quieto", 1.0, 0.8],      # pausa quieto mirando a la derecha
	["caminar", 1.0, 0.0],     # camina sus pasos
	["quieto", 1.0, 0.9],      # para: pausa quieto
	["girar", 1.0, 0.0],       # giro 3D real (derecha -> izquierda, hacia el niño)
	["quieto", -1.0, 0.8],     # pausa quieto mirando al niño
	["mostrar", -1.0, 0.0],    # el gesto de agarrar la leña
	["quieto", -1.0, 0.9],     # pausa quieto mirándolo
	["girar", -1.0, 0.0],      # giro 3D real (izquierda -> derecha)
	["quieto", 1.0, 0.7],      # pausa quieto antes de irse caminando
]

const CAMINA := 75.0           # px/s: lento, nunca corre
const PASOS := 3.0             # pasos antes del gesto (una vuelta de "caminar" son dos pasos)
const ENCUADRE_ADELANTE := 0.0 # el niño centrado
const ENCUADRE_ZOOM := 1.12    # algo más cerca (en 780x360 se ven ~2090 px en vez de 2340)

var nino: Nino
var animado: Animado
var paso := Paso.ACOSTADO
var _i := 0                    # en qué paso del GUION va
var _terreno: Terreno
var _freno := 0.0
var _t := 0.0                  # lo que falta de la espera o de los pasos
var _reloj := 0.0              # s de simulación desde que se cortó el control (para las trazas)
var _sale := 0.0               # _reloj al empezar a irse
var _vel := 0.0                # velocidad actual al caminar (arranque y frenado suaves)


func iniciar(cfg: Dictionary, n: Nino, esc: Escena) -> void:
	nino = n
	_terreno = esc.terreno
	var x := float(cfg.get("x", 0))
	_freno = float(cfg.get("freno_x", x - 600.0))
	global_position = Vector2(x, _terreno.altura_en(x, float(cfg.get("y", -200.0)) - 300.0) + 10.0)
	z_index = 5
	animado = Animado.new()
	animado.cargar("res://personajes/pombero")
	animado.mirando = -1.0       # mira hacia donde viene el niño
	animado.giro_suave = 0.0     # usa la animación 3D real "girar" (Left_Turn), nunca volteo plano tipo hoja
	add_child(animado)
	animado.poner("levantarse", 0)


func _physics_process(delta: float) -> void:
	_t -= delta
	if paso != Paso.ACOSTADO:
		_reloj += delta
	match paso:
		Paso.ACOSTADO:
			if nino.activo and nino.is_on_floor() and nino.global_position.x >= _freno:
				nino.congelado = true   # el mito entra en acción: sin control
				nino.mirando = 1.0
				var cam := get_viewport().get_camera_2d() as Camara
				if cam:
					cam.encuadrar(self, ENCUADRE_ADELANTE, ENCUADRE_ZOOM)
				_fase(Paso.LEVANTA, -1.0, "levantarse")
		Paso.LEVANTA:
			if not animado.is_playing():
				_paso_guion(0)
		Paso.GUION:
			var g: Array = GUION[_i]
			if g[0] == "caminar":
				_caminar(delta)
			var listo: bool = (not animado.is_playing()) if (g[0] in ["mostrar", "girar"]) else _t <= 0.0
			if listo:
				if _i + 1 < GUION.size():
					_paso_guion(_i + 1)
				else:
					_sale = _reloj
					_fase(Paso.SE_VA, 1.0, "caminar")
		Paso.SE_VA:
			_caminar(delta)
			if _fuera_de_pantalla():
				print("Pombero: vuelve el control a los %.2f s (x %.0f, caminó %.2f s para salir; niño en x %.0f)"
					% [_reloj, global_position.x, _reloj - _sale, nino.global_position.x])
				nino.congelado = false
				var cam := get_viewport().get_camera_2d() as Camara
				if cam:
					cam.soltar(self)   # vuelve al encuadre normal, de a poco
				queue_free()


## Un paso del guion: [qué hace, hacia dónde mira, segundos].
func _paso_guion(i: int) -> void:
	_i = i
	var g: Array = GUION[i]
	var dura: float = g[2]
	if g[0] == "caminar":
		dura = animado.cantidad("caminar") / animado.fps("caminar") * PASOS / 2.0
	_fase(Paso.GUION, g[1], g[0], dura)


## Pasa a otra fase: hacia dónde mira, qué animación (vacío = queda quieto en el último
## cuadro, sin girar) y cuánto dura (si no la mide la animación).
func _fase(p: Paso, mirar: float, anim: String, dura := 0.0) -> void:
	paso = p
	_t = dura
	if anim != "caminar":
		_vel = 0.0
	animado.mirando = mirar
	if anim != "":
		animado.poner(anim)
	print("Pombero: %s a los %.2f s (x %.0f)" % [Paso.keys()[p], _reloj, global_position.x])


func _caminar(delta: float) -> void:
	if animado.girando():
		_vel = move_toward(_vel, 0.0, 220.0 * delta)
		return
	_vel = move_toward(_vel, CAMINA, 130.0 * delta)
	var nx := global_position.x + _vel * animado.mirando * delta
	var y := _terreno.altura_en(nx, global_position.y - 120.0)
	global_position = Vector2(nx, global_position.y if is_nan(y) else y + 10.0)


## La silueta entera ya pasó el borde derecho de la pantalla.
func _fuera_de_pantalla() -> bool:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return true
	var medio := get_viewport_rect().size.x / cam.zoom.x / 2.0
	var ancla: Array = animado.datos["caminar"].get("ancla", [0, 0])
	var izquierda := global_position.x - float(ancla[0]) * absf(animado.scale.x)
	return izquierda > cam.get_screen_center_position().x + medio
