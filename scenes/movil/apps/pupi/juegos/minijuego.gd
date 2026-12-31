class_name Minijuego
extends Control

## Base de los minijuegos (encima de todo): arriba los puntos, las monedas
## ganadas y la X; en medio la zona de juego ("area"); al empezar, un cartel
## con cómo se juega; al acabar, otro con los puntos, el récord y las
## monedas, y "Otra vez"/"Siguiente" o "Salir".
## Cada juego hereda de aquí y rellena _preparar() (montar la partida),
## _empezar() y su _process(); llama a sumar_puntos(), sumar_monedas() y
## terminar(). La app (app_pupi.gd) aplica lo ganado al acabar cada ronda.
## Dificultad: cada juego tiene su nivel ("dificultad", en PupiStats). Con
## _meta() puntos (o ganando, si no tiene meta) se supera y la siguiente
## ronda va un nivel más difícil. Los minijuegos son lo que da experiencia
## a Pupi: más cuanto más alto el nivel.

signal ronda(puntos: int, monedas: int, xp: float)
signal cerrar

const ALTO_HUD := 54.0
## Cada moneda que da un minijuego vale esto (para que con ~1 h de jugar
## se pueda tener todo).
const VALOR_MONEDA := 10
const SONIDO_PUNTO := preload("res://scenes/PupiPouson/Sounds/ahah.mp3")
const SONIDO_BIEN := preload("res://scenes/PupiPouson/Sounds/kebuenaeres.mp3")

var id := ""
## Nivel de dificultad de esta ronda (1, 2, 3...).
var dificultad := 1
var puntos := 0
var monedas := 0
var jugando := false
## Zona de juego (debajo de la barra de arriba).
var area: Control
## El dedo, en coordenadas de "area", y si está pulsando.
var dedo := Vector2.ZERO
var dedo_pulsado := false

var _texto_puntos: Label
var _texto_monedas: Label
## Segunda línea de la barra (fallos, movimientos...), para cada juego.
var texto_extra: Label
var _cartel: Control
var _punto: AudioStreamPlayer
var _bien: AudioStreamPlayer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	var fondo := ColorRect.new()
	fondo.color = _color_fondo()
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	PupiUI.tramar(fondo)
	add_child(fondo)
	var imagen_fondo := _imagen_fondo()
	if imagen_fondo:
		var dibujo := TextureRect.new()
		dibujo.texture = imagen_fondo
		dibujo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		if _repetir_fondo():
			dibujo.stretch_mode = TextureRect.STRETCH_TILE
			dibujo.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		else:
			dibujo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		dibujo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dibujo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(dibujo)

	area = Control.new()
	area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	area.offset_top = ALTO_HUD
	area.clip_contents = true
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(area)

	var barra := Panel.new()
	var caja := PupiUI.caja(Color(1, 1, 1, 0.85), Color.BLACK, 0, 0, 0)
	caja.border_width_bottom = 3
	barra.add_theme_stylebox_override("panel", caja)
	PupiUI.tramar(barra)
	barra.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	barra.offset_bottom = ALTO_HUD
	add_child(barra)
	var fila := HBoxContainer.new()
	fila.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fila.offset_left = 10.0
	fila.offset_right = -8.0
	fila.offset_top = 4.0
	fila.offset_bottom = -6.0
	fila.add_theme_constant_override("separation", 8)
	barra.add_child(fila)
	var textos := VBoxContainer.new()
	textos.add_theme_constant_override("separation", -4)
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_texto_puntos = PupiUI.etiqueta(20)
	textos.add_child(_texto_puntos)
	texto_extra = PupiUI.etiqueta(14, Color("c2185b"))
	textos.add_child(texto_extra)
	fila.add_child(textos)
	var monedas_fila := HBoxContainer.new()
	monedas_fila.add_child(PupiUI.imagen(PupiUI.MONEDA, 26))
	_texto_monedas = PupiUI.etiqueta(20)
	monedas_fila.add_child(_texto_monedas)
	fila.add_child(monedas_fila)
	var salir := PupiUI.boton("X", 20, Color("ff6b6b"))
	salir.custom_minimum_size = Vector2(42, 0)
	salir.pressed.connect(func() -> void:
		_salir())
	fila.add_child(salir)

	_punto = PupiUI.sonido(self, SONIDO_PUNTO)
	_bien = PupiUI.sonido(self, SONIDO_BIEN)
	dificultad = PupiStats.dificultad(id)
	_reiniciar_marcador()
	_preparar()
	_cartel_inicio()


func _input(event: InputEvent) -> void:
	if not area:
		return
	if event is InputEventMouseMotion:
		dedo = area.get_global_transform_with_canvas().affine_inverse() * event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		dedo = area.get_global_transform_with_canvas().affine_inverse() * event.position
		dedo_pulsado = event.pressed


## Botón atrás: si está jugando, acaba la ronda (cobrando); si no, sale.
func atras() -> bool:
	_salir()
	return true


func _salir() -> void:
	if jugando:
		terminar(false)
		return
	cerrar.emit()


# --- Para los juegos -------------------------------------------------------

func _color_fondo() -> Color:
	return Color("bfefff")


## Imagen de fondo (encima del color, tapándolo todo). Ninguna: solo el color.
func _imagen_fondo() -> Texture2D:
	return null


## La imagen de fondo repetida (a su tamaño) en vez de estirada.
func _repetir_fondo() -> bool:
	return false


func _preparar() -> void:
	pass


func _empezar() -> void:
	pass


## Puntos para superar el nivel ("dificultad"); 0 = se supera ganando.
func _meta() -> int:
	return 0


func _superado(ganado: bool) -> bool:
	return puntos >= _meta() if _meta() > 0 else ganado


func sumar_puntos(n: int) -> void:
	var antes := puntos
	puntos += n
	_pintar_puntos()
	if _meta() > 0 and antes < _meta() and puntos >= _meta():
		_bien.play()
		_texto_puntos.pivot_offset = _texto_puntos.size / 2.0
		var t := create_tween()
		t.tween_property(_texto_puntos, "scale", Vector2.ONE * 1.3, 0.12)
		t.tween_property(_texto_puntos, "scale", Vector2.ONE, 0.25)


func _pintar_puntos() -> void:
	if _meta() > 0:
		_texto_puntos.text = tr("pupi_juego_puntos_meta") % [puntos, _meta()]
		_texto_puntos.add_theme_color_override("font_color", PupiUI.VERDE_OSCURO if puntos >= _meta() else Color.BLACK)
	else:
		_texto_puntos.text = tr("pupi_juego_puntos") % puntos


func sumar_monedas(n: int, donde := Vector2(-1, -1)) -> void:
	monedas += n * VALOR_MONEDA
	_texto_monedas.text = str(monedas)
	_punto.pitch_scale = PupiUI.tono_ahah()
	_punto.play()
	if donde.x >= 0.0:
		var moneda := PupiUI.imagen(PupiUI.MONEDA, 26)
		moneda.size = Vector2(26, 26)
		moneda.position = donde - Vector2(13, 13)
		area.add_child(moneda)
		var t := create_tween().set_parallel()
		t.tween_property(moneda, "position:y", moneda.position.y - 50.0, 0.5)
		t.tween_property(moneda, "modulate:a", 0.0, 0.5).set_delay(0.15)
		t.chain().tween_callback(moneda.queue_free)


func sonar_punto(_tono := 1.0) -> void:
	_punto.pitch_scale = PupiUI.tono_ahah()
	_punto.play()


func terminar(ganado: bool) -> void:
	if not jugando:
		return
	jugando = false
	var superado := _superado(ganado)
	# (Antes que el récord: Conecta cuenta su nivel con el récord.)
	if superado:
		PupiStats.subir_dificultad(id)
	var record := PupiStats.apuntar_record(id, puntos)
	ronda.emit(puntos, monedas, _xp(ganado, superado))
	if ganado and _meta() == 0:
		_bien.play()
	_cartel_fin(ganado or superado, record, superado)


## Experiencia de la ronda: según lo cerca de la meta que se queda, más
## cuanto más difícil, y un premio por superar el nivel.
func _xp(ganado: bool, superado: bool) -> float:
	var progreso := 1.0 if ganado else 0.3
	if _meta() > 0:
		progreso = clampf(float(puntos) / _meta(), 0.0, 1.5)
	var xp := (4.0 + 16.0 * progreso) * (1.0 + 0.2 * (dificultad - 1))
	if superado:
		xp += 10.0 + 4.0 * dificultad
	return xp


func _reiniciar_marcador() -> void:
	puntos = 0
	monedas = 0
	_pintar_puntos()
	_texto_monedas.text = "0"
	texto_extra.text = ""


# --- Carteles --------------------------------------------------------------

func _nuevo_cartel() -> VBoxContainer:
	if _cartel:
		_cartel.queue_free()
	var velo := ColorRect.new()
	velo.color = Color(0, 0, 0, 0.45)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(velo)
	_cartel = velo
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", PupiUI.caja(Color.WHITE, Color.BLACK, 4, 18, 16))
	PupiUI.tramar(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(minf(size.x - 40.0, 300.0), 0)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	velo.add_child(panel)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 10)
	columna.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(columna)
	panel.pivot_offset = panel.custom_minimum_size / 2.0
	panel.scale = Vector2.ONE * 0.8
	create_tween().tween_property(panel, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return columna


func _linea(columna: VBoxContainer, texto: String, tamano: int, color := Color.BLACK) -> Label:
	var e := PupiUI.etiqueta(tamano, color)
	e.text = texto
	e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	columna.add_child(e)
	return e


func _cartel_inicio() -> void:
	var columna := _nuevo_cartel()
	_linea(columna, tr(PupiCatalogo.JUEGO[id].nombre), 30)
	var pupi := MiniPupi.new(110)
	pupi.cara = 2
	pupi.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	columna.add_child(pupi)
	_linea(columna, tr("pupi_juego_ayuda_" + id), 17)
	_linea(columna, tr("pupi_juego_nivel") % dificultad, 20, Color("c2185b"))
	if _meta() > 0:
		_linea(columna, tr("pupi_juego_objetivo") % _meta(), 16)
	_linea(columna, tr("pupi_juego_record") % PupiStats.record(id), 15, Color("666666"))
	var empezar := PupiUI.boton(tr("pupi_juego_empezar"), 22)
	empezar.custom_minimum_size = Vector2(0, 50)
	empezar.pressed.connect(func() -> void:
		_quitar_cartel()
		jugando = true
		_empezar())
	columna.add_child(empezar)


func _cartel_fin(ganado: bool, record: bool, superado: bool) -> void:
	var columna := _nuevo_cartel()
	_linea(columna, tr("pupi_juego_bien" if ganado else "pupi_juego_fin"), 30)
	_linea(columna, tr("pupi_juego_puntos") % puntos, 22)
	if superado:
		_linea(columna, tr("pupi_juego_sube_nivel") % (dificultad + 1), 20, PupiUI.VERDE_OSCURO)
	if record:
		_linea(columna, tr("pupi_juego_nuevo_record"), 20, Color("c2185b"))
	else:
		_linea(columna, tr("pupi_juego_record") % PupiStats.record(id), 16, Color("666666"))
	var ganadas := PupiUI.precio(monedas, 24)
	columna.add_child(ganadas)
	var botones := HBoxContainer.new()
	botones.add_theme_constant_override("separation", 10)
	botones.alignment = BoxContainer.ALIGNMENT_CENTER
	var otra := PupiUI.boton(tr("pupi_juego_siguiente" if superado else "pupi_juego_otra"), 19)
	otra.custom_minimum_size = Vector2(120, 48)
	otra.pressed.connect(func() -> void:
		if GameStats.pupi.energia < 0.1:
			_salir()
			return
		_quitar_cartel()
		dificultad = PupiStats.dificultad(id)
		_reiniciar_marcador()
		_preparar()
		jugando = true
		_empezar())
	botones.add_child(otra)
	var salir := PupiUI.boton(tr("pupi_juego_salir"), 19, PupiUI.GRIS)
	salir.custom_minimum_size = Vector2(100, 48)
	salir.pressed.connect(func() -> void:
		cerrar.emit())
	botones.add_child(salir)
	columna.add_child(botones)


func _quitar_cartel() -> void:
	if _cartel:
		_cartel.queue_free()
		_cartel = null
