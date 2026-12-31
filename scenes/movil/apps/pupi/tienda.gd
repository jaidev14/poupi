class_name Tienda
extends Control

## La tienda (encima de todo): comida, pociones, pelucas, trajes y fondos.
## Lo que pide más nivel del que tiene sale bloqueado. La comida y las
## pociones se acumulan; la ropa se compra una vez y se pone; los fondos se
## compran una vez y se ponen en la habitación en la que se está.

signal cerrar

const PESTANAS: Array[String] = ["comida", "pociones", "pelucas", "trajes", "fondos"]
const FONDO_SHADER := preload("res://scenes/movil/apps/pupi/fondo.gdshader")
const MOSAICO := preload("res://scenes/PupiPouson/Images/UI/ascii_mosaic.png")
const ANCHO_CARTA := 100.0
const ALTO_CARTA := 126.0

## La app (app_pupi.gd), para avisarle de lo comprado.
var app: Control
var cuarto := "cocina"
var pestana := "comida"

var _pestanas: HBoxContainer
var _rejilla: GridContainer
var _deslizar: ScrollContainer
var _texto_monedas: Label
var _aviso: Label
var _tween_aviso: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var velo := ColorRect.new()
	velo.color = Color(0, 0, 0, 0.55)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(velo)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", PupiUI.caja(Color.WHITE, Color.BLACK, 4, 18, 10))
	PupiUI.tramar(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 8.0
	panel.offset_right = -8.0
	panel.offset_top = 8.0
	panel.offset_bottom = -8.0
	add_child(panel)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 8)
	panel.add_child(columna)

	var cabecera := HBoxContainer.new()
	cabecera.add_theme_constant_override("separation", 8)
	var titulo := PupiUI.etiqueta(26)
	titulo.text = tr("pupi_tienda_titulo")
	cabecera.add_child(titulo)
	var hueco := Control.new()
	hueco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cabecera.add_child(hueco)
	var monedas := PanelContainer.new()
	monedas.add_theme_stylebox_override("panel", PupiUI.caja(PupiUI.ROSA_CLARO, Color.BLACK, 3, 18, 4))
	PupiUI.tramar(monedas)
	var fila_monedas := HBoxContainer.new()
	fila_monedas.add_child(PupiUI.imagen(PupiUI.MONEDA, 24))
	_texto_monedas = PupiUI.etiqueta(18)
	fila_monedas.add_child(_texto_monedas)
	monedas.add_child(fila_monedas)
	cabecera.add_child(monedas)
	var cerrar_boton := PupiUI.boton("X", 20, Color("ff6b6b"))
	cerrar_boton.custom_minimum_size = Vector2(42, 40)
	cerrar_boton.pressed.connect(func() -> void:
		cerrar.emit())
	cabecera.add_child(cerrar_boton)
	columna.add_child(cabecera)
	if GameStats.debug_mode:
		columna.add_child(_fila_dev())

	_pestanas = HBoxContainer.new()
	_pestanas.add_theme_constant_override("separation", 3)
	_pestanas.alignment = BoxContainer.ALIGNMENT_CENTER
	columna.add_child(_pestanas)

	_aviso = PupiUI.etiqueta(16, Color("c2185b"))
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.custom_minimum_size.y = 20.0
	columna.add_child(_aviso)

	_deslizar = ScrollContainer.new()
	_deslizar.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_deslizar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columna.add_child(_deslizar)
	_rejilla = GridContainer.new()
	_rejilla.columns = 3
	_rejilla.add_theme_constant_override("h_separation", 6)
	_rejilla.add_theme_constant_override("v_separation", 8)
	_rejilla.size_flags_horizontal = Control.SIZE_SHRINK_CENTER | Control.SIZE_EXPAND
	_deslizar.add_child(_rejilla)

	PupiStats.monedas_cambiadas.connect(_refrescar_monedas)
	_refrescar_monedas()
	if pestana not in PESTANAS:
		pestana = "comida"
	_llenar()


func _refrescar_monedas() -> void:
	_texto_monedas.text = str(PupiStats.monedas())


func _llenar() -> void:
	for hijo in _pestanas.get_children():
		hijo.queue_free()
	for p in PESTANAS:
		var activa := p == pestana
		var boton := PupiUI.boton(tr("pupi_tienda_" + p), 13, PupiUI.VERDE if activa else PupiUI.GRIS)
		PupiUI.pintar_boton(boton, PupiUI.VERDE if activa else PupiUI.GRIS, 3, 10)
		boton.custom_minimum_size = Vector2(0, 32)
		boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		boton.pressed.connect(func() -> void:
			pestana = p
			_llenar())
		_pestanas.add_child(boton)
	for hijo in _rejilla.get_children():
		_rejilla.remove_child(hijo)
		hijo.queue_free()
	_deslizar.scroll_vertical = 0
	match pestana:
		"comida":
			for id in PupiCatalogo.ORDEN_COMIDA:
				_rejilla.add_child(_carta_consumible("comida", id, PupiCatalogo.COMIDA[id]))
		"pociones":
			for id in PupiCatalogo.ORDEN_POCIONES:
				_rejilla.add_child(_carta_consumible("pociones", id, PupiCatalogo.POCIONES[id]))
		"pelucas":
			for id in PupiCatalogo.ORDEN_PELUCAS:
				_rejilla.add_child(_carta_ropa("peluca", id))
		"trajes":
			for id in PupiCatalogo.ORDEN_TRAJES:
				_rejilla.add_child(_carta_ropa("traje", id))
		"fondos":
			_avisar(tr("pupi_tienda_fondo_para") % tr(PupiCatalogo.CUARTO[cuarto].nombre), Color.BLACK, 0.0)
			for id in PupiCatalogo.ORDEN_FONDOS:
				_rejilla.add_child(_carta_fondo(id))


# --- Cartas ---------------------------------------------------------------

## Carta: dibujo arriba, nombre y, abajo, el precio o cómo está. Se toca
## (sin arrastrar, para que se pueda deslizar la lista).
func _carta(dibujo: Control, nombre: String, abajo: Control, nivel: int, al_tocar: Callable) -> Panel:
	var carta := Panel.new()
	carta.custom_minimum_size = Vector2(ANCHO_CARTA, ALTO_CARTA)
	carta.add_theme_stylebox_override("panel", PupiUI.caja(PupiUI.ROSA_CLARO, Color.BLACK, 3, 12, 0))
	PupiUI.tramar(carta)
	carta.mouse_filter = Control.MOUSE_FILTER_PASS
	carta.pivot_offset = carta.custom_minimum_size / 2.0
	dibujo.position = Vector2((ANCHO_CARTA - 68.0) / 2.0, 6.0)
	dibujo.size = Vector2(68, 68)
	carta.add_child(dibujo)
	var texto := PupiUI.etiqueta(14)
	texto.text = nombre
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto.clip_text = true
	texto.position = Vector2(4, 74)
	texto.size = Vector2(ANCHO_CARTA - 8.0, 20)
	carta.add_child(texto)
	abajo.position = Vector2(4, 96)
	abajo.size = Vector2(ANCHO_CARTA - 8.0, 24)
	carta.add_child(abajo)
	var bloqueada := nivel > PupiStats.nivel()
	if bloqueada:
		dibujo.modulate = Color(0.3, 0.3, 0.3, 0.6)
		abajo.visible = false
		var candado := PanelContainer.new()
		candado.add_theme_stylebox_override("panel", PupiUI.caja(Color("3b0f3f"), Color.BLACK, 2, 8, 3))
		PupiUI.tramar(candado)
		candado.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var t := PupiUI.etiqueta(14, Color.WHITE)
		t.text = tr("pupi_tienda_nivel") % nivel
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		candado.add_child(t)
		candado.position = Vector2(10, 96)
		candado.size = Vector2(ANCHO_CARTA - 20.0, 24)
		carta.add_child(candado)
	var inicio := [Vector2.ZERO]
	carta.gui_input.connect(func(event: InputEvent) -> void:
		if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
			return
		if event.pressed:
			inicio[0] = event.global_position
		elif event.global_position.distance_to(inicio[0]) < 12.0:
			if bloqueada:
				_avisar(tr("pupi_tienda_nivel") % nivel, Color("c2185b"))
				_sacudir(carta)
				return
			al_tocar.call(carta))
	return carta


func _estado(texto: String, color: Color = PupiUI.VERDE_OSCURO) -> Label:
	var e := PupiUI.etiqueta(15, color)
	e.text = texto
	e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return e


func _carta_consumible(inventario: String, id: String, datos: Dictionary) -> Panel:
	var abajo := HBoxContainer.new()
	abajo.alignment = BoxContainer.ALIGNMENT_CENTER
	abajo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	abajo.add_child(PupiUI.precio(datos.precio, 15))
	var cuantas := PupiUI.etiqueta(13, Color("555555"))
	cuantas.text = " (%d)" % PupiStats.cantidad(inventario, id)
	abajo.add_child(cuantas)
	return _carta(PupiUI.imagen(datos.tex, 68), tr(datos.nombre), abajo, datos.nivel, func(carta: Panel) -> void:
		if not PupiStats.gastar(datos.precio):
			_sin_monedas(carta)
			return
		PupiStats.sumar(inventario, id, 1)
		GameStats.pupi[app._clave_elegida(inventario)] = id
		cuantas.text = " (%d)" % PupiStats.cantidad(inventario, id)
		_comprado(carta, "+1")
		app.inventario_cambiado())


func _carta_ropa(tipo: String, id: String) -> Panel:
	var datos: Dictionary = PupiCatalogo.ropa(tipo)[id]
	var tiene := PupiStats.tiene_ropa(tipo, id)
	var puesta: bool = GameStats.pupi[tipo] == id
	var abajo: Control
	if puesta:
		abajo = _estado(tr("pupi_tienda_puesto"))
	elif tiene:
		abajo = _estado(tr("pupi_tienda_tuyo"), Color.BLACK)
	else:
		abajo = PupiUI.precio(datos.precio, 15)
	return _carta(_miniatura_ropa(datos.tex), tr("pupi_ropa_" + id), abajo, datos.nivel,
		func(carta: Panel) -> void:
			var comprada := false
			if not PupiStats.tiene_ropa(tipo, id):
				if not PupiStats.gastar(datos.precio):
					_sin_monedas(carta)
					return
				GameStats.pupi.ropa.append(tipo + "_" + id)
				_comprado(carta, "")
				comprada = true
			# Puesta (o quitada si ya la llevaba).
			GameStats.pupi[tipo] = "" if GameStats.pupi[tipo] == id else id
			app.inventario_cambiado()
			app.ropa_cambiada(comprada)
			_llenar())


func _carta_fondo(id: String) -> Panel:
	var datos: Dictionary = PupiCatalogo.FONDOS[id]
	var tiene := PupiStats.tiene_fondo(id)
	var puesto: bool = GameStats.pupi.fondos[cuarto] == id
	var abajo: Control
	if puesto:
		abajo = _estado(tr("pupi_tienda_puesto"))
	elif tiene:
		abajo = _estado(tr("pupi_tienda_tuyo"), Color.BLACK)
	else:
		abajo = PupiUI.precio(datos.precio, 15)
	return _carta(_muestra_fondo(datos), tr(datos.nombre), abajo, datos.nivel, func(carta: Panel) -> void:
		if not PupiStats.tiene_fondo(id):
			if not PupiStats.gastar(datos.precio):
				_sin_monedas(carta)
				return
			GameStats.pupi.fondos_comprados.append(id)
			_comprado(carta, "")
		GameStats.pupi.fondos[cuarto] = id
		app.fondo_cambiado()
		_llenar())


## La prenda sobre la silueta de Pupi (como en el armario).
func _miniatura_ropa(tex: Texture2D) -> Control:
	var marco := Control.new()
	marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marco.clip_contents = true
	var lienzo := Control.new()
	lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lienzo.size = PupiCatalogo.LIENZO
	var escala := 68.0 / 560.0
	lienzo.scale = Vector2.ONE * escala
	lienzo.position = Vector2((68.0 - PupiCatalogo.LIENZO.x * escala) / 2.0, -40.0 * escala)
	marco.add_child(lienzo)
	for capa: Array in [[PupiCatalogo.PIELES[PupiCatalogo.piel()][0], PupiCatalogo.BAJADA_CARA, 0.4], [tex, 0.0, 1.0]]:
		var r := TextureRect.new()
		r.texture = capa[0]
		r.size = PupiCatalogo.LIENZO
		r.position.y = capa[1]
		r.modulate.a = capa[2]
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_SCALE
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lienzo.add_child(r)
	return marco


func _muestra_fondo(datos: Dictionary) -> Control:
	var muestra := ColorRect.new()
	muestra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = FONDO_SHADER
	m.set_shader_parameter("patron", datos.patron)
	m.set_shader_parameter("color_a", datos.a)
	m.set_shader_parameter("color_b", datos.b)
	m.set_shader_parameter("escala", datos.escala * 0.45)
	m.set_shader_parameter("tamano", Vector2(68, 68))
	m.set_shader_parameter("mosaico", MOSAICO)
	muestra.material = m
	return muestra


# --- Respuestas -----------------------------------------------------------

func _comprado(carta: Control, texto: String) -> void:
	var t := create_tween()
	t.tween_property(carta, "scale", Vector2.ONE * 1.1, 0.08)
	t.tween_property(carta, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if texto != "":
		var sube := PupiUI.etiqueta(24, PupiUI.VERDE, 6)
		sube.text = texto
		sube.position = carta.get_global_rect().get_center() - get_global_rect().position - Vector2(12, 40)
		add_child(sube)
		var t2 := create_tween().set_parallel()
		t2.tween_property(sube, "position:y", sube.position.y - 40.0, 0.6)
		t2.tween_property(sube, "modulate:a", 0.0, 0.6).set_delay(0.2)
		t2.chain().tween_callback(sube.queue_free)
	GameStats.save_data()


func _sin_monedas(carta: Control) -> void:
	_avisar(tr("pupi_tienda_sin_monedas"), Color("c2185b"))
	_sacudir(carta)


func _sacudir(carta: Control) -> void:
	var t := create_tween()
	for k in 3:
		t.tween_property(carta, "rotation", 0.08, 0.04)
		t.tween_property(carta, "rotation", -0.08, 0.04)
	t.tween_property(carta, "rotation", 0.0, 0.04)


func _avisar(texto: String, color: Color, segundos := 1.6) -> void:
	_aviso.text = texto
	_aviso.add_theme_color_override("font_color", color)
	_aviso.modulate.a = 1.0
	if _tween_aviso:
		_tween_aviso.kill()
	if segundos > 0.0:
		_tween_aviso = create_tween()
		_tween_aviso.tween_interval(segundos)
		_tween_aviso.tween_property(_aviso, "modulate:a", 0.0, 0.4)


## Opciones de desarrollo (solo con GameStats.debug_mode): +1000 monedas y
## +5 niveles.
func _fila_dev() -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 6)
	var opciones := [
		["DEV +1000", Color("ffd60a"), func() -> void:
			PupiStats.ganar(1000)
			GameStats.save_data()
			_llenar()],
		["DEV +5 niv", Color("7fd8ff"), func() -> void:
			PupiStats.subir_niveles(5)
			GameStats.save_data()
			app.inventario_cambiado()
			_llenar()],
	]
	for o: Array in opciones:
		var boton := PupiUI.boton(o[0], 13, o[1])
		boton.custom_minimum_size = Vector2(0, 32)
		boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		boton.pressed.connect(o[2])
		fila.add_child(boton)
	return fila
