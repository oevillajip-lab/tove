class_name Colonia
extends Murcielagos
## Una colonia colgada del techo de una gruta (Mundo 3, gruta A). Es la de Murcielagos
## (con ruido bajan, lo rodean y él corre solo hasta "retroceso_x"; la leña los espanta),
## con tres cambios para una gruta en un mundo que sube:
## - solo cuida su piso (el niño tiene que estar a "banda" px de "piso_y"), no toda la x;
## - se los ve colgados del techo y salen de ahí (no de arriba de la pantalla, que es roca);
## - en la grava uno se mueve en el techo (el aviso, sin sonido), y mientras aúllan los
##   carayás no oyen (Aullido).
## - "a_oscuras" (una gruta negra): a tientas no hay sigilo que valga, bajan igual; con la
##   leña encendida en la mano no se acercan (le tienen miedo al fuego).
## cfg: {tipo: "colonia", x, zona, retroceso_x, cantidad, piso_y, banda,
##       techo: [[dx, y], ...] (dónde cuelgan), grava: [dx0, dx1], a_oscuras}

var _piso := 0.0
var _banda := 260.0
var _techo: Array[Vector2] = []
var _colgados: Array[Animado] = []
var _grava := Vector2.ZERO
var _aviso := 0.0
var _en_grava := false
var _oscuras := false


func iniciar(cfg: Dictionary, n: Nino) -> void:
	super(cfg, n)
	var x0 := float(cfg["x"])
	_piso = float(cfg.get("piso_y", 0.0))
	_banda = float(cfg.get("banda", 260.0))
	_oscuras = bool(cfg.get("a_oscuras", false))
	var g: Array = cfg.get("grava", [0, 0])
	_grava = Vector2(x0 + float(g[0]), x0 + float(g[1]))
	for p in cfg.get("techo", []):
		var v := Vector2(x0 + float(p[0]), float(p[1]))
		_techo.append(v)
		var a := Animado.new()
		a.cargar("res://animales/murcielago")
		a.poner("colgado")
		a.position = v + Vector2(0, 30)          # cuelgan de las patas, pegados a la roca
		a.z_index = -7                           # relativo: quedan detrás del niño (9 - 7)
		add_child(a)
		_colgados.append(a)


func _physics_process(delta: float) -> void:
	for a in _colgados:
		a.visible = estado == Estado.CUIDAN
	if estado == Estado.CUIDAN:
		_mirar_grava(delta)
		if absf(nino.global_position.y - _piso) > _banda or Aullido.sonando():
			return
		if _oscuras:
			var x := nino.global_position.x
			if nino.activo and not nino.lena.tiene and x > _zona.x and x < _zona.y:
				_bajar()
			_volar(delta)
			return
	super(delta)


## Salen de donde cuelgan.
func _bajar() -> void:
	super()
	if _techo.is_empty():
		return
	for b in _bichos:
		var v: Vector2 = _techo[randi() % _techo.size()]
		(b.a as Node2D).global_position = v + Vector2(randf_range(-30, 30), randf_range(10, 40))


## Pisar la grava (aunque sea en sigilo) hace que uno se acomode en el techo.
func _mirar_grava(delta: float) -> void:
	var x := nino.global_position.x
	var pisa := nino.is_on_floor() and x > _grava.x and x < _grava.y and absf(nino.global_position.y - _piso) < _banda
	if pisa and not _en_grava and absf(nino.velocity.x) > 20.0 and not _colgados.is_empty():
		_aviso = 1.2
		Ambiente.tocar(self, "hojas", -22.0, 1.9)
	_en_grava = pisa
	_aviso = maxf(0.0, _aviso - delta)
	if not _colgados.is_empty():
		var a: Animado = _colgados[0]
		a.rotation = sin(_aviso * 28.0) * 0.35 * _aviso
