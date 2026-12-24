class_name YvyArde
extends Sprite2D
## El fuego de un Yvy Póra (es madera seca). Prende chiquito donde lo tocaron, se le extiende a todo el cuerpo y lo va
## consumiendo. Las llamas salen de su silueta y quedan para atrás: si corre a la izquierda van a la derecha, y al revés.

const AGARRA := 3.2           # s hasta que le agarró todo el cuerpo
const CHICA := 16.0           # px de llama al principio...
const GRANDE := 92.0          # ... y cuando ya arde entero
const CONSUME := 7.5          # s que tarda en consumirse
const VEL := 300.0            # a esta velocidad la llama queda bien acostada

var _cuerpo: Animado
var _origen := Vector2.ZERO    # donde prendió, en el cuerpo
var _t := 0.0
var _x := 0.0
var _vel := 0.0


## donde: el punto en que lo tocó el fuego.
static func en(cuerpo: Animado, donde: Vector2) -> YvyArde:
	var f := YvyArde.new()
	f._cuerpo = cuerpo
	f.centered = false
	f.material = ShaderMaterial.new()
	f.material.shader = preload("res://shaders/arde.gdshader")
	f.material.set_shader_parameter("semilla", randf() * 10.0)
	cuerpo.add_child(f)
	f._x = cuerpo.global_position.x
	f._origen = cuerpo.to_local(donde)
	f._process(0.0)
	return f


## Ya no queda nada de él.
func consumido() -> bool:
	return _t > CONSUME


func _process(delta: float) -> void:
	_t += delta
	texture = _cuerpo.sprite_frames.get_frame_texture(_cuerpo.animation, _cuerpo.frame)
	offset = _cuerpo.offset
	material.set_shader_parameter("origen", _origen - offset)
	if delta > 0.0:
		_vel = lerpf(_vel, (_cuerpo.global_position.x - _x) / delta, minf(1.0, delta * 7.0))
	_x = _cuerpo.global_position.x
	var corre := clampf(_vel / VEL, -1.0, 1.0)
	var inclina := -1.15 * corre + minf(Viento.ahora, 1.2) * 0.45 * (1.0 - absf(corre))
	var alto := lerpf(CHICA, GRANDE, smoothstep(0.2, AGARRA, _t)) * (1.0 - 0.75 * smoothstep(CONSUME * 0.6, CONSUME, _t))
	var de := _cuerpo.global_transform.affine_inverse()
	material.set_shader_parameter("sube", de.basis_xform(Vector2(inclina, -1.0).normalized() * alto))
	material.set_shader_parameter("radio", lerpf(24.0, 620.0, pow(clampf(_t / AGARRA, 0.0, 1.0), 1.5)) / absf(_cuerpo.scale.y))
	material.set_shader_parameter("fuerza", 1.0 - smoothstep(CONSUME * 0.75, CONSUME, _t))
	var suyo := _cuerpo.material as ShaderMaterial
	for k in ["viento", "copa", "fase", "sacudida"]:
		var v: Variant = suyo.get_shader_parameter(k)
		if v != null:
			material.set_shader_parameter(k, v)
	suyo.set_shader_parameter("consume", smoothstep(1.2, CONSUME, _t))
