class_name MboiTui
extends Node2D
## Mbói Tu'ĩ: serpiente enorme con cabeza de loro. Es la malla 3D de verdad (mitos/mboi_tui/malla.res)
## siguiendo la curva de su columna, calculada cuadro por cuadro: nada ondulando, yergue el cuello,
## amenaza, baja la cabeza y se da vuelta en tres dimensiones. Todo lo hace despacio: es gigante.
## `position` es la base del cuello, a la altura del agua. Las escenas le piden posturas y lugares.

const N := 40
const BASE := 0.66              # qué parte de la columna es la base del cuello
const LOMO := 0.585             # dónde se sienta el niño: justo detrás del cuello
const VUELTAS := 2.0            # enrollada, cuántas vueltas da el cuerpo...
const SUBE_VUELTA := 11.0       # ... y cuánto sube cada una sobre la de abajo (grados)
const GRUESO := 0.050           # de la columna al lomo (en medidas del modelo)
# inclinación del cuello en cuatro tramos y de la cabeza (grados: 0 adelante, 90 arriba), cuánto se estira,
# cuánto asoma la base del cuello (px) dónde van los brazos y cuánto abre el pico (0 a 1)
const PICO := Vector2(-10.0, 36.0)     # grados: cerrado y abierto del todo (vino modelado entreabierto)
const GRITOS := [Vector2(0.3, 1.15), Vector2(2.02, 2.8)]      # de cuándo a cuándo suena cada uno en mboi_grito.ogg (s)
const POSTURAS := {
	"hundida": [[60.0, 80.0, 80.0, 60.0], 0.0, 1.0, -1050.0, -70.0, 0.0],
	"alta": [[62.0, 98.0, 108.0, 92.0], -8.0, 1.25, -70.0, 0.0, 0.1],
	"amenaza": [[48.0, 108.0, 136.0, 84.0], -30.0, 1.3, -60.0, 25.0, 1.0],
	"ataque": [[52.0, 78.0, 62.0, 26.0], 6.0, 1.45, -50.0, 8.0, 1.0],
	"saluda": [[48.0, 62.0, 8.0, -42.0], -38.0, 1.3, -70.0, -60.0, 0.1],
	"mira": [[50.0, 48.0, -4.0, -30.0], -8.0, 1.25, -40.0, -55.0, 0.08],
	"repta": [[26.0, 50.0, 60.0, 40.0], -10.0, 1.1, 10.0, -75.0, 0.25],
	"ofrece": [[16.0, 40.0, 58.0, 52.0], -4.0, 1.1, 8.0, -95.0, 0.05],
	"nada": [[24.0, 62.0, 84.0, 74.0], -4.0, 1.12, 0.0, -100.0, 0.12],
}

var agua_y := 0.0
var escala := 1275.0            # un cuarto más chica que antes (Oscar, 23/12)
var velocidad := 0.0            # px/s: la escena la mueve con ir()
var ondula := 1.0               # cuánto se mece el cuerpo
var retuerce := 0.0             # el cuello serpentea de lado a lado (0 a 1)
var habla := 0.0                # la cabeza se mueve apenas, como si dijera algo (0 a 1)
var _grito := INF               # s desde que gritó
var _tono := 1.0
var brazada := 0.0              # los brazos tiran uno por vez: así sube a tierra (0 a 1)
var enrosca := 0.0              # el cuerpo enrollado debajo de ella, en espiral (0 a 1)
var alza := 0.0                 # px por encima del agua: apoyada en tierra
var _mat: ShaderMaterial
var _hombro := 0.93
var _largo := 1.2
var _t := 0.0
var _de := []
var _a := []
var _pose := []                 # la postura de este cuadro
var _k := 1.0
var _dura := 1.0
var _giro := [0.0, 0.0, 1.0, 1.0]   # de, a, por dónde va, cuánto dura
var _puntos: Array[Vector4] = []
var _efectos: Efectos
var _agua: Agua
var _gota := 0.0


## Grita dos veces, abriendo el pico justo mientras suena.
func gritar(db := 0.0, tono := 1.0) -> void:
	_grito = 0.0
	_tono = tono
	Ambiente.tocar(self, "mboi_grito", db, tono)


func _abre_grito() -> float:
	var k := 0.0
	for g: Vector2 in GRITOS:
		k = maxf(k, smoothstep(g.x - 0.12, g.x + 0.12, _grito) * (1.0 - smoothstep(g.y - 0.2, g.y + 0.15, _grito)))
	return k * (0.8 + 0.08 * sin(_t * 31.0))


func iniciar(esc: Escena, x: float, mira: float) -> void:
	_agua = esc.agua_en(x)
	agua_y = _agua.superficie if _agua else 0.0
	_efectos = get_tree().get_first_node_in_group("efectos") as Efectos
	position = Vector2(x, agua_y)
	z_index = 2                  # detrás del agua (z 3): lo hundido no se ve
	var malla := load("res://mitos/mboi_tui/malla.res") as ArrayMesh
	_hombro = malla.get_meta("hombro")
	_largo = malla.get_meta("largo")
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/serpiente.gdshader")
	_mat.set_shader_parameter("hombro", _hombro)
	_mat.set_shader_parameter("bisagra", malla.get_meta("bisagra"))
	for d in [Vector2(-0.8, 0), Vector2(0.8, 0), Vector2(0, -0.8), Vector2.ZERO]:   # las primeras, borde suave
		var m := MeshInstance2D.new()
		m.mesh = malla
		m.material = _mat
		m.position = d
		m.modulate.a = 1.0 if d == Vector2.ZERO else 0.4
		add_child(m)
		RenderingServer.canvas_item_set_custom_rect(m.get_canvas_item(), true, Rect2(-3000, -2000, 6000, 4000))
	_puntos.resize(N)
	var g := 0.0 if mira > 0.0 else PI
	_giro = [g, g, 1.0, 1.0]
	_pose = POSTURAS["hundida"].duplicate(true)
	poner("hundida", 0.01)


## Pasa a esa postura en `dura` segundos.
func poner(nombre: String, dura: float) -> void:
	_de = _pose.duplicate(true)
	_a = POSTURAS[nombre]
	_k = 0.0
	_dura = dura


## Se da vuelta de verdad: primero la cabeza, el cuerpo la sigue.
func girar(hacia: float, dura: float) -> void:
	_giro = [_giro[1], 0.0 if hacia > 0.0 else PI, 0.0, dura]


func quieta() -> bool:
	return _k >= 1.0 and _giro[2] >= 1.0


## Dónde va sentado el niño, y cuánto se inclina ahí el lomo.
func lomo() -> Vector2:
	var p := _en(LOMO)
	return position + Vector2(p.x - GRUESO * escala * sin(p.z) * cos(p.w), p.y - GRUESO * escala * cos(p.z))


func cabeza() -> Vector2:
	return position + Vector2(_puntos[N - 1].x + cos(_puntos[N - 1].w) * 0.08 * escala, _puntos[N - 1].y)


func _en(s: float) -> Vector4:
	var f := s * (N - 1)
	var i := mini(int(f), N - 2)
	return _puntos[i].lerp(_puntos[i + 1], f - i)


func _physics_process(delta: float) -> void:
	_t += delta
	_grito += delta * _tono
	_k = minf(1.0, _k + delta / _dura)
	_giro[2] = minf(1.0, _giro[2] + delta / _giro[3])
	var k := smoothstep(0.0, 1.0, _k)
	for i in 4:
		_pose[0][i] = lerpf(_de[0][i], _a[0][i], k)
	for i in range(1, 6):
		_pose[i] = lerpf(_de[i], _a[i], k)
	position.x += velocidad * delta
	position.y = agua_y - _pose[3] * 0.75 + sin(_t * 1.1) * 9.0 * ondula * (1.0 - enrosca) - alza
	_curvar()
	_mojar(delta)


## La columna de este cuadro: desde la base del cuello hacia la cabeza y hacia la cola.
func _curvar() -> void:
	var paso := _largo / (N - 1) * escala
	var base := int(BASE * (N - 1))
	var angulos: Array[Vector2] = []
	for i in N:
		var s := float(i) / (N - 1)
		var a := 0.0
		if i >= base:                        # el cuello: respira y se balancea apenas
			var u := (s - BASE) / (1.0 - BASE) * 4.0 - 0.5
			var j := clampi(int(floor(u)), 0, 2)
			a = lerpf(_pose[0][j], _pose[0][j + 1], clampf(u - j, 0.0, 1.0)) if u > 0.0 else lerpf(10.0, _pose[0][0], clampf(u * 2.0 + 1.0, 0.0, 1.0))
			a += sin(_t * 0.9 - u * 0.8) * 3.5 * ondula + sin(_t * 2.6 - u * 1.7) * 26.0 * retuerce
		else:                                # el cuerpo: una onda que viaja hacia la cola
			var b := (BASE - s) / BASE
			a = 10.0 + 14.0 * b * sin(1.2) + sin(_t * 1.9 + b * 13.0) * lerpf(4.0, 30.0, smoothstep(0.1, 0.55, b)) * ondula
			a = lerpf(a, sin(_t * 1.9 + b * 13.0) * 34.0 * ondula - 7.0, smoothstep(0.25, 0.5, b))   # asoma y se hunde
			a = lerpf(a, SUBE_VUELTA, enrosca)
		var g := smoothstep(0.0, 1.0, clampf(_giro[2] * 1.5 - (1.0 - s) * 0.5, 0.0, 1.0))
		var vuelta := enrosca * VUELTAS * TAU * maxf(0.0, BASE - s) / BASE
		angulos.append(Vector2(deg_to_rad(a), lerpf(_giro[0], _giro[1], g) + vuelta))
	var lugares := PackedVector2Array()
	lugares.resize(N)
	for i in range(base + 1, N):
		var m := (angulos[i] + angulos[i - 1]) * 0.5
		lugares[i] = lugares[i - 1] + Vector2(cos(m.x) * cos(m.y), -sin(m.x)) * paso * _pose[2]
	for i in range(base - 1, -1, -1):
		var m := (angulos[i] + angulos[i + 1]) * 0.5
		lugares[i] = lugares[i + 1] - Vector2(cos(m.x) * cos(m.y), -sin(m.x)) * paso
	for i in N:
		_puntos[i] = Vector4(lugares[i].x, lugares[i].y, angulos[i].x, angulos[i].y)
	_mat.set_shader_parameter("columna", _puntos)
	_mat.set_shader_parameter("escala", escala)
	_mat.set_shader_parameter("cabeza", Vector2(deg_to_rad(_pose[1] + sin(_t * 0.7) * 2.5 + sin(_t * 3.4) * 7.0 * habla), angulos[N - 1].y))
	var pico: float = _pose[5] + 0.05 * sin(_t * 1.1) + _abre_grito()
	_mat.set_shader_parameter("boca", deg_to_rad(lerpf(PICO.x, PICO.y, clampf(pico, 0.0, 1.0))))
	var b := deg_to_rad(_pose[4])
	var tira := sin(_t * 3.2) * 0.75 * brazada
	_mat.set_shader_parameter("brazos", Vector2(b + sin(_t * 1.3) * 0.10 + tira, b + sin(_t * 1.1 + 1.0) * 0.12 - tira))


## El agua se abre donde el cuerpo la corta.
func _mojar(delta: float) -> void:
	_gota -= delta
	if _gota > 0.0 or _agua == null:
		return
	var fuerza := clampf(absf(velocidad) / 300.0 + (0.8 if _k < 1.0 else 0.0), 0.25, 1.2)
	_gota = lerpf(0.9, 0.22, fuerza / 1.2)
	for i in range(1, N):                    # cada lugar donde entra o sale
		if (_puntos[i].y + position.y - agua_y) * (_puntos[i - 1].y + position.y - agua_y) < 0.0:
			var x := position.x + _puntos[i].x
			if _agua.contiene(x):
				_agua.onda(x, fuerza)
				if _efectos and fuerza > 0.5:
					_efectos.salpicar(Vector2(x, agua_y), "chica", fuerza)
