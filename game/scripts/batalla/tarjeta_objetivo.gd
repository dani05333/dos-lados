extends Control
## La tarjeta del objetivo principal, arriba del mapa (como la imagen de Gemini): un panel de
## metal con la plaquita «OBJETIVO PRINCIPAL», una radio de campaña, el texto del objetivo con
## los lugares y los turnos en dorado, el reloj con los turnos que quedan, una X y la pestaña
## «Toca para minimizar». Se achica sola a los pocos segundos, para no tapar el mapa: queda una
## plaquita chica con los turnos que quedan, que al tocarla vuelve a abrir la tarjeta.
## Los textos vienen de data/textos_batalla.json («objetivo»).

const Tema = preload("res://scripts/tema.gd")
const Marcos = preload("res://scripts/marcos.gd")

## Avisa que cambió lo que ocupa (abierta, achicada), para que los avisos se pongan debajo.
signal cambio_tamano

## Debajo de los botones de volver, del diario y del sonido (que terminan en y = 216).
const ARRIBA := 230.0
## Dónde empieza de verdad: ARRIBA, o más abajo si la plaquita de los bandos es más alta (ver batalla.gd).
var arriba: float = ARRIBA
const MARGEN := 20.0
## Si nadie la toca, se achica sola después de esto.
const SEGUNDOS_ABIERTA := 7.0
const BRONCE := Color("#b08a4f")
const ORO := Color("#e7c27d")
const COLOR_PLACA := Color("#2a2e32")

var _textos: Dictionary = {}
var _tarjeta: VBoxContainer
var _texto: RichTextLabel
var _turnos: Label
var _plaquita: Button
var _turnos_plaquita: Label
var _abierta := false
var _quedan := 0
var _animacion: Tween
var _espera: SceneTreeTimer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## «texto»: lo que hay que hacer. «lugares»: nombres que van en dorado. «quedan»: turnos.
func armar(textos: Dictionary, texto: String, lugares: Array, quedan: int) -> void:
	_textos = textos
	_quedan = quedan
	_armar_tarjeta(resaltar(texto, lugares, ORO))
	_armar_plaquita()
	_poner_turnos(quedan)
	_tarjeta.visible = false
	_plaquita.visible = false


## Muestra la tarjeta entrando desde arriba; si «sola» es true, se achica sola después.
func abrir(sola: bool = true) -> void:
	_abierta = true
	_plaquita.visible = false
	_tarjeta.visible = true
	_tarjeta.reset_size()
	_tarjeta.size.x = size.x - MARGEN * 2.0
	_tarjeta.position = Vector2(MARGEN, arriba - 30.0)
	_tarjeta.modulate.a = 0.0
	_animar()
	_animacion.set_parallel()
	_animacion.tween_property(_tarjeta, "position:y", arriba, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_animacion.tween_property(_tarjeta, "modulate:a", 1.0, 0.25)
	cambio_tamano.emit()
	if sola:
		var espera := get_tree().create_timer(SEGUNDOS_ABIERTA)
		_espera = espera
		espera.timeout.connect(func() -> void:
			if _espera == espera and _abierta:
				minimizar())


## Deja solo la plaquita chica.
func minimizar() -> void:
	if not _abierta:
		return
	_abierta = false
	_espera = null
	_animar()
	_animacion.tween_property(_tarjeta, "modulate:a", 0.0, 0.18)
	_animacion.tween_callback(func() -> void: _tarjeta.visible = false)
	_plaquita.visible = true
	_plaquita.modulate.a = 0.0
	_plaquita.create_tween().tween_property(_plaquita, "modulate:a", 1.0, 0.2)
	cambio_tamano.emit()


## Sin abrirla: solo la plaquita chica (después del tutorial).
func mostrar_achicada() -> void:
	if _abierta or _plaquita.visible:
		return
	_plaquita.visible = true
	_plaquita.modulate.a = 0.0
	_plaquita.create_tween().tween_property(_plaquita, "modulate:a", 1.0, 0.25)
	cambio_tamano.emit()


func esta_abierta() -> bool:
	return _abierta


## Los turnos que quedan, en la tarjeta y en la plaquita.
func poner_turnos(quedan: int) -> void:
	_poner_turnos(quedan)


## Hasta dónde llega lo que se ve (para poner los avisos debajo).
func borde_abajo() -> float:
	if _abierta:
		return arriba + _tarjeta.get_combined_minimum_size().y
	if _plaquita.visible:
		return arriba + _plaquita.get_combined_minimum_size().y
	return arriba


## Pone en dorado (o en «color») los nombres de «lugares» que aparezcan en «texto», y las
## cantidades de turnos («9 turnos»). Devuelve texto para un RichTextLabel (bbcode).
static func resaltar(texto: String, lugares: Array, color: Color) -> String:
	var nombres: Array[String] = []
	for l in lugares:
		if not str(l).is_empty():
			nombres.append(str(l))
	nombres.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	var turnos := RegEx.create_from_string("^\\d+ turnos?")
	var abre := "[color=#%s]" % color.to_html(false)
	var salida := ""
	var i := 0
	while i < texto.length():
		var largo := 0
		if i == 0 or not _es_letra(texto[i - 1]):
			var hallado := turnos.search(texto.substr(i))
			if hallado != null:
				largo = hallado.get_string().length()
			else:
				for n in nombres:
					if texto.substr(i, n.length()) == n:
						largo = n.length()
						break
			var fin := i + largo
			if largo > 0 and fin < texto.length() and _es_letra(texto[fin]):
				largo = 0
		if largo > 0:
			# Sin cortes de línea adentro («9 turnos» va junto).
			salida += abre + _escapar(texto.substr(i, largo)).replace(" ", "\u00a0") + "[/color]"
			i += largo
		else:
			salida += _escapar(texto[i])
			i += 1
	return salida


static func _es_letra(c: String) -> bool:
	return c.to_upper() != c.to_lower() or c.is_valid_int()


static func _escapar(t: String) -> String:
	return t.replace("[", "[lb]")


func _animar() -> void:
	if _animacion != null:
		_animacion.kill()
	_animacion = create_tween()


func _poner_turnos(quedan: int) -> void:
	_quedan = quedan
	var clave := "turno_1" if quedan == 1 else "turnos"
	var texto := str(_textos.get(clave, "{n} turnos")).format({"n": quedan})
	if _turnos != null:
		_turnos.text = texto
		_turnos.visible = quedan > 0
	if _turnos_plaquita != null:
		_turnos_plaquita.text = texto
		_turnos_plaquita.visible = quedan > 0


func _armar_tarjeta(texto_bbcode: String) -> void:
	_tarjeta = VBoxContainer.new()
	_tarjeta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tarjeta.add_theme_constant_override("separation", -24)
	add_child(_tarjeta)

	# La plaquita del título, montada sobre el borde de arriba del panel.
	var titulo := _placa(true)
	titulo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	titulo.z_index = 1
	var fila := titulo.get_child(0)
	fila.add_child(Marcos.icono("mira", 34))
	fila.add_child(_etiqueta(str(_textos.get("titulo", "Objetivo principal")).to_upper(),
		Tema.fuente(Tema.FUENTE_TEXTO, 700), 30, ORO))
	var con_sangria := MarginContainer.new()
	con_sangria.mouse_filter = Control.MOUSE_FILTER_IGNORE
	con_sangria.add_theme_constant_override("margin_left", 52)
	con_sangria.add_child(titulo)
	_tarjeta.add_child(con_sangria)

	# El panel: tocarlo en cualquier parte lo achica.
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var caja := Marcos.caja("panel")
	caja.content_margin_top += 18
	caja.content_margin_bottom += 14
	panel.add_theme_stylebox_override("panel", caja)
	panel.gui_input.connect(_al_tocar_tarjeta)
	_tarjeta.add_child(panel)
	var fila_panel := HBoxContainer.new()
	fila_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila_panel.add_theme_constant_override("separation", 18)
	panel.add_child(fila_panel)

	var radio := Control.new()
	radio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radio.custom_minimum_size = Vector2(110, 130)
	radio.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	radio.draw.connect(_dibujar_radio.bind(radio))
	fila_panel.add_child(radio)

	var columna := VBoxContainer.new()
	columna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columna.add_theme_constant_override("separation", 10)
	fila_panel.add_child(columna)
	_texto = RichTextLabel.new()
	_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texto.bbcode_enabled = true
	_texto.fit_content = true
	_texto.scroll_active = false
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.add_theme_font_override("normal_font", Tema.fuente(Tema.FUENTE_TEXTO, 600))
	_texto.add_theme_font_size_override("normal_font_size", 31)
	_texto.add_theme_color_override("default_color", Marcos.TEXTO_CLARO)
	_texto.add_theme_constant_override("line_separation", 2)
	_texto.text = texto_bbcode
	columna.add_child(_texto)
	var fila_turnos := HBoxContainer.new()
	fila_turnos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila_turnos.add_theme_constant_override("separation", 8)
	columna.add_child(fila_turnos)
	fila_turnos.add_child(Marcos.icono("reloj", 40))
	_turnos = _etiqueta("", Tema.fuente(Tema.FUENTE_TEXTO, 700), 32, ORO)
	fila_turnos.add_child(_turnos)

	var cerrar := Button.new()
	cerrar.flat = true
	cerrar.focus_mode = Control.FOCUS_NONE
	cerrar.custom_minimum_size = Vector2(56, 56)
	cerrar.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	cerrar.draw.connect(func() -> void:
		var c := cerrar.size / 2.0
		for s in [-1.0, 1.0]:
			cerrar.draw_line(c + Vector2(-13, -13 * s), c + Vector2(13, 13 * s), Marcos.TEXTO_SUAVE, 4.0, true))
	cerrar.pressed.connect(minimizar)
	fila_panel.add_child(cerrar)

	# La pestaña de abajo, colgando del panel.
	var pestana := Button.new()
	pestana.focus_mode = Control.FOCUS_NONE
	pestana.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var estilo := _estilo_placa(false)
	estilo.corner_radius_top_left = 0
	estilo.corner_radius_top_right = 0
	estilo.content_margin_left = 54
	estilo.content_margin_right = 26
	for nombre in ["normal", "hover", "pressed", "focus"]:
		pestana.add_theme_stylebox_override(nombre, estilo)
	pestana.text = str(_textos.get("minimizar", "Toca para minimizar"))
	pestana.add_theme_font_override("font", Tema.fuente(Tema.FUENTE_TEXTO, 600))
	pestana.add_theme_font_size_override("font_size", 26)
	for nombre in ["font_color", "font_hover_color", "font_pressed_color"]:
		pestana.add_theme_color_override(nombre, Marcos.TEXTO_SUAVE)
	pestana.draw.connect(func() -> void:
		_triangulo(pestana, Vector2(32, pestana.size.y / 2.0), true, ORO))
	pestana.pressed.connect(minimizar)
	var pestana_abajo := MarginContainer.new()
	pestana_abajo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pestana_abajo.add_theme_constant_override("margin_top", 18)
	pestana_abajo.add_child(pestana)
	_tarjeta.add_child(pestana_abajo)
	pestana_abajo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER


## Achicada: «⊙ OBJETIVO · ⌛ 9 turnos ▾». Al tocarla se abre la tarjeta.
func _armar_plaquita() -> void:
	_plaquita = Button.new()
	_plaquita.focus_mode = Control.FOCUS_NONE
	var estilo := _estilo_placa(true)
	estilo.content_margin_right = 50
	for nombre in ["normal", "hover", "pressed", "focus"]:
		_plaquita.add_theme_stylebox_override(nombre, estilo)
	_plaquita.position = Vector2(MARGEN, arriba)
	var fila := HBoxContainer.new()
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_theme_constant_override("separation", 10)
	fila.position = Vector2(estilo.content_margin_left, estilo.content_margin_top)
	_plaquita.add_child(fila)
	fila.add_child(Marcos.icono("mira", 32))
	fila.add_child(_etiqueta(str(_textos.get("titulo_corto", "Objetivo")).to_upper(),
		Tema.fuente(Tema.FUENTE_TEXTO, 700), 28, ORO))
	fila.add_child(Marcos.icono("reloj", 32))
	_turnos_plaquita = _etiqueta("", Tema.fuente(Tema.FUENTE_TEXTO, 700), 28, Marcos.TEXTO_CLARO)
	fila.add_child(_turnos_plaquita)
	fila.resized.connect(func() -> void:
		_plaquita.custom_minimum_size = fila.size + Vector2(estilo.content_margin_left + estilo.content_margin_right,
			estilo.content_margin_top + estilo.content_margin_bottom)
		_plaquita.size = _plaquita.custom_minimum_size
		cambio_tamano.emit())
	_plaquita.draw.connect(func() -> void:
		_triangulo(_plaquita, Vector2(_plaquita.size.x - 28, _plaquita.size.y / 2.0), true, ORO))
	_plaquita.pressed.connect(abrir.bind(false))
	add_child(_plaquita)


func _al_tocar_tarjeta(evento: InputEvent) -> void:
	var boton := evento as InputEventMouseButton
	if boton != null and not boton.pressed and boton.button_index == MOUSE_BUTTON_LEFT:
		minimizar()


## Una plaquita oscura con borde de bronce (la del título y la achicada).
func _placa(con_fila: bool) -> PanelContainer:
	var placa := PanelContainer.new()
	placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placa.add_theme_stylebox_override("panel", _estilo_placa(true))
	if con_fila:
		var fila := HBoxContainer.new()
		fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fila.add_theme_constant_override("separation", 10)
		placa.add_child(fila)
	return placa


func _estilo_placa(con_sombra: bool) -> StyleBoxFlat:
	var e := StyleBoxFlat.new()
	e.bg_color = COLOR_PLACA
	e.set_border_width_all(3)
	e.border_color = BRONCE
	e.set_corner_radius_all(6)
	e.content_margin_left = 16
	e.content_margin_right = 22
	e.content_margin_top = 6
	e.content_margin_bottom = 8
	if con_sombra:
		e.shadow_color = Color(0, 0, 0, 0.5)
		e.shadow_size = 5
	return e


func _etiqueta(texto: String, fuente: Font, tamano: int, color: Color) -> Label:
	var e := Label.new()
	e.text = texto
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	e.add_theme_font_override("font", fuente)
	e.add_theme_font_size_override("font_size", tamano)
	e.add_theme_color_override("font_color", color)
	return e


static func _triangulo(lienzo: CanvasItem, c: Vector2, abajo: bool, color: Color) -> void:
	var s := 1.0 if abajo else -1.0
	lienzo.draw_colored_polygon(PackedVector2Array([
		c + Vector2(-11, -6 * s), c + Vector2(11, -6 * s), c + Vector2(0, 7 * s)]), color)


## Una radio de campaña verde oliva, con antena, dial y parlante (dibujada, no es imagen).
func _dibujar_radio(lienzo: Control) -> void:
	var c := lienzo.size / 2.0
	var oliva := Color("#5d5f3a")
	var oliva_claro := Color("#7d7e4f")
	var oscuro := Color("#1e1f17")
	lienzo.draw_set_transform(c, -0.22)
	# Antena.
	lienzo.draw_line(Vector2(14, -36), Vector2(26, -66), oscuro, 5.0, true)
	lienzo.draw_circle(Vector2(26, -66), 4.0, oscuro)
	# Cuerpo.
	var cuerpo := Rect2(-30, -40, 60, 86)
	lienzo.draw_rect(cuerpo.grow(3), oscuro)
	lienzo.draw_rect(cuerpo, oliva)
	lienzo.draw_rect(Rect2(cuerpo.position, Vector2(cuerpo.size.x, 6)), oliva_claro)
	# Pantallita y perillas.
	lienzo.draw_rect(Rect2(-20, -30, 40, 18), Color("#9aa38a"))
	lienzo.draw_rect(Rect2(-20, -30, 40, 18), oscuro, false, 2.0)
	lienzo.draw_circle(Vector2(-12, -2), 5.0, oscuro)
	lienzo.draw_circle(Vector2(12, -2), 5.0, oscuro)
	# Parlante: rayitas.
	for i in 3:
		lienzo.draw_line(Vector2(-18, 8 + i * 6), Vector2(18, 8 + i * 6), oscuro, 2.0)
	# Galones de sargento, en dorado.
	for i in 2:
		var y := 34.0 + i * 8.0
		lienzo.draw_polyline(PackedVector2Array([Vector2(-14, y - 6), Vector2(0, y), Vector2(14, y - 6)]), ORO, 3.0, true)
	lienzo.draw_set_transform(Vector2.ZERO)
