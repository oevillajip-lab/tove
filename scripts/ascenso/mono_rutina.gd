class_name MonoRutina
extends Node
## Lo que hace un mono por su cuenta en su rama, cada uno a su ritmo: se queda sentado (se
## rasca, mira), come, camina un poco por la rama y vuelve, pega un saltito o grita. Cada uno
## arranca en otro cuadro, con otra velocidad y otro orden, así nunca se mueven como clones.
## Siempre pegado a su lugar en el árbol (se aleja poco de "casa": las hojas lo siguen tapando).
## Con `libre = false` la rutina se para (el que lo maneja hace otra cosa: sacudir, huir).

const PASEO := 32.0                    # cuánto camina por la rama, a cada lado de su lugar

var mono: Animado
var casa := Vector2.ZERO
var libre := true
var _acciones: Array = []              # [nombre de la acción, peso]
var _ritmo := 1.0                      # cada mono, su velocidad
var _t := 0.0
var _tw: Tween


## acciones: {"sentado": peso, "caminar": peso, ...} con las que tenga ese mono.
func armar(a: Animado, acciones: Dictionary) -> void:
	mono = a
	casa = a.position
	_ritmo = randf_range(0.8, 1.2)
	for k in acciones:
		_acciones.append([k, float(acciones[k])])
	# sentado no repite su vuelta sin parar: la hace una vez y se queda quieto hasta la próxima acción
	mono.animation_looped.connect(func():
		if libre and mono.animation == "sentado":
			mono.poner("sentado", 0))
	_sentarse()
	mono.frame = randi() % maxi(1, mono.cantidad("sentado"))
	_t = randf_range(0.5, 4.0)          # cada uno empieza a moverse en otro momento


func parar() -> void:
	libre = false
	if _tw and _tw.is_valid():
		_tw.kill()
	mono.position.y = casa.y            # si estaba en medio de un saltito, vuelve a la rama


func soltar() -> void:
	libre = true
	_sentarse()
	_t = randf_range(1.0, 3.0)


func _process(delta: float) -> void:
	if not libre:
		return
	_t -= delta
	if _t <= 0.0:
		hacer(_elegir())


func _elegir() -> String:
	var total := 0.0
	for a in _acciones:
		total += a[1]
	var r := randf() * total
	for a in _acciones:
		r -= a[1]
		if r <= 0.0:
			return a[0]
	return "sentado"


func hacer(que: String) -> void:
	match que:
		"caminar":
			var anim := "caminar" if mono.tiene("caminar") else "correr"
			var x := casa.x + randf_range(-PASEO, PASEO)
			mono.mirando = signf(x - mono.position.x + 0.01)
			mono.poner(anim, -1, 0.55 * _ritmo)
			var dura := absf(x - mono.position.x) / 28.0 + 0.4
			_tw = create_tween()
			_tw.tween_property(mono, "position:x", x, dura)
			_tw.tween_callback(_sentarse)
			_t = dura + randf_range(1.5, 4.0)
		"saltar":
			saltito()
		"gritar", "aullar", "aullar_patas", "comer":
			var anim: String = "sacudir" if que == "gritar" else que
			mono.poner(anim, 0, 1.0)
			mono.poner(anim, -1, _ritmo * (0.5 if que == "gritar" else 0.8))
			var dura := randf_range(1.2, 2.5) if que != "comer" else randf_range(3.0, 6.0)
			_tw = create_tween()
			_tw.tween_interval(dura)
			_tw.tween_callback(_sentarse)
			_t = dura + randf_range(1.5, 4.0)
		_:
			_sentarse()
			if randf() < 0.4:               # a veces mira para el otro lado
				mono.mirando = -mono.mirando
				_sentarse()
			_t = randf_range(2.0, 5.0) / _ritmo


## Un saltito en la rama: sube, cae a su lugar (o un poco al costado) y se sienta.
func saltito() -> void:
	var x := casa.x + randf_range(-PASEO, PASEO) * 0.7
	mono.mirando = signf(x - mono.position.x + 0.01)
	mono.poner("saltar", 0)
	mono.poner("saltar", -1, _ritmo)
	_t = randf_range(2.5, 5.0)
	_tw = create_tween()
	_tw.tween_property(mono, "position", Vector2((mono.position.x + x) * 0.5, casa.y - 34.0), 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_tw.tween_property(mono, "position", Vector2(x, casa.y), 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_tw.tween_callback(_sentarse)


func _sentarse() -> void:
	var v := _ritmo * randf_range(0.5, 0.7)   # sentado se mueve despacio
	if mono.animation != "sentado":
		mono.poner("sentado", randi() % maxi(1, mono.cantidad("sentado")))
	mono.poner("sentado", -1, v)
	if not mono.is_playing():
		mono.play("sentado")
