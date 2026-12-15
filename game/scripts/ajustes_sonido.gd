extends CanvasLayer
## La ventanita de «Sonido»: dos barras (música y efectos) y el botón LISTO. Sirve en el
## inicio y en las batallas. El parlante de cada fila silencia o devuelve ese sonido.
##
## Uso:  add_child(AjustesSonido.new())   (se cierra y se borra sola)

const Marcos = preload("res://scripts/marcos.gd")
const Tema = preload("res://scripts/tema.gd")

const ANCHO := 600.0
## Si se silencia y después se vuelve a tocar el parlante, vuelve a este volumen.
const VOLUMEN_AL_VOLVER := 0.7

var _velo: ColorRect
var _tarjeta: PanelContainer
var _textos: Dictionary = {}


func _ready() -> void:
	layer = 30
	_textos = Contenido.textos_inicio().get("sonido", {})

	_velo = ColorRect.new()
	_velo.color = Color(0, 0, 0, 0)
	_velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_velo.gui_input.connect(func(evento: InputEvent) -> void:
		if evento is InputEventMouseButton and evento.pressed:
			cerrar())
	add_child(_velo)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centro)

	_tarjeta = PanelContainer.new()
	_tarjeta.add_theme_stylebox_override("panel", Marcos.caja("panel"))
	_tarjeta.custom_minimum_size = Vector2(ANCHO, 0)
	centro.add_child(_tarjeta)

	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 26)
	_tarjeta.add_child(columna)

	var titulo := Label.new()
	titulo.text = str(_textos.get("titulo", "Sonido")).to_upper()
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_override("font", Tema.fuente(Tema.FUENTE_TITULO, 800))
	titulo.add_theme_font_size_override("font_size", 60)
	titulo.add_theme_color_override("font_color", Marcos.TEXTO_CLARO)
	titulo.add_theme_color_override("font_outline_color", Color("#1a1208"))
	titulo.add_theme_constant_override("outline_size", 10)
	columna.add_child(titulo)

	columna.add_child(_fila(str(_textos.get("musica", "Música")), Sonido.volumen_musica, Sonido.poner_volumen_musica, ""))
	columna.add_child(_fila(str(_textos.get("efectos", "Efectos")), Sonido.volumen_efectos, Sonido.poner_volumen_efectos, "canon"))

	var listo := Button.new()
	Marcos.boton_dorado(listo)
	listo.text = str(_textos.get("listo", "Listo")).to_upper()
	listo.custom_minimum_size = Vector2(0, 96)
	listo.focus_mode = Control.FOCUS_NONE
	listo.pressed.connect(cerrar)
	columna.add_child(listo)

	_tarjeta.pivot_offset = Vector2(ANCHO / 2.0, 200)
	_tarjeta.modulate.a = 0.0
	_tarjeta.scale = Vector2(0.92, 0.92)
	var entrada := create_tween().set_parallel()
	entrada.tween_property(_velo, "color:a", 0.55, 0.2)
	entrada.tween_property(_tarjeta, "modulate:a", 1.0, 0.2)
	entrada.tween_property(_tarjeta, "scale", Vector2.ONE, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func cerrar() -> void:
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var salida := create_tween().set_parallel()
	salida.tween_property(_velo, "color:a", 0.0, 0.18)
	salida.tween_property(_tarjeta, "modulate:a", 0.0, 0.18)
	await salida.finished
	queue_free()


## Una fila: el parlante (silencia o devuelve), el nombre y la barra.
## «muestra» es el efecto que suena al soltar la barra, para oír cómo quedó.
func _fila(nombre: String, valor: float, al_cambiar: Callable, muestra: String) -> Control:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 20)

	var parlante := Button.new()
	Marcos.boton_metal(parlante)
	parlante.custom_minimum_size = Vector2(92, 92)
	parlante.focus_mode = Control.FOCUS_NONE
	fila.add_child(parlante)

	var derecha := VBoxContainer.new()
	derecha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	derecha.alignment = BoxContainer.ALIGNMENT_CENTER
	derecha.add_theme_constant_override("separation", 6)
	fila.add_child(derecha)

	var etiqueta := Label.new()
	etiqueta.text = nombre
	etiqueta.add_theme_font_override("font", Tema.fuente(Tema.FUENTE_TEXTO, 600))
	etiqueta.add_theme_font_size_override("font_size", 32)
	etiqueta.add_theme_color_override("font_color", Marcos.TEXTO_CLARO)
	derecha.add_child(etiqueta)

	var barra := HSlider.new()
	barra.min_value = 0.0
	barra.max_value = 1.0
	barra.step = 0.05
	barra.value = valor
	barra.custom_minimum_size = Vector2(0, 56)
	barra.focus_mode = Control.FOCUS_NONE
	_vestir_barra(barra)
	derecha.add_child(barra)

	var con_sonido := Marcos.textura("icono_sonido")
	var sin_sonido := Marcos.textura("icono_sin_sonido")
	parlante.draw.connect(func() -> void:
		var dibujo := sin_sonido if barra.value <= 0.0 else con_sonido
		var lado := 56.0
		var hundido := 2.0 if parlante.is_pressed() else 0.0
		parlante.draw_texture_rect(dibujo, Rect2((parlante.size - Vector2(lado, lado)) / 2.0 + Vector2(0, hundido), Vector2(lado, lado)), false))

	barra.value_changed.connect(func(v: float) -> void:
		al_cambiar.call(v)
		parlante.queue_redraw())
	if not muestra.is_empty():
		barra.drag_ended.connect(func(_cambio: bool) -> void: Sonido.efecto(muestra, -4.0, 0.0))
	parlante.pressed.connect(func() -> void:
		barra.value = VOLUMEN_AL_VOLVER if barra.value <= 0.0 else 0.0)
	return fila


## La barra en bronce: canal oscuro, la parte llena en dorado y una perilla dorada redonda.
func _vestir_barra(barra: HSlider) -> void:
	var canal := StyleBoxFlat.new()
	canal.bg_color = Color("#1c1610")
	canal.border_color = Color("#6b4f2a")
	canal.set_border_width_all(2)
	canal.set_corner_radius_all(8)
	canal.content_margin_top = 8
	canal.content_margin_bottom = 8
	barra.add_theme_stylebox_override("slider", canal)
	var lleno := StyleBoxFlat.new()
	lleno.bg_color = Marcos.EMBLEMA_MEDIO
	lleno.set_corner_radius_all(8)
	lleno.content_margin_top = 8
	lleno.content_margin_bottom = 8
	barra.add_theme_stylebox_override("grabber_area", lleno)
	barra.add_theme_stylebox_override("grabber_area_highlight", lleno)
	var perilla := _perilla(46)
	barra.add_theme_icon_override("grabber", perilla)
	barra.add_theme_icon_override("grabber_highlight", perilla)


## Un círculo dorado con borde oscuro, dibujado píxel a píxel.
static func _perilla(lado: int) -> ImageTexture:
	var imagen := Image.create(lado, lado, false, Image.FORMAT_RGBA8)
	var centro := Vector2(lado, lado) / 2.0
	var radio := lado / 2.0 - 1.0
	for y in lado:
		for x in lado:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(centro)
			if d > radio + 0.5:
				continue
			var borde := clampf(radio + 0.5 - d, 0.0, 1.0)
			var color: Color
			if d > radio - 4.0:
				color = Marcos.EMBLEMA_TINTA
			else:
				# Más claro arriba a la izquierda, como si le diera la luz.
				var luz := clampf(1.0 - (Vector2(x, y) - centro * 0.7).length() / lado, 0.0, 1.0)
				color = Marcos.EMBLEMA_OSCURO.lerp(Marcos.EMBLEMA_CLARO, 0.35 + luz * 0.65)
			color.a = borde
			imagen.set_pixel(x, y, color)
	return ImageTexture.create_from_image(imagen)
