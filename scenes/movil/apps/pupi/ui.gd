class_name PupiUI
extends RefCounted

## Estilo común: verde con borde negro (como los iconos de las necesidades),
## letra Schoolbell, paneles blancos redondeados.

const FUENTE := preload("res://fonts/Schoolbell-Regular.ttf")
## La moneda recortada (la imagen trae margen transparente alrededor).
static var MONEDA: Texture2D = _recorte(preload("res://scenes/PupiPouson/Images/Comida/moneda.png"),
	Rect2(16, 14, 118, 120))
const VERDE := Color("35d43a")
const VERDE_OSCURO := Color("1f9a24")
const ROSA_CLARO := Color("fde7f3")
const BARRA := Color("3b0f3f")
const GRIS := Color("e6e6e6")


static func caja(fondo: Color, borde: Color = Color.BLACK, grosor: int = 4, radio: int = 12, margen: float = 4.0) -> StyleBoxFlat:
	var c := StyleBoxFlat.new()
	c.bg_color = fondo
	c.border_color = borde
	c.set_border_width_all(grosor)
	c.set_corner_radius_all(radio)
	c.set_content_margin_all(margen)
	return c


static func etiqueta(tamano: int, color: Color = Color.BLACK, contorno := 0) -> Label:
	var e := Label.new()
	e.add_theme_font_override("font", FUENTE)
	e.add_theme_font_size_override("font_size", tamano)
	e.add_theme_color_override("font_color", color)
	if contorno > 0:
		e.add_theme_color_override("font_outline_color", Color.BLACK)
		e.add_theme_constant_override("outline_size", contorno)
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return e


## Botón con el estilo de la app (verde, o el color que se le pase).
static func boton(texto: String, tamano: int = 16, fondo: Color = VERDE) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", FUENTE)
	b.add_theme_font_size_override("font_size", tamano)
	for estado: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(estado, Color.BLACK)
	pintar_boton(b, fondo)
	tramar(b)
	return b


static func pintar_boton(b: Button, fondo: Color, grosor: int = 4, radio: int = 12, borde := Color.BLACK) -> void:
	b.add_theme_stylebox_override("normal", caja(fondo, borde, grosor, radio, 4))
	b.add_theme_stylebox_override("hover", caja(fondo.lightened(0.12), borde, grosor, radio, 4))
	b.add_theme_stylebox_override("pressed", caja(fondo.darkened(0.2), borde, grosor, radio, 4))
	b.add_theme_stylebox_override("hover_pressed", caja(fondo.darkened(0.2), borde, grosor, radio, 4))
	b.add_theme_stylebox_override("disabled", caja(fondo.darkened(0.35), borde, grosor, radio, 4))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


static func imagen(tex: Texture2D, lado: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2.ONE * lado
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Moneda + cantidad, en una fila.
static func precio(cantidad: int, tamano: int = 15, color: Color = Color.BLACK) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 2)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(imagen(MONEDA, tamano + 3))
	var e := etiqueta(tamano, color)
	e.text = str(cantidad)
	fila.add_child(e)
	return fila


## Tono de las voces de Pupi (todas menos "kebuenaeres" y "mencanta", que van
## a su tono): 1.4.
## La risa "ahah", además, sube una nota al azar de la
## escala pentatónica (0, 2, 4, 7 o 9 semitonos), como en tientaculones
## (AudioManager.pentatonic_semitones).
const PENTATONICA: Array[int] = [0, 2, 4, 7, 9]
const TONO_VOZ := 1.4


static func tono_ahah() -> float:
	return TONO_VOZ * pow(2.0, PENTATONICA.pick_random() / 12.0)


static func sonido(padre: Node, stream: AudioStream) -> AudioStreamPlayer:
	var r := AudioStreamPlayer.new()
	r.stream = stream
	r.bus = &"SFX"
	padre.add_child(r)
	return r


## Flecha < o > dibujada (para cambiar de habitación y en los carruseles).
class Flecha extends Button:
	var derecha := true

	func _init(hacia_derecha: bool, lado: float) -> void:
		derecha = hacia_derecha
		custom_minimum_size = Vector2.ONE * lado
		focus_mode = Control.FOCUS_NONE
		PupiUI.pintar_boton(self, Color.WHITE, 3, 8)
		PupiUI.tramar(self)

	func _draw() -> void:
		var c := size / 2.0
		var s := size.y * 0.2
		var d := 1.0 if derecha else -1.0
		var puntos := PackedVector2Array([c + Vector2(-s * 0.6 * d, -s), c + Vector2(s * 0.6 * d, 0), c + Vector2(-s * 0.6 * d, s)])
		draw_polyline(puntos, Color.BLACK, maxf(3.0, size.y * 0.1), true)


## Corazón (caricias, vidas): Iconos/heart.png, centrado y sin el margen.
class Corazon extends Control:
	const TEXTURA := preload("res://scenes/PupiPouson/Images/Iconos/heart.png")
	const RECORTE := Rect2(8, 21, 134, 109)
	## Tinte (gris y medio transparente: vida perdida).
	var color := Color.WHITE

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var tam := RECORTE.size * minf(size.x / RECORTE.size.x, size.y / RECORTE.size.y)
		draw_texture_rect_region(TEXTURA, Rect2((size - tam) / 2.0, tam), RECORTE, color)


## Un trozo de una imagen, para quitarle el margen.
static func _recorte(tex: Texture2D, region: Rect2) -> Texture2D:
	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	atlas.region = region
	return atlas


## Tramado CMYK (tramado.gdshader) para lo que se pinta liso: paneles,
## botones de texto y fondos. Solo al propio nodo (los hijos no lo heredan).
static var _tramado: ShaderMaterial


## En neopou, apagado: sin tramado CMYK en paneles, botones ni fondos (los
## dibujos siguen con el suyo). Lo mismo en fondo.gdshader: son los dos únicos
## cambios respecto a la Pupi de tientaculones.
const TRAMADO_ACTIVO := false


static func tramar(nodo: CanvasItem) -> void:
	if not TRAMADO_ACTIVO:
		return
	if not _tramado:
		_tramado = ShaderMaterial.new()
		_tramado.shader = preload("res://scenes/movil/apps/pupi/tramado.gdshader")
	nodo.material = _tramado
