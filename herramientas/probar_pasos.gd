extends SceneTree
## Los Ao Ao caminando: las patas se mueven y pisan lo mismo que avanza el cuerpo (nunca se deslizan).
## godot --headless --fixed-fps 60 --path . --script res://herramientas/probar_pasos.gd -- --captura=prueba

func _initialize() -> void:
	call_deferred("_correr")


func _correr() -> void:
	var j := Juego.new()
	root.add_child(j)
	current_scene = j
	j._prueba.clear()
	j.eventos.pendientes.clear()
	for i in 15: await physics_frame
	var mal := 0
	var x: float = j.escena.inicios[4] + 6900.0
	var y: float = j.escena.terreno.altura_en(x, -4000.0)
	j.nino.congelado = true                      # que no lo ataque: acá solo se lo mira andar
	for caso in [[0.8, 90.0], [1.0, 118.0], [1.0, 185.0], [1.25, 150.0]]:
		var a := AoAo.new()
		j.nino.get_parent().add_child(a)
		var manada: Array[AoAo] = [a]
		a.armar(j.nino, j.escena.terreno, caso[0], manada)
		a.poner_en(x - 300.0)
		a.position.y = y
		a.visible = true
		a.ir(x + 1500.0, caso[1])
		for i in 60: await physics_frame
		var de := a.position.x
		var vueltas := 0.0
		var antes := a.animado.frame + a.animado.frame_progress
		var n := a.animado.cantidad("caminar")
		var otras := 0
		for i in 240:
			await physics_frame
			var va := a.animado.frame + a.animado.frame_progress
			vueltas += fposmod(va - antes, n) / n
			antes = va
			otras += int(a.animado.animation != "caminar")
		var pisan: float = vueltas * float(a.animado.datos["caminar"]["avance"]) * float(a.animado.datos["caminar"]["escala"]) * a.animado.tam
		var bien := vueltas > 1.0 and otras == 0 and absf(pisan - (a.position.x - de)) < 25.0
		mal += int(not bien)
		print("ok     " if bien else "MAL    ", "tamaño %.2f a %d px/s: avanza %d px y las patas pisan %d (%.1f vueltas)" % [caso[0], caso[1], a.position.x - de, pisan, vueltas])
		a.queue_free()
	print("errores: ", mal)
	quit(mal)
