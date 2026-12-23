class_name Murcielagos
extends Node2D
## Una colonia de murciélagos que cuida un tramo ("zona"). Si el niño pasa haciendo ruido
## (corriendo, saltando; en sigilo no), bajan desde arriba de la pantalla, lo rodean y él
## corre solo un tramo corto hacia atrás (CORRIDA, o hasta "retroceso_x" si está más cerca); si choca con algo,
## ahí termina: el control siempre vuelve. Después suben y vuelven a cuidar.
## Con la leña encendida tardan más en atacar y se quedan un poco lejos de la llama;
## un golpe de leña cerca los espanta para siempre.
## cfg: {zona: [x0, x1], retroceso_x, cantidad}

enum Estado { CUIDAN, BAJAN, RODEAN, ECHAN, SUBEN, HUYEN }

const VEL := 520.0
const CORRIDA := 700.0          # lo más que lo hacen retroceder
const CHOCA := 0.3              # segundos sin avanzar: chocó con algo

var nino: Nino
var estado := Estado.CUIDAN
var _zona := Vector2.ZERO
var _retroceso := 0.0
var _cant := 5
var _bichos: Array[Dictionary] = []   # {a: Animado, v: Vector2, fase: float}
var _t := 0.0
var _hasta := 0.0
var _lejos := 0.0               # lo más atrás que llegó en esta corrida
var _quieto := 0.0
var _tranquilo := false   # entró a la zona en sigilo: este paso no lo atacan (ni al saltar un tronco)


func iniciar(cfg: Dictionary, n: Nino) -> void:
	nino = n
	var z: Array = cfg.get("zona", [0, 0])
	_zona = Vector2(float(z[0]), float(z[1]))
	_retroceso = float(cfg.get("retroceso_x", _zona.x - 300.0))
	_cant = int(cfg.get("cantidad", 5))
	z_index = 9
	add_to_group("miedo_fuego")


func _physics_process(delta: float) -> void:
	_t += delta
	var x := nino.global_position.x
	match estado:
		Estado.CUIDAN:
			if x < _zona.x:
				_tranquilo = false   # volvió atrás: el próximo paso cuenta de nuevo
			elif x < _zona.y and nino.sigilo():
				_tranquilo = true
			if nino.activo and not _tranquilo and x > _zona.x and x < _zona.y and nino.ruido() >= 0.9:
				_bajar()
		Estado.BAJAN, Estado.RODEAN:
			if _t > (2.6 if nino.lena.tiene else 1.1):
				estado = Estado.ECHAN
				_hasta = maxf(_retroceso, x - CORRIDA)
				_lejos = x
				_quieto = 0.0
				Ambiente.tocar(self, "hojas", -6.0, 1.5)
		Estado.ECHAN:
			nino.guion = -1.0 if nino.activo or nino.guion != 0.0 else 0.0
			_quieto = 0.0 if x < _lejos - 1.0 else _quieto + delta
			_lejos = minf(_lejos, x)
			if x <= _hasta or _quieto > CHOCA or not nino.activo:
				nino.guion = 0.0
				estado = Estado.SUBEN
				_t = 0.0
		Estado.SUBEN, Estado.HUYEN:
			if _t > 4.0:
				_limpiar()
				if estado == Estado.SUBEN:
					estado = Estado.CUIDAN
				else:
					queue_free()
	_volar(delta)


func _bajar() -> void:
	estado = Estado.BAJAN
	_t = 0.0
	Ambiente.tocar(self, "hojas", -10.0, 1.8)
	var arriba := _arriba_de_pantalla()
	for i in _cant:
		var a := Animado.new()
		a.cargar("res://animales/murcielago")
		a.tam = randf_range(0.75, 1.15)
		a.poner("volar", -1, randf_range(0.85, 1.2))
		a.frame = randi() % maxi(1, a.cantidad("volar"))
		add_child(a)
		a.global_position = Vector2(nino.global_position.x + randf_range(-500, 500), arriba - randf_range(0, 200))
		_bichos.append({"a": a, "v": Vector2.ZERO, "fase": randf() * TAU})


func _arriba_de_pantalla() -> float:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return nino.global_position.y - 1200.0
	return cam.get_screen_center_position().y - get_viewport_rect().size.y / cam.zoom.y / 2.0 - 120.0


## Cada uno vuela hacia su lugar: alrededor de la cabeza, o hacia arriba y afuera.
func _volar(delta: float) -> void:
	var cabeza := nino.global_position + Vector2(0, -120)
	var lejos := 150.0 if nino.lena.tiene else 70.0   # la llama los mantiene lejos
	for b in _bichos:
		var a: Animado = b.a
		var meta: Vector2
		if estado in [Estado.SUBEN, Estado.HUYEN]:
			meta = a.global_position + Vector2(signf(a.global_position.x - cabeza.x + 0.1) * 400.0, -900.0)
		else:
			var f: float = b.fase + _t * 3.2
			meta = cabeza + Vector2(cos(f) * lejos * 1.4, sin(f * 1.7) * lejos * 0.6)
		var quiere: Vector2 = (meta - a.global_position).limit_length(VEL * (1.6 if estado == Estado.HUYEN else 1.0))
		b.v = (b.v as Vector2).lerp(quiere, clampf(delta * 4.0, 0.0, 1.0))
		a.global_position += b.v * delta
		if absf(b.v.x) > 30.0:   # de perfil: mira hacia donde vuela
			a.mirando = signf(b.v.x)
			a.poner("volar")
		a.rotation = clampf(b.v.y / VEL, -1.0, 1.0) * 0.3 * a.mirando


## Un golpe de leña cerca: se van y no vuelven.
func espantar(desde: Vector2, radio: float) -> void:
	if estado in [Estado.CUIDAN, Estado.HUYEN]:
		return
	for b in _bichos:
		if (b.a as Node2D).global_position.distance_to(desde) < radio:
			if estado == Estado.ECHAN:
				nino.guion = 0.0
			estado = Estado.HUYEN
			_t = 0.0
			Ambiente.tocar(self, "hojas", -4.0, 2.0)
			return


func _limpiar() -> void:
	for b in _bichos:
		(b.a as Node).queue_free()
	_bichos.clear()
