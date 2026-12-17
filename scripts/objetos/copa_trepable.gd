class_name CopaTrepable
## Los puntos son píxeles del árbol original. El padre aporta giro y posición.
## La base de cada racimo coincide con una rama. Solo se mueve el follaje.

static func montar(padre: Node2D, cfg: Dictionary, tam: Vector2, k: float, espejo: bool) -> Array[ShaderMaterial]:
	var materiales: Array[ShaderMaterial] = []
	var signo := -1.0 if espejo else 1.0
	for plano in ["fondo", "frente"]:
		for r in cfg.get(plano, []):
			var punto := Vector2((float(r[1]) - tam.x * 0.5) * signo, float(r[2]) - tam.y)
			var ruta := "res://vegetacion/monte/planta_%02d.png" % int(r[0])
			var alto := float(r[3]) * k
			var s := Silueta.crear(ruta, alto, Color.BLACK, 0.0, alto * 0.02, punto.x)
			s.offset = -s.texture.get_size() * Vector2(0.5, 0.76)
			s.position = punto * k
			s.rotation = deg_to_rad(float(r[4])) * signo
			s.flip_h = espejo != (punto.y < -tam.y * 0.75)
			# El árbol tiene z 2, el niño 6. El follaje queda en 1 y 7.
			s.z_index = 5 if plano == "frente" else -1
			var mat := s.material as ShaderMaterial
			mat.set_shader_parameter("arbol", true)
			mat.set_shader_parameter("copa", 0.77)
			materiales.append(mat)
			padre.add_child(s)
	return materiales
