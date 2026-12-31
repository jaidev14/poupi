extends Node

## GameStats de tientaculones (autoload/game_stats.gd), solo con lo que usa
## Pupi: sus datos (GameStats.pupi, los lleva PupiStats) y el idioma. Se
## guarda en el mismo archivo que la versión anterior de la app.

const SAVE_PATH := "user://pupi.save"

## Pupi (app_pupi.gd): necesidades, ropa, monedas, nivel, inventario... (ver
## pupi_stats.gd).
var pupi: Dictionary = {}
## "es", "en", "it"; "" = el del sistema (language_manager.gd).
var idioma := ""
## Opciones de desarrollo de la tienda (tienda.gd): aquí, nunca.
var debug_mode := false


func _ready() -> void:
	load_data()


func save_data() -> void:
	var archivo := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if not archivo:
		push_error("No se pudo guardar en %s" % SAVE_PATH)
		return
	archivo.store_string(JSON.stringify({"pupi": pupi, "idioma": idioma}))


func load_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var datos: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not datos is Dictionary:
		return
	var p: Variant = datos.get("pupi", {})
	pupi = p if p is Dictionary else {}
	idioma = str(datos.get("idioma", ""))
