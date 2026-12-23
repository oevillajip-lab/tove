class_name Frente
extends Parallax2D
## La capa del frente: árboles, troncos, matas y lianas enormes y desenfocadas, siempre negras, que pasan más rápido que
## el camino. Las plantas se mecen; los troncos no. Cada tanto cae una hoja grande (HojasFrente).
## Dan profundidad y nunca tapan el juego: lo que caería sobre una zona clave (ZonasClave) se corre al claro más cercano.
## "arboles_frente" en escena.json: [x, ...] cerca de dónde va cada árbol gigante, en el camino.

const VE := 300.0                  # px libres a cada lado del niño entre él y el borde de lo gigante
const LEJOS := 1400.0              # hasta cuánto se corre algo; si no hay claro, no se pone
const ARBOLES := ["a01_1", "a02_2", "a05_3", "a06_4", "a09_5", "a10_6"]
const RAIZ := 460.0                # los árboles nacen esto por debajo del camino: fuera de la pantalla

var _zonas: ZonasClave


func armar(esc: Escena) -> void:
	_zonas = esc.zonas
	var f: Dictionary = esc.datos.get("frente", {})
	scroll_scale = Vector2(float(f.get("paralaje", 1.4)), float(f.get("vertical", 1.0)))
	z_index = 20
	for x in esc.datos.get("arboles_frente", []):
		_arbol(float(x), esc.terreno)
	for d in f.get("piezas", []):
		_pieza(d)
	add_child(HojasFrente.new())


## De una x de la capa a la del camino (con la cámara encima), y al revés.
func _al_camino(x: float) -> float:
	return (x + (scroll_scale.x - 1.0) * get_viewport_rect().size.x * 0.5) / scroll_scale.x


func _a_la_capa(x: float) -> float:
	return x * scroll_scale.x - (scroll_scale.x - 1.0) * get_viewport_rect().size.x * 0.5


## Dónde ponerlo (x del camino) para que no tape nada importante. NAN: no hay lugar.
func _claro(x: float, s: Sprite2D) -> float:
	var ancho := s.texture.get_width() * s.scale.x
	var donde := _zonas.cerca(x, (ancho * 0.5 + VE) / scroll_scale.x, LEJOS)
	if not is_nan(donde):
		_zonas.ocupar(donde)
	return donde


func _arbol(x: float, terreno: Terreno) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(x)
	var s := Silueta.crear("res://vegetacion/arboles/%s.png" % ARBOLES[rng.randi() % ARBOLES.size()], rng.randf_range(1150, 1350), Color.BLACK, 7.0, 9.0, x)
	(s.material as ShaderMaterial).set_shader_parameter("arbol", true)
	var donde := _claro(x, s)
	if is_nan(donde):
		s.free()
		return
	s.offset = Vector2(-s.texture.get_width() * 0.5, -s.texture.get_height())
	s.flip_h = rng.randf() < 0.5
	s.position = Vector2(_a_la_capa(donde), terreno.altura_en(donde, -4000.0) + RAIZ)
	s.add_to_group("gigantes_frente")
	add_child(s)


func _pieza(d: Dictionary) -> void:
	var alto := float(d.get("alto", 500))
	var s := Silueta.crear(d["pieza"], alto, Color.BLACK, float(d.get("desenfoque", 12)), float(d.get("viento", 12)), float(d["x"]))
	var arriba: bool = d.get("desde", "abajo") == "arriba"
	var donde := _claro(_al_camino(float(d["x"])), s)
	if is_nan(donde):
		s.free()
		return
	(s.material as ShaderMaterial).set_shader_parameter("ancla_arriba", arriba)
	s.position = Vector2(_a_la_capa(donde), -260.0 if arriba else 1330.0)   # el corte de arriba, fuera de la pantalla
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
	s.add_to_group("gigantes_frente")
	add_child(s)


## Lo que cuelga de arriba sigue hacia arriba (la misma mata dada vuelta): saltando o
## trepando nunca se ve dónde termina el dibujo.
func _encima(d: Dictionary, abajo: Sprite2D) -> void:
	var s := Silueta.crear(d["pieza"], float(d.get("alto", 500)), Color.BLACK, float(d.get("desenfoque", 12)), 0.0, float(d["x"]))
	s.flip_v = true
	s.scale = abajo.scale
	s.offset = abajo.offset
	s.position = abajo.position - Vector2(0, abajo.texture.get_height() * abajo.scale.y - 40.0)
	add_child(s)
