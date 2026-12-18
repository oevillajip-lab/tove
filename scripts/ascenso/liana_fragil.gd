class_name LianaFragil
extends Liana
## La liana floja del Mundo 3 (tramo 7): parece el camino, pero al tensarse desprende
## tierra y piedritas y se suelta. El niño cae derecho (sin envión) a la repisa de abajo;
## la liana cae y queda tirada ahí ("la rota queda abajo"). Nunca se vuelve a agarrar.
## cfg: {tipo: "liana_fragil", x, y (de dónde cuelga), largo, suelo: [dx, y] (dónde queda)}

const AGUANTA := 0.45            # s colgado antes de soltarse

var _tension := 0.0
var _rota := false
var _suelo := Vector2.ZERO


func armar(cfg: Dictionary) -> void:
	super(cfg)
	var s: Array = cfg.get("suelo", [0, float(cfg["y"]) + largo + 400.0])
	_suelo = Vector2(float(cfg["x"]) + float(s[0]), float(s[1]))


func _process(delta: float) -> void:
	super(delta)
	if _rota:
		return
	if not ocupada:
		_tension = 0.0
		return
	if _tension == 0.0:                       # se tensa: tierra y piedritas desde arriba
		Ambiente.tocar(self, "rama_cruje", -8.0, 0.7)
		PiedrasQueCaen.polvo(self, punto(largo - 320.0), 50.0, 12, true)
	_tension += delta
	if _tension > AGUANTA:
		_romper()


func _romper() -> void:
	_rota = true
	remove_from_group("lianas")
	Ambiente.tocar(self, "liana", -4.0, 0.6)
	PiedrasQueCaen.polvo(self, punto(largo - 360.0), 80.0, 20, true)
	var nino: Nino = get_tree().get_first_node_in_group("nino")
	var colgado = nino.get("_liana") if nino else null
	if colgado and colgado.liana == self:
		colgado.abortar()
		nino.velocity = Vector2(0.0, 60.0)    # cae derecho a la repisa
	ocupada = true                            # ya no se mece sola: cae
	var tw := create_tween()
	tw.tween_property(self, "position:y", position.y + 700.0, 0.9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 0.9)
	tw.tween_callback(_tirada)


## Queda tirada en la repisa: un pedazo de liana rota, apoyado.
func _tirada() -> void:
	var ruta := "res://vegetacion/colgantes/liana_rota_1.png"
	var tex: Texture2D = Carga.textura(ruta)
	var tumbada := tex.get_height() > tex.get_width()    # el dibujo cuelga: se la acuesta
	var s := Silueta.crear(ruta, 170.0 if tumbada else 40.0)
	s.offset = -tex.get_size() / 2.0
	s.rotation = -PI / 2.0 if tumbada else 0.0
	var grueso := (tex.get_width() if tumbada else tex.get_height()) * s.scale.y
	s.position = _suelo + Vector2(0, -grueso / 2.0 + 4.0)    # apoyada, apenas hundida
	s.z_index = 7
	get_parent().add_child(s)
	queue_free()
