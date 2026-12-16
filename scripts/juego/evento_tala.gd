class_name EventoTala
extends Node2D
## A lo lejos, una palmera del fondo cae: la están cortando (el bosque se termina).
## Primero tiembla (la motosierra), después se inclina cada vez más rápido y cae
## entre las matas de la base 2. Del color del fondo.

const SHADER := preload("res://shaders/silueta.gdshader")

var lejana: BaseLejana
var _arbol: Sprite2D
var _t := 0.0


## cfg: {pieza, alto, adelante (px de pantalla a la derecha del centro)}
func iniciar(cfg: Dictionary, l: BaseLejana) -> void:
	lejana = l
	z_index = -1   # detrás de las matas de la base 2
	_arbol = Silueta.crear(String(cfg["pieza"]), float(cfg.get("alto", 320)), lejana.color, 1.5)
	_arbol.offset = Vector2(-_arbol.texture.get_width() / 2.0, -_arbol.texture.get_height())
	add_child(_arbol)
	var cam := get_viewport().get_camera_2d()
	var x := lejana.to_local(cam.get_screen_center_position()).x + float(cfg.get("adelante", 650)) if cam else 0.0
	position = Vector2(x, lejana.altura_en(x) + 30.0)


var _sono := 0


func _process(delta: float) -> void:
	_t += delta
	if _sono == 0:
		_sono = 1
		Ambiente.tocar(self, "motosierra_lejos", -6.0)
	elif _sono == 1 and _t > 2.6:
		_sono = 2
		Ambiente.tocar(self, "arbol_cae", -18.0, 0.9)   # lejos: más bajo y grave
	(_arbol.material as ShaderMaterial).set_shader_parameter("color", lejana.color)
	if _t < 2.6:   # la motosierra: tiembla apenas
		_arbol.rotation = sin(_t * 40.0) * 0.004 * _t
	elif _arbol.rotation < 1.5:   # cae cada vez más rápido
		var c := _t - 2.6
		_arbol.rotation = minf(1.5, 0.02 + c * c * 0.55)
	elif _t < 6.0:
		_arbol.rotation = 1.5 - absf(sin((_t - 4.5) * 9.0)) * 0.03 * maxf(0.0, 6.0 - _t)   # rebota y queda
