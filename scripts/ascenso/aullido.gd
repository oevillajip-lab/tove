class_name Aullido
## El aullido de los carayás tapa los pasos del niño: mientras suena, los ka'i y los
## murciélagos no lo oyen (los ka'i igual lo ven). Lo prende Carayas; lo miran Kai y Colonia.

static var _hasta := 0.0


static func sonar(segundos: float) -> void:
	_hasta = maxf(_hasta, _ahora() + segundos)


static func sonando() -> bool:
	return _ahora() < _hasta


static func _ahora() -> float:
	return Time.get_ticks_msec() / 1000.0
