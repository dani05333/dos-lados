extends Control
## Un marcador de batalla en el mapa de Europa, como en la imagen de Gemini: la elegida lleva
## una mira dorada que brilla; las otras, un punto de bronce (la que toca jugar con un anillo
## que late). Dorado con visto: ganada. Bronce oscuro: bloqueada. Se toca con el dedo (zona de 96 px).

const Tema = preload("res://scripts/tema.gd")

const MIRA := preload("res://assets/interfaz/icono_mira.png")
const BRONCE := Color("#a8783a")
const DORADO := Color("#e0b23a")
const BORDE := Color("#3a2a14")
const BRILLO := Color("#ffd35a")
const TEXTO := Color("#f6ecd2")
const TEXTO_BLOQUEADA := Color(0.96, 0.93, 0.82, 0.78)
const TAMANO := 96.0
const TAMANO_LETRA := 32

signal tocado(id: String)

var id: String = ""
## Longitud (x) y latitud (y).
var lugar := Vector2.ZERO
var rotulo: String = ""
## Si es true, el nombre va a la izquierda del punto (para no chocar con el borde o los iconos).
var rotulo_a_la_izquierda: bool = false
## El mapa lo apaga si el nombre chocaría con el de otro marcador (ver MapaEuropa._acomodar_rotulos),
## y puede pasarlo al otro lado del punto («lado_izquierdo»).
var mostrar_rotulo: bool = true:
	set(valor):
		mostrar_rotulo = valor
		queue_redraw()
var lado_izquierdo: bool = false:
	set(valor):
		lado_izquierdo = valor
		queue_redraw()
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
var _mira: Texture2D = MIRA


func _ready() -> void:
	size = Vector2(TAMANO, TAMANO)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_fuente = Tema.fuente(Tema.FUENTE_TITULO, 800)


## Lo que tapa el marcador (el punto y su nombre), en coordenadas de su padre.
## El mapa lo usa para que los ejércitos no se le pongan encima.
func zonas_ocupadas() -> Array[Rect2]:
	var c := position + size / 2.0
	var zonas: Array[Rect2] = [zona_punto()]
	if mostrar_rotulo and _fuente != null and not rotulo.is_empty():
		zonas.append(zona_rotulo(lado_izquierdo))
	return zonas


## El punto del marcador, en coordenadas de su padre.
func zona_punto() -> Rect2:
	var c := position + size / 2.0
	return Rect2(c - Vector2(24, 24), Vector2(48, 48))


## Lo que ocuparía el nombre a un lado del punto, en coordenadas de su padre (vacío si no hay nombre).
func zona_rotulo(a_la_izquierda: bool) -> Rect2:
	if _fuente == null or rotulo.is_empty():
		return Rect2()
	var c := position + size / 2.0
	var ancho := _fuente.get_string_size(rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANO_LETRA).x
	var x := -30.0 - ancho if a_la_izquierda else 30.0
	return Rect2(c + Vector2(x, -16), Vector2(ancho, 32))


func _process(delta: float) -> void:
	_tiempo += delta
	queue_redraw()


## El toque sube también al mapa (por si es un arrastre). Se elige al soltar, si el dedo no
## arrastró el mapa.
func _gui_input(evento: InputEvent) -> void:
	var boton := evento as InputEventMouseButton
	if boton != null and not boton.pressed and boton.button_index == MOUSE_BUTTON_LEFT:
		if _mapa_arrastrando():
			return
		tocado.emit(id)
		accept_event()


func _mapa_arrastrando() -> bool:
	var nodo := get_parent()
	while nodo != null and not ("arrastrando" in nodo):
		nodo = nodo.get_parent()
	return nodo != null and bool(nodo.get("arrastrando"))


func _draw() -> void:
	var c := size / 2.0
	var bloqueada := estado == "bloqueada"
	var texto := TEXTO_BLOQUEADA if bloqueada else TEXTO
	# La elegida lleva la mira dorada; las otras, un punto de bronce (dorado con visto si se ganó).
	if elegido:
		# Un brillo dorado que late detrás de la mira.
		var fase := fmod(_tiempo, 1.5) / 1.5
		draw_circle(c, 24.0 + fase * 14.0, Color(BRILLO, 0.45 * (1.0 - fase)))
		draw_circle(c, 22.0, Color(BRILLO, 0.25))
		draw_circle(c, 9.0, BRILLO)
		var lado := 56.0
		draw_texture_rect(_mira, Rect2(c - Vector2(lado, lado) / 2.0, Vector2(lado, lado)), false,
				Color(1, 1, 1, 0.6) if bloqueada else Color.WHITE)
	else:
		if estado == "actual":
			var fase := fmod(_tiempo, 1.5) / 1.5
			draw_arc(c, 10.0 + fase * 18.0, 0.0, TAU, 40, Color(BRILLO, 1.0 - fase), 3.0, true)
		var relleno := BRONCE
		if estado == "ganada":
			relleno = DORADO
		elif bloqueada:
			relleno = BRONCE.darkened(0.3)
		draw_circle(c, 12.0, BORDE)
		draw_circle(c, 9.5, relleno)
		draw_circle(c + Vector2(-3, -3), 3.5, Color(1, 1, 1, 0.35))
		if estado == "ganada":
			draw_polyline(PackedVector2Array([c + Vector2(-5, 0), c + Vector2(-1.5, 4), c + Vector2(5.5, -4)]), BORDE, 3.0, true)
	# El nombre al lado, claro con borde oscuro para que se lea sobre el papel.
	if not mostrar_rotulo:
		return
	var separacion := 30.0 if elegido else 22.0
	var base := c + Vector2(separacion, 10)
	if lado_izquierdo:
		var ancho := _fuente.get_string_size(rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANO_LETRA).x
		base = c + Vector2(-separacion - ancho, 10)
	draw_string_outline(_fuente, base, rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANO_LETRA, 9, Color(0.12, 0.09, 0.05, 0.85))
	draw_string(_fuente, base, rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANO_LETRA, texto)
