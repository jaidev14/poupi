extends Minijuego

## Memoria: cartas boca abajo (parejas de la comida y las pociones de
## Pupi). Se dan la vuelta de dos en dos; si son iguales se quedan. Una
## moneda por pareja y, al acabar, puntos según los movimientos (menos,
## mejor). En cada nivel (dificultad) hay más parejas (6, 8, 10, 12) y,
## desde el 3, un límite de movimientos que va bajando.

const COLUMNAS := 4
const PAREJAS_POR_NIVEL: Array[int] = [6, 8, 10, 12]
## Desde este nivel hay límite de movimientos.
const NIVEL_LIMITE := 3
const DORSO := preload("res://scenes/PupiPouson/Images/Iconos/back card.png")
## Ancho entre alto de las cartas (el del dorso).
const PROPORCION := 226.0 / 322.0

var _parejas := 6
var _limite := 0

var _rejilla: GridContainer
var _cartas: Array = []
var _abiertas: Array[int] = []
var _bloqueado := false
var _movimientos := 0
var _hechas := 0


func _color_fondo() -> Color:
	return Color("ffe3f1")


func _imagen_fondo() -> Texture2D:
	return preload("res://scenes/PupiPouson/Images/Iconos/fondo gris minijuegos.png")


func _preparar() -> void:
	if _rejilla:
		_rejilla.queue_free()
	_cartas.clear()
	_abiertas.clear()
	_bloqueado = false
	_movimientos = 0
	_hechas = 0
	_parejas = PAREJAS_POR_NIVEL[mini(dificultad, PAREJAS_POR_NIVEL.size()) - 1]
	_limite = 0
	if dificultad >= NIVEL_LIMITE:
		_limite = maxi(_parejas * 3 - (dificultad - NIVEL_LIMITE) * 2, _parejas + 4)
	_pintar_movimientos()
	var dibujos: Array[Texture2D] = []
	for c in PupiCatalogo.ORDEN_COMIDA:
		dibujos.append(PupiCatalogo.COMIDA[c].tex)
	for c in PupiCatalogo.ORDEN_POCIONES:
		dibujos.append(PupiCatalogo.POCIONES[c].tex)
	dibujos.shuffle()
	var ids: Array[Texture2D] = []
	for k in _parejas:
		ids.append(dibujos[k])
		ids.append(dibujos[k])
	ids.shuffle()
	var w := area.size.x if area.size.x > 0.0 else 360.0
	var h := area.size.y if area.size.y > 0.0 else 580.0
	var filas := ceili(ids.size() / float(COLUMNAS))
	var alto := floorf(minf((w - 40.0) / COLUMNAS / PROPORCION, (h - 40.0) / filas)) - 8.0
	var tam := Vector2(floorf(alto * PROPORCION), alto)
	var lado := tam.x
	_rejilla = GridContainer.new()
	_rejilla.columns = COLUMNAS
	_rejilla.add_theme_constant_override("h_separation", 8)
	_rejilla.add_theme_constant_override("v_separation", 8)
	area.add_child(_rejilla)
	for i in ids.size():
		var carta := Button.new()
		carta.focus_mode = Control.FOCUS_NONE
		carta.custom_minimum_size = tam
		PupiUI.pintar_boton(carta, Color.WHITE, 3, 6)
		PupiUI.tramar(carta)
		var dibujo := PupiUI.imagen(ids[i], lado - 16.0)
		dibujo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dibujo.offset_left = 8.0
		dibujo.offset_top = 8.0
		dibujo.offset_right = -8.0
		dibujo.offset_bottom = -8.0
		dibujo.visible = false
		carta.add_child(dibujo)
		var dorso := TextureRect.new()
		dorso.texture = DORSO
		dorso.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		dorso.stretch_mode = TextureRect.STRETCH_SCALE
		dorso.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dorso.mouse_filter = Control.MOUSE_FILTER_IGNORE
		carta.add_child(dorso)
		carta.pressed.connect(_tocar.bind(i))
		_rejilla.add_child(carta)
		_cartas.append({"boton": carta, "id": ids[i], "dibujo": dibujo, "tapa": dorso, "hecha": false})
	_rejilla.reset_size()
	_rejilla.position = (Vector2(w, h) - _rejilla.size) / 2.0


func _empezar() -> void:
	pass


func _pintar_movimientos() -> void:
	if _limite > 0:
		texto_extra.text = tr("pupi_juego_movimientos_limite") % [_movimientos, _limite]
	else:
		texto_extra.text = tr("pupi_juego_movimientos") % _movimientos


func _tocar(i: int) -> void:
	if not jugando or _bloqueado:
		return
	var c: Dictionary = _cartas[i]
	if c.hecha or i in _abiertas:
		return
	_voltear(i, true)
	_abiertas.append(i)
	sonar_punto(1.2)
	if _abiertas.size() < 2:
		return
	_movimientos += 1
	_pintar_movimientos()
	var a: Dictionary = _cartas[_abiertas[0]]
	var b: Dictionary = _cartas[_abiertas[1]]
	if a.id == b.id:
		a.hecha = true
		b.hecha = true
		_hechas += 1
		for k in _abiertas:
			var boton: Button = _cartas[k].boton
			PupiUI.pintar_boton(boton, Color.WHITE, 5, 6, PupiUI.VERDE_OSCURO)
			boton.pivot_offset = boton.size / 2.0
			var t := create_tween()
			t.tween_property(boton, "scale", Vector2.ONE * 1.12, 0.1).set_delay(0.2)
			t.tween_property(boton, "scale", Vector2.ONE, 0.2)
		sumar_monedas(1, (_cartas[_abiertas[1]].boton as Control).get_global_rect().get_center() - area.get_global_rect().position)
		_abiertas.clear()
		if _hechas == _parejas:
			sumar_puntos(maxi(10, 120 + (_parejas - 8) * 10 - maxi(_movimientos - _parejas, 0) * 6))
			sumar_monedas(puntos / 10)
			get_tree().create_timer(0.6).timeout.connect(func() -> void: terminar(true))
		return
	if _limite > 0 and _movimientos >= _limite:
		_bloqueado = true
		get_tree().create_timer(0.8).timeout.connect(func() -> void:
			if is_instance_valid(self):
				terminar(false))
		return
	_bloqueado = true
	get_tree().create_timer(0.8).timeout.connect(func() -> void:
		if not is_instance_valid(self):
			return
		for k in _abiertas:
			_voltear(k, false)
		_abiertas.clear()
		_bloqueado = false)


func _voltear(i: int, abierta: bool) -> void:
	var c: Dictionary = _cartas[i]
	var boton: Button = c.boton
	boton.pivot_offset = boton.size / 2.0
	var t := create_tween()
	t.tween_property(boton, "scale:x", 0.0, 0.09)
	t.tween_callback(func() -> void:
		(c.dibujo as Control).visible = abierta
		(c.tapa as Control).visible = not abierta
		PupiUI.pintar_boton(boton, Color.WHITE, 3, 6))
	t.tween_property(boton, "scale:x", 1.0, 0.09)
