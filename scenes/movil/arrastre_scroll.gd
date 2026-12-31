class_name ArrastreScroll
extends Node

## Arrastrar con el ratón las listas (ScrollContainer) de una app del móvil,
## como con el dedo, y con inercia al soltar. En una app con listas basta con
## ArrastreScroll.activar(self) en su _ready(). Las que necesitan decidir qué
## lista se mueve (Pray Store, Píntate, Twister) lo añaden a mano y lo dicen
## con `obtener_scroll`.
##
## Hace falta porque el proyecto emula toques con el ratón
## (emulate_touch_from_mouse) y ScrollContainer solo se arrastra así sobre
## los huecos vacíos: encima de una fila, un pin o un botón (que se quedan
## el ratón) no se movía nada.
##
## Va en _input() (antes que la interfaz) y no se traga los clics: mientras
## el ratón se mueve menos de UMBRAL con el botón pulsado sigue siendo un
## clic; a partir de ahí arrastra la lista y esa pulsación ya no cuenta como
## clic al soltar. Los botones (BaseButton) se cancelan solos; las zonas
## pulsables hechas con gui_input tienen que mirar `pulsacion_arrastrada`.

## Grupo de los ScrollContainer que activar() no toca (los que tienen dentro
## cosas que se arrastran de otra forma).
const GRUPO_SIN_ARRASTRE := &"sin_arrastre_scroll"

## Píxeles (de la pantalla del móvil) que hay que mover el ratón con el botón
## pulsado para que deje de ser un clic y pase a ser arrastrar.
const UMBRAL := 7.0

## Se ha soltado un arrastre (para "tirar para refrescar", ver `estirado`).
signal soltado
## Fracción de velocidad que queda tras un segundo de inercia.
const FRENADO := 0.03
## Por debajo de esta velocidad (px/s) la inercia se para.
const VELOCIDAD_MINIMA := 20.0

## (posición del viewport) -> ScrollContainer que se puede arrastrar ahí, o
## null. Ver lista_en().
var obtener_scroll: Callable

## La pulsación actual se ha convertido en arrastre: al soltar no cuenta
## como clic. Se limpia en la siguiente pulsación.
var pulsacion_arrastrada := false
## Píxeles que el arrastre actual pide por encima del principio de la lista
## (la lista no pasa de 0; la app decide qué hacer con lo que sobra).
var estirado := 0.0

var _scroll: ScrollContainer
var _inicio := Vector2.ZERO
var _scroll_inicial := 0.0
var _arrastrando := false
var _ultima_y := 0.0
var _ultimo_tiempo := 0
## Velocidad de scroll_vertical en px/s, para la inercia.
var _velocidad := 0.0
var _inercia: ScrollContainer


## Todas las listas de `app` se arrastran con el ratón, se empiece donde se
## empiece (también encima de un botón).
static func activar(app: CanvasItem) -> ArrastreScroll:
	var arrastre := ArrastreScroll.new()
	arrastre.obtener_scroll = arrastre._lista_bajo_raton
	app.add_child(arrastre)
	return arrastre


## La lista de la app que contiene lo que hay bajo el ratón. Ninguna sobre
## sliders, barras de scroll y campos de texto, que usan ellos el arrastre, ni
## si hay algo encima tapándola.
func _lista_bajo_raton(_posicion: Vector2) -> ScrollContainer:
	var nodo: Node = get_viewport().gui_get_hovered_control()
	if not nodo or nodo is Range or nodo is LineEdit or nodo is TextEdit or not get_parent().is_ancestor_of(nodo):
		return null
	while nodo != get_parent():
		if nodo is ScrollContainer:
			return null if nodo.is_in_group(GRUPO_SIN_ARRASTRE) else nodo
		nodo = nodo.get_parent()
	return null


## Para obtener_scroll: `scroll` si `posicion` (del viewport) cae dentro de
## él y está visible.
static func lista_en(scroll: ScrollContainer, posicion: Vector2) -> ScrollContainer:
	if not is_instance_valid(scroll) or not scroll.is_visible_in_tree():
		return null
	if not Rect2(Vector2.ZERO, scroll.size).has_point(local(scroll, posicion)):
		return null
	return scroll


## Posición del viewport (la de los eventos) en coordenadas del nodo: el
## móvil va escalado y movido.
static func local(nodo: CanvasItem, posicion: Vector2) -> Vector2:
	return nodo.get_global_transform_with_canvas().affine_inverse() * posicion


## Suelta lo que hubiera a medias (al cerrar la app, al cambiar de vista...).
func parar() -> void:
	_scroll = null
	_arrastrando = false
	_inercia = null
	estirado = 0.0


## Se está arrastrando una lista ahora mismo.
func arrastrando() -> bool:
	return _arrastrando and is_instance_valid(_scroll)


func _input(evento: InputEvent) -> void:
	var app := get_parent() as CanvasItem
	if not app or not app.is_visible_in_tree() or not obtener_scroll.is_valid():
		return
	# Los toques emulados del ratón los arrastraría además ScrollContainer
	# por su cuenta (sobre los huecos): se apagan para no mover doble.
	if (evento is InputEventScreenDrag or evento is InputEventScreenTouch) and obtener_scroll.call(evento.position):
		get_viewport().set_input_as_handled()
		return

	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT:
		if evento.pressed:
			_inercia = null
			pulsacion_arrastrada = false
			_arrastrando = false
			_scroll = obtener_scroll.call(evento.position)
			if _scroll:
				_inicio = local(_scroll, evento.position)
				_scroll_inicial = _scroll.scroll_vertical
				_ultima_y = _inicio.y
				_ultimo_tiempo = Time.get_ticks_usec()
				_velocidad = 0.0
		else:
			if _arrastrando and is_instance_valid(_scroll) and absf(_velocidad) > VELOCIDAD_MINIMA:
				_inercia = _scroll
			var habia_arrastre := _arrastrando
			_scroll = null
			_arrastrando = false
			if habia_arrastre:
				soltado.emit()
			estirado = 0.0
		return

	if evento is InputEventMouseMotion and is_instance_valid(_scroll):
		if not (evento.button_mask & MOUSE_BUTTON_MASK_LEFT):
			_scroll = null
			_arrastrando = false
			return
		var raton := local(_scroll, evento.position)
		if not _arrastrando:
			if raton.distance_to(_inicio) < UMBRAL:
				return
			_arrastrando = true
			pulsacion_arrastrada = true
			# Lo mismo que hace ScrollContainer con el dedo: el botón que se
			# estaba pulsando se suelta sin contar como clic.
			_scroll.propagate_notification(Control.NOTIFICATION_SCROLL_BEGIN)
			# Empieza desde donde está el ratón ahora, sin salto.
			_inicio = raton
			_scroll_inicial = _scroll.scroll_vertical
		var deseado := _scroll_inicial - (raton.y - _inicio.y)
		estirado = maxf(-deseado, 0.0)
		_scroll.scroll_vertical = roundi(deseado)
		var ahora := Time.get_ticks_usec()
		var dt := maxf((ahora - _ultimo_tiempo) / 1000000.0, 0.001)
		_velocidad = lerpf(_velocidad, -(raton.y - _ultima_y) / dt, 0.4)
		_ultima_y = raton.y
		_ultimo_tiempo = ahora


func _process(delta: float) -> void:
	if not is_instance_valid(_inercia):
		return
	var antes := _inercia.scroll_vertical
	_inercia.scroll_vertical = roundi(antes + _velocidad * delta)
	_velocidad *= pow(FRENADO, delta)
	# Parada: ya va muy lento o ha chocado con el principio/final.
	if absf(_velocidad) < VELOCIDAD_MINIMA or _inercia.scroll_vertical == antes:
		_inercia = null
