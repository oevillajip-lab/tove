extends SceneTree
## Agranda los obstáculos (plantas sólidas: rocas, tocones, troncos) de un mundo para que
## no queden chicos ni tapados por los arbustos. Respeta el alcance del niño: nada pasa de
## ALTO_MAX (salto + manos estiradas). Correr una sola vez por mundo.
##   godot --headless --path . --script herramientas/agrandar_obstaculos.gd -- --mundo=2 --factor=1.45

const ALTO_MAX := 165.0


func _init() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=")
		args[p[0]] = p[1] if p.size() > 1 else ""
	var ruta := "res://escenas/mundo_%02d/mundo.tscn" % int(args.get("mundo", "2"))
	var factor := float(args.get("factor", "1.45"))
	var raiz: Node = load(ruta).instantiate()
	for p in raiz.get_node("Plantas").get_children():
		if p is PiezaPlanta and p.solido:
			var antes: float = p.alto
			p.alto = minf(antes * factor, maxf(antes, ALTO_MAX))
			print(p.name, ": ", snappedf(antes, 1), " -> ", snappedf(p.alto, 1))
	var empaque := PackedScene.new()
	empaque.pack(raiz)
	print("guardado: ", ResourceSaver.save(empaque, ruta))
	quit()
