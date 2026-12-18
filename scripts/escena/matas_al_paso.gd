class_name MatasAlPaso
extends Node
## Las matas y plantas (las del camino y las puestas en el mundo) por donde pasa el niño se mueven un poco (las rozó): corriendo más, en sigilo
## apenas. Solo las que tiene justo encima; se calman solas. Cada mata que se mueve usa un
## material propio mientras dura (las demás comparten uno, así el viento sigue igual).

const CALMA := 1.6              # cuánto baja la sacudida por segundo
const CORRIENDO := 0.9
const EN_SIGILO := 0.35

var _matas: Array[Sprite2D] = []   # ordenadas por x
var _xs: PackedFloat32Array = []
var _moviendo := {}                # Sprite2D -> [sacudida, material compartido]


## Toma las plantas que hay en padre: las que se mecen con el viento (las rocas y troncos no).
func armar(padre: Node) -> void:
	for c in padre.get_children():
		if c is Sprite2D and c.material is ShaderMaterial and float((c.material as ShaderMaterial).get_shader_parameter("viento")) > 0.0:
			_matas.append(c)
	_matas.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
	for m in _matas:
		_xs.append(m.global_position.x)


func _process(delta: float) -> void:
	var nino: Nino = get_tree().get_first_node_in_group("nino")
	if nino and nino.activo and (absf(nino.velocity.x) > 40.0 or absf(nino.velocity.y) > 200.0):
		_rozar(nino, EN_SIGILO if nino.sigilo() else CORRIENDO)
	for m in _moviendo.keys():
		var d: Array = _moviendo[m]
		d[0] -= delta * CALMA
		if d[0] <= 0.0 or not is_instance_valid(m):
			if is_instance_valid(m):
				m.material = d[1]
			_moviendo.erase(m)
		else:
			(m.material as ShaderMaterial).set_shader_parameter("sacudida", d[0] * d[0])


func _rozar(nino: Nino, fuerza: float) -> void:
	var p := nino.global_position
	var i := _xs.bsearch(p.x - 150.0)
	while i < _matas.size() and _xs[i] < p.x + 150.0:
		var m := _matas[i]
		i += 1
		var medio := m.texture.get_width() * m.scale.x * 0.35
		if absf(m.global_position.x - p.x) > medio or absf(m.global_position.y - p.y) > 90.0:
			continue
		if not _moviendo.has(m):
			var propio := (m.material as ShaderMaterial).duplicate()
			_moviendo[m] = [0.0, m.material]
			m.material = propio
		_moviendo[m][0] = maxf(_moviendo[m][0], fuerza)
