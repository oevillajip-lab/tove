class_name Frente
extends Parallax2D
## La capa del frente: troncos, matas y lianas enormes y desenfocadas, siempre negras,
## que pasan más rápido que el camino. Las plantas se mecen; los troncos no.
## Cada tanto cae una hoja grande (HojasFrente).


func armar(f: Dictionary) -> void:
	scroll_scale = Vector2(float(f.get("paralaje", 1.4)), 1.0)
	z_index = 20
	for d in f.get("piezas", []):
		var alto := float(d.get("alto", 500))
		var s := Silueta.crear(d["pieza"], alto, Color.BLACK, float(d.get("desenfoque", 12)), float(d.get("viento", 12)), float(d["x"]))
		var arriba: bool = d.get("desde", "abajo") == "arriba"
		(s.material as ShaderMaterial).set_shader_parameter("ancla_arriba", arriba)
		s.position = Vector2(float(d["x"]), -260.0 if arriba else 1330.0)   # el corte de arriba, fuera de la pantalla
		s.offset = Vector2(-s.texture.get_width() / 2.0, 0.0 if arriba else -s.texture.get_height())
		if arriba:
			s.scale *= 1.25
		add_child(s)
	add_child(HojasFrente.new())
