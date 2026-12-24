class_name Gruta
extends Node2D
## El fondo de una gruta o un túnel: la pared del fondo, oscura, entre el piso y el techo.
## Sin esto se vería el cielo detrás del túnel. Se arma sola mirando el terreno: desde una
## línea que va por dentro de la gruta ("camino") busca el techo hacia arriba y el piso
## hacia abajo. "luz": un claro detrás (la colonia de la gruta A se ve contra él).
## "oscura": negro total; solo la leña encendida alumbra un poco la pared a su alrededor
## (las siluetas del piso, las grietas y el niño se ven contra esa luz). "hondo": sobre una
## grieta la pared baja hasta ese tanto (la grieta no deja ver el cielo de atrás).
## cfg: {tipo: "gruta", x, camino: [[dx, y], ...], luz: [dx, y] (opcional), color, oscura, hondo,
## radio (hasta dónde alumbra el fuego), grabados (paneles rupestres, solo en las oscuras; "luna": ese lo muestra la luz que
## entra por la boca, no el fuego), luna (px que entra la luz de afuera por la entrada, 480), luna_sale (por la salida; lo mismo), hueco (en vez de la luna,
## la entrada es una abertura lisa: HuecoDeBoca)}

const PASO := 30.0
const MAX_ARRIBA := 900.0
const BOCA := 5                  # tramos (de PASO) en que la boca se curva
const MAX_ABAJO := 220.0        # sobre una grieta no baja al vacío: queda en el borde

var _terreno: Terreno
var _abajo := MAX_ABAJO
var _arriba := MAX_ARRIBA


func armar(cfg: Dictionary, escena: Escena) -> void:
	_terreno = escena.terreno
	_abajo = float(cfg.get("hondo", MAX_ABAJO))
	_arriba = float(cfg.get("arriba", MAX_ARRIBA))   # hasta dónde busca el techo (afuera de la boca no hay)
	z_index = 1                  # detrás del suelo y del niño, delante del fondo lejano
	var x0 := float(cfg["x"])
	var linea := PackedVector2Array()
	for p in cfg.get("camino", []):
		linea.append(Vector2(x0 + float(p[0]), float(p[1])))
	if linea.size() < 2:
		return
	var techo := PackedVector2Array()
	var piso := PackedVector2Array()
	for i in linea.size() - 1:
		var n := maxi(1, int(linea[i].distance_to(linea[i + 1]) / PASO))
		for k in n:
			var p := linea[i].lerp(linea[i + 1], float(k) / n)
			techo.append(Vector2(p.x, _hasta(p, -_arriba) - 20.0))
			piso.append(Vector2(p.x, _hasta(p, _abajo) + 10.0))
	_pasarse(piso, 1.0)
	_pasarse(techo, -1.0)
	_boca(techo, piso)
	var fondo := PackedVector2Array(piso)
	techo.reverse()
	fondo.append_array(techo)
	var pared := Polygon2D.new()
	pared.polygon = fondo
	pared.color = Color(cfg.get("color", "#16161b"))
	add_child(pared)
	if cfg.has("luz"):
		var l: Array = cfg["luz"]
		_claro(Vector2(x0 + float(l[0]), float(l[1])), pared.color)
	if cfg.get("oscura", false):
		var luz := LuzDeLena.new()
		luz.radio = float(cfg.get("radio", luz.radio))
		pared.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW   # la luz solo pinta la pared de la gruta
		var entra := float(cfg.get("luna", 480.0))
		var sale := float(cfg.get("luna_sale", entra))
		for lado in [1.0, -1.0]:                        # las dos bocas
			var p := linea[0] if lado > 0.0 else linea[-1]
			if cfg.has("hueco"):                       # sin luna: solo la abertura
				if lado > 0.0:
					var h := HuecoDeBoca.new()
					pared.add_child(h)
					h.iniciar(escena, p.x, lado, _hasta(p + Vector2(60.0 * lado, 0), _abajo))
				continue
			var l := LuzDeBoca.new()
			pared.add_child(l)
			l.iniciar(escena, p.x, lado, _hasta(p + Vector2(60.0 * lado, 0), _abajo), entra if lado > 0.0 else sale)
		pared.add_child(luz)
		for g in cfg.get("grabados", []):
			var grabado := Grabado.crear(g, Vector2(x0, linea[0].y))
			pared.add_child(grabado)
			if g.get("luna", false):
				grabado.material.set_shader_parameter("brillo", Vector3(0.6, 0.7, 0.86))
				grabado.alumbrar(linea[0] + Vector2(-40.0, -160.0), entra * 1.25)
			else:
				luz.alumbrar(grabado)


## Las bocas de la gruta no son un corte recto: en los primeros y últimos tramos la pared del
## fondo baja de a poco (curva) hasta el piso, como la entrada de una cueva.
func _boca(techo: PackedVector2Array, piso: PackedVector2Array) -> void:
	var n := techo.size()
	var k := mini(BOCA, n / 3)
	for i in k:
		var f := 1.0 - sqrt(1.0 - pow(1.0 - float(i) / k, 2.0))   # cuarto de círculo
		for j in [i, n - 1 - i]:
			techo[j].y = lerpf(techo[j].y, piso[j].y - 20.0, f)


## Entre muestra y muestra puede haber un borde de grieta o una punta del techo: cada una toma lo más hondo (o lo más
## alto, sentido -1) de sus vecinas. La roca de adelante tapa lo que sobra y no se cuela ninguna cuña de cielo.
func _pasarse(linea: PackedVector2Array, sentido: float) -> void:
	var orig := linea.duplicate()
	for i in linea.size():
		for j in [i - 1, i + 1]:
			if j >= 0 and j < orig.size() and (orig[j].y - linea[i].y) * sentido > 0.0:
				linea[i].y = orig[j].y


## Hasta dónde llega el terreno desde p en vertical (hacia arriba si d < 0).
func _hasta(p: Vector2, d: float) -> float:
	var q := PhysicsRayQueryParameters2D.create(p, p + Vector2(0, d))
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	while hit and hit.collider != _terreno.cuerpo:
		q.exclude = q.exclude + [hit.rid]
		hit = get_world_2d().direct_space_state.intersect_ray(q)
	if not hit:
		return p.y + (d if d < 0.0 or _abajo > MAX_ABAJO else 80.0)
	return hit.position.y


## Un claro detrás de la colonia: la pared se aclara en redondo.
func _claro(centro: Vector2, base: Color) -> void:
	var g := Gradient.new()
	g.set_color(0, base.lightened(0.22))
	g.set_color(1, Color(base, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 256
	tex.height = 256
	var s := Sprite2D.new()
	s.texture = tex
	Tramado.poner(s, tex)
	s.scale = Vector2(2.6, 1.8)
	s.position = centro
	add_child(s)
