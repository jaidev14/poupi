extends Minijuego

## Atrapa: cae comida y Pupi (abajo, siguiendo al dedo) la atrapa con la
## boca. Cada 4 cosas, una moneda. Arriba, un corazón por cada fallo que
## queda (_fallos_max): cada cosa buena que cae al suelo y cada bomba que se
## come quita uno; sin corazones, se acaba. Cada vez más
## rápido; y en cada nivel (dificultad) empieza más rápido, con más bombas
## y menos fallos permitidos.

const BOMBA := preload("res://scenes/PupiPouson/Images/Iconos/bomb.png")
const MANTEL := preload("res://scenes/PupiPouson/Images/Iconos/fondo mantel.png")
const FALLOS_MAXIMOS := 6
const FALLOS_MINIMOS := 3
const LADO_COSA := 52.0
const ALTO_MANTEL := 56.0
const ANCHO_PUPI := 110.0

var _pupi: MiniPupi
var _cosas: Array = []
var _fallos := 0
var _fallos_max := FALLOS_MAXIMOS
var _hasta_siguiente := 0.0
var _x := 0.0
var _corazones: HBoxContainer
var _mantel: Control
var _aplaste := Vector2.ONE
var _tween_aplaste: Tween


func _color_fondo() -> Color:
	return Color("c8f0ff")


func _imagen_fondo() -> Texture2D:
	return preload("res://scenes/PupiPouson/Images/Iconos/sky.png")


func _preparar() -> void:
	for c: Dictionary in _cosas:
		(c.nodo as Node).queue_free()
	_cosas.clear()
	_fallos = 0
	_fallos_max = maxi(FALLOS_MINIMOS, FALLOS_MAXIMOS - floori((dificultad - 1) / 2.0))
	_hasta_siguiente = 0.6
	if not _mantel:
		_mantel = Control.new()
		_mantel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mantel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		_mantel.offset_top = -ALTO_MANTEL
		_mantel.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		_mantel.draw.connect(func() -> void:
			_mantel.draw_texture_rect(MANTEL, Rect2(Vector2.ZERO, _mantel.size), true)
			_mantel.draw_line(Vector2.ZERO, Vector2(_mantel.size.x, 0), Color.BLACK, 3.0))
		area.add_child(_mantel)
		_pupi = MiniPupi.new(ANCHO_PUPI)
		area.add_child(_pupi)
		_corazones = HBoxContainer.new()
		_corazones.position = Vector2(size.x - 104.0, 6.0)
		area.add_child(_corazones)
	_x = area.size.x / 2.0 if area.size.x > 0.0 else 180.0
	dedo.x = _x
	_pintar_vidas()
	_actualizar_extra()
	_colocar_pupi()


func _empezar() -> void:
	pass


func _meta() -> int:
	return 15 + 5 * (dificultad - 1)


## Lo que se ha endurecido por nivel: 0 en el 1.
func _extra() -> float:
	return float(dificultad - 1)


## Un corazón por fallo permitido; los gastados, grises.
func _pintar_vidas() -> void:
	for h in _corazones.get_children():
		h.queue_free()
	for k in _fallos_max:
		var c := PupiUI.Corazon.new()
		c.custom_minimum_size = Vector2(24, 24)
		if k >= _fallos_max - _fallos:
			c.color = Color(0.6, 0.6, 0.6, 0.5)
		_corazones.add_child(c)
	var ancho := area.size.x if area.size.x > 0.0 else size.x
	_corazones.position = Vector2(ancho - _fallos_max * 28.0 - 4.0, 6.0)


func _actualizar_extra() -> void:
	texto_extra.text = tr("pupi_juego_fallos") % [_fallos, _fallos_max]


func _colocar_pupi() -> void:
	_pupi.position = Vector2(_x - _pupi.size.x / 2.0, area.size.y - ALTO_MANTEL + 14.0 - _pupi.size.y)
	_pupi.scale = _aplaste


## La boca, más o menos (para atrapar).
func _boca() -> Rect2:
	var arriba := _pupi.position.y + _pupi.size.y * 0.25
	return Rect2(_x - ANCHO_PUPI * 0.42, arriba, ANCHO_PUPI * 0.84, _pupi.size.y * 0.45)


func _soltar_cosa() -> void:
	var bombas := minf(0.15 + _extra() * 0.025, 0.3)
	var mala := randf() < clampf(bombas + puntos * 0.004, bombas, bombas + 0.17)
	var tex: Texture2D
	if mala:
		tex = BOMBA
	else:
		var id: String = PupiCatalogo.ORDEN_COMIDA[randi() % PupiCatalogo.ORDEN_COMIDA.size()]
		tex = PupiCatalogo.COMIDA[id].tex
	var nodo := PupiUI.imagen(tex, LADO_COSA)
	nodo.size = Vector2.ONE * LADO_COSA
	nodo.pivot_offset = nodo.size / 2.0
	nodo.position = Vector2(randf_range(10.0, area.size.x - LADO_COSA - 10.0), -LADO_COSA)
	area.add_child(nodo)
	area.move_child(nodo, 0)
	_cosas.append({"nodo": nodo, "mala": mala, "vel": randf_range(150.0, 200.0) + _extra() * 22.0 + puntos * 4.5,
		"giro": randf_range(-2.0, 2.0)})


func _process(delta: float) -> void:
	if not _pupi:
		return
	if jugando:
		_x = lerpf(_x, clampf(dedo.x, ANCHO_PUPI * 0.4, area.size.x - ANCHO_PUPI * 0.4), 1.0 - exp(-14.0 * delta))
	_colocar_pupi()
	if not jugando:
		return
	_hasta_siguiente -= delta
	if _hasta_siguiente <= 0.0:
		_hasta_siguiente = maxf(maxf(0.32 - _extra() * 0.015, 0.22), 0.95 - _extra() * 0.05 - puntos * 0.012)
		_soltar_cosa()
	var boca := _boca()
	for i in range(_cosas.size() - 1, -1, -1):
		var c: Dictionary = _cosas[i]
		var nodo: TextureRect = c.nodo
		nodo.position.y += float(c.vel) * delta
		nodo.rotation += float(c.giro) * delta
		var centro := nodo.position + nodo.size / 2.0
		if boca.has_point(centro):
			_cosas.remove_at(i)
			nodo.queue_free()
			if c.mala:
				_explotar(centro)
			else:
				_atrapada(centro)
			if not jugando:
				return
		elif centro.y > area.size.y - ALTO_MANTEL * 0.5:
			_cosas.remove_at(i)
			_caida(nodo, c.mala)
			if not jugando:
				return


func _atrapada(donde: Vector2) -> void:
	sumar_puntos(1)
	sonar_punto(randf_range(0.9, 1.2))
	_pupi.cara = 2
	_aplastar(Vector2(1.15, 0.85))
	get_tree().create_timer(0.2).timeout.connect(func() -> void:
		if is_instance_valid(_pupi):
			_pupi.cara = 0)
	if puntos % 4 == 0:
		sumar_monedas(1, donde)


func _explotar(donde: Vector2) -> void:
	_fallar()
	_aplastar(Vector2(0.75, 1.25))
	sonar_punto(0.5)
	var flash := ColorRect.new()
	flash.color = Color(1, 0.3, 0.1, 0.5)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(flash)
	var t := create_tween()
	t.tween_property(flash, "modulate:a", 0.0, 0.35)
	t.tween_callback(flash.queue_free)
	for k in 8:
		var chispa := ColorRect.new()
		chispa.color = Color("ffd60a") if k % 2 == 0 else Color("ff5722")
		chispa.size = Vector2(7, 7)
		chispa.position = donde
		area.add_child(chispa)
		var t2 := create_tween().set_parallel()
		t2.tween_property(chispa, "position", donde + Vector2.from_angle(TAU * k / 8.0) * 60.0, 0.4)
		t2.tween_property(chispa, "modulate:a", 0.0, 0.4)
		t2.chain().tween_callback(chispa.queue_free)


func _caida(nodo: TextureRect, mala: bool) -> void:
	var t := create_tween().set_parallel()
	t.tween_property(nodo, "modulate:a", 0.0, 0.3)
	t.tween_property(nodo, "scale", Vector2(1.4, 0.5), 0.3)
	t.chain().tween_callback(nodo.queue_free)
	if mala:
		return
	_fallar()


## Quita un corazón (una cosa buena al suelo o una bomba); sin corazones,
## se acaba.
func _fallar() -> void:
	if not jugando:
		return
	_fallos += 1
	_actualizar_extra()
	_pintar_vidas()
	if _fallos >= _fallos_max:
		terminar(false)


func _aplastar(forma: Vector2) -> void:
	if _tween_aplaste:
		_tween_aplaste.kill()
	_aplaste = forma
	_tween_aplaste = create_tween()
	_tween_aplaste.tween_property(self, "_aplaste", Vector2.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
