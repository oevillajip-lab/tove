class_name Monai
extends Node2D
## Moñái, la serpiente enorme con cuernos: la malla 3D (mitos/monai/malla.res) siguiendo su propio camino, como las de verdad:
## por donde pasa la cabeza pasa todo el cuerpo. Tiene dos caminos: "dormida" (asoma en lomas, se enrosca y vuelve por detrás,
## y después se yergue y baja la cabeza) y "se_va" (derecha por el suelo, la rosca y pared arriba). `mezcla` pasa de uno a otro.
## `position` es donde asoma la primera loma, a la altura del suelo.

const N := 110                 # puntos de la columna: es larga y se enrosca
const ESCALA := 1940.0
const PASO := 20.0
const LOMAS := [98.0, 150.0, 185.0, 160.0]      # alto de cada una
const ANCHO := 860.0
const R := 250.0                                # de la rosca
const BAJO_TIERRA := 1300.0                     # lo que hay de cola antes de asomar
## medio grueso del cuerpo, de la cola a la cabeza (en medidas del modelo)
const GRUESO := [0.006, 0.024, 0.035, 0.051, 0.056, 0.066, 0.072, 0.071, 0.070, 0.070, 0.066]

const DORMIDA := -24.0          # la cabeza dormida: los cuernos quedan parados

const MANDIBULA := Vector2(-26.0, 20.0)     # grados: cerrada y abierta del todo (vino modelada entreabierta)

var avance := 0.0               # px que se deslizó por el camino "dormida"
var avance_2 := 0.0             # y por el camino "se_va"
var mezcla := 0.0
var inclina := DORMIDA              # la cabeza, además de lo que sigue (grados)
var respira := 1.0
var boca := 0.0                 # 0 cerrada, 1 abierta del todo
var largo := 0.0
var _a: Array[Vector4] = []     # x, y, inclinación, giro cada PASO px
var _b: Array[Vector4] = []
var _puntos: Array[Vector4] = []
var _mat: ShaderMaterial
var _t := 0.0


func iniciar() -> void:
	z_index = 2
	var malla := load("res://mitos/monai/malla.res") as ArrayMesh
	largo = float(malla.get_meta("largo")) * ESCALA
	_mat = ShaderMaterial.new()
	var sh := Shader.new()          # el mismo de Mbói Tu'ĩ, con más puntos
	sh.code = (preload("res://shaders/serpiente.gdshader") as Shader).code.replace("N = 40", "N = %d" % N).replace("columna[40]", "columna[%d]" % N)
	_mat.shader = sh
	_mat.set_shader_parameter("grande", 1.0)
	_mat.set_shader_parameter("escala", ESCALA)
	_mat.set_shader_parameter("bisagra", malla.get_meta("bisagra"))
	for d in [Vector2(-0.8, 0), Vector2(0.8, 0), Vector2(0, -0.8), Vector2.ZERO]:   # las primeras, borde suave
		var m := MeshInstance2D.new()
		m.mesh = malla
		m.material = _mat
		m.position = d
		m.modulate.a = 1.0 if d == Vector2.ZERO else 0.4
		add_child(m)
		RenderingServer.canvas_item_set_custom_rect(m.get_canvas_item(), true, Rect2(-3000, -4000, 9000, 6000))
	_puntos.resize(N)
	_a = _dormida()
	_b = _se_va()
	curvar()


static func medio(s: float) -> float:
	var f := clampf(s, 0.0, 1.0) * (GRUESO.size() - 1)
	var i := mini(int(f), GRUESO.size() - 2)
	return lerpf(GRUESO[i], GRUESO[i + 1], f - i) * ESCALA


## La cola: por debajo de la tierra hacia la izquierda, da la vuelta y asoma.
func _cola(p: Array[Vector4]) -> void:
	p.append(Vector4(500.0 * 1.03, 430.0, 0.0, -PI))
	_seguir(p, 500.0, 0.0, -PI)
	_seguir(p, BAJO_TIERRA - 500.0, 23.0, 0.0)
	var corre := Vector4(-p[-1].x, 105.0 - p[-1].y, 0.0, 0.0)
	for i in p.size():
		p[i] += corre


## Agrega `cuanto` px de camino llegando a esa inclinación (grados) y a ese giro.
func _seguir(p: Array[Vector4], cuanto: float, inclinacion: float, giro: float) -> void:
	var de: Vector4 = p[-1]
	var n := int(cuanto / PASO)
	for i in range(1, n + 1):
		var f := float(i) / n
		var a := lerpf(de.z, deg_to_rad(inclinacion), smoothstep(0.0, 1.0, minf(1.0, f * 1.6)))
		var w := lerpf(de.w, giro, f)
		var q: Vector4 = p[-1]
		p.append(Vector4(q.x + cos(a) * cos(w) * PASO, q.y - sin(a) * PASO, a, w))


func _dormida() -> Array[Vector4]:
	var p: Array[Vector4] = []
	_cola(p)
	var x := 0.0
	while x < ANCHO * LOMAS.size():              # las lomas: su lomo que entra y sale de la tierra
		var alto: float = LOMAS[int(x / ANCHO)]
		var sube := alto * PI / ANCHO * sin(TAU * x / ANCHO) - 46.0 / (ANCHO * 1.6) * (1.0 if x < ANCHO * 1.6 else 0.0)
		var a := atan(sube)
		x += cos(a) * PASO
		p.append(Vector4(x, p[-1].y - sin(a) * PASO, a, 0.0))
	_seguir(p, 3.0 * PI * R, 7.0, 3.0 * PI)      # vuelta y media: queda mirando para atrás
	_seguir(p, 330.0, -36.0, 3.0 * PI)
	_seguir(p, 250.0, 0.0, 3.0 * PI)             # acá duerme la cabeza, detrás de las lomas
	_seguir(p, 420.0, 92.0, 3.0 * PI)            # y por acá se yergue
	_seguir(p, 200.0, 84.0, 3.0 * PI)
	_seguir(p, 700.0, -26.0, 3.0 * PI)
	return p


func _se_va() -> Array[Vector4]:
	var p: Array[Vector4] = []
	_cola(p)
	var y0 := p[-1].y
	while p[-1].x < ANCHO * LOMAS.size():
		p.append(Vector4(p[-1].x + PASO, minf(190.0, y0 + p[-1].x * 0.2), 0.0, 0.0))
	_seguir(p, TAU * R, 10.0, TAU)
	_seguir(p, 420.0, 90.0, TAU)
	_seguir(p, 12000.0, 90.0, TAU)
	return p


## El camino a tantos px del principio (antes o después sigue derecho).
static func _en(p: Array[Vector4], donde: float) -> Vector4:
	var f := clampf(donde / PASO, 0.0, p.size() - 1.001)
	return p[int(f)].lerp(p[int(f) + 1], f - int(f))


func punto(s: float) -> Vector4:
	var q := _en(_a, avance + s * largo)
	if q.x > ANCHO and q.x < ANCHO * LOMAS.size() and absf(q.w) < 0.1:      # respira: las lomas suben y bajan apenas
		q.y -= sin(_t * 1.5 - q.x * 0.0012) * 9.0 * respira * (1.0 - cos(TAU * q.x / ANCHO)) * 0.5
	return q.lerp(_en(_b, avance_2 + s * largo), mezcla) if mezcla > 0.0 else q


## El lomo en esa parte del cuerpo (en el mundo), y cuánto se inclina.
func lomo(s: float) -> Vector3:
	var q := punto(s)
	var r := medio(s)
	return Vector3(position.x + q.x - r * sin(q.z), position.y + q.y - r * cos(q.z), -q.z)


## Qué parte del cuerpo asoma en esa x (del mundo), en las lomas.
func parte_en(x: float) -> float:
	var s := (BAJO_TIERRA - avance) / largo
	while s < 1.0 and punto(s).x < x - position.x:
		s += 0.001
	return s


## Desde dónde tiene que ir por el camino "se_va" para que esa parte quede en la misma x.
func empatar(s: float) -> void:
	var i := 0
	var x := punto(s).x
	while i < _b.size() - 1 and (i * PASO < BAJO_TIERRA or _b[i].x < x):
		i += 1
	avance_2 = i * PASO - s * largo


func cabeza() -> Vector2:
	return position + Vector2(_puntos[N - 1].x, _puntos[N - 1].y)


## El lomo de las lomas dormidas, para pisarlo: hasta esa x.
func relieve(hasta: float) -> PackedVector2Array:
	var res := PackedVector2Array()
	var s := BAJO_TIERRA / largo
	while s < 1.0:
		var q := _en(_a, s * largo)
		if q.x > hasta:
			break
		res.append(Vector2(q.x - medio(s) * sin(q.z), q.y - medio(s) * cos(q.z)))
		s += 0.004
	return res


func _process(delta: float) -> void:
	_t += delta
	curvar()


func curvar() -> void:
	for i in N:
		_puntos[i] = punto(float(i) / (N - 1))
	_mat.set_shader_parameter("columna", _puntos)
	_mat.set_shader_parameter("boca", deg_to_rad(lerpf(MANDIBULA.x, MANDIBULA.y, boca)))
	var c := _puntos[N - 1]
	_mat.set_shader_parameter("cabeza", Vector2(c.z + deg_to_rad(inclina + sin(_t * 0.7) * 1.5), c.w + 0.14))
