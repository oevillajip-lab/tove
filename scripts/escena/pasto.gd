class_name Pasto
## Borde de pasto que se mece: una tira de silueta que sigue una línea de suelo.
## Lo usan el camino del niño y la base lejana, con distinto alto y color.

const SHADER := preload("res://shaders/pasto_viento.gdshader")
const SHADER_EDITOR := preload("res://shaders/pasto_quieto.gdshader")   # en el editor, quieto (no gasta)
const PASO := 24.0   # cada cuánto un vértice (para que se meza suave)


## cfg: {archivo, alto}. Devuelve null si falta la tira.
static func linea(tramo: PackedVector2Array, cfg: Dictionary, color := Color.BLACK, fuerza := 7.0) -> Line2D:
	var tex: Texture2D = Carga.textura(cfg.get("archivo", ""))
	if tex == null or tramo.size() < 2:
		return null
	var info := Carga.json(String(cfg["archivo"]).get_basename() + ".json")
	var base_uv := float(info.get("base", tex.get_height() * 0.74)) / tex.get_height()
	var alto := float(cfg.get("alto", 100))
	var l := Line2D.new()
	l.texture = tex
	l.texture_mode = Line2D.LINE_TEXTURE_TILE
	l.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	l.width = alto
	var subir := Vector2(0, -(base_uv - 0.5) * alto)
	for i in tramo.size() - 1:
		var a := tramo[i]
		var b := tramo[i + 1]
		var n := maxi(1, int(a.distance_to(b) / PASO))
		for k in n:
			l.add_point(a.lerp(b, float(k) / n) + subir)
	l.add_point(tramo[tramo.size() - 1] + subir)
	var m := ShaderMaterial.new()
	m.shader = SHADER_EDITOR if Engine.is_editor_hint() else SHADER
	m.set_shader_parameter("base_uv", base_uv)
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("fuerza", fuerza)
	l.material = m
	return l
