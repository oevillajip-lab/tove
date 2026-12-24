class_name YvyCerco
extends Node2D
## Rodeado (el relato es de Oscar, al pie de la letra). El niño NUNCA pierde el control.
## cerco: los Yvy Póra se le acercan; con sacudir la leña alcanza: retroceden, cada vez menos, porque la llama se va terminando.
##   Si se arrima a uno, o si deja de sacudirla, lo agarran.
## agarra: la llama es una brasa y uno ya le echó los brazos encima.
## viento: justo ahí el vendaval la aviva, más fuerte que nunca. Los demás se echan para atrás; el que lo agarraba es lento:
##   la llama lo TOCA (sola, o porque la sacude) y recién así se prende. Nadie arde de la nada.
## fuego: ese corre para la derecha y prende a los que están ahí; esos corren para la izquierda y prenden al resto (YvyContagio);
##   de ellos el fuego salta a las matas (Incendio) y el que se queda se quema. Si muere acá, ya no vuelven: se quemaron.
## cfg: {x (dónde lo encierran), agua_x (hasta dónde llega el fuego), fin_x}

const DURA := 11.0             # s de encierro...
const OTRA_VEZ := 10.0         # ... y si ya lo vio
const PACIENCIA := 3.2         # s sin sacudir la leña hasta que se le van encima; con la llama floja, la mitad
const LEJOS := 250.0           # a cuánto lo rodean al principio...
const ENCIMA := 88.0           # ... y con la llama casi terminada
const ALCANCE := 64.0          # lo que estiran los brazos
const AGARRADO := 40.0         # a esto queda el que lo agarra
const BRASA := 0.1             # lo que queda de la llama cuando llega el viento
const AGARRA := 0.9            # s que lo tiene agarrado antes de que sople
const REVIVE := 1.3            # s de viento hasta que la llama está fuerte
const LLAMA := 2.3             # cuánto crece la llama con el viento
const TOCA := 0.22             # s que la llama tiene que tocarlo para prenderlo
const ZOOM := 1.75

var bichos: Array[YvyPora] = []
var fase := "espera"           # espera, cerco, agarra, viento, fuego, fin
var incendio: Incendio
var _cfg := {}
var _nino: Nino
var _esc: Escena
var _cam: Camara
var _t := 0.0
var _falta := DURA
var _calma := 0.0              # s desde la última sacudida
var _asusta := 0.0
var _visto := false
var _sonido: AudioStreamPlayer
var _hojas := 0.0
var _contagio: YvyContagio
var _preso: YvyPora           # el que lo agarró
var _tocado := {}              # a quién está tocando la llama -> s
var _quemo := false


func iniciar(cfg: Dictionary, n: Nino, esc: Escena, suyos: Array[YvyPora]) -> void:
	_cfg = cfg
	_nino = n
	_esc = esc
	bichos = suyos
	add_to_group("miedo_fuego")
	add_to_group("peligros")


func _exit_tree() -> void:
	Gestos.sin_tirar = false


func manda() -> bool:
	return fase != "espera"


func acecha() -> bool:
	return not fase in ["espera", "fin"]


## Ya se quemaron: no salen más.
func termino() -> bool:
	return _quemo


## La grieta pasa por abajo: ahí no lo rodea nadie.
func _en_su_piso() -> bool:
	return bichos.any(func(b): return absf(b.position.y - _nino.global_position.y) < 400.0)


func _pasar(f: String) -> void:
	fase = f
	_t = 0.0


## Sacudió la leña: los que lo rodean retroceden.
func espantar(desde: Vector2, _radio: float) -> void:
	if desde.distance_to(_nino.global_position) < 300.0:
		_calma = 0.0
		_asusta = 0.5


func _physics_process(delta: float) -> void:
	if not _nino.activo:
		return
	_t += delta
	if fase == "espera" and _nino.global_position.x > float(_cfg["agua_x"]):      # ya está con los Ao Ao: ellos no salen más
		_quemo = true
		_pasar("fin")
	_cam = get_viewport().get_camera_2d() as Camara
	Gestos.sin_tirar = acecha()
	match fase:
		"espera":
			if _nino.global_position.x > float(_cfg["x"]) and _nino.lena.tiene and _nino.is_on_floor() and _en_su_piso():
				_falta = OTRA_VEZ if _visto else DURA
				_visto = true
				_calma = 0.0
				_pasar("cerco")
		"cerco":
			_cercar(delta)
		"agarra":
			_agarrado(delta)
		"viento":
			_ventarron(delta)
		"fuego":
			_arden(delta)
			if _nino.global_position.x > float(_cfg["fin_x"]):
				_cam.soltar(self)
				Viento.tormenta = 0.0
				Ambiente.apagar(_sonido, 4.0)
				_nino.lena.apagar()
				_pasar("fin")
		"fin":
			_arden(delta)


## Se acercan. Cada sacudida los echa para atrás, cada vez menos: la llama se va terminando.
func _cercar(delta: float) -> void:
	var k := clampf(_t / _falta, 0.0, 1.0)
	_calma += delta
	_asusta = maxf(0.0, _asusta - delta)
	var titila := 0.06 * k * sin(_t * 17.0) * sin(_t * 5.0)
	_nino.lena.fuego.scale = Vector2.ONE * (lerpf(1.0, 0.3, k) + titila)
	_cam.encuadrar(self, 0.0, lerpf(1.08, ZOOM, k), 60.0 * k)      # el encierro
	if _calma > PACIENCIA * lerpf(1.0, 0.5, k):
		_rodear(0.0, 230.0, delta)
	else:
		_rodear(lerpf(LEJOS, ENCIMA, pow(k, 0.8)), lerpf(75.0, 115.0, k), delta, lerpf(215.0, 60.0, k) if _asusta > 0.0 else 0.0)
	if not _lo_agarran() and k >= 1.0:
		_preso = _de_frente()
		Ambiente.tocar(self, "hojas", -3.0, 0.6)
		_pasar("agarra")


## Está al alcance de uno: lo mata, esté haciendo lo que esté haciendo.
func _lo_agarran() -> bool:
	for b in bichos:
		if b != _preso and b.estado in [YvyPora.Estado.CORRE, YvyPora.Estado.LEVANTA] and Alcance.llega(_nino, b.position, ALCANCE, YvyPora.ALTO):
			YvyMonte.atrapar(self, b, _nino)
			return true
	return false


## El más cercano del lado de la leña.
func _de_frente() -> YvyPora:
	var r: YvyPora = null
	var mejor := INF
	for b in bichos:
		var d := (b.position.x - _nino.global_position.x) * _nino.mirando
		var lejos := absf(d) + (0.0 if d > 0.0 else 500.0)
		if b.estado == YvyPora.Estado.CORRE and lejos < mejor:
			mejor = lejos
			r = b
	return r


## Cada uno a su puesto alrededor del niño, de frente a él, unos de pie y otros como matas que se arrastran. empuje: px/s que
## retroceden por la sacudida.
func _rodear(cerca: float, vel: float, delta: float, empuje := 0.0) -> void:
	var x := _nino.global_position.x
	var orden := bichos.filter(func(b): return b != _preso)
	orden.sort_custom(func(a, b): return absf(a.position.x - x) < absf(b.position.x - x))
	var puestos := {-1.0: 0, 1.0: 0}
	for i in orden.size():
		var b: YvyPora = orden[i]
		var lado := signf(b.position.x - x + 0.01)
		var hasta: float = cerca + puestos[lado] * 62.0
		puestos[lado] += 1
		var d := absf(b.position.x - x)
		if b.es_arbusto() and (bichos.find(b) % 4 != 3 or d < 150.0) and _t > 0.12 * i:
			b.levantarse(-lado)
		var v := 0.0                                      # hacia afuera (+) o hacia él (-)
		if empuje > 0.0 and d < 420.0:
			v = empuje
		elif d > hasta + 5.0:
			v = -(160.0 if d > 480.0 else vel)
		elif d < hasta - 12.0:
			v = vel
		if b.estado == YvyPora.Estado.CORRE:
			b.correr(lado * signf(v) if v != 0.0 else -lado, absf(v), -INF, INF, delta)
			b.animado.mirando = -lado                       # siempre de frente a él
		elif b.es_arbusto() and v != 0.0:
			b.arrastrar(lado * v * delta * 0.8)


## La llama es una brasa, y uno ya lo tiene.
func _agarrado(delta: float) -> void:
	_nino.lena.fuego.scale = Vector2.ONE * lerpf(0.3, BRASA, smoothstep(0.0, AGARRA, _t))
	_rodear(ENCIMA, 60.0, delta)
	_echar_mano(delta)
	if not _lo_agarran() and _t > AGARRA:
		_sonido = Ambiente.tocar(self, "vendaval", -2.0)
		_pasar("viento")


## Le echa los brazos encima y no lo suelta, aunque se mueva.
func _echar_mano(delta: float) -> void:
	var x := _nino.global_position.x
	var lado := signf(_preso.position.x - x + 0.01)
	var falta := absf(_preso.position.x - x) - AGARRADO
	if absf(falta) > 6.0:
		_preso.correr(-lado * signf(falta), minf(absf(falta) / delta, 300.0), -INF, INF, delta)
		_preso.animado.mirando = -lado
	if falta < 40.0:
		_preso.animado.poner("zarpazo", mini(4, int(_t * 9.0)) if fase == "agarra" else 4)


## El vendaval: se dobla todo el monte, y la brasa revive y crece. Los demás se echan atrás; el que lo agarraba no llega.
func _ventarron(delta: float) -> void:
	_soplar(delta, smoothstep(0.0, 0.8, _t))
	var f := smoothstep(0.35, REVIVE, _t)
	_cam.encuadrar(self, 0.0, lerpf(ZOOM, 1.3, smoothstep(0.2, 2.6, _t)), 60.0)      # se abre: se ve el monte entero doblado
	_nino.lena.fuego.scale = Vector2.ONE * lerpf(BRASA, LLAMA, f)
	_nino.lena.fuego.avivar(0.7 * f)
	_rodear(lerpf(ENCIMA, 330.0, f) - 160.0 * smoothstep(6.0, 14.0, _t), 60.0 + 190.0 * f, delta)
	if f < 1.0:
		_echar_mano(delta)
	else:                                         # suelta y se va, pero es lento
		_preso.correr(signf(_preso.position.x - _nino.global_position.x + 0.01), 45.0 if _t < 4.0 else 0.0, -INF, INF, delta)
	for b in bichos:
		_tocado[b] = _tocado.get(b, 0.0) + delta if _lo_toca(b) else 0.0
		if _tocado[b] > TOCA:
			_quemar(b)
			return
	_lo_agarran()


## ¿La llama, como está ahora, le da en el cuerpo?
func _lo_toca(b: YvyPora) -> bool:
	var llama := _nino.lena.fuego
	var tam := llama.scale.x
	var d := llama.global_position - b.position
	return tam > 0.9 and b.estado == YvyPora.Estado.CORRE and absf(d.x) < 22.0 * b.scale.x + 12.0 * tam and d.y < 20.0 and d.y > -YvyPora.ALTO * b.scale.x


## Dobla todo el monte, a bocanadas, les agita las ramas de la cabeza y se lleva hojas por el aire.
func _soplar(delta: float, k: float) -> void:
	var bocanada := 0.75 + 0.25 * sin(_t * 2.6) + 0.12 * sin(_t * 6.1)
	Viento.tormenta = k * 4.2 * bocanada
	for b in bichos:
		if b.estado != YvyPora.Estado.CAE:
			b.agitar(k * bocanada)
	_hojas -= delta * k
	var fx := get_tree().get_first_node_in_group("efectos") as Efectos
	if _hojas <= 0.0 and fx:
		_hojas = 0.07
		fx.hojitas(_nino.global_position + Vector2(randf_range(-1100.0, 300.0), randf_range(-480.0, -30.0)), 3, 1.0, 620.0)


## Lo tocó la llama: arde, y sale corriendo.
func _quemar(b: YvyPora) -> void:
	Ambiente.tocar(self, "fuego", 0.0, 0.9)
	_nino.lena.fuego.avivar(1.0)
	incendio = Incendio.new()
	add_child(incendio)
	incendio.iniciar(_nino, _esc, float(_cfg["agua_x"]) - 40.0)
	_contagio = YvyContagio.new(bichos, _nino, incendio, float(_cfg["agua_x"]))
	_contagio.prender(b, _nino.lena.llama())
	_cam.encuadrar(self, 90.0, 0.9)
	_preso = null
	_quemo = true
	_pasar("fuego")


func _arden(delta: float) -> void:
	_nino.lena.fuego.scale = _nino.lena.fuego.scale.move_toward(Vector2.ONE, delta * 0.5)
	if _contagio:
		_contagio.paso(delta)
	if fase == "fuego":
		_soplar(delta, lerpf(1.0, 0.5, smoothstep(1.0, 7.0, _t)))


## Murió: otra vez el cerco. Pero si ya se habían prendido, el monte quedó quemado y no hay nadie.
func reponer() -> void:
	Ambiente.apagar(_sonido, 0.5)
	_sonido = null
	Viento.tormenta = 0.0
	Viento.callado = false
	for b in bichos:
		b.agitar(0.0)
	if incendio:
		incendio.apagar()
		incendio = null
	var cam := get_viewport().get_camera_2d() as Camara
	cam.soltar(self)
	_preso = null
	_contagio = null
	_tocado.clear()
	for b in bichos:
		b.visible = not _quemo
	_pasar("fin" if _quemo else "espera")
