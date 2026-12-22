class_name ClaroDeLuna
extends Node2D
## El claro del río (Mundo 3, C18 a C20): el monte se abre y la luna, grande, alumbra todo el
## cruce. Pone la luna detrás de los árboles del fondo, su resplandor, el camino de luz que
## tiembla en el agua, el borde iluminado del niño y el gorgoteo manso del río. Aparece de a
## poco al acercarse y se apaga al alejarse; mientras, la luna del recorrido se esconde.
## cfg: {tipo: "claro_luna", x, destino_x (de orilla a orilla), agua_y,
##       luna_hasta_x (opcional: la luna sigue alumbrando más allá de la orilla)}

const REFLEJO := preload("res://shaders/reflejo_luna.gdshader")
const ENTRA := 620.0             # desde esta distancia de la orilla empieza a verse
const LEJOS := 0.06              # cuánto se corre la luna con la cámara (casi nada: está lejísimos)
const HONDO := 175.0
const CIELO := -34               # detrás de los árboles de todos los planos

var nino: Nino
var _escena: Escena
var _x0 := 0.0
var _x1 := 0.0
var _luna_x1 := 0.0              # hasta dónde sigue la luna, ya sin río
var _agua_y := 0.0
var _luna: Luna
var _brillo: Sprite2D
var _reflejo: ShaderMaterial
var _rio: AudioStreamPlayer
var _cuanto := 0.0


func iniciar(cfg: Dictionary, juego: Node2D) -> void:
	nino = juego.nino
	_escena = juego.escena
	_x0 = float(cfg["x"])
	_x1 = float(cfg["destino_x"])
	_luna_x1 = float(cfg.get("luna_hasta_x", _x1))
	_agua_y = float(cfg["agua_y"])
	_brillo = _resplandor()
	_luna = Luna.new()
	_luna.z_index = CIELO
	add_child(_luna)
	_luna.armar({"radio": 150.0})
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.position = Vector2(_x0 - 60.0, _agua_y)
	r.size = Vector2(_x1 - _x0 + 120.0, HONDO)
	r.z_index = 3                      # sobre el agua, detrás de la tierra
	_reflejo = ShaderMaterial.new()
	_reflejo.shader = REFLEJO
	_reflejo.set_shader_parameter("tam", r.size)
	r.material = _reflejo
	add_child(r)
	_rio = AudioStreamPlayer.new()
	var s: AudioStreamOggVorbis = load("res://sonidos/rio_manso.ogg").duplicate()
	s.loop = true
	_rio.stream = s
	_rio.volume_db = -60.0
	add_child(_rio)


## La claridad alrededor de la luna: aclara el cielo y la bruma entre los árboles.
func _resplandor() -> Sprite2D:
	var g := Gradient.new()
	g.set_color(0, Color(0.62, 0.74, 0.95, 0.55))
	g.set_color(1, Color(0.62, 0.74, 0.95, 0.0))
	g.add_point(0.35, Color(0.55, 0.68, 0.92, 0.26))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 256
	tex.height = 256
	var s := Sprite2D.new()
	s.texture = tex
	s.scale = Vector2(9.0, 7.0)
	s.z_index = -2                     # delante del monte del fondo: la luz se cuela entre los árboles
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	s.material = m
	add_child(s)
	return s


func _process(delta: float) -> void:
	var x := nino.global_position.x
	var meta := _cerca(x, _luna_x1)
	_cuanto = move_toward(_cuanto, meta, delta * 0.5)
	visible = _cuanto > 0.003
	if _escena.luna:
		_escena.luna.modulate.a = 1.0 - _cuanto
	_sonar(_cerca(x, _x1), delta)
	if not visible:
		return
	var cam := get_viewport().get_camera_2d()
	var c := cam.get_screen_center_position()
	var medio := (_x0 + _x1) * 0.5
	var alto := get_viewport_rect().size.y / cam.zoom.y
	_luna.global_position = Vector2(c.x + (medio - c.x) * LEJOS + 130.0, c.y - alto * 0.24)
	_luna.scale = Vector2.ONE / cam.zoom  # si la vista se abre, la luna no se achica: está lejísimos
	_luna.mostrar(_cuanto)
	_brillo.global_position = _luna.global_position
	_brillo.modulate.a = _cuanto * 0.6
	_reflejo.set_shader_parameter("cuanto", _cuanto)
	_reflejo.set_shader_parameter("luna_u", (_luna.global_position.x - _x0 + 60.0) / (_x1 - _x0 + 120.0))
	if _cuanto > 0.2:
		nino.luz = maxf(nino.luz, 0.75 * _cuanto)
		nino.luz_desde = _luna.global_position
		nino.luz_color = Nino.LUNA


## 1 adentro del claro (hasta x1), 0 lejos.
func _cerca(x: float, x1: float) -> float:
	return 1.0 - smoothstep(0.0, ENTRA, maxf(maxf(_x0 - x, x - x1), 0.0))


func _sonar(meta: float, delta: float) -> void:
	if meta > 0.0 and not _rio.playing:
		_rio.play()
	_rio.volume_db = lerpf(_rio.volume_db, lerpf(-34.0, -9.0, meta) if meta > 0.0 else -60.0, minf(1.0, delta * 1.5))
	if _rio.playing and _rio.volume_db < -55.0 and meta <= 0.0:
		_rio.stop()
