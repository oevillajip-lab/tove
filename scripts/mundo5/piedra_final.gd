class_name PiedraFinal
extends Node2D
## La piedra, ya en el fondo de la grieta: quieta hasta que otro temblor la suelta y baja rodando detrás del niño. En el
## barranco él se cuelga de la liana y sube un poco: la piedra pasa por debajo, choca contra el otro lado y queda trabada en
## el saliente. Ahora es el paso. Su viaje es siempre igual (VIAJE segundos hasta el borde).

enum Estado { NADA, QUIETA, TIEMBLA, RUEDA, VUELA, TRABADA }

const LUGAR := 330.0           # dónde queda al caer, desde el pie de la grieta
const SE_SUELTA := 900.0       # cuando el niño pasa por acá
const AVISO := 0.7
const VIAJE := 4.3
const G := 2160.0

var estado := Estado.NADA
var roca: RocaRueda
var _nino: Nino
var _terreno: Terreno
var _x := 0.0
var _y := 0.0
var _borde := 0.0
var _otro := 0.0
var _t := 0.0
var _vel := Vector2.ZERO


func iniciar(n: Nino, t: Terreno, datos: Dictionary, o: Vector2) -> void:
	_nino = n
	_terreno = t
	_x = o.x + float(datos["fondo_x"])
	_y = o.y + float(datos["fondo_y"])
	_borde = o.x + float(datos["borde_x"])
	_otro = o.x + float(datos["otro_x"])


func _apoyo(x: float) -> float:
	return _terreno.altura_en(x, _y - 60.0) - RocaRueda.RADIO + 8.0


func dejar(r: RocaRueda) -> void:
	roca = r
	roca.visible = true
	roca.asentar(false)
	roca.rodar(false)
	estado = Estado.QUIETA
	_t = 0.0


## Reapareció cerca: la piedra vuelve a estar quieta donde cayó (si ya se trabó, queda trabada).
func reponer(r: RocaRueda) -> void:
	if estado == Estado.TRABADA:
		return
	dejar(r)
	roca.position = Vector2(_x + LUGAR, _apoyo(_x + LUGAR))


## Volvió a la bajada: la piedra es otra vez de BajadaGrieta.
func olvidar() -> void:
	estado = Estado.NADA
	if roca:
		roca.asentar(false)
		roca.rodar(false)
		roca.visible = false


func trabada(r: RocaRueda) -> void:
	dejar(r)
	roca.position = Vector2(_otro - RocaRueda.RADIO - 8.0, _y + 306.0 - RocaRueda.RADIO)
	_trabar()


func _trabar() -> void:
	estado = Estado.TRABADA
	roca.rodar(false)
	roca.asentar(true)


func _physics_process(delta: float) -> void:
	_t += delta
	match estado:
		Estado.QUIETA:
			roca.llevar(roca.position.lerp(Vector2(_x + LUGAR, _apoyo(_x + LUGAR)), minf(1.0, delta * 7.0)))
			if _nino.activo and _nino.global_position.x > _x + SE_SUELTA and _nino.global_position.x < _borde + 40.0:
				estado = Estado.TIEMBLA
				_t = 0.0
				Ambiente.tocar(self, "terremoto", 0.0, 0.85)
				(get_viewport().get_camera_2d() as Camara).temblar(13.0, 1.6)
				PiedrasQueCaen.polvo(self, _nino.global_position + Vector2(80, -330), 700.0, 34, true)
		Estado.TIEMBLA:
			roca.position.x += randf_range(-1.5, 1.5)
			if _t > AVISO:
				estado = Estado.RUEDA
				_t = 0.0
				roca.rodar(true)
		Estado.RUEDA:
			var f := _t / VIAJE
			var x := lerpf(_x + LUGAR, _borde, pow(f, 1.6))
			roca.llevar(Vector2(x, _apoyo(minf(x, _borde - 12.0))))
			_tocar()
			if f >= 1.0:
				estado = Estado.VUELA
				_vel = Vector2(1.6 * (_borde - _x - LUGAR) / VIAJE, 0.0)
		Estado.VUELA:
			_vel.y += G * delta
			roca.llevar(roca.position + _vel * delta)
			_tocar()
			var tope := _otro - RocaRueda.RADIO - 8.0
			if roca.position.x > tope and _vel.x > 0.0:
				roca.position.x = tope
				_vel.x = 0.0
				roca.golpe(1.0)
				PiedrasQueCaen.polvo(self, Vector2(_otro, roca.position.y - 60.0), 90.0, 26)
			var abajo := _y + 306.0 - RocaRueda.RADIO
			if roca.position.y >= abajo:
				roca.position = Vector2(tope, abajo)
				roca.golpe(0.7)
				_trabar()


func _tocar() -> void:
	if roca.aplasta(_nino):
		_nino.soltar_todo()
		roca.matar(_nino)
