class_name NubeMurcielagos
extends Node2D
## Una nube de murciélagos que vuela con el niño, por arriba: se tira sobre él y se vuelve a
## abrir. No lo toca.

const CUANTOS := 9

var nino: Nino
var _bichos: Array[Animado] = []
var _t := 0.0
var _se_van := false


func iniciar(n: Nino) -> void:
	nino = n
	Ambiente.tocar(self, "hojas", -8.0, 1.8)
	for i in CUANTOS:
		var a := Animado.new()
		a.cargar("res://animales/murcielago")
		a.tam = randf_range(0.7, 1.2)
		a.z_index = 9
		a.poner("volar", -1, randf_range(0.9, 1.3))
		a.position = nino.global_position + Vector2(-900.0 - i * 60.0, -randf_range(380.0, 700.0))
		add_child(a)
		_bichos.append(a)


## Se dispersan para arriba y no vuelven.
func irse() -> void:
	_se_van = true
	_t = 0.0


func _physics_process(delta: float) -> void:
	_t += delta
	for i in _bichos.size():
		var a := _bichos[i]
		var f := _t * (1.2 + 0.13 * i) + i * 0.7
		var meta := nino.global_position + Vector2(-140.0 + cos(f) * 330.0, -250.0 + sin(f * 1.7) * 95.0)
		if _se_van:
			meta = a.position + Vector2(-300.0 - 60.0 * i, -420.0)
		var v := ((meta - a.position) * 2.2).limit_length(760.0)
		a.position += v * delta
		a.mirando = 1.0 if v.x > -60.0 else -1.0
		a.poner("volar")
	if _se_van and _t > 5.0:
		queue_free()
