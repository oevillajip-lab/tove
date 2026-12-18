class_name Carayas
extends Node2D
## Una tropa de carayás (monos aulladores) sentados en una copa. Aúllan (boca abierta, y
## mientras dura el aullido tapan los pasos del niño: Aullido) y después se esconden en lo
## espeso de la copa: se los ve bajar y se sacuden las hojas. Así se juega sin sonido.
## Solos aúllan cada tanto ("periodo"); con la harpía, ella decide cuándo (aullar / asomar).
## cfg: {tipo: "carayas", x, y (la rama donde se sientan), cantidad, periodo, dura}

const ANIM := "res://animales/mono"
const ESCONDE := 46.0            # cuánto bajan para meterse en la copa

var periodo := 0.0               # 0: los maneja otro (la harpía)
var dura := 5.9                  # lo que dura sonidos/caraya_aullido.ogg
var escondidos := false
var _monos: Array[Animado] = []
var _base: Array[Vector2] = []
var _t := 0.0


func armar(cfg: Dictionary) -> void:
	z_index = 1                   # detrás de la copa: al esconderse quedan tapados por las hojas
	var x0 := float(cfg["x"])
	var y := float(cfg.get("y", 0.0))
	periodo = float(cfg.get("periodo", 0.0))
	dura = float(cfg.get("dura", 4.0))
	for i in int(cfg.get("cantidad", 3)):
		var a := Animado.new()
		a.cargar(ANIM)
		a.mirando = 1.0 if i % 2 == 0 else -1.0
		a.poner("sentado")
		var p := Vector2(x0 + (i - 1) * 70.0, y - absf(i - 1) * 18.0)
		a.position = p
		add_child(a)
		_monos.append(a)
		_base.append(p)
	_t = randf() * 4.0


func _process(delta: float) -> void:
	if periodo <= 0.0:
		return
	_t += delta
	if _t > periodo:
		_t = 0.0
		aullar(false)
		get_tree().create_timer(dura + 1.5).timeout.connect(asomar)


## Aúllan y, si "esconderse", después se meten en la copa.
func aullar(esconderse := true) -> void:
	Aullido.sonar(dura)
	Ambiente.tocar(self, "caraya_aullido", 0.0)
	for a in _monos:
		a.poner("aullar")
	if not esconderse:
		get_tree().create_timer(dura).timeout.connect(func():
			for a in _monos:
				a.poner("sentado"))
		return
	get_tree().create_timer(1.6).timeout.connect(_esconder)


func _esconder() -> void:
	escondidos = true
	Ambiente.tocar(self, "hojas", -8.0, 1.1)
	for i in _monos.size():
		var a := _monos[i]
		a.poner("agazapado")
		create_tween().tween_property(a, "position", _base[i] + Vector2(0, ESCONDE), 0.5)
		PiedrasQueCaen.polvo(self, _base[i] + Vector2(0, -30), 120.0, 10, true)
	var ef := get_tree().get_first_node_in_group("efectos")
	if ef:
		ef.hojitas(_base[0] + Vector2(0, -40), 8, 0.6)


func asomar() -> void:
	escondidos = false
	for i in _monos.size():
		var a := _monos[i]
		a.poner("sentado")
		create_tween().tween_property(a, "position", _base[i], 0.8)
