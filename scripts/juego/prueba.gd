class_name Prueba
extends RefCounted
## Herramienta de prueba: saca capturas automáticas sin intervención.
## Uso: godot --path . -- --captura=/tmp/a.png --x=3000 [--derecha] [--saltar=40] [--cuadros=120] [--tactil]

static var _cuadros := 0


static func leer_argumentos() -> Dictionary:
	var res := {}
	for a in OS.get_cmdline_user_args():
		var partes := a.trim_prefix("--").split("=", true, 1)
		res[partes[0]] = partes[1] if partes.size() > 1 else "1"
	return res if res.has("captura") else {}


static func paso(juego: Node, args: Dictionary) -> void:
	_cuadros += 1
	if args.has("derecha"):
		Input.action_press("derecha")
	if args.has("saltar") and _cuadros == int(args["saltar"]):
		Input.action_press("saltar")
	if args.has("saltar") and _cuadros == int(args["saltar"]) + 12:
		Input.action_release("saltar")
	if _cuadros == int(args.get("cuadros", "90")):
		var img := juego.get_viewport().get_texture().get_image()
		img.save_png(args["captura"])
		var n: Node2D = juego.get("nino")
		print("captura: ", args["captura"], " niño: ", n.global_position, " anim: ", n.get("animado").animation)
		juego.get_tree().quit()
