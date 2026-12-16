extends Control
## Un ejército sobre el mapa de inicio: una fichita chica con la silueta de su tipo (tanque,
## soldado, cañón o jinete) sobre el color de su país. El dibujo es chico, pero se toca en
## una zona de 64 px. Al tocarla avisa con «tocado» (el mapa abre su ficha).

const Siluetas = preload("res://scripts/batalla/siluetas.gd")
const Tema = preload("res://scripts/tema.gd")

const TAMANO := 64.0            ## zona de toque
const CAJA := Vector2(40, 28)   ## la fichita dibujada
const ESCALA_SILUETA := 0.5
const TINTA := Color("#f3ecdc")
const BORDE := Color(1, 1, 1, 0.55)

signal tocado(id: String)

var id: String = ""
## El tipo de unidad (de data/unidades.json): "tanque", "infanteria", "caballeria", "artilleria".
var tipo: String = ""
## Longitud (x) y latitud (y).
var lugar := Vector2.ZERO
## Dónde cae el lugar real en el mapa (en píxeles); la fichita puede estar corrida para no pisar a otra.
var real := Vector2.ZERO
var fondo := Color("#4a4f55")
var elegido: bool = false:
	set(valor):
		elegido = valor
		queue_redraw()
## Para dibujarla más grande (por ejemplo, en la ficha que se abre al tocarla).
var aumento: float = 1.0


func _init() -> void:
	size = Vector2(TAMANO, TAMANO)
	mouse_filter = Control.MOUSE_FILTER_PASS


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
	var caja := CAJA * (1.15 if elegido else 1.0) * aumento
	var rect := Rect2(c - caja / 2.0, caja)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = fondo
	estilo.set_corner_radius_all(7)
	estilo.set_border_width_all(3 if elegido else 2)
	estilo.border_color = Color(Tema.NEUTRO["acento"]) if elegido else BORDE
	estilo.shadow_color = Color(0, 0, 0, 0.45)
	estilo.shadow_size = 3
	estilo.shadow_offset = Vector2(0, 2)
	estilo.anti_aliasing = true
	draw_style_box(estilo, rect)
	var escala := ESCALA_SILUETA * (1.15 if elegido else 1.0) * aumento
	Siluetas.dibujar(self, tipo, c + Vector2(0, -1) * escala, escala, TINTA, fondo)
