extends Minijuego

## Salta nubes: Pupi rebota sola de nube en nube y sube. Se guía con el dedo
## (o inclinando el móvil); por los lados sale por el otro. Hay aviones que
## se mueven, nubes de rebote que la lanzan más alto, Kellys en su nube que
## se caen al pisarlas (dan un último salto y caen enteras para abajo) y
## monedas encima de algunas. Cuanto más sube, más separadas van las nubes (también
## de lado a lado: hay que recorrer más en cada salto) y más nubes
## especiales salen; desde ALTURA_SIN_NORMALES ya no hay nubes normales.
## Encima de una rosa el hueco es enorme (solo se llega con su impulso) y las
## siguientes van muy separadas. Puntos: lo alto que llega. Si se cae por
## abajo, se acaba.
## En cada nivel (dificultad): nubes más separadas y más estrechas, y las
## que se mueven salen antes, más a menudo y más rápido.

const GRAVEDAD := 1350.0
const SALTO := -760.0
const MUELLE := -1180.0
const ANCHO_PUPI := 66.0
const ANCHO_NUBE := Vector2(70.0, 96.0)
const ALTO_NUBE := 18.0
## Píxeles de subida por punto.
const POR_PUNTO := 12.0
## Lo más separadas que pueden ir dos nubes (un salto normal sube ~210).
const HUECO_MAXIMO := 175.0
## Tipos de nube.
const NORMAL := 0
const MOVIL := 1
const MUELLE_ROSA := 2
const ROMPIBLE := 3
## Los dibujos de cada tipo (Iconos/). "recorte": lo que ocupa en la imagen
## (sin el margen vacío); "suelo": a qué altura del recorte (0..1) se pisa;
## "ancho": cuánto más ancho que la nube se dibuja (los bordes son difusos).
const SPRITES := {
	NORMAL: {"tex": preload("res://scenes/PupiPouson/Images/Iconos/nube normal.png"),
		"recorte": Rect2(5, 140, 430, 175), "suelo": 0.26, "ancho": 1.3},
	MOVIL: {"tex": preload("res://scenes/PupiPouson/Images/Iconos/avion.png"),
		"recorte": Rect2(14, 118, 404, 172), "suelo": 0.57, "ancho": 1.35},
	MUELLE_ROSA: {"tex": preload("res://scenes/PupiPouson/Images/Iconos/nube rebotar.png"),
		"recorte": Rect2(45, 155, 350, 150), "suelo": 0.15, "ancho": 1.15},
	ROMPIBLE: {"tex": preload("res://scenes/PupiPouson/Images/Iconos/kelly roller en una nube.png"),
		"recorte": Rect2(14, 116, 412, 213), "suelo": 0.3, "ancho": 1.25},
}
const CIELO := preload("res://scenes/PupiPouson/Images/Iconos/sky.png")
## Lo que cae Kelly al pisarla (px/s²).
const GRAVEDAD_KELLY := 1500.0
## Desde esta altura (puntos) solo salen nubes especiales; con cada nivel,
## antes (hasta ALTURA_SIN_NORMALES_MINIMA).
const ALTURA_SIN_NORMALES := 150.0
const ALTURA_SIN_NORMALES_MINIMA := 60.0
## Hueco encima de una nube rosa (su impulso sube ~515).
const HUECO_ROSA := Vector2(260.0, 420.0)
## Cuántas nubes después de la rosa van muy separadas.
const SEPARADAS_TRAS_ROSA := 3

var _pupi: MiniPupi
var _lienzo: Control
var _pos := Vector2.ZERO
var _vel := Vector2.ZERO
var _camara := 0.0
var _inicio_y := 0.0
var _nubes: Array = []
## Nubes que faltan por poner muy separadas tras la última rosa.
var _tras_rosa := 0
var _aplaste := Vector2.ONE
var _tween_aplaste: Tween


func _color_fondo() -> Color:
	return Color("12a8e8")


func _preparar() -> void:
	if not _lienzo:
		_lienzo = Control.new()
		_lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lienzo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_lienzo.draw.connect(_dibujar)
		area.add_child(_lienzo)
		_pupi = MiniPupi.new(ANCHO_PUPI)
		area.add_child(_pupi)
	var w := area.size.x if area.size.x > 0.0 else 360.0
	var h := area.size.y if area.size.y > 0.0 else 580.0
	_nubes.clear()
	_tras_rosa = 0
	_camara = 0.0
	_pos = Vector2(w / 2.0, h - 70.0)
	_inicio_y = _pos.y
	_vel = Vector2.ZERO
	dedo.x = _pos.x
	_nubes.append({"pos": Vector2(w / 2.0, h - 70.0), "ancho": 110.0, "tipo": NORMAL, "vx": 0.0, "moneda": false,
		"rota": false, "caida": 0.0})
	_generar()
	_colocar_pupi()


func _empezar() -> void:
	_vel.y = SALTO


func _meta() -> int:
	return 50 + 20 * (dificultad - 1)


func _generar() -> void:
	var w := area.size.x if area.size.x > 0.0 else 360.0
	var arriba: float = _nubes[-1].pos.y
	while arriba > _camara - 120.0:
		var e := float(dificultad - 1)
		var anterior: Dictionary = _nubes[-1]
		# Más separadas cuanto más alto (y cuanto más nivel), sin pasar de lo
		# que alcanza un salto.
		var hueco_min := minf(62.0 + e * 4.0 + puntos * 0.15, 125.0)
		var hueco_max := clampf(85.0 + e * 8.0 + puntos * 0.6, hueco_min + 10.0, HUECO_MAXIMO)
		var hueco := randf_range(hueco_min, hueco_max)
		if anterior.tipo == MUELLE_ROSA:
			hueco = randf_range(HUECO_ROSA.x, HUECO_ROSA.y)
			_tras_rosa = SEPARADAS_TRAS_ROSA
		elif _tras_rosa > 0:
			hueco = randf_range(HUECO_MAXIMO * 0.85, HUECO_MAXIMO)
			_tras_rosa -= 1
		arriba -= hueco
		var estrechas := minf(e * 5.0, 25.0)
		var ancho := randf_range(ANCHO_NUBE.x - estrechas, ANCHO_NUBE.y - estrechas)
		var x := _x_nube(float(anterior.pos.x), ancho, w, e)
		_nubes.append({"pos": Vector2(x, arriba), "ancho": ancho,
			"tipo": NORMAL, "vx": randf_range(60.0, 120.0) * (1.0 + minf(e * 0.12, 0.8)) * (1.0 if randf() < 0.5 else -1.0),
			"moneda": false, "rota": false, "caida": 0.0})
		var n: Dictionary = _nubes[-1]
		n.tipo = _tipo_nube(e)
		# La rosa, ancha: es la única forma de pasar el hueco de encima.
		if n.tipo == MUELLE_ROSA:
			n.ancho = ANCHO_NUBE.y
			n.pos.x = clampf(n.pos.x, n.ancho / 2.0 + 4.0, w - n.ancho / 2.0 - 4.0)
		n.moneda = n.tipo != MUELLE_ROSA and randf() < 0.22
		n.fase = randf() * TAU


## Dónde va la nube de lado a lado: cada vez más lejos de la anterior (contando
## que Pupi sale por un lado y entra por el otro), para recorrer más en cada
## salto. Prueba unas cuantas y se queda con la primera que está lo bastante
## lejos (o con la más lejana).
func _x_nube(anterior: float, ancho: float, w: float, e: float) -> float:
	var minimo := ancho / 2.0 + 4.0
	var maximo := w - ancho / 2.0 - 4.0
	var lejos := minf(puntos * 0.7 + e * 15.0, w * 0.45)
	var mejor := randf_range(minimo, maximo)
	var mejor_distancia := -1.0
	for k in 10:
		var x := randf_range(minimo, maximo)
		var dx := absf(x - anterior)
		var distancia := minf(dx, w - dx)
		if distancia >= lejos:
			return x
		if distancia > mejor_distancia:
			mejor = x
			mejor_distancia = distancia
	return mejor


## Cada vez más nubes especiales (con la altura y con el nivel): las que se
## mueven y las que se rompen salen a partir de cierta altura, y desde
## ALTURA_SIN_NORMALES ya solo hay especiales.
func _tipo_nube(e: float) -> int:
	var sin_normales := puntos >= maxf(ALTURA_SIN_NORMALES - e * 20.0, ALTURA_SIN_NORMALES_MINIMA)
	if not sin_normales and randf() >= clampf(0.12 + e * 0.04 + puntos * 0.004, 0.12, 0.75):
		return NORMAL
	var posibles: Array[int] = [MUELLE_ROSA]
	if puntos > maxf(25.0 - e * 8.0, 0.0):
		posibles.append_array([MOVIL, MOVIL])
	if puntos > maxf(12.0 - e * 6.0, 0.0):
		posibles.append_array([ROMPIBLE, ROMPIBLE, ROMPIBLE])
	return posibles.pick_random()


func _process(delta: float) -> void:
	if not _pupi:
		return
	_lienzo.queue_redraw()
	if not jugando:
		_colocar_pupi()
		return
	var w := area.size.x
	var h := area.size.y
	# Izquierda/derecha: el dedo o, sin dedo, la inclinación del móvil.
	var inclinacion := Input.get_accelerometer()
	if not dedo_pulsado and absf(inclinacion.x) > 0.6:
		_pos.x += clampf(-inclinacion.x * 75.0, -420.0, 420.0) * delta
		dedo.x = _pos.x
	else:
		_pos.x = lerpf(_pos.x, dedo.x, 1.0 - exp(-10.0 * delta))
	if _pos.x < -ANCHO_PUPI * 0.5:
		_pos.x += w + ANCHO_PUPI
		dedo.x = _pos.x
	elif _pos.x > w + ANCHO_PUPI * 0.5:
		_pos.x -= w + ANCHO_PUPI
		dedo.x = _pos.x

	var antes := _pos.y
	_vel.y += GRAVEDAD * delta
	_pos.y += _vel.y * delta
	for n: Dictionary in _nubes:
		if n.rota:
			# Se cae deshaciéndose (no se quita: _generar() sigue desde la de
			# más arriba).
			n.caida = float(n.caida) + delta
			continue
		if float(n.get("rebote", 0.0)) > 0.0:
			n.rebote = maxf(float(n.rebote) - delta * 1.8, 0.0)
		if n.tipo == MOVIL:
			n.pos.x += float(n.vx) * delta
			if n.pos.x < n.ancho / 2.0 or n.pos.x > w - n.ancho / 2.0:
				n.vx = -float(n.vx)
		if _vel.y > 0.0 and antes <= n.pos.y and _pos.y >= n.pos.y \
				and absf(_pos.x - n.pos.x) < n.ancho / 2.0 + ANCHO_PUPI * 0.25:
			_pos.y = n.pos.y
			_vel.y = MUELLE if n.tipo == MUELLE_ROSA else SALTO
			_aplastar(Vector2(1.3, 0.7))
			sonar_punto(1.4 if n.tipo == MUELLE_ROSA else (0.7 if n.tipo == ROMPIBLE else 1.0))
			if n.tipo == ROMPIBLE:
				n.rota = true
			elif n.tipo == MUELLE_ROSA:
				n.rebote = 1.0
		if n.moneda and (_pos + Vector2(0, -25)).distance_to(n.pos + Vector2(0, -26)) < 36.0:
			n.moneda = false
			sumar_monedas(1, n.pos + Vector2(0, -26 - _camara))

	if _pos.y - _camara < h * 0.42:
		_camara = _pos.y - h * 0.42
	var altura := int((_inicio_y - _pos.y) / POR_PUNTO)
	if altura > puntos:
		sumar_puntos(altura - puntos)
	_nubes = _nubes.filter(func(n: Dictionary) -> bool: return n.pos.y - _camara < h + 40.0)
	if _nubes.is_empty():
		_nubes.append({"pos": Vector2(w / 2.0, _camara - 40.0), "ancho": 90.0, "tipo": NORMAL, "vx": 0.0, "moneda": false,
			"rota": false, "caida": 0.0})
	_generar()
	_pupi.cara = 2 if _vel.y < -300.0 else 0
	_colocar_pupi()
	if _pos.y - _camara > h + 80.0:
		terminar(false)


func _colocar_pupi() -> void:
	_pupi.scale = _aplaste
	_pupi.position = Vector2(_pos.x - _pupi.size.x / 2.0, _pos.y - _camara - _pupi.size.y)


func _dibujar() -> void:
	var w := _lienzo.size.x
	var h := _lienzo.size.y
	_cielo(w, h)
	for n: Dictionary in _nubes:
		var p: Vector2 = n.pos - Vector2(0, _camara)
		if n.rota:
			# Kelly cae entera para abajo, girando un poco.
			var t: float = n.caida
			var bajada := 0.5 * GRAVEDAD_KELLY * t * t
			if p.y + bajada < h + 120.0:
				_sprite(n, p + Vector2(0, bajada), t * 1.2)
			continue
		_sprite(n, p)
		if n.moneda:
			# Cada moneda con su fase (con la x, en los aviones, que se mueven,
			# temblaba).
			var bote := sin(Time.get_ticks_msec() / 200.0 + float(n.get("fase", 0.0))) * 3.0
			_lienzo.draw_texture_rect(PupiUI.MONEDA, Rect2(p + Vector2(-13, -42 + bote), Vector2(26, 26)), false)


## El cielo (sky.png) a lo ancho, repetido hacia arriba (uno sí y otro
## volteado, para que no se note el corte) y subiendo más despacio que las
## nubes, para que parezca que está lejos.
func _cielo(w: float, h: float) -> void:
	var escala := maxf(w / CIELO.get_width(), 1.0)
	var tam := Vector2(CIELO.get_width(), CIELO.get_height()) * escala
	var x := (w - tam.x) / 2.0
	var desplazado := -_camara * 0.3
	var primera := floori(-desplazado / tam.y) - 1
	for k in range(primera, primera + ceili(h / tam.y) + 3):
		var y := desplazado + k * tam.y
		if y > h or y + tam.y < 0.0:
			continue
		if k % 2 == 0:
			_lienzo.draw_texture_rect(CIELO, Rect2(x, y, tam.x, tam.y), false)
		else:
			_lienzo.draw_set_transform(Vector2(0, y + tam.y), 0.0, Vector2(1, -1))
			_lienzo.draw_texture_rect(CIELO, Rect2(x, 0, tam.x, tam.y), false)
			_lienzo.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Dibuja la nube (o el avión, o Kelly) con lo que se pisa a la altura de p.
## El avión mira hacia donde va.
func _sprite(n: Dictionary, p: Vector2, giro := 0.0) -> void:
	var datos: Dictionary = SPRITES[n.tipo]
	var recorte: Rect2 = datos.recorte
	var ancho: float = float(n.ancho) * float(datos.ancho)
	var tam := Vector2(ancho, ancho * recorte.size.y / recorte.size.x)
	var voltear: bool = n.tipo == MOVIL and float(n.vx) > 0.0
	# La nube de rebote, al pisarla, se aplasta y vuelve botando (desde donde
	# se pisa).
	var escala := Vector2(-1.0 if voltear else 1.0, 1.0)
	var rebote := float(n.get("rebote", 0.0))
	if rebote > 0.0:
		var onda := sin((1.0 - rebote) * TAU * 1.5) * rebote
		escala *= Vector2(1.0 + 0.2 * onda, 1.0 - 0.35 * onda)
	_lienzo.draw_set_transform(p, giro, escala)
	_lienzo.draw_texture_rect_region(datos.tex, Rect2(Vector2(-tam.x / 2.0, -tam.y * float(datos.suelo)), tam), recorte)
	_lienzo.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _aplastar(forma: Vector2) -> void:
	if _tween_aplaste:
		_tween_aplaste.kill()
	_aplaste = forma
	_tween_aplaste = create_tween()
	_tween_aplaste.tween_property(self, "_aplaste", Vector2.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
