extends Control
## Un marcador de batalla en el mapa de Europa: un punto rojo con un anillo que late
## y su nombre al lado. El elegido late más fuerte. Se toca con el dedo (zona de 96 px).
## Rojo: la batalla que toca. Dorado con visto: ganada. Gris: bloqueada.

const Tema = preload("res://scripts/tema.gd")

const ROJO := Color("#c9564a")
const DORADO := Color("#d4a72c")
const GRIS := Color("#7d8088")
const TAMANO := 96.0

signal tocado(id: String)

var id: String = ""
## Longitud (x) y latitud (y).
var lugar := Vector2.ZERO
var rotulo: String = ""
## Si es true, el nombre va a la izquierda del punto (para no chocar con el borde o los iconos).
var rotulo_a_la_izquierda: bool = false
## «actual» (la que toca), «ganada» o «bloqueada». Ver reglas/campana.gd.
var estado: String = "actual":
	set(valor):
		estado = valor
		queue_redraw()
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


## Lo que tapa el marcador (el punto y su nombre), en coordenadas de su padre.
## El mapa lo usa para que los ejércitos no se le pongan encima.
func zonas_ocupadas() -> Array[Rect2]:
	var c := position + size / 2.0
	var zonas: Array[Rect2] = [Rect2(c - Vector2(18, 18), Vector2(36, 36))]
	if _fuente != null and not rotulo.is_empty():
		var ancho := _fuente.get_string_size(rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		var x := -24.0 - ancho if rotulo_a_la_izquierda else 24.0
		zonas.append(Rect2(c + Vector2(x, -16), Vector2(ancho, 32)))
	return zonas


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
	var color := ROJO
	var texto := Color.WHITE
	if estado == "ganada":
		color = DORADO
	elif estado == "bloqueada":
		color = GRIS
		texto = Color(1, 1, 1, 0.55)
	# El anillo crece y se desvanece, una vez por segundo y medio.
	# Late la que toca jugar y la que está elegida.
	if estado == "actual" or elegido:
		var fase := fmod(_tiempo, 1.5) / 1.5
		var radio_maximo := 40.0 if elegido else 26.0
		draw_arc(c, 10.0 + fase * radio_maximo, 0.0, TAU, 40, Color(color, 1.0 - fase), 4.0, true)
	draw_circle(c, 14.0 if elegido else 11.0, color)
	if estado == "ganada":
		# Un visto blanco.
		draw_polyline(PackedVector2Array([c + Vector2(-6, 0), c + Vector2(-2, 5), c + Vector2(7, -5)]), Color.WHITE, 3.0, true)
	elif estado == "bloqueada":
		draw_circle(c, 5.0, Color(0, 0, 0, 0.5))
	else:
		draw_circle(c, 5.0, Color.WHITE)
	# El nombre al lado, con borde oscuro para que se lea sobre la tierra.
	var base := c + Vector2(24, 10)
	if rotulo_a_la_izquierda:
		var ancho := _fuente.get_string_size(rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		base = c + Vector2(-24.0 - ancho, 10)
	draw_string_outline(_fuente, base, rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 8, Color(0, 0, 0, 0.75))
	draw_string(_fuente, base, rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, texto)
