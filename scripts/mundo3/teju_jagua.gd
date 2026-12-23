class_name TejuJagua
extends Animado
## El Teju Jagua: una mole de siete cabezas, lenta y pesada (animar_teju_jagua.py). Avanza lo que caminan sus
## patas ("avance" de anim.json), nunca patina, y cada pisada se siente: golpe grave, polvo y una vibración chica.
## `await hacer("caminar", 2)` pasa la animación dos veces. Todas empiezan y terminan parado: se encadenan solas.

signal termino

const TAM := 2.0                 # 800 px de alto: más de cinco niños
const ECHADO := 105.0           # echado, además, medio oculto detrás del terreno: solo asoma el lomo
const VIBRA := {"levantarse": 9.0, "caminar": 7.0, "girar": 5.0, "empujar": 5.0}

var _terreno: Terreno
var _oye: Node2D                 # el niño: de lejos la pisada se siente menos
var _ritmo := 1.0                # < 0: la animación pasa al revés
var _fase := 0.0                 # vueltas de animación hechas
var _vueltas := 0


func preparar(terreno: Terreno, oye: Node2D) -> void:
	_terreno = terreno
	_oye = oye
	cargar("res://mitos/teju_jagua")
	tam = TAM
	mirando = 1.0                  # el dibujo ya mira a la izquierda
	hacer("dormir", 0)


## Pasa la animación `vueltas` veces (0: sin fin) y avisa al terminar.
func hacer(anim: String, vueltas := 1, ritmo := 1.0) -> void:
	_vueltas = vueltas
	_ritmo = ritmo
	_fase = 0.0
	poner(anim, 0 if ritmo > 0.0 else cantidad(anim) - 1)
	if vueltas > 0:
		await termino


## Ruge: el sonido empieza cuando abren las bocas (la de arriba primero) y vibra todo.
func rugir() -> void:
	get_tree().create_timer(0.4, false, true).timeout.connect(func():
		Ambiente.tocar(get_parent(), "jaguar_rugido", 0.0, 0.52)
		Ambiente.tocar(get_parent(), "pecari_grunido", -8.0, 0.4)
		var cam := get_viewport().get_camera_2d() as Camara
		if cam:
			cam.temblar(6.0, 2.4))
	await hacer("rugir")


## Cuánto llega hacia adelante en este cuadro (px desde su centro).
func frente(anim := "", cuadro := 0) -> float:
	var lista: Array = datos["empujar"]["frente"]
	return float(lista[cuadro if anim != "" else mini(frame, lista.size() - 1)]) * absf(scale.x)


func largo(anim: String) -> float:
	return float(datos[anim].get("avance", 0.0)) * float(datos[anim]["escala"]) * tam


## Con "tiron" avanza a impulsos, igual que en el dibujo (avance() en animar_teju_jagua.py).
func _recorrido(fase: float) -> float:
	return fase - float(datos[animation].get("tiron", 0.0)) * sin(2.0 * TAU * fase) / (2.0 * TAU)


func _physics_process(delta: float) -> void:
	var n := cantidad(animation)
	var antes := _fase
	_fase += delta * fps(animation) * absf(_ritmo) / n
	var fin := _vueltas > 0 and _fase >= _vueltas
	if fin:
		_fase = _vueltas
	position.x -= mirando * largo(animation) * (_recorrido(_fase) - _recorrido(antes))
	var y := _terreno.apoyo(self, position.x, position.y - 200.0) if _terreno else NAN
	if not is_nan(y):
		position.y = move_toward(position.y, y + ECHADO * _echado(), 120.0 * delta)
	var cuadro := n - 1 if fin else int(fposmod(_fase, 1.0) * n)
	if cuadro != frame or fin:
		frame = cuadro if _ritmo > 0.0 else n - 1 - cuadro
		if not fin and float(cuadro) in datos[animation].get("pisadas", []):
			_pisar(float(VIBRA.get(animation, 5.0)))
	if fin and _vueltas > 0:
		_vueltas = 0
		termino.emit()


## 1 echado, 0 parado.
func _echado() -> float:
	if animation == "dormir":
		return 1.0
	if animation != "levantarse":
		return 0.0
	return 1.0 - smoothstep(0.12, 0.62, _fase if _ritmo > 0.0 else 1.0 - _fase)


func _pisar(vibra: float) -> void:
	var fuerza := clampf(1.0 - (absf(position.x - _oye.global_position.x) - 1900.0) / 1800.0, 0.0, 1.0)
	if fuerza <= 0.0:
		return
	Ambiente.tocar(get_parent(), "aterrizar", lerpf(-20.0, -6.0, fuerza), randf_range(0.32, 0.4))
	PiedrasQueCaen.polvo(get_parent(), position + Vector2(randf_range(-330.0, 120.0) * mirando, -4.0), 90.0, 7)
	var cam := get_viewport().get_camera_2d() as Camara
	if cam:
		cam.temblar(vibra * fuerza, 0.4)
