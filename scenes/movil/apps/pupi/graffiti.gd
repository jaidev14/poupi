class_name PupiGraffiti
extends RefCounted

## El graffiti del look blanco de Denebola (TRAJE): con el aerógrafo rosa
## de la sala (app_pupi.gd, Aerografo) se pinta encima del traje, solo
## donde hay traje (su propio dibujo hace de máscara). Es una imagen del
## tamaño del lienzo (550x600) que se guarda en GameStats.pupi.graffiti como
## PNG en base64 y se enseña encima del traje (en la habitación y en la
## Pupi pequeña de los minijuegos y la tienda). El agua de la ducha lo va
## borrando (lavar()).

const TRAJE := "denebola"
const COLOR := Color("ff3fa4")
## Lo opaca que es cada gota (se van sumando: cuanto más rato, más color).
const OPACIDAD_GOTA := 0.35
## Al lavar: cuadraditos que borra el agua en cada punto del chorro, y su lado.
const BORRONES_POR_PUNTO := 5
const LADO_BORRON := Vector2i(4, 9)

static var _imagen: Image
static var _textura: ImageTexture
static var _mascara: Image
## Sin nada pintado (para no lavar en balde).
static var _vacio := true
## Lo guardado que hay cargado en _imagen (si cambia la partida, se recarga).
static var _cargado := ""


## El graffiti para ponerlo encima del traje (la misma textura siempre: al
## pintar se actualiza sola).
static func textura() -> ImageTexture:
	_cargar()
	return _textura


static func _cargar() -> void:
	var guardado: String = GameStats.pupi.get("graffiti", "")
	if _imagen and guardado == _cargado:
		return
	_cargado = guardado
	_imagen = null
	if guardado != "":
		var leida := Image.new()
		if leida.load_png_from_buffer(Marshalls.base64_to_raw(guardado)) == OK \
				and leida.get_size() == Vector2i(PupiCatalogo.LIENZO):
			leida.convert(Image.FORMAT_RGBA8)
			_imagen = leida
	if not _imagen:
		_imagen = Image.create_empty(int(PupiCatalogo.LIENZO.x), int(PupiCatalogo.LIENZO.y), false, Image.FORMAT_RGBA8)
	_vacio = _imagen.is_invisible()
	if _textura:
		_textura.set_image(_imagen)
	else:
		_textura = ImageTexture.create_from_image(_imagen)


static func _cargar_mascara() -> void:
	if _mascara:
		return
	_mascara = (PupiCatalogo.TRAJES[TRAJE].tex as Texture2D).get_image()
	if _mascara.is_compressed():
		_mascara.decompress()


## Una rociada: "gotas" motitas alrededor de "centro" (en el lienzo), más
## juntas en el medio. True si ha caído alguna encima del traje.
static func rociar(centro: Vector2, radio: float, gotas: int) -> bool:
	_cargar()
	_cargar_mascara()
	var tam := _imagen.get_size()
	var pintado := false
	for k in gotas:
		var p := centro + Vector2.from_angle(randf() * TAU) * radio * pow(randf(), 0.75)
		var r := randi_range(1, 2)
		var color := Color(COLOR.lightened(randf_range(-0.08, 0.12)), OPACIDAD_GOTA)
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if dx * dx + dy * dy > r * r:
					continue
				var px := Vector2i(int(p.x) + dx, int(p.y) + dy)
				if px.x < 0 or px.y < 0 or px.x >= tam.x or px.y >= tam.y:
					continue
				if _mascara.get_pixelv(px).a < 0.5:
					continue
				_imagen.set_pixelv(px, _imagen.get_pixelv(px).blend(color))
				pintado = true
	if pintado:
		_vacio = false
	return pintado


## El chorro de la ducha (puntos en el lienzo): donde da encima del traje,
## borra cuadraditos al azar alrededor; poco a poco se va quitando todo.
## True si ha borrado algo.
static func lavar(chorro: PackedVector2Array, radio: float) -> bool:
	_cargar()
	if _vacio:
		return false
	_cargar_mascara()
	var tam := _imagen.get_size()
	var lavado := false
	for punto in chorro:
		var en := Vector2i(punto)
		if en.x < 0 or en.y < 0 or en.x >= tam.x or en.y >= tam.y or _mascara.get_pixelv(en).a < 0.5:
			continue
		for k in BORRONES_POR_PUNTO:
			var lado := randi_range(LADO_BORRON.x, LADO_BORRON.y)
			var centro := punto + Vector2.from_angle(randf() * TAU) * radio * sqrt(randf())
			_imagen.fill_rect(Rect2i(Vector2i(centro) - Vector2i.ONE * (lado >> 1), Vector2i.ONE * lado), Color(0, 0, 0, 0))
			lavado = true
	return lavado


## Tras rociar: que se vea.
static func actualizar() -> void:
	if _textura:
		_textura.update(_imagen)


## Al soltar el aerógrafo: a la partida.
static func guardar() -> void:
	if not _imagen:
		return
	_vacio = _imagen.is_invisible()
	_cargado = "" if _vacio else Marshalls.raw_to_base64(_imagen.save_png_to_buffer())
	GameStats.pupi.graffiti = _cargado
	GameStats.save_data()
