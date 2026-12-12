extends Control
## Un marcador de batalla en el mapa de Europa: un punto rojo con un anillo que late
## y su nombre al lado. El elegido late más fuerte. Se toca con el dedo (zona de 96 px).

const Tema = preload("res://scripts/tema.gd")

const ROJO := Color("#c9564a")
const TAMANO := 96.0

signal tocado(id: String)

var id: String = ""
## Longitud (x) y latitud (y).
var lugar := Vector2.ZERO
var rotulo: String = ""
var elegido: bool = false:
	set(valor):
		elegido = valor
		queue_redraw()

var _tiempo: float = 0.0
var _fuente: Font


func _ready() -> void:
	size = Vector2(TAMANO, TAMANO)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_fuente = Tema.fuente(Tema.FUENTE_TITULO, 800)


func _process(delta: float) -> void:
	_tiempo += delta
	queue_redraw()


func _gui_input(evento: InputEvent) -> void:
	var boton := evento as InputEventMouseButton
	if boton != null and boton.pressed and boton.button_index == MOUSE_BUTTON_LEFT:
		tocado.emit(id)
		accept_event()


func _draw() -> void:
	var c := size / 2.0
	# El anillo crece y se desvanece, una vez por segundo y medio.
	var fase := fmod(_tiempo, 1.5) / 1.5
	var radio_maximo := 40.0 if elegido else 26.0
	draw_arc(c, 10.0 + fase * radio_maximo, 0.0, TAU, 40, Color(ROJO, 1.0 - fase), 4.0, true)
	draw_circle(c, 14.0 if elegido else 11.0, ROJO)
	draw_circle(c, 5.0, Color.WHITE)
	# El nombre a la derecha, con borde oscuro para que se lea sobre la tierra.
	var base := c + Vector2(24, 10)
	draw_string_outline(_fuente, base, rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 8, Color(0, 0, 0, 0.75))
	draw_string(_fuente, base, rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE)
