class_name Estacas
extends Node2D
## Montones de troncos quebrados en punta en medio de la gran deslizada: el que no salta se clava.
## cfg: {tipo: "estacas", x, montones: [dx, ...]}

const CUANTAS := 6
const MEDIO := 36.0           # medio ancho del montón que mata
const ALTO := 34.0            # a esta altura sobre el suelo ya clavan (el dibujo sube más: perdona un poco)

var nino: Nino
var _montones: Array[Vector2] = []


func iniciar(cfg: Dictionary, n: Nino, terreno: Terreno) -> void:
	nino = n
	z_index = 7
	var rng := RandomNumberGenerator.new()
	for d in cfg["montones"]:
		var x := float(cfg["x"]) + float(d)
		rng.seed = int(x)
		_montones.append(Vector2(x, terreno.altura_en(x)))
		for i in CUANTAS:
			var f := float(i) / (CUANTAS - 1) * 2.0 - 1.0
			var sx := x + f * 44.0 + rng.randf_range(-5.0, 5.0)
			var alto := (168.0 - 40.0 * absf(f)) * rng.randf_range(0.82, 1.12)
			var s := Silueta.crear("res://objetos/estacas/%d.png" % ((i * 5 + int(x)) % 6), alto)
			s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height())
			s.scale.x *= rng.randf_range(0.8, 1.05)
			s.flip_h = rng.randf() < 0.5
			s.rotation = -0.2 + f * 0.24 + rng.randf_range(-0.1, 0.1)   # apuntan cuesta arriba, hacia el que baja
			s.position = Vector2(sx, terreno.altura_en(sx) + 34.0)
			add_child(s)


func _physics_process(_delta: float) -> void:
	if not nino.activo:
		return
	for m in _montones:
		var d := nino.global_position - m
		if absf(d.x) < MEDIO and absf(d.y) < 220.0 and d.y > -ALTO + d.x * 0.3:
			nino.morir()
			nino.velocity = Vector2.ZERO
			nino.trepando = true             # queda ahí, no sigue de largo (reaparecer lo suelta)
			nino.animado.rotation = 0.0
			nino.animado.poner("caer", -1, 1.6)
			nino.aterrizo.emit(nino.global_position, 1.0)
			Ambiente.tocar(self, "aterrizar", -4.0, 0.7)
