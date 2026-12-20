class_name EventoAoAo
extends Node2D
## Encuentro con Ao Ao (Mundo 6 · El árbol que resiste):
## Una manada de Ao Ao (el mayor + 2 acompañantes) persigue al niño por el claro final.
## Si lo alcanzan en el suelo, lo rodean y vuelve al punto de control.
## Al trepar al pindó sagrado (x = arbol_x), los Ao Ao derrapan y cavan alrededor de las raíces:
## la tierra salta y el árbol se inclina apenas unos grados pero resiste firme.
## Tras el silencio, el Ao Ao mayor mira al niño, inclina la cabeza con respeto,
## gira suavemente y la manada se retira al monte dejándote avanzar.
## cfg: {tipo: "ao_ao", disparo_x, x, arbol_x, suelo_y}

enum Estado { PERSIGUE, CAVA, RESPETO, RETIRA, LISTO }

const TEX := "res://mitos/ao_ao/silueta.png"

var nino: Nino
var escena: Escena
var _estado := Estado.PERSIGUE
var _arbol_x := 0.0
var _suelo_y := 0.0
var _inicio_x := 0.0
var _bestias: Array[Dictionary] = []
var _t := 0.0
var _polvo_t := 0.0
var _arbol_visual: Node2D = null


func iniciar(cfg: Dictionary, n: Nino, esc: Escena) -> void:
	nino = n
	escena = esc
	_inicio_x = float(cfg.get("x", n.global_position.x - 560.0))
	_arbol_x = float(cfg.get("arbol_x", _inicio_x + 2150.0))
	_suelo_y = float(cfg.get("suelo_y", esc.terreno.altura_en(_arbol_x)))
	z_index = 6

	# Buscar el nodo visual del pindó más cercano a _arbol_x para inclinarlo suavemente al cavar
	for a in esc.get_tree().get_nodes_in_group("arboles"):
		if a is Node2D and absf(a.global_position.x - _arbol_x) < 160.0:
			_arbol_visual = a
			break

	# Manada: Ao Ao mayor al frente + 2 acompañantes detrás
	var configs := [
		{"dx": 0.0, "alto": 132.0, "vel": 330.0, "fase": 0.0, "mayor": true},
		{"dx": -145.0, "alto": 106.0, "vel": 318.0, "fase": 1.7, "mayor": false},
		{"dx": -265.0, "alto": 98.0, "vel": 312.0, "fase": 3.4, "mayor": false},
	]
	for c in configs:
		var piv := Node2D.new()
		var sx := _inicio_x + float(c["dx"])
		var sy := esc.terreno.altura_en(sx)
		piv.position = Vector2(sx, sy + 6.0)
		add_child(piv)
		var sp := Silueta.crear(TEX, float(c["alto"]))
		sp.offset = Vector2(-sp.texture.get_width() * 0.5, -sp.texture.get_height() * 0.92)
		piv.add_child(sp)
		_bestias.append({
			"nodo": piv,
			"sp": sp,
			"vel": float(c["vel"]),
			"vx": float(c["vel"]),
			"fase": float(c["fase"]),
			"mayor": bool(c["mayor"]),
			"dir": 1.0,
			"cava_dx": -95.0 if bool(c["mayor"]) else (95.0 if float(c["dx"]) > -200.0 else -175.0),
		})

	Ambiente.tocar(self, "pecari_alarma", -2.0, 0.58)


func _physics_process(delta: float) -> void:
	if nino == null or _estado == Estado.LISTO:
		return
	_t += delta

	match _estado:
		Estado.PERSIGUE:
			# Si el niño ya subió al pindó sagrado, los Ao Ao frenan y empiezan a cavar
			var en_pindo := nino.global_position.x > _arbol_x - 240.0 and nino.global_position.y < _suelo_y - 125.0
			if en_pindo:
				_estado = Estado.CAVA
				_t = 0.0
				Ambiente.tocar(self, "pecari_alarma", -3.0, 0.65)
				return
			# Si el niño se alejó demasiado hacia atrás (reintento desde checkpoint), reposicionar manada detrás
			if nino.global_position.x < _inicio_x - 200.0:
				for i in _bestias.size():
					var b: Dictionary = _bestias[i]
					b["nodo"].position.x = nino.global_position.x - 520.0 - i * 130.0
				return
			# Persecución intensa con galope y polvo real
			for b in _bestias:
				var piv: Node2D = b["nodo"]
				var objetivo_x := minf(nino.global_position.x - 20.0, _arbol_x - 60.0)
				var d := signf(objetivo_x - piv.position.x)
				var vel_meta := float(b["vel"]) * (1.05 if nino.global_position.x - piv.position.x > 420.0 else 0.94)
				b["vx"] = move_toward(float(b["vx"]), d * vel_meta, delta * 520.0)
				piv.position.x += float(b["vx"]) * delta
				var sy := escena.terreno.altura_en(piv.position.x)
				piv.position.y = lerpf(piv.position.y, sy + 6.0, delta * 14.0)
				_galopar(b, delta)
				# Si alcanzan al niño en el suelo, lo rodean (sin violencia gráfica) y reinicia checkpoint
				if nino.activo and absf(piv.position.x - nino.global_position.x) < 62.0 and absf(piv.position.y - nino.global_position.y) < 75.0:
					Ambiente.tocar(self, "pecari_alarma", -1.0, 0.55)
					nino.morir()
					for i in _bestias.size():
						_bestias[i]["nodo"].position.x = _inicio_x - i * 135.0
					return

		Estado.CAVA:
			_polvo_t -= delta
			for b in _bestias:
				var piv: Node2D = b["nodo"]
				var meta_x := _arbol_x + float(b["cava_dx"])
				piv.position.x = move_toward(piv.position.x, meta_x, delta * 260.0)
				var sy := escena.terreno.altura_en(piv.position.x)
				piv.position.y = lerpf(piv.position.y, sy + 6.0, delta * 12.0)
				# Mirar hacia el tronco del pindó suavemente
				var mirar := signf(_arbol_x - piv.position.x)
				if mirar != 0.0 and mirar != float(b["dir"]):
					b["dir"] = mirar
					_girar_suave(b["sp"], mirar)
				# Movimiento furioso de excavación
				var sp: Sprite2D = b["sp"]
				var pul := sin(_t * 18.0 + float(b["fase"]))
				sp.rotation = deg_to_rad(14.0 * mirar + pul * 7.0)
				sp.position.y = absf(pul) * 5.0
			if _polvo_t <= 0.0:
				_polvo_t = 0.28
				PiedrasQueCaen.polvo(self, Vector2(_arbol_x + randf_range(-90.0, 90.0), _suelo_y), 70.0, 8)
				Ambiente.tocar(self, "hojas", -8.0, randf_range(0.6, 0.85))
				var cam := get_viewport().get_camera_2d()
				if cam and cam.has_method("temblar"):
					cam.temblar(3.2, 0.25)
			# El pindó se inclina levemente por el esfuerzo pero sus raíces resisten firmes
			if is_instance_valid(_arbol_visual):
				_arbol_visual.rotation = deg_to_rad(sin(_t * 7.5) * 2.6 - 1.8 * sin(minf(_t / 3.8, 1.0) * PI))
			if _t >= 3.8:
				if is_instance_valid(_arbol_visual):
					create_tween().tween_property(_arbol_visual, "rotation", 0.0, 0.6).set_trans(Tween.TRANS_SINE)
				_estado = Estado.RESPETO
				_t = 0.0

		Estado.RESPETO:
			# Silencio: el Ao Ao mayor se detiene, mira hacia arriba y baja la cabeza con respeto
			for b in _bestias:
				var sp: Sprite2D = b["sp"]
				sp.position.y = lerpf(sp.position.y, 0.0, delta * 6.0)
				if bool(b["mayor"]):
					var ang := deg_to_rad(-10.0) if _t < 1.1 else deg_to_rad(14.0)
					sp.rotation = lerpf(sp.rotation, ang, delta * 4.0)
				else:
					sp.rotation = lerpf(sp.rotation, 0.0, delta * 5.0)
			if _t >= 2.3:
				_estado = Estado.RETIRA
				_t = 0.0
				for b in _bestias:
					b["dir"] = -1.0
					_girar_suave(b["sp"], -1.0)

		Estado.RETIRA:
			var todos_fuera := true
			for b in _bestias:
				var piv: Node2D = b["nodo"]
				piv.position.x -= 240.0 * delta
				var sy := escena.terreno.altura_en(piv.position.x)
				piv.position.y = lerpf(piv.position.y, sy + 6.0, delta * 12.0)
				_galopar(b, delta)
				if piv.position.x > _arbol_x - 1600.0:
					todos_fuera = false
			if todos_fuera:
				_estado = Estado.LISTO
				queue_free()


func _galopar(b: Dictionary, delta: float) -> void:
	b["fase"] = float(b["fase"]) + delta * 13.5
	var f := float(b["fase"])
	var sp: Sprite2D = b["sp"]
	sp.position.y = -absf(sin(f)) * 12.0
	sp.rotation = sin(f) * 0.09


func _girar_suave(sp: Sprite2D, dir: float) -> void:
	var mag := absf(sp.scale.x)
	var tw := sp.create_tween()
	tw.tween_property(sp, "scale:x", mag * dir, 0.32).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
