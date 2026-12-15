extends Control
## Avisos de la batalla, en el estilo de la tarjeta del objetivo (imagen de Gemini): una placa
## de metal con borde de bronce, del ancho de su texto, con los nombres y números en color
## (dorado si es bueno o neutro, rojo si es malo). Entra deslizándose, espera y se va.
## Si llegan varios juntos, se apilan uno debajo del otro y se reacomodan al irse.
## Van debajo de la tarjeta del objetivo (abierta o achicada).
## No ataja toques: se puede seguir jugando mientras se ven. Se usa en la batalla 2D y en la 3D.

const Tema = preload("res://scripts/tema.gd")
const Marcos = preload("res://scripts/marcos.gd")

## Si no hay tarjeta del objetivo: debajo de los botones de volver y del diario (y = 216).
const ARRIBA := 236.0
const MARGEN := 20.0
const SEPARACION := 10.0
const SEGUNDOS_VISIBLE := 2.4
const SEGUNDOS_VISIBLE_GRANDE := 3.4
const ORO := Color("#e7c27d")

## Devuelve hasta dónde llega lo de arriba (la tarjeta del objetivo). Si no, ARRIBA.
var borde_de_arriba: Callable

## Placas que todavía se ven, de arriba hacia abajo.
var _activas: Array[PanelContainer] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## «texto» puede traer partes en color (bbcode, como lo arma la batalla). «color» dice qué tipo
## de aviso es: el color de esas partes (si es blanco, dorado), y del texto entero si no trae
## ninguna. «grande» para los importantes: letra más grande y más tiempo.
func mostrar(texto: String, color: Color = Color.WHITE, grande: bool = false) -> void:
	if texto.is_empty():
		return
	if color != Color.WHITE and not "[color" in texto:
		texto = "[color=#%s]%s[/color]" % [color.to_html(false), texto]
	var ancho_maximo := size.x - MARGEN * 2.0
	var placa := PanelContainer.new()
	placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var caja := Marcos.caja("panel")
	caja.content_margin_left = 44
	caja.content_margin_right = 44
	caja.content_margin_top = 22
	caja.content_margin_bottom = 24
	placa.add_theme_stylebox_override("panel", caja)
	var letras := RichTextLabel.new()
	letras.mouse_filter = Control.MOUSE_FILTER_IGNORE
	letras.bbcode_enabled = true
	letras.fit_content = true
	letras.scroll_active = false
	letras.autowrap_mode = TextServer.AUTOWRAP_OFF
	letras.add_theme_font_override("normal_font", Tema.fuente(Tema.FUENTE_TEXTO, 600))
	letras.add_theme_font_size_override("normal_font_size", 36 if grande else 30)
	letras.add_theme_color_override("default_color", Marcos.TEXTO_CLARO)
	letras.text = texto
	placa.add_child(letras)
	# El ancho justo del texto; si no cabe en una línea, se parte en varias.
	var ancho_texto := letras.get_content_width() + 4.0
	var sobra := caja.content_margin_left + caja.content_margin_right
	if ancho_texto + sobra > ancho_maximo:
		letras.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ancho_texto = ancho_maximo - sobra
	letras.custom_minimum_size.x = ancho_texto
	placa.position = Vector2(MARGEN - 60.0, _altura_siguiente())
	placa.modulate.a = 0.0
	add_child(placa)
	_activas.append(placa)
	placa.reset_size()

	var tween := placa.create_tween()
	tween.set_parallel()
	tween.tween_property(placa, "position:x", MARGEN, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(placa, "modulate:a", 1.0, 0.2)
	tween.chain().tween_interval(SEGUNDOS_VISIBLE_GRANDE if grande else SEGUNDOS_VISIBLE)
	tween.chain().tween_property(placa, "modulate:a", 0.0, 0.3)
	tween.parallel().tween_property(placa, "position:x", MARGEN + 40.0, 0.3).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(_quitar.bind(placa))


## Cuando cambia lo de arriba (se abre o se achica la tarjeta del objetivo), se acomodan.
func reacomodar() -> void:
	var y := _arriba()
	for p in _activas:
		p.create_tween().tween_property(p, "position:y", y, 0.25).set_ease(Tween.EASE_OUT)
		y += p.size.y + SEPARACION


func _arriba() -> float:
	if borde_de_arriba.is_valid():
		return float(borde_de_arriba.call()) + SEPARACION + 6.0
	return ARRIBA


## Dónde va la próxima placa: debajo de la última que se ve.
func _altura_siguiente() -> float:
	var y := _arriba()
	for p in _activas:
		y += p.size.y + SEPARACION
	return y


## Al irse una, las de abajo suben a ocupar su lugar.
func _quitar(placa: PanelContainer) -> void:
	_activas.erase(placa)
	placa.queue_free()
	reacomodar()
