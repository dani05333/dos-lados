extends RefCounted
## Piezas de las pantallas de inicio al estilo de la maqueta de Gemini (2026-12-16):
## barra de metal arriba con «volver» y título dorado, panel oscuro con remaches, pergamino,
## botón dorado con flechas, botones de metal con letra clara, puntitos en una placa y
## laureles dorados. Las usan la bienvenida, la introducción, «Fuentes y créditos» y «Perfiles».

const Tema = preload("res://scripts/tema.gd")
const Marcos = preload("res://scripts/marcos.gd")
const Iconos = preload("res://scripts/iconos.gd")

const FONDO := Color("#1b1e23")
const DORADO_TITULO := Color("#e8c260")
const DORADO_OSCURO := Color("#9c7a35")
const SOMBRA := Color(0, 0, 0, 0.6)
const LETRA_METAL := Color("#ecdcb0")
const TINTA := Color("#2b2116")
const ALTO_CABECERA := 150.0
const ALTO_PIE := 150.0
const ALTO_BOTON := 100.0
const LADO_VOLVER := 84.0


static func etiqueta(texto: String, ruta_fuente: String, grosor: int, tamano: int, color: Color) -> Label:
	var e := Label.new()
	e.text = texto
	e.add_theme_font_override("font", Tema.fuente(ruta_fuente, grosor))
	e.add_theme_font_size_override("font_size", tamano)
	e.add_theme_color_override("font_color", color)
	e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	e.mouse_filter = Control.MOUSE_FILTER_PASS
	return e


## Título dorado en mayúsculas con una sombra corta, como «BIENVENIDA, COMANDANTE».
static func titulo_dorado(texto: String, tamano: int) -> Label:
	var e := etiqueta(texto.to_upper(), Tema.FUENTE_TITULO, 800, tamano, DORADO_TITULO)
	e.add_theme_color_override("font_shadow_color", SOMBRA)
	e.add_theme_constant_override("shadow_offset_x", 0)
	e.add_theme_constant_override("shadow_offset_y", 3)
	e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return e


## Texto de lectura: claro sobre metal, o tinta sobre pergamino.
static func parrafo(texto: String, sobre_papel: bool = false, tamano: int = 30) -> Label:
	var e := etiqueta(texto, Tema.FUENTE_TEXTO, 500 if sobre_papel else 400, tamano, TINTA if sobre_papel else Marcos.TEXTO_CLARO)
	e.add_theme_constant_override("line_spacing", 6)
	return e


## La barra de arriba: volver, un ícono opcional, el título y, a la derecha, el emblema
## (o un hueco del ancho de «volver» para que el título quede al centro).
static func cabecera(titulo: String, al_volver: Callable, icono: String = "", con_emblema: bool = false) -> PanelContainer:
	var cabeza := PanelContainer.new()
	cabeza.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	cabeza.offset_left = -10
	cabeza.offset_right = 10
	cabeza.offset_top = -10
	cabeza.offset_bottom = ALTO_CABECERA
	var caja := Marcos.caja("panel")
	caja.content_margin_top = 34
	cabeza.add_theme_stylebox_override("panel", caja)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 14)
	cabeza.add_child(fila)
	var volver := Button.new()
	Marcos.boton_metal(volver)
	volver.custom_minimum_size = Vector2(LADO_VOLVER, LADO_VOLVER)
	volver.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	volver.focus_mode = Control.FOCUS_NONE
	volver.draw.connect(func() -> void:
		Iconos.volver(volver, volver.size / 2.0 + Vector2(0, 2.0 if volver.is_pressed() else 0.0), Marcos.TEXTO_CLARO, 0.9))
	volver.pressed.connect(al_volver)
	fila.add_child(volver)
	var centro := HBoxContainer.new()
	centro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centro.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_theme_constant_override("separation", 12)
	fila.add_child(centro)
	if icono == "documento":
		centro.add_child(documento(46))
	var letrero := titulo_dorado(titulo, 50)
	letrero.autowrap_mode = TextServer.AUTOWRAP_OFF
	letrero.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	letrero.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	centro.add_child(letrero)
	if con_emblema:
		fila.add_child(galon(LADO_VOLVER))
	else:
		var hueco := Control.new()
		hueco.custom_minimum_size = Vector2(LADO_VOLVER, 0)
		fila.add_child(hueco)
	return cabeza


## La banda de abajo, con una raya de bronce arriba. Los botones van en la fila que devuelve
## (la banda es «get_parent().get_parent()» de la fila).
static func pie(padre: Control) -> HBoxContainer:
	var banda := PanelContainer.new()
	banda.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	banda.offset_top = -ALTO_PIE
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("#23272e")
	estilo.border_width_top = 4
	estilo.border_color = Color("#6d5a3a")
	estilo.content_margin_left = 34
	estilo.content_margin_right = 34
	estilo.content_margin_top = 22
	estilo.content_margin_bottom = 28
	estilo.shadow_color = Color(0, 0, 0, 0.45)
	estilo.shadow_size = 10
	banda.add_theme_stylebox_override("panel", estilo)
	padre.add_child(banda)
	var centro := MarginContainer.new()
	banda.add_child(centro)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 18)
	fila.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	centro.add_child(fila)
	return fila


## Botón dorado ancho con dos flechas «»» a cada lado (como «SIGUIENTE» de la maqueta).
static func boton_avanzar(b: Button, texto: String, con_flechas: bool = true) -> void:
	Marcos.boton_dorado(b, 44)
	b.text = texto.to_upper()
	b.custom_minimum_size = Vector2(0, ALTO_BOTON)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	if not con_flechas:
		return
	b.draw.connect(func() -> void:
		# Si el texto es largo («EMPEZAR LA BATALLA») las flechas lo tocarían: no se dibujan.
		var letra := b.get_theme_font("font")
		var ancho_texto := letra.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
		if ancho_texto + 2.0 * 96.0 > b.size.x:
			return
		var y := b.size.y / 2.0 + (2.0 if b.is_pressed() else -1.0)
		for x: float in [46.0, b.size.x - 62.0]:
			for i in 2:
				var c := Vector2(x + i * 14.0, y)
				var punta := PackedVector2Array([c + Vector2(-6, -12), c + Vector2(6, 0), c + Vector2(-6, 12)])
				b.draw_polyline(punta, Marcos.TINTA_DORADO, 4.5, true))


## Botón de metal con la letra clara en mayúsculas («SALTAR», «SALIR DE LA CUENTA», «BORRAR»).
static func boton_metal(b: Button, texto: String, tamano: int = 36, alto: float = 88.0) -> void:
	Marcos.boton_metal(b)
	b.text = texto.to_upper()
	b.custom_minimum_size = Vector2(0, alto)
	b.add_theme_font_override("font", Tema.fuente(Tema.FUENTE_TITULO, 800))
	b.add_theme_font_size_override("font_size", tamano)
	for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(estado, LETRA_METAL)
	b.add_theme_color_override("font_disabled_color", Color(LETRA_METAL, 0.5))
	b.focus_mode = Control.FOCUS_NONE
	for estado in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var s: StyleBoxTexture = b.get_theme_stylebox(estado).duplicate()
		s.content_margin_left = 26
		s.content_margin_right = 26
		b.add_theme_stylebox_override(estado, s)


## Campo de texto oscuro con borde fino de bronce.
static func campo(e: LineEdit) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("#14161a")
	s.set_border_width_all(2)
	s.border_color = Color("#5d5240")
	s.set_corner_radius_all(6)
	s.content_margin_left = 22
	s.content_margin_right = 22
	var foco := s.duplicate() as StyleBoxFlat
	foco.border_color = DORADO_TITULO
	e.add_theme_stylebox_override("normal", s)
	e.add_theme_stylebox_override("focus", foco)
	e.add_theme_font_override("font", Tema.fuente(Tema.FUENTE_TEXTO, 400))
	e.add_theme_color_override("font_color", Marcos.TEXTO_CLARO)
	e.add_theme_color_override("font_placeholder_color", Color(Marcos.TEXTO_SUAVE, 0.6))
	e.add_theme_color_override("caret_color", DORADO_TITULO)


## Panel oscuro de metal con remaches (el de la hoja de Gemini).
static func panel(margen_extra: int = 0) -> PanelContainer:
	var p := PanelContainer.new()
	var caja := Marcos.caja("panel")
	caja.content_margin_left += margen_extra
	caja.content_margin_right += margen_extra
	caja.content_margin_top += margen_extra
	caja.content_margin_bottom += margen_extra
	p.add_theme_stylebox_override("panel", caja)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	return p


## Hoja de pergamino con un remache en cada esquina (tools/interfaz/hacer_pergamino.py).
static func pergamino() -> PanelContainer:
	var p := PanelContainer.new()
	var caja := StyleBoxTexture.new()
	caja.texture = Marcos.textura("pergamino")
	caja.set_texture_margin_all(70)
	caja.content_margin_left = 54
	caja.content_margin_right = 50
	caja.content_margin_top = 56
	caja.content_margin_bottom = 56
	p.add_theme_stylebox_override("panel", caja)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	return p


## Cinta clara con letra oscura («TERMINA LA GRAN GUERRA»).
static func cinta(texto: String, tamano: int = 34) -> PanelContainer:
	var c := PanelContainer.new()
	c.add_theme_stylebox_override("panel", Marcos.caja("cinta_clara"))
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var e := etiqueta(texto.to_upper(), Tema.FUENTE_TITULO, 800, tamano, TINTA)
	e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.autowrap_mode = TextServer.AUTOWRAP_OFF
	c.add_child(e)
	c.set_meta("texto", e)
	return c


## Achica la letra de una cinta hasta que entre en «ancho» (la cinta no corta el texto en
## líneas, y un titular largo la estiraba fuera de la pantalla). No baja de «minimo».
static func ajustar_cinta(c: PanelContainer, ancho: float, tamano: int = 34, minimo: int = 20) -> void:
	var e := c.get_meta("texto") as Label
	var caja := c.get_theme_stylebox("panel")
	var fuente := e.get_theme_font("font")
	var libre := ancho - caja.get_margin(SIDE_LEFT) - caja.get_margin(SIDE_RIGHT)
	while tamano > minimo and fuente.get_string_size(e.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano).x > libre:
		tamano -= 1
	e.add_theme_font_size_override("font_size", tamano)


## Una foto con marco claro y sombra, en sepia (para que todas combinen).
static func foto(textura: Texture2D, alto: float) -> PanelContainer:
	var marco := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color("#d9c9a3")
	s.set_border_width_all(2)
	s.border_color = Color("#6e5a3a")
	s.set_content_margin_all(12)
	s.shadow_color = Color(0, 0, 0, 0.5)
	s.shadow_size = 8
	s.shadow_offset = Vector2(0, 4)
	marco.add_theme_stylebox_override("panel", s)
	var dibujo := TextureRect.new()
	dibujo.texture = textura
	dibujo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dibujo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	dibujo.custom_minimum_size = Vector2(0, alto)
	dibujo.clip_contents = true
	var sepia := ShaderMaterial.new()
	sepia.shader = Shader.new()
	sepia.shader.code = """
shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	COLOR = vec4(mix(vec3(l), vec3(l * 1.07, l * 0.95, l * 0.78), 0.9), c.a);
}
"""
	dibujo.material = sepia
	marco.add_child(dibujo)
	return marco


## Los puntitos que dicen en qué página vas, en una placa chica de metal.
static func puntos(total: int) -> Control:
	var placa := Control.new()
	placa.custom_minimum_size = Vector2(total * 30.0 + 34.0, 46)
	placa.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placa.set_meta("actual", 0)
	var caja := Marcos.caja("boton_cuadrado")
	caja.set_texture_margin_all(18)
	placa.draw.connect(func() -> void:
		placa.draw_style_box(caja, Rect2(Vector2.ZERO, placa.size))
		var actual: int = placa.get_meta("actual")
		for i in total:
			var c := Vector2(32.0 + i * 30.0, placa.size.y / 2.0)
			placa.draw_circle(c, 9.0, Color("#15171b"))
			if i == actual:
				placa.draw_circle(c, 7.5, Color("#f2c14e"))
				placa.draw_circle(c + Vector2(-2, -2), 3.0, Color("#fff0b8"))
			else:
				placa.draw_circle(c, 7.0, Color("#6d6f72"))
				placa.draw_circle(c + Vector2(-2, -2), 2.5, Color("#a9abad")))
	return placa


static func marcar_punto(placa: Control, actual: int) -> void:
	placa.set_meta("actual", actual)
	placa.queue_redraw()


## Dos ramitas de laurel que se abren hacia arriba (encima del título de la bienvenida).
static func laureles_arriba(ancho: float) -> Control:
	var d := Control.new()
	d.custom_minimum_size = Vector2(ancho, 70)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.draw.connect(func() -> void:
		var c := Vector2(d.size.x / 2.0, 66)
		for lado: float in [-1.0, 1.0]:
			_rama(d, c + Vector2(lado * 18.0, 0), c + Vector2(lado * 56.0, -58), lado, 5, 13.0))
	return d


## Debajo del título: dos rayas doradas y una estrella con laureles abajo.
static func laureles_abajo(ancho: float) -> Control:
	var d := Control.new()
	d.custom_minimum_size = Vector2(ancho, 110)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estrella := Marcos.textura("estrella_llena")
	d.draw.connect(func() -> void:
		var c := Vector2(d.size.x / 2.0, 46)
		for lado: float in [-1.0, 1.0]:
			var desde := c.x + lado * 120.0
			var hasta := c.x + lado * (d.size.x / 2.0 - 30.0)
			d.draw_line(Vector2(desde, c.y - 4), Vector2(hasta, c.y - 4), DORADO_OSCURO, 2.0, true)
			d.draw_line(Vector2(desde, c.y + 3), Vector2(hasta - lado * 40.0, c.y + 3), DORADO_TITULO, 3.0, true)
			_rama(d, c + Vector2(lado * 14.0, 46), c + Vector2(lado * 108.0, -8), -lado, 6, 12.0)
		d.draw_texture_rect(estrella, Rect2(c - Vector2(36, 34), Vector2(72, 72)), false))
	return d


## Una ramita de laurel de «desde» a «hasta», curvada hacia «lado», con hojas a los dos lados.
static func _rama(lienzo: CanvasItem, desde: Vector2, hasta: Vector2, lado: float, hojas: int, largo: float) -> void:
	var medio := (desde + hasta) / 2.0 + (hasta - desde).orthogonal().normalized() * 14.0 * lado
	var puntos := PackedVector2Array()
	for i in 13:
		var t := i / 12.0
		puntos.append(desde.lerp(medio, t).lerp(medio.lerp(hasta, t), t))
	lienzo.draw_polyline(puntos, DORADO_OSCURO, 3.0, true)
	for i in hojas:
		var t := (i + 1.0) / (hojas + 0.5)
		var p := desde.lerp(medio, t).lerp(medio.lerp(hasta, t), t)
		var adelante := (medio.lerp(hasta, t) - desde.lerp(medio, t)).normalized()
		for cara: float in [-1.0, 1.0]:
			var eje := adelante.rotated(cara * 0.75)
			_hoja(lienzo, p, eje, largo * (1.0 - t * 0.25))
	_hoja(lienzo, hasta, (hasta - medio).normalized(), largo * 0.8)


static func _hoja(lienzo: CanvasItem, base: Vector2, eje: Vector2, largo: float) -> void:
	var normal := eje.orthogonal()
	var forma := PackedVector2Array()
	for i in 11:
		var t := i / 10.0
		forma.append(base + eje * largo * t + normal * sin(t * PI) * largo * 0.32)
	for i in range(9, 0, -1):
		var t := i / 10.0
		forma.append(base + eje * largo * t - normal * sin(t * PI) * largo * 0.32)
	lienzo.draw_colored_polygon(forma, DORADO_TITULO)
	lienzo.draw_line(base, base + eje * largo * 0.85, DORADO_OSCURO, 1.5, true)


## Un papel con renglones (el ícono de «Fuentes y créditos»).
static func documento(lado: float) -> Control:
	var d := Control.new()
	d.custom_minimum_size = Vector2(lado * 0.8, lado)
	d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.draw.connect(func() -> void:
		var w := d.size.x
		var h := d.size.y
		var doblez := w * 0.3
		var hoja := PackedVector2Array([Vector2(2, 2), Vector2(w - doblez, 2), Vector2(w - 2, doblez),
			Vector2(w - 2, h - 2), Vector2(2, h - 2)])
		d.draw_colored_polygon(hoja, Marcos.TEXTO_CLARO)
		d.draw_colored_polygon(PackedVector2Array([Vector2(w - doblez, 2), Vector2(w - doblez, doblez), Vector2(w - 2, doblez)]), Color("#9c9584"))
		for i in 4:
			var y := h * 0.38 + i * h * 0.14
			d.draw_line(Vector2(w * 0.2, y), Vector2(w * 0.8, y), Color("#3a3f47"), 3.0))
	return d


## El galón con estrella de «Perfiles de jugador»: dos chevrones dorados y una estrella encima.
static func galon(lado: float) -> Control:
	var d := Control.new()
	d.custom_minimum_size = Vector2(lado, lado)
	d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estrella := Marcos.textura("estrella_llena")
	d.draw.connect(func() -> void:
		var c := Vector2(d.size.x / 2.0, d.size.y / 2.0)
		var escudo := PackedVector2Array([c + Vector2(-30, -34), c + Vector2(30, -34), c + Vector2(30, 8),
			c + Vector2(0, 38), c + Vector2(-30, 8)])
		d.draw_colored_polygon(escudo, Color("#3a3d42"))
		escudo.append(escudo[0])
		d.draw_polyline(escudo, DORADO_TITULO, 3.0, true)
		for i in 2:
			var y := 4.0 + i * 13.0
			d.draw_polyline(PackedVector2Array([c + Vector2(-22, y), c + Vector2(0, y + 12), c + Vector2(22, y)]),
				DORADO_TITULO, 6.0, true)
		d.draw_texture_rect(estrella, Rect2(c + Vector2(-17, -32), Vector2(34, 34)), false))
	return d
