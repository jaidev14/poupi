extends Control

## Pantalla de la app: Pupi a pantalla completa, metido en la zona segura
## del móvil (sin notch ni barra de gestos), con un fondo y la barra de
## abajo estirados por detrás para que no queden huecos. La app es la de
## tientaculones (scenes/movil/apps/pupi/app_pupi.tscn), sin bug ni tramado.

const BARRA := Color("3b0f3f")

@onready var _pupi: Control = $AppPupi
var _relleno_arriba: ColorRect
var _relleno_abajo: ColorRect


func _ready() -> void:
	_relleno_arriba = ColorRect.new()
	_relleno_arriba.color = Color(1, 1, 1)
	_relleno_arriba.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_relleno_arriba.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	add_child(_relleno_arriba)
	move_child(_relleno_arriba, 0)
	_relleno_abajo = ColorRect.new()
	_relleno_abajo.color = BARRA
	_relleno_abajo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_relleno_abajo.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	add_child(_relleno_abajo)
	move_child(_relleno_abajo, 0)
	get_viewport().size_changed.connect(_zona_segura)
	_zona_segura()


## Mete a Pupi en la zona segura de la pantalla (solo en móvil: en el
## escritorio la "zona segura" es la del monitor, no la de la ventana).
func _zona_segura() -> void:
	var margen := [0.0, 0.0, 0.0, 0.0]  # izquierda, arriba, derecha, abajo
	if OS.has_feature("mobile"):
		var ventana := Vector2(DisplayServer.window_get_size())
		var segura := Rect2(DisplayServer.get_display_safe_area())
		var vista := get_viewport_rect().size
		if ventana.x > 0.0 and ventana.y > 0.0 and segura.size.x > 0.0:
			var escala := vista / ventana
			margen = [segura.position.x * escala.x, segura.position.y * escala.y,
				(ventana.x - segura.end.x) * escala.x, (ventana.y - segura.end.y) * escala.y]
	_pupi.offset_left = margen[0]
	_pupi.offset_top = margen[1]
	_pupi.offset_right = -margen[2]
	_pupi.offset_bottom = -margen[3]
	_relleno_arriba.offset_bottom = margen[1]
	_relleno_abajo.offset_top = -margen[3]


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if not _pupi.try_close_on_back():
			_guardar()
			get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		_guardar()
	elif what == NOTIFICATION_RESIZED and is_node_ready():
		_zona_segura()


## Lo que ha pasado fuera cuenta desde ahora (app_pupi.gd lo lee al volver).
func _guardar() -> void:
	GameStats.pupi.fecha = Time.get_unix_time_from_system()
	GameStats.save_data()
