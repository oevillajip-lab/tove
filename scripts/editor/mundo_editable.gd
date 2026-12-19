@tool
extends Node2D
## La escena editable del mundo. En el editor:
## - pinta un cielo claro detrás de todo, así las siluetas negras se ven;
## - si "ver_como_en_el_juego" está marcado, dibuja el suelo igual que en el juego
##   (bordes rugosos y pasto) y lo actualiza solo cuando movés puntos.
## - una imagen arrastrada desde el Sistema de archivos al grupo Plantas o Arboles
##   (o pasada de uno al otro) se vuelve su pieza sola (PiezaPlanta / PiezaArbol), sin moverse.
## En el juego no dibuja nada: ahí lo arma la Escena.

const PIEZAS := {"Plantas": preload("res://scripts/editor/pieza_planta.gd"),
	"Arboles": preload("res://scripts/editor/pieza_arbol.gd")}

const CIELO := Color("#d9cdb0")
@export var json_escena := "res://escenas/mundo_01/escena.json"   ## de dónde sale el pasto que se dibuja en el editor

@export var ver_como_en_el_juego := true:
	set(v):
		ver_como_en_el_juego = v
		_firma = ""
		if not v and is_instance_valid(_vista):
			_vista.queue_free()

var _vista: Node2D
var _firma := ""
var _espera := 0.0


func _ready() -> void:
	queue_redraw()
	set_process(Engine.is_editor_hint())


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(-3000, -2500, 31000, 5500), CIELO)
		draw_line(Vector2(-3000, 0), Vector2(28000, 0), Color(0, 0, 0, 0.15), 4.0)   # y = 0, de referencia


## Cada medio segundo mira si cambió el suelo; si cambió, lo vuelve a dibujar.
func _process(delta: float) -> void:
	_espera -= delta
	if _espera > 0.0:
		return
	_espera = 0.5
	_volver_piezas()
	if not ver_como_en_el_juego or not has_node("Suelo"):
		return
	var piezas := []
	for p in get_node("Suelo").get_children():
		if p is PiezaSuelo:
			piezas.append(p.datos())
	var firma := str(get_node("Suelo").position, piezas).md5_text()
	if firma == _firma:
		return
	_firma = firma
	_redibujar(piezas)


func _redibujar(piezas: Array) -> void:
	if is_instance_valid(_vista):
		_vista.free()
	_vista = Node2D.new()
	_vista.position = get_node("Suelo").position
	add_child(_vista, false, Node.INTERNAL_MODE_BACK)   # no se guarda en la escena ni aparece en la lista
	var pasto: Dictionary = Carga.json(json_escena).get("pasto", {})
	for d in piezas:
		if d["dibujo"]:
			Terreno.dibujar(_vista, d, pasto)


## Las imágenes sueltas de Plantas y Arboles (o pasadas de un grupo al otro) pasan a ser su pieza.
func _volver_piezas() -> void:
	for grupo in PIEZAS:
		if not has_node(grupo):
			continue
		for s in get_node(grupo).get_children():
			if s is Sprite2D and s.get_script() != PIEZAS[grupo] and s.texture:   # suelta o traída de otro grupo
				var antes: Vector2 = s.offset - (s.texture.get_size() / 2.0 if s.centered else Vector2.ZERO)
				var alto: float = s.texture.get_height() * absf(s.scale.y)
				s.set_script(PIEZAS[grupo])
				s.alto = alto   # el tamaño que tenía (sin estirar también: nada de alto 80)
				s._ready()   # tamaño y giro se respetan; el punto pasa a ser la base
				s.position += s.transform.basis_xform(antes - s.offset)   # el dibujo no se mueve
