class_name Hojas
extends RefCounted
## Las hojas sueltas de vegetacion/hojas/: cada una con su tipo (sola o ramito),
## que decide cómo cae. Se sacan de una bolsa: nunca la misma seguida.

const CARPETA := "res://vegetacion/hojas"
# hoja sola: cae rápido y se balancea un poco; ramito: más rápido y casi derecho
const CAIDA := {"sola": {"vel": 250.0, "vaiven": 28.0, "giro": 18.0}, "ramito": {"vel": 380.0, "vaiven": 6.0, "giro": 6.0}}

static var _bolsa: Bolsa


static func sacar() -> Dictionary:
	if _bolsa == null:
		var tipos: Dictionary = Carga.json(CARPETA + "/hojas.json").get("tipos", {})
		var lista := []
		for ruta in Carga.archivos(CARPETA, ".png"):
			lista.append({"tex": Carga.textura(ruta), "ruta": ruta, "tipo": tipos.get(ruta.get_file().get_basename(), "sola")})
		_bolsa = Bolsa.new(lista)
	var h: Dictionary = _bolsa.sacar()
	return {"tex": h.tex, "ruta": h.ruta, "caida": CAIDA[h.tipo], "espejo": randf() < 0.5}
