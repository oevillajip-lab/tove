extends "res://herramientas/probar_mundo5.gd"
## En cada punto de control de un mundo: sigue de largo unos segundos, muere, reaparece y se queda quieto. Tiene que seguir
## vivo y volver a tener el control: nunca aparecer en medio de lo que lo mató.
## godot --headless --fixed-fps 60 --path . --script res://herramientas/probar_revivir.gd -- --captura=prueba --solo=mundo_3

const QUIETO := 4.0            # s que se queda sin tocar nada


func _mundo(i: int, desde := 0.0, hasta := 1.0) -> void:
	var ini: Array = j.escena.inicios
	var x_a: float = ini[i - 1]
	var x_b: float = ini[i] if i < ini.size() else INF
	var puntos: Array = (j.escena.datos["puntos_control"] + j.escena.datos.get("guardados", [])).filter(func(p): return p[0] >= x_a and p[0] < x_b)
	puntos.sort_custom(func(a, b): return a[0] < b[0])
	puntos = puntos.slice(int(puntos.size() * desde), int(ceil(puntos.size() * hasta)))
	x0 = x_a
	dy = j.escena.alturas[i - 1]
	j.eventos.pendientes = _todos.filter(func(e): return float(e["disparo_x"]) > puntos[0][0] - 1500.0 and not e["tipo"] in ["apertura", "tala"])
	for p in puntos:
		await _punto(Vector2(p[0], p[1]))


func _quien() -> void:
	print("   murió por ", get_stack().slice(1, 5).map(func(f): return "%s:%d" % [f["source"].get_file(), f["line"]]))


func _punto(c: Vector2) -> void:
	n.reaparecer(c + Vector2(0, -40))
	j.punto_control = c
	if not n.murio.is_connected(_quien):
		n.murio.connect(_quien)
	await _cuadros(30)
	Input.action_press("derecha")
	for k in 200:
		await _cuadros(1)
		if not n.activo:
			break
	Input.action_release("derecha")
	var a_mano := n.activo
	if a_mano:
		n.morir()
	var cual := "%d (%s)" % [int(c.x - x0), "a mano" if a_mano else "lo mataron"]
	for k in 900:
		await _cuadros(1)
		if n.activo:
			break
	await _cuadros(2)
	var donde := _donde()
	var control := 0
	for k in int(QUIETO * 60.0):
		await _cuadros(1)
		if not n.activo:
			break
		control += int(not n.congelado and n.guion == 0.0)
	var vivo := n.activo
	for k in 1500:                       # si justo empezó una escena, tiene que devolver el control
		if control > 30 or not n.activo:
			break
		await _cuadros(1)
		control += int(not n.congelado and n.guion == 0.0)
	comprobar(vivo and n.activo and control > 30, "%s reaparece en %s vivo %s control %d" % [cual, donde, n.activo, control])
	if not n.activo:
		for k in 300:
			await _cuadros(1)


func _mundo_1() -> void: await _mundo(1)
func _mundo_2a() -> void: await _mundo(2, 0.0, 0.5)
func _mundo_2b() -> void: await _mundo(2, 0.5, 1.0)
func _mundo_3() -> void: await _mundo(3)
func _mundo_4a() -> void: await _mundo(4, 0.0, 0.5)
func _mundo_4b() -> void: await _mundo(4, 0.5, 1.0)
func _mundo_5a() -> void: await _mundo(5, 0.0, 0.25)
func _mundo_5b() -> void: await _mundo(5, 0.42, 0.67)
func _mundo_5c() -> void: await _mundo(5, 0.67, 0.85)
func _mundo_5d() -> void: await _mundo(5, 0.85, 1.0)
func _mundo_5ab() -> void: await _mundo(5, 0.25, 0.42)


## La bajada de la grieta sola: en x queda debajo del cerco, pero se juega mucho antes.
func _grieta() -> void: await _mundo(5, 0.8, 0.95)
