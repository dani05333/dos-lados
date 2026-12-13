extends PanelContainer
## La tarjeta de abajo con los datos de la unidad tocada (tuya o enemiga), estilo noticiero:
## fondo oscuro, borde de color a la izquierda (dorado si es tuya, rojo si es enemiga),
## el nombre grande, y ataque, defensa y vida como tres cifras con su barrita de vida.
## Los textos vienen de data/textos_batalla.json («ficha»). Se usa en la 2D y en la 3D.

const Tema = preload("res://scripts/tema.gd")

const COLOR_FONDO := Color("#15161a")
const COLOR_TUYA := Color("#ffd34d")
const COLOR_ENEMIGA := Color("#e5533d")
const COLOR_SUAVE := Color("#c3c6cc")
const COLOR_VIDA_FONDO := Color("#383b41")

var _textos: Dictionary = {}
var _estilo: StyleBoxFlat
var _nombre: Label
var _bando: Label
var _ataque: Label
var _defensa: Label
var _vida: Label
var _barra_vida: ColorRect
var _barra_fondo: ColorRect
var _movimiento: Label


func armar(textos: Dictionary) -> void:
	_textos = textos
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_estilo = StyleBoxFlat.new()
	_estilo.bg_color = Color(COLOR_FONDO, 0.95)
	_estilo.border_width_left = 10
	_estilo.border_color = COLOR_TUYA
	_estilo.corner_radius_top_left = 4
	_estilo.corner_radius_bottom_left = 4
	_estilo.corner_radius_top_right = 10
	_estilo.corner_radius_bottom_right = 10
	_estilo.content_margin_left = 26
	_estilo.content_margin_right = 24
	_estilo.content_margin_top = 16
	_estilo.content_margin_bottom = 18
	_estilo.shadow_color = Color(0, 0, 0, 0.45)
	_estilo.shadow_size = 10
	_estilo.shadow_offset = Vector2(0, 4)
	add_theme_stylebox_override("panel", _estilo)

	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 10)
	add_child(columna)

	# Arriba: «Tanques» grande y, a la derecha, el país.
	var arriba := HBoxContainer.new()
	columna.add_child(arriba)
	_nombre = _etiqueta(Tema.fuente(Tema.FUENTE_TITULO, 800), 44, Color.WHITE)
	_nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arriba.add_child(_nombre)
	_bando = _etiqueta(Tema.fuente(Tema.FUENTE_TEXTO, 600), 26, COLOR_SUAVE)
	_bando.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	arriba.add_child(_bando)

	# Las tres cifras.
	var cifras := HBoxContainer.new()
	cifras.add_theme_constant_override("separation", 28)
	columna.add_child(cifras)
	_ataque = _cifra(cifras, _textos.get("ataque", ""))
	_defensa = _cifra(cifras, _textos.get("defensa", ""))
	_vida = _cifra(cifras, _textos.get("vida", ""), true)

	_movimiento = _etiqueta(Tema.fuente(Tema.FUENTE_TEXTO, 400), 26, COLOR_SUAVE)
	_movimiento.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	columna.add_child(_movimiento)
	visible = false


## «tuya»: si es del jugador (borde dorado) o enemiga (borde rojo).
func mostrar(unidad: Variant, nombre_bando: String, tuya: bool) -> void:
	_estilo.border_color = COLOR_TUYA if tuya else COLOR_ENEMIGA
	_nombre.text = unidad.tipo.get("nombre", "")
	_bando.text = nombre_bando
	_ataque.text = str(unidad.valor("ataque"))
	_defensa.text = str(unidad.valor("defensa"))
	_vida.text = str(_textos.get("vida_valor", "{vida}/{maximo}")).format({
		"vida": unidad.vida, "maximo": unidad.vida_maxima()})
	var parte := clampf(float(unidad.vida) / maxf(1.0, float(unidad.vida_maxima())), 0.0, 1.0)
	_barra_vida.color = Color("#5fd35f") if parte > 0.35 else COLOR_ENEMIGA
	_barra_vida.size = Vector2(_barra_fondo.custom_minimum_size.x * parte, 10)
	var alcance: int = unidad.valor("alcance")
	_movimiento.text = str(_textos.get("movimiento", "")).format({"n": unidad.puntos_de_movimiento()}) \
		+ " · " + str(_textos.get("alcance_1" if alcance <= 1 else "alcance_n", "")).format({"n": alcance})
	if not visible:
		visible = true
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.15)


func ocultar() -> void:
	visible = false


## Una cifra con su nombre arriba («Ataque» chico, «7» grande). Con «con_barra», además
## una barrita de vida debajo. Devuelve la etiqueta de la cifra.
func _cifra(padre: Container, nombre: String, con_barra: bool = false) -> Label:
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 0)
	padre.add_child(caja)
	caja.add_child(_etiqueta(Tema.fuente(Tema.FUENTE_TEXTO, 600), 26, COLOR_SUAVE, nombre))
	var cifra := _etiqueta(Tema.fuente(Tema.FUENTE_TITULO, 800), 48, Color.WHITE)
	caja.add_child(cifra)
	if con_barra:
		_barra_fondo = ColorRect.new()
		_barra_fondo.color = COLOR_VIDA_FONDO
		_barra_fondo.custom_minimum_size = Vector2(120, 10)
		_barra_fondo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		caja.add_child(_barra_fondo)
		_barra_vida = ColorRect.new()
		_barra_vida.size = Vector2(120, 10)
		_barra_fondo.add_child(_barra_vida)
	return cifra


func _etiqueta(fuente: Font, tamano: int, color: Color, texto: String = "") -> Label:
	var e := Label.new()
	e.text = texto
	e.add_theme_font_override("font", fuente)
	e.add_theme_font_size_override("font_size", tamano)
	e.add_theme_color_override("font_color", color)
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return e
