class_name PupiCatalogo
extends RefCounted

## Todo lo que hay en el juego: caras de Pupi, comida, pociones, ropa,
## fondos, habitaciones y minijuegos, con precios y el nivel que piden.
## "efecto": lo que cambia en cada necesidad (0..1) y "xp" la experiencia.

# --- Pupi -----------------------------------------------------------------

## Lienzo de los dibujos (cara, pelucas y trajes): todos de 550x600, uno
## encima de otro; la cara va BAJADA_CARA px más abajo.
const LIENZO := Vector2(550, 600)
const BAJADA_CARA := 80.5

## Caras: NORMAL, CERRADA (boca cerrada) y FELIZ.
const PIELES := {
	"pupi": [
		preload("res://scenes/PupiPouson/Images/Pous/pupi 1.png"),
		preload("res://scenes/PupiPouson/Images/Pous/pupi 3.png"),
		preload("res://scenes/PupiPouson/Images/Pous/pupi 2.png"),
	],
	"rupou": [
		preload("res://scenes/PupiPouson/Images/Pous/rupou 1.png"),
		preload("res://scenes/PupiPouson/Images/Pous/rupou 3.png"),
		preload("res://scenes/PupiPouson/Images/Pous/rupou 2.png"),
	],
	"marcus": [
		preload("res://scenes/PupiPouson/Images/Pous/marcus 1.png"),
		preload("res://scenes/PupiPouson/Images/Pous/marcus 3.png"),
		preload("res://scenes/PupiPouson/Images/Pous/marcus 2.png"),
	],
	"denebola": [
		preload("res://scenes/PupiPouson/Images/Pous/denebola 1.png"),
		preload("res://scenes/PupiPouson/Images/Pous/denebola 3.png"),
		preload("res://scenes/PupiPouson/Images/Pous/denebola 2.png"),
	],
	"trixxie": [
		preload("res://scenes/PupiPouson/Images/Pous/trixxie 1.png"),
		preload("res://scenes/PupiPouson/Images/Pous/trixxie 3.png"),
		preload("res://scenes/PupiPouson/Images/Pous/trixxie 2.png"),
	],
}
## Personajes que se pueden elegir en el armario, en orden, con su nombre.
const PERSONAJES: Array[String] = ["pupi", "rupou", "marcus", "denebola", "trixxie"]
const NOMBRE_PERSONAJE := {"pupi": "Pupi Pousson", "rupou": "Ru Poul", "marcus": "Marcus Mapuolami",
	"denebola": "Denebola Pournau", "trixxie": "Trixxie Pouttel"}

## Ojos (en el dibujo de la cara, sin la bajada) para los párpados al dormir,
## y la comisura de la boca de la cara normal, donde se pone el piti.
const OJOS := {"pupi": [Vector2(226, 206), Vector2(322, 204)], "rupou": [Vector2(230, 200), Vector2(316, 200)],
	"marcus": [Vector2(232, 207), Vector2(334, 207)], "denebola": [Vector2(228, 210), Vector2(330, 210)],
	"trixxie": [Vector2(232, 210), Vector2(336, 210)]}
const COMISURA := {"pupi": Vector2(172, 298), "rupou": Vector2(160, 292), "marcus": Vector2(174, 300),
	"denebola": Vector2(164, 302), "trixxie": Vector2(172, 302)}
## Trozo de moflete del dibujo (para tapar los ojos con su propia piel).
const MOFLETE := Rect2(300, 380, 90, 60)


## La elegida en el armario (GameStats.pupi.personaje); si no hay ninguna,
## en castellano es Pupi y en cualquier otro idioma, Rupau.
static func piel() -> String:
	var elegida: String = GameStats.pupi.get("personaje", "")
	if PIELES.has(elegida):
		return elegida
	return piel_por_defecto()


static func piel_por_defecto() -> String:
	return "pupi" if TranslationServer.get_locale().begins_with("es") else "rupou"


# --- Comida ---------------------------------------------------------------

const ORDEN_COMIDA: Array[String] = ["macarron", "cereales", "donut", "piti", "pulpo", "caracol",
	"napolitana", "fracking"]
const COMIDA := {
	"cereales": {"tex": preload("res://scenes/PupiPouson/Images/Comida/pasted-1_dither.png"), "nombre": "pupi_comida_cereales",
		"efecto": {"hambre": 0.25, "energia": 0.1}, "color": Color("8a5a2b"), "precio": 15, "nivel": 1, "xp": 3},
	"pulpo": {"tex": preload("res://scenes/PupiPouson/Images/Comida/pasted-2_dither.png"), "nombre": "pupi_comida_pulpo",
		"efecto": {"hambre": 0.3, "salud": 0.15}, "color": Color("c0504d"), "precio": 35, "nivel": 2, "xp": 5},
	"donut": {"tex": preload("res://scenes/PupiPouson/Images/Comida/pasted-3_dither.png"), "nombre": "pupi_comida_donut",
		"efecto": {"hambre": 0.2, "felicidad": 0.1, "salud": -0.05}, "color": Color("f48fb1"), "precio": 20, "nivel": 1, "xp": 3},
	"macarron": {"tex": preload("res://scenes/PupiPouson/Images/Comida/pasted-6_dither.png"), "nombre": "pupi_comida_macarron",
		"efecto": {"hambre": 0.2, "energia": 0.05}, "color": Color("e8c46a"), "precio": 10, "nivel": 1, "xp": 2},
	"caracol": {"tex": preload("res://scenes/PupiPouson/Images/Comida/pasted-8_dither.png"), "nombre": "pupi_comida_caracol",
		"efecto": {"hambre": 0.1, "salud": 0.2}, "color": Color("a07850"), "precio": 25, "nivel": 3, "xp": 4},
	"napolitana": {"tex": preload("res://scenes/PupiPouson/Images/Comida/napolitana crema.png"), "nombre": "pupi_comida_napolitana",
		"efecto": {"hambre": 0.3, "felicidad": 0.1, "salud": -0.05}, "color": Color("f2c94c"), "precio": 25, "nivel": 2, "xp": 4},
	"fracking": {"tex": preload("res://scenes/PupiPouson/Images/Comida/pasted-7_dither.png"), "nombre": "pupi_comida_fracking",
		"efecto": {"hambre": 0.1, "energia": 0.6, "salud": -0.35}, "color": Color("222222"), "precio": 35, "nivel": 3, "xp": 4},
	## No se come: se lo fuma (app_pupi.gd, _fumar()).
	"piti": {"tex": preload("res://scenes/PupiPouson/Images/Comida/cig.png"), "nombre": "pupi_comida_piti",
		"efecto": {"felicidad": 0.25, "energia": 0.1, "hambre": 0.2, "salud": -0.15}, "color": Color("9e9e9e"),
		"precio": 30, "nivel": 1, "xp": 3, "fumar": true},
}
## Lo que hay en la nevera la primera vez.
const NEVERA_INICIAL := {"macarron": 3, "cereales": 2, "donut": 1, "piti": 1}


# --- Pociones -------------------------------------------------------------

## Las bebidas (todos los alcoholes y la Monster) son pociones; la jeringa
## es la de crecer. Los id son los de antes para no perder lo guardado.
const ORDEN_POCIONES: Array[String] = ["salud", "energia", "alegria", "saciante", "dyc", "crece"]
const POCIONES := {
	"salud": {"tex": preload("res://scenes/PupiPouson/Images/Comida/chupito.png"), "nombre": "pupi_pocion_salud",
		"efecto": {"salud": 1.0}, "color": Color("f2c230"), "precio": 120, "nivel": 2, "xp": 5},
	"energia": {"tex": preload("res://scenes/PupiPouson/Images/Comida/pasted-5_dither.png"), "nombre": "pupi_pocion_energia",
		"efecto": {"energia": 1.0}, "color": Color("cfd8dc"), "precio": 150, "nivel": 3, "xp": 5},
	"alegria": {"tex": preload("res://scenes/PupiPouson/Images/Comida/pasted-4_dither.png"), "nombre": "pupi_pocion_alegria",
		"efecto": {"felicidad": 1.0}, "color": Color("d4c27a"), "precio": 150, "nivel": 3, "xp": 5},
	"saciante": {"tex": preload("res://scenes/PupiPouson/Images/Comida/roncola.png"), "nombre": "pupi_pocion_saciante",
		"efecto": {"hambre": 1.0}, "color": Color("6b1f2a"), "precio": 130, "nivel": 4, "xp": 5},
	"dyc": {"tex": preload("res://scenes/PupiPouson/Images/Comida/dyc.png"), "nombre": "pupi_pocion_dyc",
		"efecto": {"felicidad": 0.6, "energia": 0.4}, "color": Color("c8862a"), "precio": 160, "nivel": 5, "xp": 5},
	"crece": {"tex": preload("res://scenes/PupiPouson/Images/Comida/jeringa.png"), "nombre": "pupi_pocion_crece",
		"efecto": {}, "color": Color("35d43a"), "precio": 400, "nivel": 6, "xp": 120},
}


# --- Ropa -----------------------------------------------------------------

## Denebola trae traje pero no peluca: cada tipo tiene su orden.
const ORDEN_PELUCAS: Array[String] = ["ana", "ru1", "puton", "katia", "ru2", "trixxie", "tamara", "bianca",
	"marcus", "tiroles", "caudilla", "hamilton", "pink", "rosalia",
	"angelita", "lanina", "mesias"]
const ORDEN_TRAJES: Array[String] = ["ana", "ru1", "puton", "katia", "ru2", "trixxie", "tamara", "bianca",
	"marcus", "denebola", "tiroles", "caudilla", "hamilton", "pink", "rosalia",
	"angelita", "lanina", "mesias"]
const PELUCAS := {
	"ana": {"tex": preload("res://scenes/PupiPouson/Images/ropas/peluca_ana.png"), "precio": 80, "nivel": 1},
	"ru1": {"tex": preload("res://scenes/PupiPouson/Images/ropas/peluca_ru1.png"), "precio": 100, "nivel": 2},
	"puton": {"tex": preload("res://scenes/PupiPouson/Images/ropas/peluca_puton.png"), "precio": 120, "nivel": 3},
	"katia": {"tex": preload("res://scenes/PupiPouson/Images/ropas/peluca_katia.png"), "precio": 140, "nivel": 4},
	"ru2": {"tex": preload("res://scenes/PupiPouson/Images/ropas/peluca_ru2.png"), "precio": 160, "nivel": 5},
	"trixxie": {"tex": preload("res://scenes/PupiPouson/Images/ropas/peluca_trixxie.png"), "precio": 170, "nivel": 5},
	"tamara": {"tex": preload("res://scenes/PupiPouson/Images/ropas/peluca_tamara.png"), "precio": 190, "nivel": 6},
	"bianca": {"tex": preload("res://scenes/PupiPouson/Images/ropas/peluca_bianca.png"), "precio": 210, "nivel": 7},
	"marcus": {"tex": preload("res://scenes/PupiPouson/Images/ropas/peluca_marcus.png"), "precio": 230, "nivel": 7},
	"tiroles": {"tex": preload("res://scenes/PupiPouson/Images/ropas/peluca_tiroles.png"), "precio": 250, "nivel": 8},
	"caudilla": {"tex": preload("res://scenes/PupiPouson/Images/ropas/peluca_caudilla.png"), "precio": 280, "nivel": 9},
	"hamilton": {"tex": preload("res://scenes/PupiPouson/Images/ropas/peluca_hamilton.png"), "precio": 300, "nivel": 10},
	"pink": {"tex": preload("res://scenes/PupiPouson/Images/ropas/peluca_pink.png"), "precio": 320, "nivel": 10},
	"rosalia": {"tex": preload("res://scenes/PupiPouson/Images/ropas/peluca_rosalia.png"), "precio": 340, "nivel": 10},
	"angelita": {"tex": preload("res://scenes/PupiPouson/Images/ropas/peluca_angelita.png"), "precio": 360, "nivel": 11},
	"lanina": {"tex": preload("res://scenes/PupiPouson/Images/ropas/peluca_laniña.png"), "precio": 380, "nivel": 11},
	"mesias": {"tex": preload("res://scenes/PupiPouson/Images/ropas/peluca_mesias.png"), "precio": 400, "nivel": 12},
}
const TRAJES := {
	"ana": {"tex": preload("res://scenes/PupiPouson/Images/ropas/traje_ana.png"), "precio": 80, "nivel": 1},
	"ru1": {"tex": preload("res://scenes/PupiPouson/Images/ropas/traje_ru1.png"), "precio": 100, "nivel": 2},
	"puton": {"tex": preload("res://scenes/PupiPouson/Images/ropas/traje_puton.png"), "precio": 120, "nivel": 3},
	"katia": {"tex": preload("res://scenes/PupiPouson/Images/ropas/traje_katia.png"), "precio": 140, "nivel": 4},
	"ru2": {"tex": preload("res://scenes/PupiPouson/Images/ropas/tarje_ru2.png"), "precio": 160, "nivel": 5},
	"trixxie": {"tex": preload("res://scenes/PupiPouson/Images/ropas/traje_trixxie.png"), "precio": 170, "nivel": 5},
	"tamara": {"tex": preload("res://scenes/PupiPouson/Images/ropas/traje_tamara.png"), "precio": 190, "nivel": 6},
	"bianca": {"tex": preload("res://scenes/PupiPouson/Images/ropas/traje_bianca.png"), "precio": 210, "nivel": 7},
	"marcus": {"tex": preload("res://scenes/PupiPouson/Images/ropas/traje_marcus.png"), "precio": 230, "nivel": 7},
	"denebola": {"tex": preload("res://scenes/PupiPouson/Images/ropas/traje_denebola.png"), "precio": 240, "nivel": 8},
	"tiroles": {"tex": preload("res://scenes/PupiPouson/Images/ropas/traje_tiroles.png"), "precio": 250, "nivel": 8},
	"caudilla": {"tex": preload("res://scenes/PupiPouson/Images/ropas/traje_caudilla.png"), "precio": 280, "nivel": 9},
	"hamilton": {"tex": preload("res://scenes/PupiPouson/Images/ropas/ropa hamilton.png"), "precio": 300, "nivel": 10},
	"pink": {"tex": preload("res://scenes/PupiPouson/Images/ropas/traje_pink.png"), "precio": 320, "nivel": 10},
	"rosalia": {"tex": preload("res://scenes/PupiPouson/Images/ropas/traje_rosalia.png"), "precio": 340, "nivel": 10},
	"angelita": {"tex": preload("res://scenes/PupiPouson/Images/ropas/traje_angelita.png"), "precio": 360, "nivel": 11},
	"lanina": {"tex": preload("res://scenes/PupiPouson/Images/ropas/traje_laniña.png"), "precio": 380, "nivel": 11},
	"mesias": {"tex": preload("res://scenes/PupiPouson/Images/ropas/traje_mesias.png"), "precio": 400, "nivel": 12},
}


static func ropa(tipo: String) -> Dictionary:
	return PELUCAS if tipo == "peluca" else TRAJES


static func orden_ropa(tipo: String) -> Array[String]:
	return ORDEN_PELUCAS if tipo == "peluca" else ORDEN_TRAJES


# --- Fondos ---------------------------------------------------------------

## Patrones de fondo.gdshader: 0 lunares, 1 rayas, 2 cuadros, 3 espiral,
## 4 ondas, 5 zigzag, 6 rombos, 7 arcoíris, 8 mosaico (la textura).
const ORDEN_FONDOS: Array[String] = ["lunares_rosa", "azulejos", "rayas_lila", "zigzag_azul", "rombos_menta",
	"espiral_fucsia", "mosaico", "ondas_mar", "cuadros_lima", "lunares_noche", "arcoiris", "rombos_oro"]
const FONDOS := {
	"lunares_rosa": {"nombre": "pupi_fondo_lunares_rosa", "patron": 0, "a": Color("ff8fa3"), "b": Color("ffc2cf"), "escala": 34.0, "precio": 0, "nivel": 1},
	"azulejos": {"nombre": "pupi_fondo_azulejos", "patron": 2, "a": Color("bfe6ff"), "b": Color("f4fbff"), "escala": 30.0, "precio": 0, "nivel": 1},
	"rayas_lila": {"nombre": "pupi_fondo_rayas_lila", "patron": 1, "a": Color("c9a7ff"), "b": Color("e6d6ff"), "escala": 26.0, "precio": 0, "nivel": 1},
	"zigzag_azul": {"nombre": "pupi_fondo_zigzag_azul", "patron": 5, "a": Color("3f7fe0"), "b": Color("6fa8ff"), "escala": 30.0, "precio": 0, "nivel": 1},
	"rombos_menta": {"nombre": "pupi_fondo_rombos_menta", "patron": 6, "a": Color("8fe3c0"), "b": Color("c6f5e0"), "escala": 34.0, "precio": 0, "nivel": 1},
	"espiral_fucsia": {"nombre": "pupi_fondo_espiral_fucsia", "patron": 3, "a": Color("e0218a"), "b": Color("fff0f7"), "escala": 60.0, "precio": 150, "nivel": 2},
	"mosaico": {"nombre": "pupi_fondo_mosaico", "patron": 8, "a": Color.WHITE, "b": Color.WHITE, "escala": 1.0, "precio": 180, "nivel": 3},
	"ondas_mar": {"nombre": "pupi_fondo_ondas_mar", "patron": 4, "a": Color("1ec8c8"), "b": Color("9ff3f0"), "escala": 28.0, "precio": 150, "nivel": 3},
	"cuadros_lima": {"nombre": "pupi_fondo_cuadros_lima", "patron": 2, "a": Color("9be22d"), "b": Color("dcff9e"), "escala": 44.0, "precio": 120, "nivel": 2},
	"lunares_noche": {"nombre": "pupi_fondo_lunares_noche", "patron": 0, "a": Color("1b1f4b"), "b": Color("ffe27a"), "escala": 40.0, "precio": 200, "nivel": 5},
	"arcoiris": {"nombre": "pupi_fondo_arcoiris", "patron": 7, "a": Color.WHITE, "b": Color.WHITE, "escala": 46.0, "precio": 300, "nivel": 7},
	"rombos_oro": {"nombre": "pupi_fondo_rombos_oro", "patron": 6, "a": Color("f2b705"), "b": Color("ffe9a6"), "escala": 30.0, "precio": 250, "nivel": 6},
}


# --- Habitaciones ---------------------------------------------------------

const CUARTOS: Array[String] = ["cocina", "bano", "dormitorio", "juegos", "laboratorio"]
## Nombre, fondo de serie y suelo: [color a, color b, patrón (1 rayas, 2 cuadros)].
const CUARTO := {
	"cocina": {"nombre": "pupi_cuarto_cocina", "fondo": "lunares_rosa", "suelo": [Color("d94a4a"), Color("fff4f4"), 2]},
	"bano": {"nombre": "pupi_cuarto_bano", "fondo": "azulejos", "suelo": [Color("5aa9e6"), Color("d6ecff"), 2]},
	"dormitorio": {"nombre": "pupi_cuarto_dormitorio", "fondo": "rayas_lila", "suelo": [Color("a86b3c"), Color("c98a55"), 1]},
	"juegos": {"nombre": "pupi_cuarto_juegos", "fondo": "zigzag_azul", "suelo": [Color("2fa84f"), Color("4cc76b"), 1]},
	"laboratorio": {"nombre": "pupi_cuarto_laboratorio", "fondo": "rombos_menta", "suelo": [Color("8a96a8"), Color("c4ccd8"), 2]},
}


# --- Minijuegos -----------------------------------------------------------

const JUEGOS: Array[String] = ["atrapa", "salta", "memoria", "conecta"]
const JUEGO := {
	"atrapa": {"nombre": "pupi_juego_atrapa", "script": "res://scenes/movil/apps/pupi/juegos/atrapa.gd"},
	"salta": {"nombre": "pupi_juego_salta", "script": "res://scenes/movil/apps/pupi/juegos/salta.gd"},
	"memoria": {"nombre": "pupi_juego_memoria", "script": "res://scenes/movil/apps/pupi/juegos/memoria.gd"},
	"conecta": {"nombre": "pupi_juego_conecta", "script": "res://scenes/movil/apps/pupi/juegos/conecta.gd"},
}


# --- Niveles --------------------------------------------------------------

## Experiencia que pide cada nivel para pasar al siguiente.
static func xp_para(nivel: int) -> int:
	return 20 + 12 * (nivel - 1)


## Lo que mide Pupi según el nivel (crece hasta el 15).
static func tamano(nivel: int) -> float:
	return lerpf(0.72, 1.0, clampf((nivel - 1) / 14.0, 0.0, 1.0))
