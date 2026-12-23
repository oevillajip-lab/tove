class_name FondoTalado
extends RefCounted
## El fondo deforestado (mundo 5): desde "desde" los árboles de cada plano se van cambiando, de a poco, por troncos
## caídos, tocones y árboles secos; el bosque de atrás se hunde detrás de las lomas y las matas ralean. En "hasta" ya
## casi no queda nada. Las piezas toman el color de su plano, sin transparencias.
## "talado" del escena.json: [desde, hasta]. Se aplica una vez, cuando la cámara ya ubicó los planos.

const CARPETA := "res://vegetacion/tala/"
const ACOSTADOS := ["caido_raices_1", "caido_raices_2", "caido_copa", "quebrado_1", "quebrado_2", "quebrado_3", "pila_1", "pila_2", "samuu_caido", "samuu_quebrado"]
const PARADOS := ["tocon_ancho_1", "tocon_ancho_2", "tocon_rajado", "tocon_alto", "samuu_seco"]
const LOMAS := ["loma_1", "loma_2", "loma_4"]


static func aplicar(fondo: FondoVivo, talado: Array, cam: Vector2, siluetas: Array) -> void:
	var a := float(talado[0]) - cam.x
	var b := float(talado[1]) - cam.x
	for p in fondo.planos:
		var k := (p.get_parent() as Parallax2D).scroll_scale.x
		_ralear(p, p.centro + a * k, p.centro + b * k, p.escala_tala, p.altura, p.seco)
	var base := fondo.base()
	var capa := base.get_parent().get_parent() as Parallax2D
	var c := base.to_local(cam).x
	var x0 := c + a * capa.scroll_scale.x
	var x1 := c + b * capa.scroll_scale.x
	_ralear(base, x0, x1, 0.0, base.altura_en, null)
	_plantar(base, x0, x1, base.ancho)
	for s: Sprite2D in siluetas:                 # el bosque pintado baja detrás de las lomas
		var m := s.material as ShaderMaterial
		m.set_shader_parameter("hunde_en", Vector2(x0 - s.position.x, x1 - s.position.x))
		m.set_shader_parameter("hunde", float(s.texture.get_height()))


## Cada árbol o mata del plano: cuanto más adentro, más probable que ya no esté.
static func _ralear(plano: Node2D, x0: float, x1: float, escala: float, altura: Callable, seco: ShaderMaterial) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2412
	for s in plano.get_children():
		if not s is Sprite2D or s.position.x < x0:
			continue
		if rng.randf() > smoothstep(-0.1, 1.0, (s.position.x - x0) / (x1 - x0)) * 0.96:
			continue
		var alto: float = s.texture.get_height() * s.scale.y
		if escala <= 0.0 or alto < 110.0 or rng.randf() < 0.2:     # muchos claros: se lee cada tronco
			s.visible = escala <= 0.0 and rng.randf() < 0.06
			continue
		_vestir(s, rng, escala * rng.randf_range(0.8, 1.25), altura, seco)


static func _vestir(s: Sprite2D, rng: RandomNumberGenerator, escala: float, altura: Callable, mat: ShaderMaterial) -> void:
	var lista := ACOSTADOS if rng.randf() < 0.6 else PARADOS
	s.texture = Carga.textura(CARPETA + String(lista[rng.randi() % lista.size()]) + ".png")
	s.scale = Vector2.ONE * escala
	s.centered = false
	s.offset = -s.texture.get_size() * Vector2(0.5, 1.0)
	s.flip_h = rng.randf() < 0.5
	s.material = mat
	var medio := s.texture.get_width() * escala * 0.4
	var y := -INF
	for f in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		y = maxf(y, altura.call(s.position.x + medio * f))
	s.position.y = y + s.texture.get_height() * escala * 0.04


## Sobre la base lejana, lo más cerca: lomas peladas y troncos grandes.
static func _plantar(base: BaseLejana, x0: float, x1: float, hasta: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 51
	var x := lerpf(x0, x1, 0.55)
	while x < hasta:
		var loma := Sprite2D.new()
		loma.texture = Carga.textura(CARPETA + LOMAS[rng.randi() % LOMAS.size()] + ".png")
		loma.centered = false
		loma.scale = Vector2(1.15, 1.15) * rng.randf_range(0.85, 1.1)
		loma.offset = -loma.texture.get_size() * Vector2(0.5, 1.0)
		loma.flip_h = rng.randf() < 0.5
		loma.material = base.seco
		loma.position = Vector2(x, base.altura_en(x) + 62.0)     # sus orillas quedan bajo el suelo
		base.add_child(loma)
		base.move_child(loma, 0)
		x += rng.randf_range(1500.0, 2300.0)
	x = x0 + 150.0
	while x < hasta:
		if rng.randf() < smoothstep(0.0, 0.6, (x - x0) / (x1 - x0)):
			var s := Sprite2D.new()
			s.position.x = x
			_vestir(s, rng, rng.randf_range(0.55, 0.8), base.altura_en, base.seco)
			base.add_child(s)
			base.move_child(s, base.animales.get_index())
		x += rng.randf_range(480.0, 950.0)
