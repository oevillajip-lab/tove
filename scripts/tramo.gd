class_name Tramo
extends Node2D
## Arma un tramo del recorrido a partir de su carpeta:
## tramo.json + un SVG por capa. Cambiar un archivo cambia la capa.

const SHADER_NIEBLA := preload("res://shaders/niebla.gdshader")

var datos: Dictionary = {}
var carpeta := ""
var largo := 8000.0
var nieblas: Array[ColorRect] = []


func cargar(ruta_carpeta: String) -> void:
	carpeta = ruta_carpeta
	var texto := Svg.leer_texto(carpeta.path_join("tramo.json"))
	datos = JSON.parse_string(texto) if texto != "" else {}
	if datos == null or datos.is_empty():
		push_error("tramo.json inválido en " + carpeta)
		datos = {}
		return
	largo = float(datos.get("largo", 8000))
	var capas: Dictionary = datos.get("capas", {})
	var niebla: Dictionary = datos.get("niebla", {})

	_capa_paralaje(capas.get("fondo_lejano", {}), -30)
	_niebla(float(niebla.get("lejana", 0.3)), -25, 0.1)
	_capa_paralaje(capas.get("fondo_medio", {}), -20)
	_niebla(float(niebla.get("cercana", 0.2)), -15, 0.3)
	_carril(capas.get("carril", {}))
	_capa_paralaje(capas.get("primer_plano", {}), 20)


func _capa_paralaje(cfg: Dictionary, z: int) -> void:
	if cfg.is_empty():
		return
	var p := Parallax2D.new()
	var f := float(cfg.get("paralaje", 1.0))
	p.scroll_scale = Vector2(f, 1.0)
	p.z_index = z
	p.add_child(Svg.capa_en_tiras(carpeta.path_join(cfg.get("archivo", "")), float(cfg.get("escala", 1.0))))
	add_child(p)


func _niebla(fuerza: float, z: int, velocidad: float) -> void:
	# Capa de niebla fija a la pantalla; se desplaza sola con el shader.
	var p := Parallax2D.new()
	p.scroll_scale = Vector2.ZERO
	p.z_index = z
	var r := ColorRect.new()
	r.size = Vector2(4000, 1080)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = SHADER_NIEBLA
	m.set_shader_parameter("fuerza", fuerza)
	m.set_shader_parameter("velocidad", velocidad)
	r.material = m
	p.add_child(r)
	add_child(p)
	nieblas.append(r)


func _carril(cfg: Dictionary) -> void:
	var ruta: String = carpeta.path_join(cfg.get("archivo", "carril.svg"))
	add_child(Svg.capa_en_tiras(ruta, 1.0))
	var cuerpo := StaticBody2D.new()
	for poli in Svg.poligonos_colision(ruta):
		var c := CollisionPolygon2D.new()
		c.polygon = poli
		cuerpo.add_child(c)
	add_child(cuerpo)


## Mueve la niebla según la cámara, para que no parezca pegada a la pantalla.
func actualizar_niebla(camara_x: float) -> void:
	for r in nieblas:
		(r.material as ShaderMaterial).set_shader_parameter("desplazamiento", camara_x / 1920.0)


func tono_en(x: float) -> float:
	var t := clampf(x / largo, 0.0, 1.0)
	return lerpf(float(datos.get("tono_inicio", 0.0)), float(datos.get("tono_fin", 0.0)), t)
