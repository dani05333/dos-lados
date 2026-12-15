extends Control
## El diario en pantalla: un botón con un librito en la esquina (con un punto rojo si hay
## algo nuevo) y, al tocarlo, el diario con el estilo de la imagen de Gemini: un marco de
## metal con el emblema de alas arriba, un encabezado azul acero («DIARIO DE BATALLA»), una
## cinta con el nombre de la batalla y una hoja de papel con lo anotado, agrupado por fecha.
## Las unidades destruidas van en placas (azul si fue del enemigo, roja si fue tuya), lo que
## pasó en recuadros con letra de máquina, y la conclusión con el sello «INFORME».

const Tema = preload("res://scripts/tema.gd")
const Diario = preload("res://scripts/reglas/diario.gd")
const Marcos = preload("res://scripts/marcos.gd")

const ANCHO := 660.0
## Cuánto se mete el emblema dentro del marco.
const EMBLEMA_ADENTRO := 44.0
## Lo que la cinta deja a cada lado del texto, y el ancho que le queda al texto.
const MARGEN_CINTA := 60
const ANCHO_CINTA := 460.0
const PAPEL := Color("#e9dec2")
const PAPEL_RECUADRO := Color("#f1e8d1")
const BORDE_PAPEL := Color("#7a6a48")
const TINTA := Color("#2a2118")
const TINTA_SUAVE := Color("#6e624c")
const PESTANA := Color("#d8c79c")
const ACERO := Color("#3f5569")
const ACERO_CLARO := Color("#5d7690")
const ACERO_OSCURO := Color("#1d2833")
const PLACA_AZUL := Color("#2d4258")
const PLACA_ROJA := Color("#8e2e24")
const SELLO := Color(0.42, 0.38, 0.33, 0.75)
const ROJO := Color("#e5533d")

var diario: Diario
var textos: Dictionary = {}

var _boton: Button
var _velo: ColorRect
var _tarjeta: VBoxContainer
var _desplazable: ScrollContainer
var _lista: VBoxContainer
var _abierto: bool = false


func armar(el_diario: Diario, textos_diario: Dictionary, posicion_boton: Vector2, nombre_batalla: String = "") -> void:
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
	Marcos.boton_metal(_boton)
	_boton.custom_minimum_size = Vector2(88, 88)
	_boton.size = Vector2(88, 88)
	_boton.position = posicion_boton
	_boton.pressed.connect(abrir)
	_boton.draw.connect(_dibujar_icono)
	add_child(_boton)
	var libro := Marcos.icono("libro", 56)
	libro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	libro.offset_left = 14
	libro.offset_right = -14
	_boton.add_child(libro)

	# Los recuadros y placas de la hoja dejan pasar el dedo, para que se pueda deslizar la
	# lista empezando sobre ellos (en el iPhone, si no, se queda pegada).
	get_tree().node_added.connect(_dejar_pasar_toque)
	_armar_tarjeta(nombre_batalla)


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


## Al final de la batalla el diario se abre desde la tarjeta: el botoncito sobra.
func esconder_boton() -> void:
	_boton.visible = false


func esta_abierto() -> bool:
	return _abierto


func abrir() -> void:
	if _abierto:
		return
	_abierto = true
	# Por encima de todo lo demás de la pantalla (también del emblema de la tarjeta final).
	z_index = 10
	_llenar()
	diario.marcar_leido()
	_boton.queue_redraw()
	_velo.mouse_filter = Control.MOUSE_FILTER_STOP
	_ubicar()
	_tarjeta.visible = true
	_tarjeta.modulate.a = 0.0
	var arriba := _tarjeta.position.y
	_tarjeta.position.y = arriba + 60.0
	var tween := create_tween().set_parallel()
	tween.tween_property(_velo, "color:a", 0.65, 0.3)
	tween.tween_property(_tarjeta, "modulate:a", 1.0, 0.25)
	tween.tween_property(_tarjeta, "position:y", arriba, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func cerrar_hoja() -> void:
	if not _abierto:
		return
	_abierto = false
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tween := create_tween().set_parallel()
	tween.tween_property(_velo, "color:a", 0.0, 0.25)
	tween.tween_property(_tarjeta, "modulate:a", 0.0, 0.2)
	tween.tween_property(_tarjeta, "position:y", _tarjeta.position.y + 40.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(_esconder_tarjeta)


func _esconder_tarjeta() -> void:
	if not _abierto:
		_tarjeta.visible = false
		z_index = 0


func _toque_en_velo(evento: InputEvent) -> void:
	var boton := evento as InputEventMouseButton
	if boton != null and boton.pressed:
		cerrar_hoja()


# --- La tarjeta ---------------------------------------------------------------

func _armar_tarjeta(nombre_batalla: String) -> void:
	_tarjeta = VBoxContainer.new()
	_tarjeta.theme = Tema.crear(Tema.NEUTRO)
	_tarjeta.add_theme_constant_override("separation", -int(EMBLEMA_ADENTRO))
	_tarjeta.visible = false
	add_child(_tarjeta)
	var emblema := Marcos.emblema(ANCHO)
	# Adelante del marco, aunque va primero en la columna.
	emblema.z_index = 1
	_tarjeta.add_child(emblema)

	var marco := PanelContainer.new()
	marco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var estilo := Marcos.caja("panel")
	estilo.content_margin_left = 24
	estilo.content_margin_right = 24
	estilo.content_margin_top = 22
	estilo.content_margin_bottom = 24
	marco.add_theme_stylebox_override("panel", estilo)
	_tarjeta.add_child(marco)

	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 16)
	marco.add_child(columna)
	columna.add_child(_encabezado(nombre_batalla))

	var hoja := PanelContainer.new()
	hoja.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var papel := StyleBoxFlat.new()
	papel.bg_color = PAPEL
	papel.set_border_width_all(3)
	papel.border_color = BORDE_PAPEL
	papel.set_corner_radius_all(3)
	papel.content_margin_left = 18
	papel.content_margin_right = 12
	papel.content_margin_top = 16
	papel.content_margin_bottom = 16
	papel.shadow_color = Color(0, 0, 0, 0.45)
	papel.shadow_size = 6
	papel.shadow_offset = Vector2(0, 3)
	hoja.add_theme_stylebox_override("panel", papel)
	hoja.draw.connect(_remaches.bind(hoja))
	columna.add_child(hoja)

	_desplazable = ScrollContainer.new()
	_desplazable.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hoja.add_child(_desplazable)
	# Un margen a la derecha para que la barra de desplazamiento no tape lo escrito.
	var margen := MarginContainer.new()
	margen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margen.add_theme_constant_override("margin_right", 16)
	_desplazable.add_child(margen)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 12)
	margen.add_child(_lista)

	var cerrar := Button.new()
	cerrar.text = str(textos.get("cerrar", "Cerrar")).to_upper()
	Marcos.boton_dorado(cerrar, 42)
	cerrar.custom_minimum_size = Vector2(0, 88)
	cerrar.pressed.connect(cerrar_hoja)
	columna.add_child(cerrar)


## Encabezado azul acero con el título y, debajo, la cinta con el nombre de la batalla.
func _encabezado(nombre_batalla: String) -> Control:
	var placa := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = ACERO
	estilo.set_border_width_all(3)
	estilo.border_color = ACERO_OSCURO
	estilo.set_corner_radius_all(4)
	estilo.content_margin_top = 30
	estilo.content_margin_bottom = 10
	estilo.content_margin_left = 16
	estilo.content_margin_right = 16
	placa.add_theme_stylebox_override("panel", estilo)
	placa.draw.connect(func() -> void:
		# Un brillo arriba y una sombra abajo, como una chapa pulida.
		var ancho := placa.size.x
		for i in 14:
			placa.draw_rect(Rect2(3, 3 + i * 3, ancho - 6, 3), Color(ACERO_CLARO, 0.5 * (1.0 - i / 14.0)))
		placa.draw_rect(Rect2(3, placa.size.y - 18, ancho - 6, 15), Color(0, 0, 0, 0.18))
		_remaches(placa))

	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 6)
	placa.add_child(columna)

	var titulo := Label.new()
	titulo.text = str(textos.get("encabezado", "Diario de batalla")).to_upper()
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_override("font", Tema.fuente(Tema.FUENTE_TITULO, 800))
	titulo.add_theme_font_size_override("font_size", 64)
	titulo.add_theme_color_override("font_color", Marcos.TEXTO_CLARO)
	titulo.add_theme_color_override("font_outline_color", ACERO_OSCURO)
	titulo.add_theme_constant_override("outline_size", 10)
	titulo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	titulo.add_theme_constant_override("shadow_offset_y", 3)
	columna.add_child(titulo)

	var subtitulo := str(textos.get("subtitulo_sin_batalla", "Registro de operaciones"))
	if not nombre_batalla.is_empty():
		subtitulo = str(textos.get("subtitulo", "{batalla}")).format({"batalla": nombre_batalla})
	var cinta := PanelContainer.new()
	cinta.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var estilo_cinta := Marcos.caja("cinta_oscura")
	estilo_cinta.content_margin_left = MARGEN_CINTA
	estilo_cinta.content_margin_right = MARGEN_CINTA
	cinta.add_theme_stylebox_override("panel", estilo_cinta)
	var letras := Label.new()
	letras.text = subtitulo
	letras.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var fuente := Tema.fuente(Tema.FUENTE_TEXTO, 600)
	letras.add_theme_font_override("font", fuente)
	# Un nombre largo («Batalla de Suomussalmi») achica la letra en vez de ensanchar el diario.
	var tamano := 24
	while tamano > 16 and fuente.get_string_size(subtitulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano).x > ANCHO_CINTA:
		tamano -= 1
	letras.add_theme_font_size_override("font_size", tamano)
	# Con clip_text la etiqueta no pide ancho: se lo damos, sin pasar del de la cinta.
	letras.custom_minimum_size.x = minf(ANCHO_CINTA, ceilf(fuente.get_string_size(subtitulo, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano).x) + 2.0)
	letras.clip_text = true
	letras.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	letras.add_theme_color_override("font_color", Color("#efe2c4"))
	cinta.add_child(letras)
	columna.add_child(cinta)
	return placa


## Pone la tarjeta al centro, del alto de la pantalla.
## Usa el tamaño de este panel (que cubre la pantalla), y si la pantalla es angosta, achica
## el diario entero para que quepa a lo ancho.
func _ubicar() -> void:
	var pantalla := size
	var escala := minf(1.0, (pantalla.x - 20.0) / ANCHO)
	var alto := (pantalla.y - 40.0) / escala
	_tarjeta.custom_minimum_size = Vector2(ANCHO, alto)
	_tarjeta.size = Vector2(ANCHO, alto)
	_tarjeta.scale = Vector2(escala, escala)
	_tarjeta.position = Vector2((pantalla.x - ANCHO * escala) / 2.0, 20.0)


# --- Lo anotado ---------------------------------------------------------------

func _llenar() -> void:
	for hijo in _lista.get_children():
		hijo.queue_free()
	var grupos := diario.grupos()
	if grupos.is_empty():
		_lista.add_child(_texto(textos.get("vacio", ""), TINTA_SUAVE, Tema.FUENTE_TEXTO, 400, 26))
	for grupo: Array in grupos:
		var entradas: Array = grupo[1]
		var es_final := entradas.size() > 0 and str(entradas[0].get("tipo", "")) == Diario.FINAL
		_lista.add_child(_pestana(grupo[0], "bandera" if es_final else "calendario"))
		for e: Dictionary in entradas:
			match str(e.get("tipo", "")):
				Diario.DESTRUIDA:
					_lista.add_child(_placa(e["texto"], PLACA_AZUL, "explosion"))
				Diario.PERDIDA:
					_lista.add_child(_placa(e["texto"], PLACA_ROJA, "alerta"))
				Diario.FINAL:
					_lista.add_child(_recuadro(e["texto"], true))
				_:
					_lista.add_child(_recuadro(e["texto"], false))


## La fecha: una pestaña de papel con punta, con su ícono, y una línea hasta el borde.
func _pestana(texto: String, icono: String) -> Control:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 0)
	var pestana := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = PESTANA
	estilo.border_color = BORDE_PAPEL
	estilo.border_width_left = 2
	estilo.border_width_top = 2
	estilo.border_width_bottom = 2
	estilo.corner_radius_top_left = 3
	estilo.corner_radius_bottom_left = 3
	estilo.content_margin_left = 10
	estilo.content_margin_right = 6
	estilo.content_margin_top = 4
	estilo.content_margin_bottom = 4
	pestana.add_theme_stylebox_override("panel", estilo)
	var adentro := HBoxContainer.new()
	adentro.add_theme_constant_override("separation", 10)
	pestana.add_child(adentro)
	adentro.add_child(_dibujo_icono(icono, 28))
	adentro.add_child(_texto(texto, TINTA, Tema.FUENTE_TITULO, 700, 26, false))
	fila.add_child(pestana)

	# La punta de la pestaña y la línea que sigue.
	var linea := Control.new()
	linea.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linea.draw.connect(func() -> void:
		var alto := pestana.size.y
		var punta := PackedVector2Array([Vector2(0, 0), Vector2(22, alto / 2.0), Vector2(0, alto)])
		linea.draw_colored_polygon(punta, PESTANA)
		linea.draw_polyline(punta, BORDE_PAPEL, 2.0, true)
		linea.draw_line(Vector2(30, alto / 2.0), Vector2(linea.size.x - 4, alto / 2.0), Color(BORDE_PAPEL, 0.6), 2.0))
	fila.add_child(linea)
	return fila


## Una placa de color con un ícono: «Unidad enemiga destruida» o «Perdiste una unidad».
func _placa(texto: String, color: Color, icono: String) -> Control:
	var placa := PanelContainer.new()
	placa.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = color
	estilo.set_border_width_all(3)
	estilo.border_color = color.darkened(0.55)
	estilo.set_corner_radius_all(5)
	estilo.content_margin_left = 12
	estilo.content_margin_right = 18
	estilo.content_margin_top = 5
	estilo.content_margin_bottom = 5
	estilo.shadow_color = Color(0, 0, 0, 0.3)
	estilo.shadow_size = 3
	estilo.shadow_offset = Vector2(0, 2)
	placa.add_theme_stylebox_override("panel", estilo)
	placa.draw.connect(func() -> void:
		# Un filo claro por dentro del borde.
		placa.draw_rect(Rect2(Vector2(5, 5), placa.size - Vector2(10, 10)), Color(1, 1, 1, 0.16), false, 1.5))
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	placa.add_child(fila)
	fila.add_child(_dibujo_icono(icono, 30))
	var letras := _texto(texto, Marcos.TEXTO_CLARO, Tema.FUENTE_TITULO, 700, 27, false)
	letras.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	letras.add_theme_constant_override("shadow_offset_y", 2)
	fila.add_child(letras)
	return placa


## Un recuadro con lo que pasó, en letra de máquina. El de la conclusión lleva el sello.
func _recuadro(texto: String, con_sello: bool) -> Control:
	var caja := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = PAPEL_RECUADRO
	estilo.set_border_width_all(2)
	estilo.border_color = Color(BORDE_PAPEL, 0.8)
	estilo.set_corner_radius_all(2)
	estilo.content_margin_left = 14
	estilo.content_margin_right = 14
	estilo.content_margin_top = 42 if con_sello else 10
	estilo.content_margin_bottom = 12
	caja.add_theme_stylebox_override("panel", estilo)
	var letras := _texto(texto, TINTA, Tema.FUENTE_MAQUINA, 400, 24)
	letras.add_theme_constant_override("line_spacing", 0)
	caja.add_child(letras)
	if con_sello:
		var fuente := Tema.fuente(Tema.FUENTE_TITULO, 800)
		var palabra := str(textos.get("informe", "Informe")).to_upper()
		caja.draw.connect(func() -> void:
			var tamano := 24
			var medida := fuente.get_string_size(palabra, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano)
			var rect := Rect2(Vector2(-10, -medida.y / 2.0 - 4), Vector2(medida.x + 20, medida.y + 6))
			caja.draw_set_transform(Vector2(caja.size.x - medida.x - 34, 20), 0.12, Vector2.ONE)
			caja.draw_rect(rect, SELLO, false, 2.5)
			caja.draw_rect(rect.grow(-4), Color(SELLO, 0.5), false, 1.0)
			caja.draw_string(fuente, Vector2(0, medida.y * 0.3), palabra, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano, SELLO)
			caja.draw_set_transform(Vector2.ZERO))
	return caja


func _texto(contenido: String, color: Color, fuente: String, grosor: int, tamano: int, ajustar: bool = true) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = contenido
	if ajustar:
		etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		etiqueta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		etiqueta.custom_minimum_size = Vector2(80, 0)
	etiqueta.add_theme_font_override("font", Tema.fuente(fuente, grosor))
	etiqueta.add_theme_font_size_override("font_size", tamano)
	etiqueta.add_theme_color_override("font_color", color)
	return etiqueta


# --- Íconos -------------------------------------------------------------------

## «calendario» es de la hoja de íconos; la bandera, la explosión y la alerta se dibujan aquí.
func _dibujo_icono(nombre: String, lado: float) -> Control:
	if nombre == "calendario":
		return Marcos.icono("calendario", lado)
	var dibujo := Control.new()
	dibujo.custom_minimum_size = Vector2(lado, lado)
	dibujo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dibujo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dibujo.draw.connect(_dibujar_simbolo.bind(dibujo, nombre, lado))
	return dibujo


func _dibujar_simbolo(dibujo: Control, nombre: String, l: float) -> void:
	var c := dibujo.size / 2.0
	match nombre:
		"explosion":
			_estallido(dibujo, c, l * 0.5, l * 0.24, Color("#f2c14e"), Color("#5a2a08"))
			_estallido(dibujo, c, l * 0.28, l * 0.13, Color("#fff1b8"), Color(0, 0, 0, 0))
		"alerta":
			var t := PackedVector2Array([Vector2(c.x, 2), Vector2(l - 1, l - 3), Vector2(1, l - 3)])
			dibujo.draw_colored_polygon(t, Color("#f2c14e"))
			t.append(t[0])
			dibujo.draw_polyline(t, Color("#4a1a08"), 2.0, true)
			dibujo.draw_line(Vector2(c.x, l * 0.36), Vector2(c.x, l * 0.66), Color("#2b1a06"), 3.5)
			dibujo.draw_circle(Vector2(c.x, l * 0.8), 2.2, Color("#2b1a06"))
		"bandera":
			# Bandera a cuadros, como la de una meta.
			dibujo.draw_line(Vector2(4, 2), Vector2(4, l), TINTA, 2.5)
			var casilla := (l - 10.0) / 4.0
			for fila in 3:
				for col in 4:
					var color := TINTA if (fila + col) % 2 == 0 else Color("#f4ecd6")
					dibujo.draw_rect(Rect2(6 + col * casilla, 3 + fila * casilla, casilla, casilla), color)
			dibujo.draw_rect(Rect2(6, 3, casilla * 4, casilla * 3), TINTA, false, 1.5)


func _estallido(lienzo: CanvasItem, c: Vector2, afuera: float, adentro: float, relleno: Color, borde: Color) -> void:
	var puntas := PackedVector2Array()
	for k in 16:
		var a := -PI / 2.0 + k * TAU / 16.0
		var r := afuera if k % 2 == 0 else adentro
		if k % 4 == 2:
			r *= 0.8
		puntas.append(c + Vector2(cos(a), sin(a)) * r)
	lienzo.draw_colored_polygon(puntas, relleno)
	if borde.a > 0.0:
		puntas.append(puntas[0])
		lienzo.draw_polyline(puntas, borde, 1.5, true)


## Cuatro remaches en las esquinas de «caja».
func _remaches(caja: Control) -> void:
	for esquina: Vector2 in [Vector2(11, 11), Vector2(caja.size.x - 11, 11), Vector2(11, caja.size.y - 11), caja.size - Vector2(11, 11)]:
		caja.draw_circle(esquina, 5.0, Color("#3a342b"))
		caja.draw_circle(esquina - Vector2(1.2, 1.2), 2.0, Color("#a49a86"))


## El punto rojo si hay algo sin leer (el librito es un ícono dentro del botón).
func _dibujar_icono() -> void:
	if diario != null and diario.sin_leer > 0:
		var punto := Vector2(_boton.size.x - 8, 8)
		_boton.draw_circle(punto, 13.0, Color("#16130e"))
		_boton.draw_circle(punto, 11.0, ROJO)


func _dejar_pasar_toque(nodo: Node) -> void:
	if nodo is Control and _desplazable != null and _desplazable.is_ancestor_of(nodo):
		var control := nodo as Control
		if control.mouse_filter == Control.MOUSE_FILTER_STOP:
			control.mouse_filter = Control.MOUSE_FILTER_PASS
