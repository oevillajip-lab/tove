extends SceneTree
## Ninguna liana cuelga de la nada: en su punta de arriba tiene que haber una rama o una roca dibujada (y no solo su nodo),
## o su punta queda siempre más arriba de lo que muestra la cámara, aun con el niño en lo más alto que se pisa por ahí.
## godot --headless --path . --script res://herramientas/probar_colgadas.gd -- --captura=prueba

const CERCA := 14.0            # px: hasta acá la punta queda metida en la rama
const BUSCA := 700.0
const SUBE := 900.0

var _fotos := {}               # textura -> Image


func _init() -> void:
	_probar.call_deferred()


func _probar() -> void:
	var j := Juego.new()
	root.add_child(j)
	current_scene = j
	for k in 10:
		await physics_frame
	var e := j.escena
	var ramas: Array[Sprite2D] = []
	for s: Sprite2D in e.find_children("*", "Sprite2D", true, false):
		if s.texture and s.is_visible_in_tree() and not s.get_parent() is Liana and s.texture.get_height() * absf(s.global_scale.y) > 60.0 and _es_de_la_accion(s, e):
			ramas.append(s)
	var mal := 0
	var altas := 0
	var todas := e.find_children("*", "Node2D", true, false).filter(func(l): return l is Liana)
	for l: Liana in todas:
		var p := l.global_position
		var m := e.inicios.rfind_custom(func(x): return x <= p.x)
		if p.y < _techo_de_la_vista(p, l.largo, e):
			altas += 1
			continue
		var falta := _falta(p, ramas, e)
		if falta.length() > CERCA:
			mal += 1
			print("SUELTA  %s%d  x %d  y %d  largo %d  lo más cerca: %s" % ["ABCDEFGH"[m], int((p.x - e.inicios[m]) / 1000.0) + 1, p.x - e.inicios[m], p.y - e.alturas[m], l.largo,
				"nada" if falta.x == INF else "%d, %d" % [falta.x, falta.y]])
	print("lianas: ", todas.size(), " (salen de cuadro por arriba: ", altas, ")")
	print("errores: ", mal)
	quit(1 if mal else 0)


## Lo más alto que se llega a ver cerca de una liana: el niño subido a ella hasta donde se puede, o parado en lo más alto
## que se pisa a menos de una pantalla. Los cerros de más de SUBE px sobre su punta de abajo no se caminan.
func _techo_de_la_vista(p: Vector2, largo: float, e: Escena) -> float:
	var x := p.x
	var alto := p.y + (largo * NinoLiana.TOPE_TREPA if largo >= NinoLiana.LARGA else 0.0)
	var q := PhysicsRayQueryParameters2D.new()
	q.collision_mask = Nino.CAPA_SUELO | Nino.CAPA_RAMAS
	for k in range(-1200, 1201, 20):
		q.from = Vector2(x + k, -9000.0)
		q.to = Vector2(x + k, 20000.0)
		var c := e.get_world_2d().direct_space_state.intersect_ray(q)
		if not c.is_empty() and c["position"].y > p.y + largo - SUBE:
			alto = minf(alto, c["position"].y)
	return alto - 130.0 - Camara.ALTURA_SUELO * 1080.0


func _es_de_la_accion(s: Node, e: Node) -> bool:
	var p := s.get_parent()
	while p and p != e:
		if p is Parallax2D or p is CanvasLayer:
			return false
		p = p.get_parent()
	return true


## Lo que hay que correrse desde p hasta el primer punto negro (INF si no hay nada cerca).
func _falta(p: Vector2, ramas: Array[Sprite2D], e: Escena) -> Vector2:
	var cerca := ramas.filter(func(s): return (s.global_transform * s.get_rect()).grow(BUSCA).has_point(p))
	var suelo := PhysicsPointQueryParameters2D.new()
	suelo.collision_mask = Nino.CAPA_SUELO
	var r := 0.0
	while r < BUSCA:
		for i in maxi(1, int(r * 0.6)):
			var d := Vector2.from_angle(TAU * i / maxi(1, int(r * 0.6))) * r
			for s in cerca:
				if _negro(s, p + d):
					return d
			suelo.position = p + d
			if not e.get_world_2d().direct_space_state.intersect_point(suelo, 1).is_empty():
				return d
		r += 6.0
	return Vector2(INF, INF)


func _negro(s: Sprite2D, p: Vector2) -> bool:
	var q := s.global_transform.affine_inverse() * p - s.get_rect().position
	var tam := s.get_rect().size
	if q.x < 0.0 or q.y < 0.0 or q.x >= tam.x or q.y >= tam.y:
		return false
	if not _fotos.has(s.texture):
		var img := s.texture.get_image()
		if img.is_compressed():
			img.decompress()
		_fotos[s.texture] = img
	if s.flip_h:
		q.x = tam.x - 1.0 - q.x
	return (_fotos[s.texture] as Image).get_pixelv(Vector2i(q)).a > 0.5
