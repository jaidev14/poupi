class_name Pelota
extends TextureRect

## La pelota de la sala de juegos: como una bola de billar, va
## en línea recta y rebota contra las paredes, el techo y el suelo sin
## perder fuerza en el choque (no hay gravedad y Pupi no la para); solo el
## roce la va frenando poco a poco. Se agarra con el dedo
## y, al soltarla, sale con la velocidad del dedo; un toque la manda a toda
## pastilla hacia cualquier lado.

## Al lanzarla (sacarla, tocarla o soltarla tras arrastrar).
signal lanzada

const TEXTURA := preload("res://scenes/PupiPouson/Images/Iconos/ball.png")
const RADIO := 30.0
const VELOCIDAD_SALIDA := 900.0
## Cuánto frena el roce (por segundo): a 900 px/s tarda unos 7 s en pararse.
const ROCE := 0.6
const PARADA := 15.0
const VELOCIDAD_MAXIMA := 2200.0

var velocidad := Vector2.ZERO
var agarrada := false
## Dónde está el dedo (lo pone la app) y por dónde iba, para lanzarla.
var dedo := Vector2.ZERO
var _dedo_antes := Vector2.ZERO
var _velocidad_dedo := Vector2.ZERO
var _movido := 0.0


func _ready() -> void:
	texture = TEXTURA
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	size = Vector2.ONE * RADIO * 2.0
	pivot_offset = size / 2.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_input)


func centro() -> Vector2:
	return position + size / 2.0


func poner_centro(c: Vector2) -> void:
	position = c - size / 2.0


func lanzar(desde: Vector2, v: Vector2) -> void:
	poner_centro(desde)
	velocidad = v
	agarrada = false
	lanzada.emit()


func _on_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		return
	accept_event()
	if event.pressed:
		agarrada = true
		_dedo_antes = dedo
		_velocidad_dedo = Vector2.ZERO
		_movido = 0.0
	elif agarrada:
		agarrada = false
		if _movido < 12.0:
			velocidad = Vector2.from_angle(randf() * TAU) * VELOCIDAD_SALIDA
		else:
			velocidad = _velocidad_dedo.limit_length(VELOCIDAD_MAXIMA)
		lanzada.emit()


## Un paso: en línea recta y, al tocar un borde de la habitación
## ("limites"), rebote perfecto.
func paso(delta: float, limites: Rect2) -> void:
	var minimo := limites.position + Vector2.ONE * RADIO
	var maximo := limites.end - Vector2.ONE * RADIO
	if agarrada:
		var d := dedo
		if delta > 0.0:
			_velocidad_dedo = _velocidad_dedo.lerp((d - _dedo_antes) / delta, 0.5)
		_movido += d.distance_to(_dedo_antes)
		_dedo_antes = d
		poner_centro(d.clamp(minimo, maximo))
		return
	velocidad *= exp(-ROCE * delta)
	if velocidad.length() < PARADA:
		velocidad = Vector2.ZERO
	var c := centro() + velocidad * delta
	if c.x < minimo.x:
		c.x = minimo.x + (minimo.x - c.x)
		velocidad.x = absf(velocidad.x)
	elif c.x > maximo.x:
		c.x = maximo.x - (c.x - maximo.x)
		velocidad.x = -absf(velocidad.x)
	if c.y < minimo.y:
		c.y = minimo.y + (minimo.y - c.y)
		velocidad.y = absf(velocidad.y)
	elif c.y > maximo.y:
		c.y = maximo.y - (c.y - maximo.y)
		velocidad.y = -absf(velocidad.y)
	poner_centro(c.clamp(minimo, maximo))
	rotation += velocidad.length() * delta / RADIO * signf(velocidad.x if velocidad.x != 0.0 else 1.0)
