extends Minijuego

## Conecta: en una cuadrícula hay parejas de caras de Pupi de colores. Hay
## que unir cada pareja con un camino arrastrando el dedo, sin cruzarse, y
## llenar todo el tablero. Cada tablero resuelto pasa de nivel (la
## dificultad del minijuego) y los tableros crecen: 5x5, 6x6, 7x7, 8x8.
## Los puntos son el nivel. Cada tablero tiene un tiempo (más justo cuanto
## más nivel), en una barra encima de la cuadrícula: si se acaba, se pierde. El tiempo que sobra da monedas.
## Los tableros se inventan cada vez: un camino que pasa por todas las
## casillas, revuelto con "backbite", y cortado en trozos; los extremos de
## cada trozo son las parejas, así que siempre tiene solución.

const COLORES: Array[Color] = [Color("35d43a"), Color("ffd60a"), Color("ff4fa3"), Color("1e88e5"),
	Color("ff8c1a"), Color("b388ff"), Color("e53935"), Color("00bfa5")]
const LARGO_MINIMO := 3
## Segundos por casilla del tablero, en el nivel 1; luego baja hasta el
## mínimo.
const TIEMPO_POR_CASILLA := 1.8
const TIEMPO_POR_CASILLA_MINIMO := 1.1
## Por debajo de esto la barra del tiempo se pone roja y late.
const TIEMPO_AVISO := 10.0
## Barra del tiempo: alto y hueco hasta la cuadrícula.
const ALTO_BARRA_TIEMPO := 18.0
const HUECO_BARRA_TIEMPO := 12.0
## Las casillas: un cuarto de la textura de metal cada una (el que le toca
## por su sitio: cada 2x2 casillas, la textura entera), algo oscurecida para
## que se vean los caminos, y el hueco negro entre ellas (px por lado).
const METAL := preload("res://scenes/PupiPouson/Images/Iconos/fondo gris minijuegos.png")
const COLOR_METAL := Color(0.85, 0.85, 0.9)
const HUECO_CASILLA := 1.5

## Una solución (los trozos del camino entero), por si hace falta una pista.
var solucion: Array = []
var _nivel := 1
var _n := 5
var _extremos := {}
var _caminos: Array = []
var _activo := -1
var _pulsado_antes := false
var _tablero: Control
var _celda := 50.0
var _origen := Vector2.ZERO
var _tiempo := 0.0
var _tiempo_total := 1.0
## Mientras sale la ayuda ("llena todo el tablero"), no se pinta el tiempo.
var _ayuda_hasta := 0.0


func _color_fondo() -> Color:
	return Color("2b2238")


func _imagen_fondo() -> Texture2D:
	return preload("res://scenes/PupiPouson/Images/Iconos/fondo mantel.png")


func _repetir_fondo() -> bool:
	return true


func _preparar() -> void:
	_nivel = dificultad
	_n = 5 if _nivel <= 3 else (6 if _nivel <= 7 else (7 if _nivel <= 12 else 8))
	var por_casilla := maxf(TIEMPO_POR_CASILLA - (_nivel - 1) * 0.05, TIEMPO_POR_CASILLA_MINIMO)
	_tiempo = ceilf(_n * _n * por_casilla)
	_tiempo_total = _tiempo
	_ayuda_hasta = 0.0
	_pintar_nivel()
	if not _tablero:
		_tablero = Control.new()
		_tablero.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tablero.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_tablero.draw.connect(_dibujar)
		# Casillas, caminos, círculos y la barra del tiempo, tramados como el
		# resto (las caras no, que ya vienen tramadas).
		PupiUI.tramar(_tablero)
		area.add_child(_tablero)
	_inventar()
	_activo = -1
	_tablero.queue_redraw()


func _empezar() -> void:
	_pulsado_antes = true


# --- Tablero ---------------------------------------------------------------

func _inventar() -> void:
	var camino := _camino_entero(_n)
	var colores := mini(_n, COLORES.size())
	var largos: Array[int] = []
	for k in colores:
		largos.append(LARGO_MINIMO)
	for k in _n * _n - LARGO_MINIMO * colores:
		largos[randi() % colores] += 1
	_extremos.clear()
	_caminos.clear()
	solucion.clear()
	var i := 0
	for c in colores:
		_extremos[camino[i]] = c
		_extremos[camino[i + largos[c] - 1]] = c
		solucion.append(camino.slice(i, i + largos[c]))
		i += largos[c]
		var vacio: Array[Vector2i] = []
		_caminos.append(vacio)


## Un camino que pasa una vez por cada casilla: empieza en zigzag y se
## revuelve moviendo uno de sus extremos a una casilla vecina y dando la
## vuelta al trozo que sobra ("backbite").
func _camino_entero(n: int) -> Array[Vector2i]:
	var camino: Array[Vector2i] = []
	for y in n:
		for x in n:
			camino.append(Vector2i(x if y % 2 == 0 else n - 1 - x, y))
	var lados: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]
	for k in n * n * 40:
		if randf() < 0.5:
			camino.reverse()
		var vecino: Vector2i = camino[0] + lados[randi() % 4]
		if vecino.x < 0 or vecino.y < 0 or vecino.x >= n or vecino.y >= n:
			continue
		var i := camino.find(vecino)
		if i <= 1:
			continue
		var trozo: Array[Vector2i] = camino.slice(0, i)
		trozo.reverse()
		var nuevo: Array[Vector2i] = []
		nuevo.append_array(trozo)
		nuevo.append_array(camino.slice(i))
		camino = nuevo
	return camino


func _dueno(celda: Vector2i) -> int:
	for c in _caminos.size():
		if celda in _caminos[c]:
			return c
	return -1


func _completo(c: int) -> bool:
	var camino: Array[Vector2i] = _caminos[c]
	return camino.size() > 1 and _extremos.has(camino[0]) and _extremos.has(camino[-1]) and camino[0] != camino[-1]


# --- Dedo ------------------------------------------------------------------

func _celda_en(p: Vector2) -> Vector2i:
	var q := (p - _origen) / _celda
	return Vector2i(floori(q.x), floori(q.y))


func _dentro(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < _n and c.y < _n


func _process(delta: float) -> void:
	if not jugando:
		return
	_tiempo = maxf(_tiempo - delta, 0.0)
	if _ayuda_hasta > 0.0:
		_ayuda_hasta = maxf(_ayuda_hasta - delta, 0.0)
		if _ayuda_hasta <= 0.0:
			_pintar_nivel()
	_tablero.queue_redraw()
	if _tiempo <= 0.0:
		_activo = -1
		_tablero.queue_redraw()
		terminar(false)
		return
	var celda := _celda_en(dedo)
	if dedo_pulsado and not _pulsado_antes and _dentro(celda):
		_empezar_trazo(celda)
	elif dedo_pulsado and _activo >= 0 and _dentro(celda):
		_seguir(celda)
	if not dedo_pulsado and _activo >= 0:
		_activo = -1
		_comprobar()
	_pulsado_antes = dedo_pulsado


func _empezar_trazo(celda: Vector2i) -> void:
	if _extremos.has(celda):
		_activo = _extremos[celda]
		var camino: Array[Vector2i] = [celda]
		_caminos[_activo] = camino
	else:
		var c := _dueno(celda)
		if c < 0:
			return
		_activo = c
		_cortar(c, (_caminos[c] as Array).find(celda) + 1)
	sonar_punto(1.0)
	_tablero.queue_redraw()


func _seguir(celda: Vector2i) -> void:
	var camino: Array[Vector2i] = _caminos[_activo]
	var pasos := 0
	while camino[-1] != celda and pasos < 14:
		pasos += 1
		var d := celda - camino[-1]
		var paso := Vector2i(signi(d.x), 0) if absi(d.x) >= absi(d.y) else Vector2i(0, signi(d.y))
		if not _avanzar(camino[-1] + paso):
			break
		camino = _caminos[_activo]
	_tablero.queue_redraw()


func _avanzar(sig: Vector2i) -> bool:
	var c := _activo
	var camino: Array[Vector2i] = _caminos[c]
	var ya := camino.find(sig)
	if ya >= 0:
		_cortar(c, ya + 1)
		return true
	if _completo(c):
		return false
	if _extremos.has(sig) and _extremos[sig] != c:
		return false
	var otro := _dueno(sig)
	if otro >= 0 and otro != c:
		_cortar(otro, (_caminos[otro] as Array).find(sig))
	camino.append(sig)
	if _completo(c):
		sonar_punto(1.5)
	return true


func _cortar(c: int, largo: int) -> void:
	var camino: Array[Vector2i] = _caminos[c]
	camino.resize(maxi(largo, 0))


func _comprobar() -> void:
	var llenas := 0
	for c in _caminos.size():
		if not _completo(c):
			return
		llenas += (_caminos[c] as Array).size()
	if llenas < _n * _n:
		texto_extra.text = tr("pupi_juego_ayuda_conecta")
		_ayuda_hasta = 2.5
		return
	sumar_puntos(_nivel)
	sumar_monedas(3 + (_n - 5) * 2 + int(_tiempo / 10.0))
	terminar(true)


func _pintar_nivel() -> void:
	texto_extra.text = tr("pupi_juego_nivel") % _nivel
	texto_extra.add_theme_color_override("font_color", Color("c2185b"))


# --- Dibujo ----------------------------------------------------------------

func _dibujar() -> void:
	var t := _tablero.size
	# Arriba se deja sitio para la barra del tiempo.
	var arriba := ALTO_BARRA_TIEMPO + HUECO_BARRA_TIEMPO
	_celda = floorf(minf(t.x - 20.0, t.y - 40.0 - arriba) / _n)
	_origen = ((t - Vector2.ONE * _celda * _n + Vector2(0, arriba)) / 2.0).floor()
	var lado := _celda * _n
	_barra_tiempo(lado)
	_tablero.draw_rect(Rect2(_origen - Vector2.ONE * 4.0, Vector2.ONE * (lado + 8.0)), Color.BLACK)
	# Cada casilla, una plancha de metal (con hueco negro entre ellas); las
	# de un camino, teñidas de su color.
	var cuarto := METAL.get_size() / 2.0
	for y in _n:
		for x in _n:
			_tablero.draw_texture_rect_region(METAL, Rect2(_origen + Vector2(x, y) * _celda, Vector2.ONE * _celda).grow(-HUECO_CASILLA),
				Rect2(Vector2(x % 2, y % 2) * cuarto, cuarto), COLOR_METAL)
	for c in _caminos.size():
		for celda: Vector2i in _caminos[c]:
			_tablero.draw_rect(Rect2(_origen + Vector2(celda) * _celda, Vector2.ONE * _celda).grow(-HUECO_CASILLA),
				Color(COLORES[c], 0.35))
	for c in _caminos.size():
		var camino: Array[Vector2i] = _caminos[c]
		if camino.size() > 1:
			var puntos := PackedVector2Array()
			for celda in camino:
				puntos.append(_centro(celda))
			# Con borde negro, que sobre el metal claro no se pierda.
			_tablero.draw_polyline(puntos, Color.BLACK, _celda * 0.34 + 6.0, true)
			for p in puntos:
				_tablero.draw_circle(p, _celda * 0.17 + 3.0, Color.BLACK)
			_tablero.draw_polyline(puntos, COLORES[c], _celda * 0.34, true)
			for p in puntos:
				_tablero.draw_circle(p, _celda * 0.17, COLORES[c])
	var cara: Texture2D = PupiCatalogo.PIELES[PupiCatalogo.piel()][2]
	for celda: Vector2i in _extremos:
		var c: int = _extremos[celda]
		var p := _centro(celda)
		_tablero.draw_circle(p, _celda * 0.42, Color.BLACK)
		_tablero.draw_circle(p, _celda * 0.38, COLORES[c])
		var r := _celda * 0.33
		_tablero.draw_texture_rect(cara, Rect2(p - Vector2(r, r * 1.05), Vector2(r * 2.0, r * 2.1)), false,
			Color.WHITE.lerp(COLORES[c], 0.45))


## La barra del tiempo, centrada encima de la cuadrícula y tan ancha como
## ella: se vacía de derecha a izquierda, de verde a rojo, con los segundos.
func _barra_tiempo(lado: float) -> void:
	var queda := clampf(_tiempo / _tiempo_total, 0.0, 1.0)
	var caja := Rect2(_origen.x - 4.0, _origen.y - 4.0 - HUECO_BARRA_TIEMPO - ALTO_BARRA_TIEMPO,
		lado + 8.0, ALTO_BARRA_TIEMPO)
	var aviso := _tiempo <= TIEMPO_AVISO
	if aviso and jugando:
		var latido := 1.0 + 0.06 * absf(sin(Time.get_ticks_msec() / 160.0))
		caja.position.y -= (latido - 1.0) * ALTO_BARRA_TIEMPO / 2.0
		caja.size.y *= latido
	_tablero.draw_rect(caja.grow(3.0), Color.BLACK)
	_tablero.draw_rect(caja, Color("16121e"))
	var color := Color("e53935") if aviso else Color("e53935").lerp(Color("35d43a"), clampf(queda * 1.6, 0.0, 1.0))
	if queda > 0.0:
		_tablero.draw_rect(Rect2(caja.position, Vector2(caja.size.x * queda, caja.size.y)), color)
	var texto := tr("pupi_juego_tiempo") % ceili(_tiempo)
	var tamano := 15
	var ancho_texto := PupiUI.FUENTE.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano).x
	var base := Vector2(caja.get_center().x - ancho_texto / 2.0, caja.get_center().y + tamano * 0.35)
	_tablero.draw_string_outline(PupiUI.FUENTE, base, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano, 4, Color.BLACK)
	_tablero.draw_string(PupiUI.FUENTE, base, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano, Color.WHITE)


func _centro(celda: Vector2i) -> Vector2:
	return _origen + (Vector2(celda) + Vector2(0.5, 0.5)) * _celda
