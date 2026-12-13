extends Control
## La tarjeta del final de la batalla, estilo parte de guerra: oscurece el mapa y muestra
## una tarjeta con una banda de color arriba (dorada si ganas, roja si pierdes), el título
## grande, la fecha, el texto histórico, tres cifras (turnos, bajas, enemigos destruidos),
## lo que ganaste y los botones. Se usa en la 2D y en la 3D. Los textos los arma batalla.gd.

const Tema = preload("res://scripts/tema.gd")

const COLOR_FONDO := Color("#15161a")
const COLOR_VICTORIA := Color("#ffd34d")
const COLOR_DERROTA := Color("#e5533d")
const COLOR_SUAVE := Color("#c3c6cc")
const COLOR_LINEA := Color("#383b41")
const ANCHO := 620.0

var _tarjeta: PanelContainer


## «cifras»: lista de {"nombre": "Turnos", "valor": "2/8"}. «extras»: nodos que van
## después de las cifras (las líneas de recompensa). «botones»: el primero es el principal
## y va a lo ancho; los demás van lado a lado en una fila.
func armar(victoria: bool, titulo: String, fecha: String, texto: String,
		cifras: Array[Dictionary], extras: Array, botones: Array[Button]) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var color := COLOR_VICTORIA if victoria else COLOR_DERROTA

	var velo := ColorRect.new()
	velo.color = Color(0, 0, 0, 0.0)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(velo)
	velo.create_tween().tween_property(velo, "color:a", 0.6, 0.4)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	_tarjeta = PanelContainer.new()
	_tarjeta.theme = Tema.crear(Tema.NEUTRO)
	_tarjeta.custom_minimum_size = Vector2(ANCHO, 0)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = COLOR_FONDO
	estilo.border_width_top = 14
	estilo.border_color = color
	estilo.set_corner_radius_all(10)
	estilo.content_margin_left = 40
	estilo.content_margin_right = 40
	estilo.content_margin_top = 24
	estilo.content_margin_bottom = 28
	estilo.shadow_color = Color(0, 0, 0, 0.5)
	estilo.shadow_size = 18
	estilo.shadow_offset = Vector2(0, 6)
	_tarjeta.add_theme_stylebox_override("panel", estilo)
	centro.add_child(_tarjeta)

	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 12)
	_tarjeta.add_child(columna)

	if not fecha.is_empty():
		var linea_fecha := _etiqueta(fecha, Tema.fuente(Tema.FUENTE_MAQUINA, 400), 26, COLOR_SUAVE)
		columna.add_child(linea_fecha)
	var grande := _etiqueta(titulo.to_upper(), Tema.fuente(Tema.FUENTE_TITULO, 800), 76, color)
	grande.add_theme_constant_override("line_spacing", -12)
	columna.add_child(grande)
	columna.add_child(_raya())

	var cuerpo := _etiqueta(texto, Tema.fuente(Tema.FUENTE_TEXTO, 400), 26, Color("#f4f1ea"))
	cuerpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cuerpo.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	columna.add_child(cuerpo)

	if not cifras.is_empty():
		columna.add_child(_raya())
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 12)
		columna.add_child(fila)
		for c: Dictionary in cifras:
			var caja := VBoxContainer.new()
			caja.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			caja.add_theme_constant_override("separation", 0)
			fila.add_child(caja)
			caja.add_child(_etiqueta(str(c.get("valor", "")), Tema.fuente(Tema.FUENTE_TITULO, 800), 44, Color.WHITE))
			var nombre := _etiqueta(str(c.get("nombre", "")), Tema.fuente(Tema.FUENTE_TEXTO, 600), 26, COLOR_SUAVE)
			nombre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			caja.add_child(nombre)

	for extra: Node in extras:
		columna.add_child(extra)

	var espacio := Control.new()
	espacio.custom_minimum_size = Vector2(0, 6)
	columna.add_child(espacio)
	var fila_botones := HBoxContainer.new()
	fila_botones.add_theme_constant_override("separation", 12)
	for i in botones.size():
		var b := botones[i]
		b.custom_minimum_size = Vector2(0, 92)
		if i == 0:
			columna.add_child(b)
		else:
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			fila_botones.add_child(b)
	if fila_botones.get_child_count() > 0:
		columna.add_child(fila_botones)

	# Entra desde un poco más abajo y se aclara.
	_tarjeta.modulate.a = 0.0
	var tween := create_tween().set_parallel()
	tween.tween_property(_tarjeta, "modulate:a", 1.0, 0.3).set_delay(0.15)
	tween.tween_method(_subir, 60.0, 0.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_delay(0.15)


## Sube la tarjeta sin pelear con el CenterContainer: se corre con un margen arriba.
func _subir(abajo: float) -> void:
	_tarjeta.position.y = (size.y - _tarjeta.size.y) / 2.0 + abajo


func _raya() -> ColorRect:
	var raya := ColorRect.new()
	raya.color = COLOR_LINEA
	raya.custom_minimum_size = Vector2(0, 2)
	return raya


func _etiqueta(texto: String, fuente: Font, tamano: int, color: Color) -> Label:
	var e := Label.new()
	e.text = texto
	e.add_theme_font_override("font", fuente)
	e.add_theme_font_size_override("font_size", tamano)
	e.add_theme_color_override("font_color", color)
	return e
