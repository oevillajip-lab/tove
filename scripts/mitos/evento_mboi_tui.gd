class_name EventoMboiTui
extends Node2D
## Encuentro del Mundo 5 · Mbói Tu'ĩ (La bóveda del eco).
## El niño llega a un lago ancho imposible de cruzar. Al entrar en acción el mito,
## se corta el control y la cámara se abre sobre el espejo de agua.
## Mbói Tu'ĩ emerge en silueta negra plena, lanza su llamado grave, atraviesa el lago
## ondulando y levantando grandes olas/salpicaduras que hacen aflorar uno tras otro los
## lomos de piedra sumergidos (pisables). Antes de sumergirse, gira suavemente mirando
## al niño y desaparece bajo el agua, devolviendo el control para cruzar.
## cfg: {tipo: "mboi_tui", disparo_x, disparo_y, radio, x0, x1, agua_y, pasos: [x, ...]}

enum Paso { EMERGE, RUGE, CRUZA, MIRA, SUMERGE, LISTO }

const ENCUADRE_ADELANTE := 360.0
const ENCUADRE_ZOOM := 0.72
const ENCUADRE_SUBE := 120.0
const SILUETA := "res://mitos/mboi_tui/silueta.png"
const ALTO_MITO := 370.0
const VEL_CRUCE := 265.0

var nino: Nino
var _escena: Escena
var _agua: Agua
var _fx: Efectos
var _cam: Camara
var _cuerpo: Sprite2D
var _paso := Paso.EMERGE
var _t := 0.0
var _ola_t := 0.0
var _x0 := 0.0
var _x1 := 0.0
var _agua_y := 0.0
var _esc_base := 1.0
var _cara := -1.0              # -1 mira a la izquierda (hacia el niño), +1 hacia la derecha
var _meta_cara := -1.0
var _rocas: Array[Dictionary] = []   # {x, nodo, cuerpo, revelada}


func iniciar(cfg: Dictionary, n: Nino, esc: Escena) -> void:
	nino = n
	_escena = esc
	_x0 = float(cfg.get("x", n.global_position.x + 140.0))
	_x1 = _x0 + float(cfg.get("ancho", 1920.0))
	_agua_y = float(cfg.get("agua_y", n.global_position.y + 40.0))
	_agua = esc.agua_en((_x0 + _x1) * 0.5)
	_fx = get_tree().get_first_node_in_group("efectos") as Efectos
	_cam = get_viewport().get_camera_2d() as Camara
	z_index = 4                # detrás del agua: emerge desde dentro del estero
	_armar_rocas(cfg.get("pasos", []))
	_armar_silueta()
	nino.congelado = true
	nino.velocity.x = 0.0
	nino.mirando = 1.0
	if _cam:
		_cam.encuadrar(self, ENCUADRE_ADELANTE, ENCUADRE_ZOOM, ENCUADRE_SUBE)
	_salpicar(_x0 + 420.0, 1.4)
	Ambiente.tocar(self, "chapuzon", -4.0, 0.65)


func _armar_silueta() -> void:
	_cuerpo = Sprite2D.new()
	var tex: Texture2D = Carga.textura(SILUETA)
	if tex:
		_cuerpo.texture = tex
		_esc_base = ALTO_MITO / maxf(float(tex.get_height()), 1.0)
		# Ancla a media panza: la parte baja del cuerpo siempre queda sumergida dentro del agua
		_cuerpo.offset = Vector2(-tex.get_width() * 0.5, -tex.get_height() * 0.62)
		_cuerpo.scale = Vector2(-_esc_base, _esc_base)   # empieza mirando a la izquierda (hacia el niño)
	_cuerpo.position = Vector2(_x0 + 420.0, _agua_y + ALTO_MITO * 0.9)
	add_child(_cuerpo)


func _armar_rocas(xs: Array) -> void:
	var formas := Carga.archivos("res://objetos/piedras", ".png")
	if xs.is_empty():
		var x := _x0 + 200.0
		while x < _x1 - 160.0:
			xs.append(x)
			x += 195.0
	for i in xs.size():
		var rx := _x0 + float(xs[i])
		var nodo := Node2D.new()
		nodo.position = Vector2(rx, _agua_y + 155.0)   # oculta en lo profundo hasta que Mbói Tu'ĩ la revele
		nodo.z_index = 3
		add_child(nodo)
		var ruta: String = formas[i % formas.size()] if not formas.is_empty() else "res://objetos/piedras/piedra_1.png"
		var sp := Silueta.crear(ruta, randf_range(78.0, 96.0))
		sp.offset = Vector2(-sp.texture.get_width() * 0.5, -sp.texture.get_height() * 0.55)
		nodo.add_child(sp)
		var cuerpo := StaticBody2D.new()
		cuerpo.collision_layer = 0                      # inactivo hasta que Mbói Tu'ĩ la revele
		var col := CollisionShape2D.new()
		var forma := RectangleShape2D.new()
		forma.size = Vector2(92.0, 44.0)
		col.shape = forma
		col.position = Vector2(0.0, 12.0)
		cuerpo.add_child(col)
		nodo.add_child(cuerpo)
		_rocas.append({"x": rx, "nodo": nodo, "cuerpo": cuerpo, "revelada": false})


func _physics_process(delta: float) -> void:
	if _paso == Paso.LISTO:
		return
	_t += delta
	_actualizar_giro(delta)
	match _paso:
		Paso.EMERGE:
			var f := smoothstep(0.0, 1.0, minf(_t / 2.0, 1.0))
			_cuerpo.position.y = lerpf(_agua_y + ALTO_MITO * 0.9, _agua_y + 24.0, f)
			_cuerpo.rotation = sin(_t * 2.2) * 0.05
			if _t >= 2.0:
				_paso = Paso.RUGE
				_t = 0.0
				Ambiente.tocar(self, "jaguar_rugido", -6.0, 0.55)
				if _cam:
					_cam.temblar(5.0, 0.55)
				_salpicar(_cuerpo.position.x, 1.3)
		Paso.RUGE:
			_cuerpo.position.y = _agua_y + 24.0 + sin(_t * 3.5) * 8.0
			_cuerpo.rotation = sin(_t * 5.0) * 0.07
			if _t >= 1.4:
				_paso = Paso.CRUZA
				_t = 0.0
				_meta_cara = 1.0    # gira suavemente hacia la derecha para cruzar el lago
		Paso.CRUZA:
			var vel := VEL_CRUCE * smoothstep(0.0, 0.7, _t)
			_cuerpo.position.x += vel * delta
			_cuerpo.position.y = _agua_y + 38.0 + sin(_t * 3.8) * 18.0
			_cuerpo.rotation = cos(_t * 3.8) * 0.09
			_ola_t += delta
			if _ola_t >= 0.32:
				_ola_t = 0.0
				_salpicar(_cuerpo.position.x, 1.0)
			_revelar_rocas_al_paso()
			if _cuerpo.position.x >= _x1 - 140.0:
				_paso = Paso.MIRA
				_t = 0.0
				_meta_cara = -1.0   # gira suavemente la cabeza mirando al niño antes de irse
				_revelar_todas()
		Paso.MIRA:
			_cuerpo.position.y = _agua_y + 20.0 + sin(_t * 2.5) * 7.0
			_cuerpo.rotation = sin(_t * 2.0) * 0.04
			if _t >= 1.5:
				_paso = Paso.SUMERGE
				_t = 0.0
				_salpicar(_cuerpo.position.x, 1.5)
				Ambiente.tocar(self, "chapuzon", -5.0, 0.58)
		Paso.SUMERGE:
			var f := smoothstep(0.0, 1.0, minf(_t / 1.8, 1.0))
			_cuerpo.position.y = lerpf(_agua_y + 20.0, _agua_y + ALTO_MITO * 1.05, f)
			_cuerpo.rotation = lerpf(0.0, 0.22, f)
			if _t >= 1.8:
				_terminar()


func _actualizar_giro(delta: float) -> void:
	if absf(_cara - _meta_cara) > 0.001:
		_cara = move_toward(_cara, _meta_cara, delta * 2.0 / 0.65)
	var u := clampf((_cara + 1.0) * 0.5, 0.0, 1.0)
	var s := -cos(u * PI)
	if absf(s) < 0.06:
		s = 0.06 if s >= 0.0 else -0.06
	# La silueta original mira hacia la izquierda (-1): invertimos signo al mirar a la derecha (+1)
	_cuerpo.scale = Vector2(-_esc_base * s, _esc_base)


func _revelar_rocas_al_paso() -> void:
	for r in _rocas:
		if not r.revelada and _cuerpo.position.x >= float(r.x) - 40.0:
			_revelar(r)


func _revelar_todas() -> void:
	for r in _rocas:
		if not r.revelada:
			_revelar(r)


func _revelar(r: Dictionary) -> void:
	r.revelada = true
	var nodo: Node2D = r.nodo
	var cuerpo: StaticBody2D = r.cuerpo
	nodo.z_index = 6
	cuerpo.collision_layer = Nino.CAPA_SUELO
	_salpicar(float(r.x), 1.2)
	Ambiente.tocar(self, "chapuzon", -10.0, randf_range(0.8, 1.1))
	var tw := nodo.create_tween()
	tw.tween_property(nodo, "position:y", _agua_y - 10.0, 0.65).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _salpicar(x: float, fuerza: float) -> void:
	if _agua:
		_agua.onda(x, fuerza)
	if _fx:
		_fx.salpicar(Vector2(x, _agua_y), "grande" if fuerza >= 1.1 else "chica", fuerza)


func _terminar() -> void:
	_paso = Paso.LISTO
	if _cuerpo:
		_cuerpo.visible = false
	nino.congelado = false
	if _cam:
		_cam.soltar(self)
	set_physics_process(false)
