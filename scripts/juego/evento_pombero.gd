class_name EventoPombero
extends Node2D
## El Pombero junto a la fogata. Está acostado; cuando el niño se acerca se corta el
## control, se levanta, hace solo el gesto de mostrar qué hacer con el fuego (sin nada
## en la mano), gira y se va caminando lento hasta salir de la pantalla. Recién ahí
## vuelve el control: el niño ya puede encender su leña en la fogata (NinoLena).
## cfg: {x (donde está acostado)}

enum Paso { ACOSTADO, LEVANTA, MUESTRA, SE_VA }

const CAMINA := 75.0           # px/s: lento, nunca corre
const AVISO := 650.0

var nino: Nino
var animado: Animado
var paso := Paso.ACOSTADO
var _terreno: Terreno


func iniciar(cfg: Dictionary, n: Nino, esc: Escena) -> void:
	nino = n
	_terreno = esc.terreno
	var x := float(cfg.get("x", 0))
	global_position = Vector2(x, _terreno.altura_en(x, float(cfg.get("y", -200.0)) - 300.0) + 10.0)
	z_index = 5
	animado = Animado.new()
	animado.cargar("res://personajes/pombero")
	animado.mirando = -1.0       # mira hacia donde viene el niño
	add_child(animado)
	animado.poner("levantarse", 0)


func _physics_process(delta: float) -> void:
	match paso:
		Paso.ACOSTADO:
			if nino.activo and nino.is_on_floor() and absf(nino.global_position.x - global_position.x) < AVISO:
				paso = Paso.LEVANTA
				nino.congelado = true   # el mito entra en acción: sin control
				animado.poner("levantarse")
				animado.play("levantarse")
		Paso.LEVANTA:
			if not animado.is_playing():
				paso = Paso.MUESTRA
				animado.poner("mostrar")
				animado.play("mostrar")
		Paso.MUESTRA:
			if not animado.is_playing():
				paso = Paso.SE_VA
				animado.mirando = 1.0
				animado.poner("caminar")
		Paso.SE_VA:
			var nx := global_position.x + CAMINA * delta
			var y := _terreno.altura_en(nx, global_position.y - 120.0)
			if not is_nan(y):
				global_position = Vector2(nx, y + 10.0)
			else:
				global_position.x = nx
			if _fuera_de_pantalla():
				nino.congelado = false
				queue_free()


func _fuera_de_pantalla() -> bool:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return true
	var medio := get_viewport_rect().size.x / cam.zoom.x / 2.0
	return global_position.x > cam.get_screen_center_position().x + medio + 150.0
