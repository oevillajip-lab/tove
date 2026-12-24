class_name Tramado
extends RefCounted
## Para todo degradé hecho con GradientTexture2D: lo calcula fino y lo pinta con tramado, así no se le ven escalones.


static func poner(nodo: CanvasItem, tex: GradientTexture2D, suma := false) -> void:
	tex.use_hdr = true
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/degrade_suma.gdshader") if suma else preload("res://shaders/degrade.gdshader")
	nodo.material = m
