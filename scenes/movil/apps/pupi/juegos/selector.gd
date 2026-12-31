class_name SelectorJuegos
extends Control

## Elegir minijuego (encima de todo): una carta por juego con su dibujo,
## nombre y récord.

signal elegido(id: String)
signal cerrar



class IconoJuego extends Control:
	## El dibujo de cada juego, hecho con las cosas del juego (lo liso,
	## tramado como el resto).
	const GRIS := preload("res://scenes/PupiPouson/Images/Iconos/fondo gris minijuegos.png")
	const DORSO := preload("res://scenes/PupiPouson/Images/Iconos/back card.png")
	var id := ""

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		PupiUI.tramar(self)

	func _draw() -> void:
		var s := size
		var cara: Texture2D = PupiCatalogo.PIELES[PupiCatalogo.piel()][2]
		match id:
			"atrapa":
				draw_texture_rect_region(preload("res://scenes/PupiPouson/Images/Iconos/sky.png"), Rect2(0, 0, s.x, s.y * 0.78),
					Rect2(0, 0, 494.0 * s.x / s.y, 385))
				draw_texture_rect_region(preload("res://scenes/PupiPouson/Images/Iconos/fondo mantel.png"),
					Rect2(0, s.y * 0.78, s.x, s.y * 0.22), Rect2(0, 0, 150, 150.0 * 0.22 * s.y / s.x))
				draw_texture_rect(cara, Rect2(s.x * 0.28, s.y * 0.38, s.x * 0.44, s.y * 0.48), false)
				draw_texture_rect(PupiCatalogo.COMIDA.donut.tex, Rect2(s.x * 0.08, s.y * 0.04, s.x * 0.3, s.x * 0.3), false)
				draw_texture_rect(preload("res://scenes/PupiPouson/Images/Iconos/bomb.png"),
					Rect2(s.x * 0.62, s.y * 0.1, s.x * 0.28, s.x * 0.28), false)
			"salta":
				draw_texture_rect_region(preload("res://scenes/PupiPouson/Images/Iconos/sky.png"), Rect2(Vector2.ZERO, s),
					Rect2(0, 0, 494.0 * s.x / s.y, 494))
				var nube := preload("res://scenes/PupiPouson/Images/Iconos/nube normal.png")
				for n: Array in [[0.05, 0.74, 0.6], [0.42, 0.46, 0.55], [0.02, 0.18, 0.5]]:
					draw_texture_rect_region(nube, Rect2(n[0] * s.x, n[1] * s.y, n[2] * s.x, n[2] * s.x * 0.41),
						Rect2(5, 140, 430, 175))
				draw_texture_rect(cara, Rect2(s.x * 0.52, s.y * 0.06, s.x * 0.36, s.y * 0.38), false)
			"memoria":
				draw_texture_rect(GRIS, Rect2(Vector2.ZERO, s), false)
				# Cuatro naipes: dos boca abajo y la pareja de champán.
				var carta := Vector2(s.x * 0.32, s.x * 0.32 / (226.0 / 322.0))
				var huecos := [Vector2(0.13, 0.04), Vector2(0.55, 0.04), Vector2(0.13, 0.52), Vector2(0.55, 0.52)]
				for i in 4:
					var r := Rect2(huecos[i] * s, carta)
					if i % 3 == 0:
						draw_texture_rect(DORSO, r, false)
					else:
						draw_rect(r, PupiUI.ROSA_CLARO)
						draw_texture_rect(PupiCatalogo.POCIONES.alegria.tex, r.grow(-3), false)
						draw_rect(r, Color.BLACK, false, 2.0)
			"conecta":
				var colores := [Color("35d43a"), Color("ffd60a"), Color("ff4fa3")]
				var caminos := [[Vector2(0, 0), Vector2(2, 0), Vector2(2, 1)], [Vector2(0, 1), Vector2(1, 1), Vector2(1, 2), Vector2(2, 2)], [Vector2(0, 2), Vector2(0, 2)]]
				var celda := s.x / 3.0
				draw_texture_rect(GRIS, Rect2(Vector2.ZERO, s), false)
				for i in 3:
					var puntos := PackedVector2Array()
					for p: Vector2 in caminos[i]:
						puntos.append((p + Vector2(0.5, 0.5)) * celda)
					if puntos.size() > 1 and puntos[0] != puntos[-1]:
						draw_polyline(puntos, colores[i], celda * 0.35, true)
					for p in [puntos[0], puntos[-1]]:
						draw_circle(p, celda * 0.4, Color.BLACK)
						draw_circle(p, celda * 0.36, colores[i])
						draw_texture_rect(cara, Rect2(p - Vector2.ONE * celda * 0.3, Vector2.ONE * celda * 0.6), false)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var velo := ColorRect.new()
	velo.color = Color(0, 0, 0, 0.55)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(velo)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", PupiUI.caja(Color("eafff0"), Color.BLACK, 4, 18, 12))
	PupiUI.tramar(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 8.0
	panel.offset_right = -8.0
	panel.offset_top = 8.0
	panel.offset_bottom = -8.0
	add_child(panel)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 14)
	panel.add_child(columna)
	var cabecera := HBoxContainer.new()
	var titulo := PupiUI.etiqueta(28)
	titulo.text = tr("pupi_juegos_titulo")
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cabecera.add_child(titulo)
	var cerrar_boton := PupiUI.boton("X", 20, Color("ff6b6b"))
	cerrar_boton.custom_minimum_size = Vector2(42, 40)
	cerrar_boton.pressed.connect(func() -> void:
		cerrar.emit())
	cabecera.add_child(cerrar_boton)
	columna.add_child(cabecera)
	var rejilla := GridContainer.new()
	rejilla.columns = 2
	rejilla.add_theme_constant_override("h_separation", 12)
	rejilla.add_theme_constant_override("v_separation", 12)
	rejilla.size_flags_horizontal = Control.SIZE_SHRINK_CENTER | Control.SIZE_EXPAND
	columna.add_child(rejilla)
	for id in PupiCatalogo.JUEGOS:
		rejilla.add_child(_carta(id))


func _carta(id: String) -> Button:
	var carta := PupiUI.boton("", 16, Color.WHITE)
	PupiUI.pintar_boton(carta, Color.WHITE, 4, 14)
	carta.custom_minimum_size = Vector2(146, 168)
	var icono := IconoJuego.new()
	icono.id = id
	icono.position = Vector2(23, 10)
	icono.size = Vector2(100, 100)
	carta.add_child(icono)
	var nombre := PupiUI.etiqueta(20)
	nombre.text = tr(PupiCatalogo.JUEGO[id].nombre)
	nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nombre.position = Vector2(4, 112)
	nombre.size = Vector2(138, 26)
	carta.add_child(nombre)
	var record := PupiUI.etiqueta(14, Color("666666"))
	record.text = "%s · %s" % [tr("pupi_juego_nivel") % PupiStats.dificultad(id), tr("pupi_juego_record") % PupiStats.record(id)]
	record.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	record.position = Vector2(4, 138)
	record.size = Vector2(138, 20)
	carta.add_child(record)
	carta.pressed.connect(func() -> void:
		elegido.emit(id))
	return carta
