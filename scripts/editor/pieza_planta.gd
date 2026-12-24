@tool
class_name PiezaPlanta
extends Sprite2D
## Una planta, arbusto, roca o tronco del camino. Arrastrala para moverla: el punto
## del nodo es su base (bajalo para que quede metida en la tierra).
## "alto" la agranda; "ancho" (si no es 0) la estira a lo largo.

@export var alto := 80.0:
	set(v):
		alto = v
		_ajustar()
@export var ancho := 0.0:
	set(v):
		ancho = v
		_ajustar()
@export var viento := -1.0   ## cuánto se mece (-1: las plantas sí, lo demás no)
@export var solido := false:      ## se pisa por donde está el dibujo (rocas, troncos)
	set(v):
		solido = v
		_ajustar()
@export var resbala := false:     ## si es sólido: corriendo resbalás y caés, en sigilo pasás
	set(v):
		resbala = v
		_ajustar()
@export var solo_arriba := false:  ## si es sólido: se pisa por arriba, se atraviesa de abajo y de costado
	set(v):
		solo_arriba = v
		queue_redraw()
@export var escalable := false:    ## se escala: saltando contra ella se agarra, sube y baja (una liana sobre la pared: sin "sólido")
	set(v):
		escalable = v
		queue_redraw()


var _listo := false   # antes de _ready, poner "alto" no toca la escala: si no, pisaba el tamaño dado con las manijas


func _ready() -> void:
	_preparar()
	if not Engine.is_editor_hint():
		visible = false


## Lo mismo que ve el editor al abrir la escena (también lo usa el juego, que lee la escena sin abrirla).
func _preparar() -> void:
	centered = false
	_listo = true
	_desde_escala()
	_ajustar()


## Si en el editor la agrandaste con las manijas, ese tamaño manda: alto y ancho
## se ponen al día con la escala que quedó guardada.
func _desde_escala() -> void:
	if texture == null or scale == Vector2.ONE:
		return
	var sx := absf(scale.x)
	var sy := absf(scale.y)
	ancho = texture.get_width() * sx if absf(sx - sy) > 0.0001 else 0.0
	alto = texture.get_height() * sy


func _ajustar() -> void:
	if texture == null or not _listo:   # al cargar la escena, la escala guardada manda (ver _ready)
		return
	var k := alto / texture.get_height()
	var signo := -1.0 if scale.x < 0.0 else 1.0   # dada vuelta (espejo) se mantiene
	scale = Vector2((ancho / texture.get_width() if ancho > 0.0 else k) * signo, k)
	offset = Vector2(-texture.get_width() / 2.0, -texture.get_height())
	queue_redraw()


## En el editor se nota qué es sólido: un recuadro azul (naranja si resbala) con el cartel.
func _draw() -> void:
	if not Engine.is_editor_hint() or not (solido or escalable) or texture == null:
		return
	var r := Rect2(offset, texture.get_size())
	var c := Color(1.0, 0.5, 0.0) if resbala else (Color(0.2, 0.5, 1.0) if solido else Color(0.1, 0.6, 0.2))
	draw_rect(r, c, false, 3.0 / scale.y)
	var texto := ("SÓLIDO" if solido else "") + (" + RESBALA" if resbala else "") + ("ESCALABLE" if escalable and not solido else "") + (" (solo arriba)" if solo_arriba else "")
	draw_set_transform(r.position + Vector2(8, -10) / scale, 0.0, Vector2.ONE / scale)
	draw_string(ThemeDB.fallback_font, Vector2.ZERO, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, c)


func datos() -> Dictionary:
	if not _listo:
		_preparar()
	# el tamaño real es el que se ve (por si se agrandó con las manijas)
	var sx := absf(scale.x)
	var sy := absf(scale.y)
	var d := {"pieza": texture.resource_path, "x": position.x, "y": position.y,
		"alto": texture.get_height() * sy, "hundir": 0.0, "z": z_index,
		"rotacion": rotation, "espejo": scale.x < 0.0 or flip_h}
	if absf(sx - sy) > 0.0001:
		d["ancho"] = texture.get_width() * sx
	if viento >= 0.0:
		d["viento"] = viento
	if solido:
		d["solido"] = true
		d["resbala"] = resbala
		d["solo_arriba"] = solo_arriba
	if escalable:
		d["escalable"] = true
	return d
