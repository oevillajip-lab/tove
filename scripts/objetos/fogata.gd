class_name Fogata
extends Node2D
## Fogata: leña y piedras en silueta (objetos/fogata/base.svg, o .png cuando esté el
## render del modelo 3D), brasas que respiran y un Fuego vivo encima.
## El punto del nodo es el suelo, al medio de la fogata.
## Suena sonidos/fuego.ogg si existe (en bucle, más fuerte cerca).

const BASE := "res://objetos/fogata/base"
## Llamas: [x (fracción del ancho), alto de la base (fracción), tamaño (fracción de alto_llama), delante de la leña]
const LLAMAS := [
	[0.0, 0.42, 1.0, false],
	[-0.11, 0.38, 0.72, false], [0.12, 0.4, 0.78, false],
	[-0.25, 0.3, 0.48, false], [0.26, 0.32, 0.52, false],
	[-0.06, 0.3, 0.36, true], [0.08, 0.24, 0.3, true], [-0.17, 0.2, 0.24, true],
]

## Fogata normal: con la llama le llega a la rodilla al niño (~140 px de alto),
## así se ve que de ahí sale una raja de leña que él puede levantar.
@export var ancho := 56.0             ## ancho de la base (px), ~ el largo de su brazo
@export var alto_llama := 34.0
@export var radio_luz := 300.0        ## hasta dónde le ilumina el borde al niño
@export var encendida := true

var fuego: Fuego                       # la llama principal
var _llamas: Array[Fuego] = []
var _brasas: Sprite2D
var _sonido: AudioStreamPlayer2D
var _t := 0.0


func _ready() -> void:
	add_to_group("fogatas")   # el niño enciende ahí su leña (NinoLena)
	var ruta := BASE + ".png" if ResourceLoader.exists(BASE + ".png") else BASE + ".svg"
	var tex := Carga.textura(ruta)
	var alto_base := 0.0
	var delante: Array[Fuego] = []
	if tex:
		alto_base = tex.get_height() * ancho / tex.get_width()

	# Las llamas salen de entre los troncos: una grande al medio, otras alrededor
	# (detrás de la leña) y lenguas chicas que lamen los troncos de adelante.
	for l in LLAMAS:
		var f := Fuego.new()
		f.alto = alto_llama * l[2]
		f.encendido = encendida
		f.position = Vector2(ancho * l[0], -alto_base * l[1])
		if fuego == null:
			fuego = f                    # la principal: resplandor, chispas, humo y luz
			f.radio_luz = radio_luz
		else:
			f.solo_llama = true
			f.con_humo = false
		if l[3]:
			delante.append(f)
		else:
			add_child(f)
			_llamas.append(f)

	if tex:
		var s := Silueta.crear(ruta, alto_base)
		s.position = Vector2(-ancho / 2.0, -alto_base)
		add_child(s)
	for f in delante:
		add_child(f)
		_llamas.append(f)

	# Brasas: un brillo bajo entre la leña, que respira despacio.
	var suma := CanvasItemMaterial.new()
	suma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_brasas = Sprite2D.new()
	var g := GradientTexture2D.new()
	g.width = 128
	g.height = 128
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	grad.colors = PackedColorArray([Color(1.0, 0.45, 0.08, 0.9), Color(0.8, 0.15, 0.02, 0.45), Color(0.5, 0.05, 0.0, 0.0)])
	g.gradient = grad
	_brasas.texture = g
	_brasas.material = suma
	_brasas.scale = Vector2(ancho * 0.55, ancho * 0.16) / 128.0
	_brasas.position = Vector2(0, -alto_base * 0.18)
	add_child(_brasas)   # encima de la leña: el brillo de las brasas le pinta el borde

	if ResourceLoader.exists("res://sonidos/fuego.ogg"):
		_sonido = AudioStreamPlayer2D.new()
		var st: AudioStream = load("res://sonidos/fuego.ogg")
		if st is AudioStreamOggVorbis:
			st.loop = true
		_sonido.stream = st
		_sonido.max_distance = 1400.0
		_sonido.volume_db = -6.0
		add_child(_sonido)
		if encendida:
			_sonido.play()


func encender(si := true) -> void:
	encendida = si
	for f in _llamas:
		f.encender(si)
	if _sonido:
		if si and not _sonido.playing:
			_sonido.play()
		elif not si:
			_sonido.stop()


func avivar(cuanto := 0.6) -> void:
	for f in _llamas:
		f.avivar(cuanto)


func _process(delta: float) -> void:
	_t += delta
	var respira := 0.75 + 0.15 * sin(_t * 1.3) + 0.1 * sin(_t * 4.1 + 2.0)
	# Apagada, las brasas quedan un rato y se van.
	var objetivo := respira if encendida else 0.0
	_brasas.modulate.a = move_toward(_brasas.modulate.a, objetivo, delta * (2.0 if encendida else 0.05))
