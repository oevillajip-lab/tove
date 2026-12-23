class_name Frente
extends Parallax2D
## La capa del frente: troncos, matas y lianas enormes y desenfocadas, siempre negras,
## que pasan más rápido que el camino. Las plantas se mecen; los troncos no.
## Cada tanto cae una hoja grande (HojasFrente).


func armar(f: Dictionary, montes := []) -> void:
	scroll_scale = Vector2(float(f.get("paralaje", 1.4)), float(f.get("vertical", 1.0)))
	z_index = 20
	for d in f.get("piezas", []):
		var alto := float(d.get("alto", 500))
		var s := Silueta.crear(d["pieza"], alto, Color.BLACK, float(d.get("desenfoque", 12)), float(d.get("viento", 12)), float(d["x"]))
		var arriba: bool = d.get("desde", "abajo") == "arriba"
		(s.material as ShaderMaterial).set_shader_parameter("ancla_arriba", arriba)
		s.position = Vector2(float(d["x"]), -260.0 if arriba else 1330.0)   # el corte de arriba, fuera de la pantalla
		if String(d["pieza"]).get_file().begins_with("tronco_"):
			# Son secciones de tronco. Mantener ambos cortes fuera de la cámara
			# incluso en el extremo superior de una trepada.
			s.position.y = 1820.0
			s.scale.y = maxf(s.scale.y, 2450.0 / s.texture.get_height())
			var madera := s.material as ShaderMaterial
			madera.set_shader_parameter("arbol", true)
			madera.set_shader_parameter("viento", 0.0)
		s.offset = Vector2(-s.texture.get_width() / 2.0, 0.0 if arriba else -s.texture.get_height())
		if arriba:
			s.scale *= 1.25
			_encima(d, s)
		add_child(s)
	for m in montes:
		var monte := MonteFrente.new()
		add_child(monte)
		monte.iniciar(m, scroll_scale.x)
	add_child(HojasFrente.new())


## Lo que cuelga de arriba sigue hacia arriba (la misma mata dada vuelta): saltando o
## trepando nunca se ve dónde termina el dibujo.
func _encima(d: Dictionary, abajo: Sprite2D) -> void:
	var s := Silueta.crear(d["pieza"], float(d.get("alto", 500)), Color.BLACK, float(d.get("desenfoque", 12)), 0.0, float(d["x"]))
	s.flip_v = true
	s.scale = abajo.scale
	s.offset = abajo.offset
	s.position = abajo.position - Vector2(0, abajo.texture.get_height() * abajo.scale.y - 40.0)
	add_child(s)
