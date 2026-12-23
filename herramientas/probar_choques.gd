extends "res://herramientas/probar_mundo5b.gd"
## Busca cuerpos con medidas rotas (NaN, infinitas o enormes): uno solo confunde al motor y el niño se hunde en el piso.
## godot --headless --fixed-fps 60 --path . --script res://herramientas/probar_choques.gd -- --captura=prueba --solo=choques


func _choques() -> void:
	var malos := 0
	var total := 0
	for c in root.find_children("*", "CollisionObject2D", true, false):
		var t: Transform2D = c.global_transform
		for id in c.get_shape_owners():
			var local: Transform2D = c.shape_owner_get_transform(id)
			for i in c.shape_owner_get_shape_count(id):
				total += 1
				var r: Rect2 = (t * local) * c.shape_owner_get_shape(id, i).get_rect()
				if not (r.position.is_finite() and r.size.is_finite()) or r.size.x > 60000.0 or r.size.y > 60000.0 or absf(r.position.x) > 1.0e6 or absf(r.position.y) > 1.0e6:
					malos += 1
					print("# ", c.get_path(), " ", c.get_script(), " ", r, " ", c.shape_owner_get_shape(id, i), " ", c.get_parent().get_script().resource_path if c.get_parent().get_script() else "")
	comprobar(malos == 0, "%d formas, ninguna rota" % total)
