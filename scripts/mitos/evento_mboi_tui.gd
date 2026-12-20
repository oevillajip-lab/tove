class_name EventoMboiTui
extends Node2D
## Encuentro del Mundo 5 · Mbói Tu'ĩ (cuerpo serpentino articulado + transporte real sobre su lomo).
## 1) Viene nadando suavemente como serpiente real (parte del cuerpo oculto bajo el agua/matorrales).
## 2) Se acerca a la orilla, se agacha mirando al niño y hace un gesto con su cabeza de loro.
## 3) El niño trepa automático a su cabeza/lomo.
## 4) Mbói Tu'ĩ gira lentamente y lo cruza nadando ~3.8 s hasta la otra orilla (garzas levantan vuelo).
## 5) Baja la cabeza, el niño baja automático a tierra firme.
## 6) Mbói Tu'ĩ se levanta imponente, mira al niño y se sumerge suavemente siguiendo su viaje.
## cfg: {tipo: "mboi_tui", disparo_x, disparo_y, radio, x, ancho, agua_y}

enum Paso { ACERCA, AGACHA, SUBE_NINO, GIRA, CRUZA, BAJA_NINO, YERGUE, SUMERGE, LISTO }

const ENCUADRE_ADELANTE := 340.0
const ENCUADRE_ZOOM := 0.76
const ENCUADRE_SUBE := 90.0
const SILUETA := "res://mitos/mboi_tui/silueta.png"
const SEGMENTOS := 26
const LARGO_CUERPO := 480.0

var nino: Nino
var _agua: Agua
var _fx: Efectos
var _cam: Camara
var _cuerpo: Line2D               # cuerpo serpentino articulado con onda viajera real
var _cabeza: Sprite2D             # cabeza de loro/cuello articulado en silueta negra plena
var _paso := Paso.ACERCA
var _t := 0.0
var _reloj := 0.0
var _ola_t := 0.0
var _x0 := 0.0
var _x1 := 0.0
var _agua_y := 0.0
var _pos_cabeza := Vector2.ZERO
var _esc_cabeza := 1.0
var _cara := -1.0                 # -1 mira izquierda (al niño), +1 mira derecha
var _meta_cara := -1.0
var _nino_encima := false
var _nino_ini := Vector2.ZERO


func iniciar(cfg: Dictionary, n: Nino, esc: Escena) -> void:
	nino = n
	_x0 = float(cfg.get("x", n.global_position.x + 120.0))
	_x1 = _x0 + float(cfg.get("ancho", 1600.0))
	_agua_y = float(cfg.get("agua_y", n.global_position.y + 30.0))
	_agua = esc.agua_en((_x0 + _x1) * 0.5)
	_fx = get_tree().get_first_node_in_group("efectos") as Efectos
	_cam = get_viewport().get_camera_2d() as Camara
	z_index = 4                    # detrás del agua: cuerpo parcialmente sumergido, nunca flotando
	_armar_serpiente()
	nino.congelado = true
	nino.velocity = Vector2.ZERO
	nino.mirando = 1.0
	if _cam:
		_cam.encuadrar(self, ENCUADRE_ADELANTE, ENCUADRE_ZOOM, ENCUADRE_SUBE)
	Ambiente.tocar(self, "chapuzon", -6.0, 0.65)


func _armar_serpiente() -> void:
	_cuerpo = Line2D.new()
	_cuerpo.default_color = Color.BLACK
	_cuerpo.width = 76.0
	_cuerpo.joint_mode = Line2D.LINE_JOINT_ROUND
	_cuerpo.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_cuerpo.end_cap_mode = Line2D.LINE_CAP_ROUND
	var curva := Curve.new()
	curva.add_point(Vector2(0.0, 0.85))
	curva.add_point(Vector2(0.35, 1.0))
	curva.add_point(Vector2(0.75, 0.68))
	curva.add_point(Vector2(1.0, 0.16))
	_cuerpo.width_curve = curva
	add_child(_cuerpo)

	_cabeza = Sprite2D.new()
	var tex: Texture2D = Carga.textura(SILUETA)
	if tex:
		# Recortamos la cabeza/cuello imponente de Mbói Tu'ĩ para articularla sobre el cuerpo ondulante
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = Rect2(0, 0, tex.get_width() * 0.44, tex.get_height() * 0.68)
		_cabeza.texture = atlas
		_cabeza.centered = false
		_esc_cabeza = 195.0 / maxf(atlas.region.size.y, 1.0)
		_cabeza.offset = Vector2(-atlas.region.size.x * 0.46, -atlas.region.size.y * 0.92)
	add_child(_cabeza)
	_pos_cabeza = Vector2(_x0 + 920.0, _agua_y - 35.0)
	_actualizar_cuerpo()


func _physics_process(delta: float) -> void:
	if _paso == Paso.LISTO:
		return
	_t += delta
	_reloj += delta
	_actualizar_giro(delta)
	match _paso:
		Paso.ACERCA:
			# Viene nadando con movimiento real de serpiente hacia la orilla izquierda
			var f := smoothstep(0.0, 1.0, minf(_t / 2.6, 1.0))
			_pos_cabeza.x = lerpf(_x0 + 920.0, _x0 + 135.0, f)
			_pos_cabeza.y = _agua_y - 45.0 + sin(_reloj * 3.8) * 14.0
			_cabeza.rotation = cos(_reloj * 3.8) * 0.08
			_salpicar_cada(delta, 0.35, 0.9)
			if _t >= 2.6:
				_ir(Paso.AGACHA)
				Ambiente.tocar(self, "jaguar_rugido", -12.0, 0.52)
		Paso.AGACHA:
			# Se agacha mirando al niño y hace gesto suave con la cabeza invitándolo a subir
			var f := smoothstep(0.0, 1.0, minf(_t / 1.5, 1.0))
			_pos_cabeza.y = lerpf(_agua_y - 45.0, _agua_y - 8.0, f)
			_cabeza.rotation = sin(_t * 4.5) * 0.14
			if _t >= 1.6:
				_nino_ini = nino.global_position
				_ir(Paso.SUBE_NINO)
		Paso.SUBE_NINO:
			# El niño trepa automático a su cabeza/lomo
			var f := smoothstep(0.0, 1.0, minf(_t / 0.85, 1.0))
			var meta := _pos_cabeza + Vector2(36.0, -58.0)
			nino.global_position = _nino_ini.lerp(meta, f) + Vector2(0, -sin(PI * f) * 58.0)
			nino.animado.poner("salto_quieto", clampi(int(f * 5.0), 0, 5))
			if _t >= 0.85:
				_nino_encima = true
				nino.animado.poner("agachado_rama", 0)
				_meta_cara = 1.0          # gira lentamente hacia la otra orilla
				_ir(Paso.GIRA)
		Paso.GIRA:
			_pos_cabeza.y = _agua_y - 18.0 + sin(_reloj * 3.0) * 6.0
			_cabeza.rotation = 0.0
			if _t >= 0.95:
				_soltar_garzas()
				_ir(Paso.CRUZA)
		Paso.CRUZA:
			# Cruza nadando suavemente durante ~3.8 s llevando al niño encima
			var f := smoothstep(0.0, 1.0, minf(_t / 3.8, 1.0))
			_pos_cabeza.x = lerpf(_x0 + 135.0, _x1 - 125.0, f)
			_pos_cabeza.y = _agua_y - 24.0 + sin(_reloj * 4.2) * 12.0
			_cabeza.rotation = cos(_reloj * 4.2) * 0.07
			_salpicar_cada(delta, 0.30, 1.0)
			if _t >= 3.8:
				_nino_encima = false
				_nino_ini = nino.global_position
				_ir(Paso.BAJA_NINO)
		Paso.BAJA_NINO:
			# Baja la cabeza y el niño baja automático a tierra firme
			var f := smoothstep(0.0, 1.0, minf(_t / 0.85, 1.0))
			_pos_cabeza.y = lerpf(_agua_y - 24.0, _agua_y - 4.0, f)
			var orilla := Vector2(_x1 + 95.0, _agua_y - 12.0)
			nino.global_position = _nino_ini.lerp(orilla, f) + Vector2(0, -sin(PI * f) * 44.0)
			nino.animado.poner("salto_quieto", clampi(int(f * 5.0), 0, 5))
			if _t >= 0.85:
				nino.global_position = orilla
				nino.animado.poner("quieto")
				_meta_cara = -1.0         # mira al niño una última vez
				_ir(Paso.YERGUE)
		Paso.YERGUE:
			# Se levanta imponente mirando al niño
			var f := smoothstep(0.0, 1.0, minf(_t / 1.5, 1.0))
			_pos_cabeza.y = lerpf(_agua_y - 4.0, _agua_y - 125.0, f)
			_cabeza.rotation = sin(_t * 2.4) * 0.05
			if _t >= 1.7:
				_salpicar(_pos_cabeza.x, 1.5)
				Ambiente.tocar(self, "chapuzon", -4.0, 0.55)
				_ir(Paso.SUMERGE)
		Paso.SUMERGE:
			# Se sumerge majestuosamente en el agua
			var f := smoothstep(0.0, 1.0, minf(_t / 1.8, 1.0))
			_pos_cabeza.y = lerpf(_agua_y - 125.0, _agua_y + 230.0, f)
			_cabeza.rotation = lerpf(0.0, 0.25, f)
			if _t >= 1.8:
				_terminar()
	_actualizar_cuerpo()
	if _nino_encima:
		nino.global_position = _pos_cabeza + Vector2(-_cara * 32.0, -52.0)
		nino.mirando = 1.0


func _ir(p: Paso) -> void:
	_paso = p
	_t = 0.0


func _actualizar_giro(delta: float) -> void:
	if absf(_cara - _meta_cara) > 0.001:
		_cara = move_toward(_cara, _meta_cara, delta * 2.0 / 0.85)
	var u := clampf((_cara + 1.0) * 0.5, 0.0, 1.0)
	var s := -cos(u * PI)
	if absf(s) < 0.06:
		s = 0.06 if s >= 0.0 else -0.06
	# La cabeza original mira a la izquierda (-1): invertimos signo al mirar a la derecha (+1)
	_cabeza.scale = Vector2(-_esc_cabeza * s, _esc_cabeza)


## Actualiza los 26 segmentos del cuerpo serpentino ondulando parcialmente sumergido bajo el agua.
func _actualizar_cuerpo() -> void:
	_cabeza.position = _pos_cabeza
	var pts := PackedVector2Array()
	var dir_cola := -signf(_cara) if absf(_cara) > 0.1 else 1.0
	for i in SEGMENTOS:
		var f := float(i) / float(SEGMENTOS - 1)
		var x := _pos_cabeza.x + dir_cola * f * LARGO_CUERPO
		var y_base := lerpf(_pos_cabeza.y - 8.0, _agua_y + 52.0, smoothstep(0.0, 0.45, f))
		var onda := sin(f * 8.0 - _reloj * 4.8) * (24.0 * smoothstep(0.05, 0.4, f))
		pts.append(Vector2(x, y_base + onda))
	_cuerpo.points = pts


func _soltar_garzas() -> void:
	for i in 3:
		var g := Animado.new()
		g.cargar("res://animales/garza", Color(0.12, 0.14, 0.18), 1.4)
		g.tam = randf_range(0.45, 0.65)
		g.mirando = 1.0
		g.z_index = 2
		g.position = Vector2(_x0 + 500.0 + i * 260.0, _agua_y - 10.0)
		g.poner("volar", -1, randf_range(0.9, 1.15))
		add_child(g)
		var tw := g.create_tween()
		tw.tween_property(g, "position", g.position + Vector2(950.0, -520.0 - i * 60.0), 3.2).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(g.queue_free)


func _salpicar_cada(delta: float, cada: float, fuerza: float) -> void:
	_ola_t += delta
	if _ola_t >= cada:
		_ola_t = 0.0
		_salpicar(_pos_cabeza.x, fuerza)


func _salpicar(x: float, fuerza: float) -> void:
	if _agua:
		_agua.onda(x, fuerza)
	if _fx:
		_fx.salpicar(Vector2(x, _agua_y), "grande" if fuerza >= 1.1 else "chica", fuerza)


func _terminar() -> void:
	_paso = Paso.LISTO
	visible = false
	nino.congelado = false
	if _cam:
		_cam.soltar(self)
	set_physics_process(false)
	queue_free()
