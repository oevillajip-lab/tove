class_name Kai
extends Node2D
## Los ka'i (monos capuchinos) del Mundo 3, tramo 6: una tropa sentada en el árbol por donde
## se sube. Siempre la misma silueta (solo "sentado", "saltar" y "caminar"). Cuando el niño
## llega cerca, huyen: saltan de a uno hacia arriba y afuera, entre las copas, y no vuelven.
## El árbol se trepa libre.
## cfg: {tipo: "kai", x (el tronco), suelo_y, monos: [[dx, y], ...], cerca (px, 650)}

const ANIM := "res://animales/mono_capuchino"

var nino: Nino
var _x := 0.0
var _cerca := 650.0
var _monos: Array[Animado] = []
var _huyeron := false


func iniciar(cfg: Dictionary, n: Nino) -> void:
	nino = n
	z_index = 3
	_x = float(cfg["x"])
	_cerca = float(cfg.get("cerca", _cerca))
	for m in cfg.get("monos", []):
		var a := Animado.new()
		a.cargar(ANIM)
		a.mirando = -1.0                  # miran hacia donde viene el niño
		a.poner("sentado")
		a.position = Vector2(_x + float(m[0]), float(m[1]))
		add_child(a)
		_monos.append(a)


func _physics_process(_delta: float) -> void:
	if _huyeron or not nino.activo or absf(nino.global_position.x - _x) > _cerca:
		return
	_huyeron = true
	Ambiente.tocar(self, "hojas", -6.0, 1.0)
	for i in _monos.size():
		_huir(_monos[i], 0.25 + i * 0.35)


## Se asusta, salta dos veces hacia arriba y afuera (lejos del niño) y se pierde en la copa.
func _huir(a: Animado, espera: float) -> void:
	var lado := signf(a.position.x - nino.global_position.x + 0.1)
	var tw := create_tween()
	tw.tween_interval(espera)
	tw.tween_callback(func():
		a.mirando = lado
		a.poner("saltar"))
	tw.tween_property(a, "position", a.position + Vector2(lado * 160.0, -110.0), 0.45)
	tw.tween_property(a, "position", a.position + Vector2(lado * 360.0, -260.0), 0.45)
	tw.parallel().tween_property(a, "modulate:a", 0.0, 0.45)
	tw.tween_callback(a.queue_free)
