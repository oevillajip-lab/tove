class_name Animado
extends AnimatedSprite2D
## Silueta animada que carga sus animaciones de carpetas:
##   <carpeta>/<animación>/00.png, 01.png, ... + anim.json (fps, bucle, ancla, escala, duraciones)
## Sirve para el niño, los animales y cualquier personaje.

const SHADER := preload("res://shaders/silueta.gdshader")

var datos := {}        # animación -> anim.json
var mirando := 1.0
var giro_suave := 0.0  # > 0: s que tarda en girar suavemente al cambiar `mirando` (mitos)
var tam := 1.0         # para que animales iguales tengan distinto tamaño
var _pies := {}        # cuadro -> altura de los pies (medida una vez)
var _cara := 1.0       # dirección actual mostrada (-1..1)
var _cara_ini := false
var _puesta := ""      # la animación con su ancla ya puesta (compartiendo cuadros, Godot elige una sola sin avisar)


const HUNDE := 6.0            # px que toda pata o pie entra en el suelo...
const HUNDE_ALTO := 0.05      # ... más esta parte de su alto: los grandes se hunden más

static var _cache := {}       # carpeta -> [SpriteFrames, datos, pies]: varios animales iguales comparten cuadros


func cargar(carpeta: String, color := Color.BLACK, desenfoque := 0.0) -> void:
	if _cache.has(carpeta):
		sprite_frames = _cache[carpeta][0]
		datos = _cache[carpeta][1]
		_pies = _cache[carpeta][2]
		centered = false
		_material(color, desenfoque)
		return
	sprite_frames = SpriteFrames.new()
	sprite_frames.remove_animation("default")
	centered = false
	for nombre in Carga.carpetas(carpeta):
		var dir := carpeta.path_join(nombre)
		var cuadros := Carga.archivos(dir, ".png")
		if cuadros.is_empty():
			continue
		var cfg := Carga.json(dir.path_join("anim.json"))
		sprite_frames.add_animation(nombre)
		sprite_frames.set_animation_loop(nombre, bool(cfg.get("bucle", true)))
		sprite_frames.set_animation_speed(nombre, float(cfg.get("fps", 8)))
		var duraciones: Array = cfg.get("duraciones", [])   # para sostener un gesto
		for i in cuadros.size():
			sprite_frames.add_frame(nombre, load(cuadros[i]), float(duraciones[i]) if i < duraciones.size() else 1.0)
		datos[nombre] = cfg
	_cache[carpeta] = [sprite_frames, datos, _pies]
	_material(color, desenfoque)


func _material(color: Color, desenfoque: float) -> void:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("desenfoque", desenfoque)
	material = m


## Cambia el color de la silueta (los animales lejanos siguen la luz de la hora).
func pintar(color: Color) -> void:
	(material as ShaderMaterial).set_shader_parameter("color", color)


func tiene(nombre: String) -> bool:
	return datos.has(nombre)


## Reproduce una animación; con `cuadro` >= 0 la deja quieta en ese cuadro.
func poner(nombre: String, cuadro := -1, velocidad := 1.0) -> void:
	if not datos.has(nombre):
		return
	if animation != nombre or _puesta != nombre:
		animation = nombre
		_puesta = nombre
		var cfg: Dictionary = datos[nombre]
		var a: Array = cfg.get("ancla", [0, 0])
		offset = -Vector2(a[0], a[1])
	var esc := float(datos[nombre].get("escala", 1.0))
	if not _cara_ini or giro_suave <= 0.0:
		_cara = mirando
		_cara_ini = true
	scale = Vector2(esc * _cara_visual(), esc) * tam
	speed_scale = velocidad
	if cuadro >= 0:
		stop()
		frame = cuadro
	elif not is_playing():
		play(nombre)


## La empieza de nuevo aunque ya sea la que está puesta.
func desde_cero(nombre: String) -> void:
	stop()
	poner(nombre, 0)
	play(nombre)


func _process(delta: float) -> void:
	if giro_suave <= 0.0 or not datos.has(animation):
		return
	if absf(_cara - mirando) > 0.001:
		_cara = move_toward(_cara, mirando, delta * 2.0 / giro_suave)
		var esc := float(datos[animation].get("escala", 1.0))
		scale = Vector2(esc * _cara_visual(), esc) * tam


func _cara_visual() -> float:
	if giro_suave <= 0.0:
		return mirando
	# Curva suave en S (sin salto en 0) para un giro natural en silueta
	var t := clampf((_cara + 1.0) * 0.5, 0.0, 1.0)
	var s := -cos(t * PI)
	return (0.06 if s >= 0.0 else -0.06) if absf(s) < 0.06 else s


func girando() -> bool:
	return giro_suave > 0.0 and absf(_cara - mirando) > 0.05


func cantidad(nombre: String) -> int:
	return sprite_frames.get_frame_count(nombre) if datos.has(nombre) else 0


## Qué cuadros usa el gesto cuando el niño lo hace rápido de verdad (anim.json "orden"): sin las pausas. Si no trae, todos.
func orden(nombre: String) -> Array:
	return datos[nombre].get("orden", range(cantidad(nombre))) if datos.has(nombre) else []


## Dónde quedan los pies al terminar (anim.json "fin"), en píxeles de pantalla.
func fin(nombre: String) -> Vector2:
	var f: Array = datos[nombre].get("fin", [0, 0])
	var esc := float(datos[nombre].get("escala", 1.0)) * tam
	return Vector2(float(f[0]) * esc * mirando, float(f[1]) * esc)


## Dónde está la mano en el cuadro actual (anim.json "mano"), respecto del nodo.
func mano() -> Vector2:
	var cfg: Dictionary = datos.get(animation, {})
	var lista: Array = cfg.get("mano", [])
	if lista.is_empty():
		return position + Vector2(26 * mirando, -70)
	var m: Array = lista[mini(frame, lista.size() - 1)]
	var esc := float(cfg.get("escala", 1.0)) * tam
	return position + Vector2(float(m[0]) * esc * mirando, float(m[1]) * esc)


## Dónde está la punta de lo que lleva en la mano en el cuadro actual (anim.json "punta"), respecto del nodo.
func punta() -> Vector2:
	var lista: Array = datos[animation]["punta"]
	var p: Array = lista[mini(frame, lista.size() - 1)]
	return position + Vector2(float(p[0]) * mirando, float(p[1])) * float(datos[animation]["escala"]) * tam


## Dónde poner este personaje para que pise de verdad: el punto más bajo del suelo bajo sus patas (en terreno
## desparejo no queda ninguna en el aire) y metido un poco adentro. TODO lo que camina se apoya con esto.
## suelo: de x a la altura del suelo (NAN si no hay).
func apoyo(suelo: Callable, x: float) -> float:
	var y: float = suelo.call(x)
	if is_nan(y):
		return y
	var m := medida()
	var alto := m.y
	var bajo := y
	for k in [-0.25, -0.12, 0.12, 0.25]:
		var otro: float = suelo.call(x + m.x * k)
		if not is_nan(otro) and otro - y < alto * 0.25:        # más abajo ya es otro piso
			bajo = maxf(bajo, otro)
	return minf(bajo, y + alto * 0.15) + HUNDE + alto * HUNDE_ALTO


## (ancho, alto) de pie. Se mide una vez por carpeta.
func medida() -> Vector2:
	if not _pies.has("medida"):
		var ref: String = "caminar" if tiene("caminar") else ("correr" if tiene("correr") else String(datos.keys()[0]))
		_pies["medida"] = Vector2(sprite_frames.get_frame_texture(ref, 0).get_image().get_used_rect().size) * float(datos[ref].get("escala", 1.0))
	return _pies["medida"] * tam


## px/s a los que esa animación no patina: lo que avanzan sus patas por vuelta ("avance" de anim.json).
func vel_natural(nombre: String) -> float:
	var d: Dictionary = datos[nombre]
	return float(d["avance"]) * float(d["escala"]) * tam * fps(nombre) / cantidad(nombre)


func fps(nombre: String) -> float:
	return float(datos[nombre].get("fps", 8)) if datos.has(nombre) else 8.0


## Altura de los pies respecto del ancla en un cuadro (en píxeles de pantalla).
## Se mide una vez por cuadro (el punto más bajo del dibujo) y se guarda.
func pies_en(nombre: String, cuadro: int) -> float:
	var clave := "%s/%d" % [nombre, cuadro]
	if not _pies.has(clave):
		var tex := sprite_frames.get_frame_texture(nombre, cuadro)
		var y := tex.get_image().get_used_rect().end.y
		var a: Array = datos[nombre].get("ancla", [0, 0])
		_pies[clave] = (y - float(a[1])) * float(datos[nombre].get("escala", 1.0))
	return _pies[clave] * tam
