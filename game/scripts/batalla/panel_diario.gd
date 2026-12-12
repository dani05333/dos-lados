extends Control
## El diario en pantalla: un botón con un librito en la esquina (con un punto rojo si hay
## algo nuevo) y una hoja de papel que se desliza desde la izquierda al tocarlo.

const Tema = preload("res://scripts/tema.gd")
const Diario = preload("res://scripts/reglas/diario.gd")

const PAPEL := Color("#f4f1ea")
const TINTA := Color("#2a2620")
const TINTA_SUAVE := Color("#7a6f60")
const ROJO := Color("#e5533d")
const ANCHO_HOJA := 600.0

var diario: Diario
var textos: Dictionary = {}

var _boton: Button
var _velo: ColorRect
var _hoja: PanelContainer
var _lista: VBoxContainer
var _abierto: bool = false


func armar(el_diario: Diario, textos_diario: Dictionary, posicion_boton: Vector2) -> void:
	diario = el_diario
	textos = textos_diario
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_velo = ColorRect.new()
	_velo.color = Color(0, 0, 0, 0)
	_velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_velo.gui_input.connect(_toque_en_velo)
	add_child(_velo)

	_boton = Button.new()
	_boton.theme = Tema.crear(Tema.NEUTRO)
	_boton.theme_type_variation = "BotonSecundario"
	_boton.custom_minimum_size = Vector2(88, 88)
	_boton.size = Vector2(88, 88)
	_boton.position = posicion_boton
	_boton.pressed.connect(abrir)
	_boton.draw.connect(_dibujar_icono)
	add_child(_boton)

	_hoja = PanelContainer.new()
	var caja := StyleBoxFlat.new()
	caja.bg_color = PAPEL
	caja.set_corner_radius_all(6)
	caja.set_content_margin_all(32)
	caja.shadow_color = Color(0, 0, 0, 0.4)
	caja.shadow_size = 16
	_hoja.add_theme_stylebox_override("panel", caja)
	_hoja.position = Vector2(-ANCHO_HOJA - 40, 20)
	_hoja.size = Vector2(ANCHO_HOJA, get_viewport_rect().size.y - 40)
	add_child(_hoja)

	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 20)
	_hoja.add_child(columna)

	var titulo := Label.new()
	titulo.text = textos.get("titulo", "Diario")
	titulo.add_theme_font_override("font", Tema.fuente(Tema.FUENTE_TITULO, 800))
	titulo.add_theme_font_size_override("font_size", 56)
	titulo.add_theme_color_override("font_color", TINTA)
	columna.add_child(titulo)

	var desplazable := ScrollContainer.new()
	desplazable.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desplazable.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columna.add_child(desplazable)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 14)
	desplazable.add_child(_lista)

	var cerrar := Button.new()
	cerrar.theme = Tema.crear(Tema.NEUTRO)
	cerrar.text = "Cerrar"
	cerrar.custom_minimum_size = Vector2(0, 96)
	cerrar.pressed.connect(cerrar_hoja)
	columna.add_child(cerrar)


## Llamar después de anotar algo: actualiza el punto rojo (y la hoja, si está abierta).
func actualizar() -> void:
	_boton.queue_redraw()
	if _abierto:
		_llenar()
		diario.marcar_leido()
	elif diario.sin_leer > 0:
		# Un saltito para que se note que hay algo nuevo.
		_boton.pivot_offset = _boton.size / 2.0
		var tween := _boton.create_tween()
		tween.tween_property(_boton, "scale", Vector2(1.15, 1.15), 0.12)
		tween.tween_property(_boton, "scale", Vector2.ONE, 0.2)


func esta_abierto() -> bool:
	return _abierto


func abrir() -> void:
	if _abierto:
		return
	_abierto = true
	_llenar()
	diario.marcar_leido()
	_boton.queue_redraw()
	_velo.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween := create_tween().set_parallel()
	tween.tween_property(_velo, "color:a", 0.5, 0.3)
	tween.tween_property(_hoja, "position:x", 20.0, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func cerrar_hoja() -> void:
	if not _abierto:
		return
	_abierto = false
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tween := create_tween().set_parallel()
	tween.tween_property(_velo, "color:a", 0.0, 0.25)
	tween.tween_property(_hoja, "position:x", -ANCHO_HOJA - 40, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)


func _toque_en_velo(evento: InputEvent) -> void:
	var boton := evento as InputEventMouseButton
	if boton != null and boton.pressed:
		cerrar_hoja()


func _llenar() -> void:
	for hijo in _lista.get_children():
		hijo.queue_free()
	var grupos := diario.por_turno()
	if grupos.is_empty():
		_lista.add_child(_texto(textos.get("vacio", ""), TINTA_SUAVE, Tema.FUENTE_TEXTO, 28))
	for grupo: Array in grupos:
		var turno: String = textos.get("turno", "Turno {n}")
		_lista.add_child(_texto(turno.format({"n": grupo[0]}), TINTA_SUAVE, Tema.FUENTE_TITULO, 30))
		for linea: String in grupo[1]:
			_lista.add_child(_texto(linea, TINTA, Tema.FUENTE_MAQUINA, 28))


func _texto(contenido: String, color: Color, fuente: String, tamano: int) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = contenido
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.custom_minimum_size = Vector2(ANCHO_HOJA - 80, 0)
	etiqueta.add_theme_font_override("font", Tema.fuente(fuente, 700 if fuente == Tema.FUENTE_TITULO else 400))
	etiqueta.add_theme_font_size_override("font_size", tamano)
	etiqueta.add_theme_color_override("font_color", color)
	return etiqueta


## Un librito abierto dibujado con líneas, y el punto rojo si hay algo sin leer.
func _dibujar_icono() -> void:
	var c := _boton.size / 2.0
	var tinta := Color.WHITE
	var izquierda := PackedVector2Array([c + Vector2(-2, -14), c + Vector2(-24, -18), c + Vector2(-24, 16), c + Vector2(-2, 20)])
	var derecha := PackedVector2Array([c + Vector2(2, -14), c + Vector2(24, -18), c + Vector2(24, 16), c + Vector2(2, 20)])
	_boton.draw_colored_polygon(izquierda, Color(1, 1, 1, 0.15))
	_boton.draw_colored_polygon(derecha, Color(1, 1, 1, 0.15))
	izquierda.append(izquierda[0])
	derecha.append(derecha[0])
	_boton.draw_polyline(izquierda, tinta, 3.0, true)
	_boton.draw_polyline(derecha, tinta, 3.0, true)
	for i in 3:
		var y := -6.0 + i * 8.0
		_boton.draw_line(c + Vector2(-19, y - 2), c + Vector2(-7, y), tinta, 2.0)
		_boton.draw_line(c + Vector2(7, y), c + Vector2(19, y - 2), tinta, 2.0)
	if diario != null and diario.sin_leer > 0:
		_boton.draw_circle(Vector2(_boton.size.x - 14, 14), 11.0, ROJO)
