extends Node

## Idioma de Pupi: siempre castellano (los textos, en
## localizacion/textos/app_pupi.csv, como en tientaculones). No mira el
## idioma del móvil ni el guardado. Con el castellano la cara es la de Pupi
## (catalogo.gd).

signal locale_changed

const IDIOMA := "es"


func _ready() -> void:
	TranslationServer.set_locale(IDIOMA)


## Por si algo pide cambiarlo: se queda en castellano.
func change_language(_lang: String) -> void:
	TranslationServer.set_locale(IDIOMA)
	locale_changed.emit()
