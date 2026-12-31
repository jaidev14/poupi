class_name MiniPupi
extends Control

## Pupi pequeña para los minijuegos y la tienda: la cara con la peluca y el
## traje puestos, en el mismo lienzo de 550x600 que en la habitación. Mide
## "ancho" px de ancho (el alto sale solo) y el punto de apoyo queda abajo
## en el centro.

## Lo de arriba del lienzo que no hace falta (vacío hasta las pelucas).
const ARRIBA := 50.0

var cara := 0:
	set(v):
		cara = v
		if _cuerpo:
			_cuerpo.texture = PupiCatalogo.PIELES[PupiCatalogo.piel()][cara]

var _lienzo: Control
var _cuerpo: TextureRect


func _init(ancho: float = 100.0) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var escala := ancho / PupiCatalogo.LIENZO.x
	custom_minimum_size = Vector2(ancho, (PupiCatalogo.LIENZO.y - ARRIBA) * escala)
	size = custom_minimum_size
	pivot_offset = Vector2(size.x / 2.0, size.y)
	_lienzo = Control.new()
	_lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lienzo.size = PupiCatalogo.LIENZO
	_lienzo.scale = Vector2.ONE * escala
	_lienzo.position = Vector2(0, -ARRIBA * escala)
	add_child(_lienzo)
	_cuerpo = _capa(PupiCatalogo.PIELES[PupiCatalogo.piel()][0])
	_cuerpo.position.y = PupiCatalogo.BAJADA_CARA
	var p: Dictionary = GameStats.pupi
	if p.get("traje", "") != "":
		_capa(PupiCatalogo.TRAJES[p.traje].tex)
		if p.traje == PupiGraffiti.TRAJE:
			_capa(PupiGraffiti.textura())
	if p.get("peluca", "") != "":
		_capa(PupiCatalogo.PELUCAS[p.peluca].tex)


func _capa(tex: Texture2D) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.size = PupiCatalogo.LIENZO
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lienzo.add_child(r)
	return r
