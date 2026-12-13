extends Control
## Avisos de la batalla, estilo noticiero: una cinta oscura con un borde de color a la izquierda
## (dorado si es bueno, rojo si es malo, claro si es neutro). Entra deslizándose, espera y se va.
## Si llegan varios juntos, se apilan uno debajo del otro y se reacomodan al irse.
## No ataja toques: se puede seguir jugando mientras se ven. Se usa en la batalla 2D y en la 3D.

const Tema = preload("res://scripts/tema.gd")

## Debajo de los botones de volver y del diario (que terminan en y = 216).
const ARRIBA := 236.0
const MARGEN := 20.0
const SEPARACION := 10.0
const SEGUNDOS_VISIBLE := 2.4
const SEGUNDOS_VISIBLE_GRANDE := 3.4
const COLOR_FONDO := Color("#15161a")
const COLOR_TEXTO := Color("#f4f1ea")
const ANCHO_BORDE := 10

## Cintas que todavía se ven, de arriba hacia abajo.
var _activas: Array[PanelContainer] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## «color» dice qué tipo de aviso es (el borde de la cinta). «grande» para los importantes
## (lo que hay que hacer al comenzar, el último turno): letra más grande y más tiempo.
func mostrar(texto: String, color: Color = Color.WHITE, grande: bool = false) -> void:
	if texto.is_empty():
		return
	var ancho := size.x - MARGEN * 2.0
	var cinta := PanelContainer.new()
	cinta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cinta.add_theme_stylebox_override("panel", _estilo(color))
	var texto_cinta := Label.new()
	texto_cinta.text = texto
	texto_cinta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto_cinta.custom_minimum_size.x = ancho - 24.0 - 20.0 - ANCHO_BORDE
	texto_cinta.add_theme_font_override("font", Tema.fuente(Tema.FUENTE_TITULO, 800))
	texto_cinta.add_theme_font_size_override("font_size", 44 if grande else 34)
	texto_cinta.add_theme_color_override("font_color", COLOR_TEXTO)
	cinta.add_child(texto_cinta)
	cinta.position = Vector2(MARGEN - 60.0, _altura_siguiente())
	cinta.size = Vector2(ancho, 0)
	cinta.modulate.a = 0.0
	add_child(cinta)
	_activas.append(cinta)
	cinta.reset_size()
	cinta.size.x = ancho

	var tween := cinta.create_tween()
	tween.set_parallel()
	tween.tween_property(cinta, "position:x", MARGEN, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(cinta, "modulate:a", 1.0, 0.2)
	tween.chain().tween_interval(SEGUNDOS_VISIBLE_GRANDE if grande else SEGUNDOS_VISIBLE)
	tween.chain().tween_property(cinta, "modulate:a", 0.0, 0.3)
	tween.parallel().tween_property(cinta, "position:x", MARGEN + 40.0, 0.3).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(_quitar.bind(cinta))


## La cinta: fondo oscuro casi opaco, esquinas apenas redondeadas, borde de color a la izquierda
## y una sombra corta (como las tarjetas de la introducción).
func _estilo(color: Color) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(COLOR_FONDO, 0.94)
	estilo.border_color = color
	estilo.border_width_left = ANCHO_BORDE
	estilo.corner_radius_top_left = 4
	estilo.corner_radius_bottom_left = 4
	estilo.corner_radius_top_right = 8
	estilo.corner_radius_bottom_right = 8
	estilo.content_margin_left = 24
	estilo.content_margin_right = 20
	estilo.content_margin_top = 14
	estilo.content_margin_bottom = 16
	estilo.shadow_color = Color(0, 0, 0, 0.45)
	estilo.shadow_size = 10
	estilo.shadow_offset = Vector2(0, 4)
	return estilo


## Dónde va la próxima cinta: debajo de la última que se ve.
func _altura_siguiente() -> float:
	var y := ARRIBA
	for c in _activas:
		y += c.size.y + SEPARACION
	return y


## Al irse una, las de abajo suben a ocupar su lugar.
func _quitar(cinta: PanelContainer) -> void:
	_activas.erase(cinta)
	cinta.queue_free()
	var y := ARRIBA
	for c in _activas:
		c.create_tween().tween_property(c, "position:y", y, 0.25).set_ease(Tween.EASE_OUT)
		y += c.size.y + SEPARACION
