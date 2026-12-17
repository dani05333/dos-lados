extends Control
## La tarjeta del final de la batalla, con el estilo de la imagen de Gemini: oscurece el mapa
## y muestra un panel de metal con un emblema arriba (estrella con alas), el título grande
## entre laureles, una cinta («Parte de victoria»), el texto histórico en papel, tres cifras
## (turnos, bajas, enemigos destruidos), lo que ganaste (puntos, botín y experiencia) y los
## botones. Si pierdes: título rojo, cinta oscura y sin laureles. Los textos los arma batalla.gd.

const Tema = preload("res://scripts/tema.gd")
const Marcos = preload("res://scripts/marcos.gd")

const DORADO := Color("#f2c14e")
const DORADO_CLARO := Color("#ffe39a")
const DORADO_OSCURO := Color("#8a5a14")
const TINTA_TITULO := Color("#2b1a06")
const ROJO := Color("#e5533d")
const BRONCE := Color("#a8783a")
const PAPEL := Color("#e8dcbc")
const TINTA_PAPEL := Color("#2a2118")
const VERDE := Color("#8fd16a")
const ANCHO := 660.0
## Cuánto se mete el emblema dentro del panel.
const EMBLEMA_ADENTRO := 44.0

var _tarjeta: VBoxContainer


## «cifras»: lista de {"nombre": "Turnos", "valor": "2/8", "icono": "reloj"}.
## «premio»: {"titulo", "mando", "botin", "mando_texto", "botin_texto", "botin_detalle",
## "experiencia_titulo", "experiencia": [{"tipo", "pais", "nombre", "xp"}]} o {"nota": "..."}
## (vacío: no se muestra nada). «botones»: el primero es el principal (dorado, a lo ancho);
## los demás van de metal lado a lado. Un botón puede traer la meta «icono»: "libro" u "otra_vez".
func armar(victoria: bool, titulo: String, parte: String, texto: String,
		cifras: Array[Dictionary], premio: Dictionary, botones: Array[Button]) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var velo := ColorRect.new()
	velo.color = Color(0, 0, 0, 0.0)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(velo)
	velo.create_tween().tween_property(velo, "color:a", 0.65, 0.4)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	_tarjeta = VBoxContainer.new()
	_tarjeta.theme = Tema.crear(Tema.NEUTRO)
	_tarjeta.custom_minimum_size = Vector2(ANCHO, 0)
	_tarjeta.add_theme_constant_override("separation", -int(EMBLEMA_ADENTRO))
	centro.add_child(_tarjeta)

	var emblema := Marcos.emblema(ANCHO, victoria)
	_tarjeta.add_child(emblema)

	var panel := PanelContainer.new()
	var estilo := Marcos.caja("panel")
	estilo.content_margin_top = EMBLEMA_ADENTRO + 4
	estilo.content_margin_left = 28
	estilo.content_margin_right = 28
	estilo.content_margin_bottom = 26
	panel.add_theme_stylebox_override("panel", estilo)
	_tarjeta.add_child(panel)
	# El emblema va encima del borde del panel.
	emblema.z_index = 1

	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 12)
	panel.add_child(columna)

	# El título entre laureles y la cinta.
	var fila_titulo := HBoxContainer.new()
	fila_titulo.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_titulo.add_theme_constant_override("separation", 6)
	columna.add_child(fila_titulo)
	if victoria:
		fila_titulo.add_child(_laurel(false))
	var grande := _etiqueta(titulo.to_upper(), Tema.FUENTE_TITULO, 800, 92, DORADO if victoria else ROJO)
	grande.add_theme_color_override("font_outline_color", TINTA_TITULO)
	grande.add_theme_constant_override("outline_size", 12)
	grande.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	grande.add_theme_constant_override("shadow_offset_y", 5)
	grande.add_theme_constant_override("shadow_offset_x", 0)
	fila_titulo.add_child(grande)
	if victoria:
		fila_titulo.add_child(_laurel(true))
	if not parte.is_empty():
		columna.add_child(_cinta(parte.to_upper(), victoria))

	columna.add_child(_papel(texto))

	if not cifras.is_empty():
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 12)
		columna.add_child(fila)
		for c: Dictionary in cifras:
			fila.add_child(_cifra(c))

	_armar_premio(columna, premio)

	# Abajo, separados por una línea de bronce: los botones.
	var raya := ColorRect.new()
	raya.color = Color(BRONCE, 0.55)
	raya.custom_minimum_size = Vector2(0, 2)
	columna.add_child(raya)
	var fila_botones := HBoxContainer.new()
	fila_botones.add_theme_constant_override("separation", 12)
	for i in botones.size():
		var b := botones[i]
		if i == 0:
			_boton_principal(b)
			columna.add_child(b)
		else:
			_boton_secundario(b)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			fila_botones.add_child(b)
	if fila_botones.get_child_count() > 0:
		columna.add_child(fila_botones)

	# Si en una pantalla baja no cabe, se achica entera.
	_tarjeta.resized.connect(_ajustar_escala)

	# Entra desde un poco más abajo y se aclara.
	_tarjeta.modulate.a = 0.0
	var tween := create_tween().set_parallel()
	tween.tween_property(_tarjeta, "modulate:a", 1.0, 0.3).set_delay(0.15)
	tween.tween_method(_subir, 60.0, 0.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_delay(0.15)


## La segunda tarjeta, al seguir después de ganar: «Lo que vino después». Mismo panel, sin
## emblema, cifras ni premio: un título, una cinta con el nombre de la batalla, el texto en
## papel y un solo botón para seguir la campaña.
func armar_despues(titulo: String, cinta: String, texto: String, boton: Button) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var velo := ColorRect.new()
	velo.color = Color(0, 0, 0, 0.65)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(velo)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	_tarjeta = VBoxContainer.new()
	_tarjeta.theme = Tema.crear(Tema.NEUTRO)
	_tarjeta.custom_minimum_size = Vector2(ANCHO, 0)
	centro.add_child(_tarjeta)

	var panel := PanelContainer.new()
	var estilo := Marcos.caja("panel")
	estilo.content_margin_top = 30
	estilo.content_margin_left = 28
	estilo.content_margin_right = 28
	estilo.content_margin_bottom = 26
	panel.add_theme_stylebox_override("panel", estilo)
	_tarjeta.add_child(panel)

	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 16)
	panel.add_child(columna)

	var grande := _etiqueta(titulo.to_upper(), Tema.FUENTE_TITULO, 800, 56, DORADO)
	grande.add_theme_color_override("font_outline_color", TINTA_TITULO)
	grande.add_theme_constant_override("outline_size", 10)
	grande.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	columna.add_child(grande)
	if not cinta.is_empty():
		columna.add_child(_cinta(cinta.to_upper(), true))
	columna.add_child(_papel(texto))

	var raya := ColorRect.new()
	raya.color = Color(BRONCE, 0.55)
	raya.custom_minimum_size = Vector2(0, 2)
	columna.add_child(raya)
	_boton_principal(boton)
	columna.add_child(boton)

	_tarjeta.resized.connect(_ajustar_escala)
	_tarjeta.modulate.a = 0.0
	var tween := create_tween().set_parallel()
	tween.tween_property(_tarjeta, "modulate:a", 1.0, 0.3)
	tween.tween_method(_subir, 60.0, 0.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Sube la tarjeta sin pelear con el CenterContainer: se corre con un margen arriba.
func _subir(abajo: float) -> void:
	_ajustar_escala()
	_tarjeta.position.y = (size.y - _tarjeta.size.y) / 2.0 + abajo


func _ajustar_escala() -> void:
	var cabe := minf(1.0, (size.y - 24.0) / maxf(_tarjeta.size.y, 1.0))
	_tarjeta.pivot_offset = _tarjeta.size / 2.0
	_tarjeta.scale = Vector2(cabe, cabe)


# --- Partes -------------------------------------------------------------------

## Una rama de laurel dorada, curvada hacia el título.
func _laurel(espejo: bool) -> Control:
	var dibujo := Control.new()
	dibujo.custom_minimum_size = Vector2(54, 124)
	dibujo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dibujo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dibujo.draw.connect(func() -> void:
		var s := -1.0 if espejo else 1.0
		var ancho := dibujo.size.x
		# El tallo es un arco; las hojas salen hacia afuera a lo largo de él.
		var centro := Vector2(ancho * (0.0 if espejo else 1.0) + s * 46.0, 70.0)
		var radio := 62.0
		var desde := PI * 0.55
		var hasta := PI * 1.35
		var puntos := PackedVector2Array()
		for k in 16:
			var a := lerpf(desde, hasta, k / 15.0)
			puntos.append(centro + Vector2(cos(a) * s, sin(a)) * radio)
		dibujo.draw_polyline(puntos, DORADO_OSCURO, 4.0, true)
		for k in 7:
			var a := lerpf(desde + 0.08, hasta - 0.02, k / 6.0)
			var p := centro + Vector2(cos(a) * s, sin(a)) * radio
			var afuera := Vector2(cos(a) * s, sin(a))
			var tangente := Vector2(-sin(a) * s, cos(a)) * -1.0
			for lado: float in [-1.0, 1.0]:
				var eje: Vector2 = (tangente * 0.8 + afuera * lado * 0.9).normalized()
				_hoja(dibujo, p, eje, 15.0 - k * 0.6, 6.0)
		# Una hoja en la punta.
		_hoja(dibujo, puntos[puntos.size() - 1], Vector2(0.45 * s, -1.0).normalized(), 15.0, 6.0))
	return dibujo


func _hoja(lienzo: CanvasItem, base: Vector2, eje: Vector2, largo: float, ancho: float) -> void:
	var normal := Vector2(-eje.y, eje.x)
	var forma := PackedVector2Array()
	for k in 12:
		var t := k / 11.0
		forma.append(base + eje * largo * t * 2.0 + normal * sin(t * PI) * ancho)
	for k in range(10, 0, -1):
		var t := k / 11.0
		forma.append(base + eje * largo * t * 2.0 - normal * sin(t * PI) * ancho)
	lienzo.draw_colored_polygon(forma, DORADO)
	forma.append(forma[0])
	lienzo.draw_polyline(forma, DORADO_OSCURO, 1.5, true)
	lienzo.draw_line(base, base + eje * largo * 1.6, DORADO_OSCURO, 1.0, true)


## La cinta con «Parte de victoria · Batalla concluida» (roja si ganaste, oscura si no).
func _cinta(texto: String, victoria: bool) -> Control:
	var cinta := PanelContainer.new()
	cinta.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var estilo := Marcos.caja("cinta_clara" if victoria else "cinta_oscura")
	if victoria:
		estilo.modulate_color = Color(0.82, 0.3, 0.24)
	estilo.content_margin_left = 64
	estilo.content_margin_right = 64
	cinta.add_theme_stylebox_override("panel", estilo)
	var etiqueta := _etiqueta(texto, Tema.FUENTE_TITULO, 700, 30, Color("#f8ead0"))
	etiqueta.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	etiqueta.add_theme_constant_override("shadow_offset_y", 2)
	cinta.add_child(etiqueta)
	return cinta


## El texto histórico en una hoja de papel con remaches en las esquinas.
func _papel(texto: String) -> Control:
	var hoja := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = PAPEL
	estilo.set_border_width_all(3)
	estilo.border_color = Color("#6e5d3c")
	estilo.set_corner_radius_all(3)
	estilo.content_margin_left = 26
	estilo.content_margin_right = 26
	estilo.content_margin_top = 14
	estilo.content_margin_bottom = 16
	estilo.shadow_color = Color(0, 0, 0, 0.45)
	estilo.shadow_size = 6
	estilo.shadow_offset = Vector2(0, 3)
	hoja.add_theme_stylebox_override("panel", estilo)
	var cuerpo := _etiqueta(texto, Tema.FUENTE_TEXTO, 400, 25, TINTA_PAPEL)
	cuerpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cuerpo.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	cuerpo.add_theme_constant_override("line_spacing", -2)
	hoja.add_child(cuerpo)
	hoja.draw.connect(func() -> void:
		for esquina: Vector2 in [Vector2(11, 11), Vector2(hoja.size.x - 11, 11), Vector2(11, hoja.size.y - 11), hoja.size - Vector2(11, 11)]:
			hoja.draw_circle(esquina, 5.0, Color("#4a4338"))
			hoja.draw_circle(esquina - Vector2(1.2, 1.2), 2.0, Color("#9a917f")))
	return hoja


## Una de las tres cifras: ícono y número arriba, el nombre abajo.
func _cifra(c: Dictionary) -> Control:
	var caja := PanelContainer.new()
	caja.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caja.custom_minimum_size = Vector2(180, 0)
	var estilo := Marcos.caja("boton_cuadrado")
	# Lo de adentro no pisa el marco de abajo (antes «destruidos» quedaba encima del borde).
	estilo.content_margin_top = 10
	estilo.content_margin_bottom = 20
	caja.add_theme_stylebox_override("panel", estilo)
	var dentro := VBoxContainer.new()
	dentro.add_theme_constant_override("separation", 0)
	# Si la caja de al lado es más alta (nombre en dos líneas), esta queda centrada.
	dentro.alignment = BoxContainer.ALIGNMENT_CENTER
	caja.add_child(dentro)
	var arriba := HBoxContainer.new()
	arriba.alignment = BoxContainer.ALIGNMENT_CENTER
	arriba.add_theme_constant_override("separation", 8)
	dentro.add_child(arriba)
	var icono := str(c.get("icono", ""))
	if not icono.is_empty():
		var t := Marcos.icono(icono, 42)
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		arriba.add_child(t)
	arriba.add_child(_etiqueta(str(c.get("valor", "")), Tema.FUENTE_TITULO, 800, 50, Color.WHITE))
	var nombre := _etiqueta(str(c.get("nombre", "")), Tema.FUENTE_TEXTO, 600, 20, Marcos.TEXTO_SUAVE)
	nombre.add_theme_constant_override("line_spacing", -8)
	nombre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dentro.add_child(nombre)
	return caja


## «Recompensas» (puntos y botín) y «Experiencia obtenida» (por tipo de unidad), o una nota.
func _armar_premio(columna: VBoxContainer, premio: Dictionary) -> void:
	if premio.is_empty():
		return
	if premio.has("nota"):
		columna.add_child(_nota(str(premio["nota"])))
		return
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 12)
	if int(premio.get("mando", 0)) > 0:
		chips.add_child(_chip(_icono(Marcos.textura("estrella_llena"), 44), str(premio.get("mando_texto", "")), ""))
	if int(premio.get("botin", 0)) > 0:
		chips.add_child(_chip(Marcos.cofre(0.66), str(premio.get("botin_texto", "")), str(premio.get("botin_detalle", ""))))
	if chips.get_child_count() > 0:
		columna.add_child(_seccion(str(premio.get("titulo", ""))))
		columna.add_child(chips)

	var experiencia: Array = premio.get("experiencia", [])
	if experiencia.is_empty():
		return
	columna.add_child(_seccion(str(premio.get("experiencia_titulo", ""))))
	var flujo := HFlowContainer.new()
	flujo.add_theme_constant_override("h_separation", 10)
	flujo.add_theme_constant_override("v_separation", 10)
	columna.add_child(flujo)
	for e: Dictionary in experiencia:
		flujo.add_child(_pastilla(e))


func _seccion(texto: String) -> Control:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 14)
	fila.add_child(_etiqueta(texto.to_upper(), Tema.FUENTE_TITULO, 800, 32, DORADO))
	var raya := ColorRect.new()
	raya.color = Color(BRONCE, 0.6)
	raya.custom_minimum_size = Vector2(0, 2)
	raya.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	raya.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(raya)
	return fila


## Una recompensa en un cartel de metal: ícono, el texto y, si hay, una aclaración chica.
func _chip(icono: Control, texto: String, detalle: String) -> Control:
	var caja := PanelContainer.new()
	caja.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var estilo := Marcos.caja("cartel_oscuro")
	estilo.content_margin_left = 18
	estilo.content_margin_right = 30
	estilo.content_margin_top = 8
	estilo.content_margin_bottom = 10
	caja.add_theme_stylebox_override("panel", estilo)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	caja.add_child(fila)
	icono.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(icono)
	var textos := VBoxContainer.new()
	textos.add_theme_constant_override("separation", -4)
	textos.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(textos)
	var principal := _etiqueta(texto, Tema.FUENTE_TITULO, 700, 30, Marcos.TEXTO_CLARO)
	principal.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	textos.add_child(principal)
	if not detalle.is_empty():
		var chico := _etiqueta(detalle, Tema.FUENTE_TEXTO, 400, 21, Marcos.TEXTO_SUAVE)
		chico.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		textos.add_child(chico)
	return caja


## «Tanque: +5 XP» con la figura de la ficha.
func _pastilla(e: Dictionary) -> Control:
	var caja := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("#24262b")
	estilo.set_border_width_all(2)
	estilo.border_color = Color("#6e5d34")
	estilo.set_corner_radius_all(8)
	estilo.content_margin_left = 12
	estilo.content_margin_right = 14
	estilo.content_margin_top = 4
	estilo.content_margin_bottom = 4
	caja.add_theme_stylebox_override("panel", estilo)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 8)
	caja.add_child(fila)
	var figura := Marcos.figura(str(e.get("pais", "de")), str(e.get("tipo", "")))
	if figura != null:
		fila.add_child(_icono(figura, 46))
	fila.add_child(_etiqueta(str(e.get("nombre", "")), Tema.FUENTE_TITULO, 700, 30, Marcos.TEXTO_CLARO))
	fila.add_child(_etiqueta(str(e.get("xp", "")), Tema.FUENTE_TITULO, 800, 30, VERDE))
	return caja


## Una línea suelta (batalla de prueba o ya ganada antes) en un recuadro con el ícono de info.
func _nota(texto: String) -> Control:
	var caja := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("#2f2b20")
	estilo.set_border_width_all(2)
	estilo.border_color = Color("#6e5d34")
	estilo.set_corner_radius_all(10)
	estilo.set_content_margin_all(14)
	caja.add_theme_stylebox_override("panel", estilo)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 14)
	caja.add_child(fila)
	fila.add_child(_icono(Marcos.textura("icono_info"), 40))
	var etiqueta := _etiqueta(texto, Tema.FUENTE_TEXTO, 400, 24, Marcos.TEXTO_CLARO)
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	etiqueta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(etiqueta)
	return caja


# --- Botones ------------------------------------------------------------------

## Dorado, a lo ancho, con flechas a los dos lados.
func _boton_principal(b: Button) -> void:
	b.text = b.text.to_upper()
	Marcos.boton_dorado(b, 46)
	b.custom_minimum_size = Vector2(0, 92)
	var flechas := Marcos.textura("icono_avanzar")
	b.draw.connect(func() -> void:
		var hundido := 3.0 if b.is_pressed() else 0.0
		var lado := Vector2(48, 39)
		var y := (b.size.y - lado.y) / 2.0 + hundido - 1.0
		var tinte := Color(0.55, 0.32, 0.05, 0.85)
		b.draw_texture_rect(flechas, Rect2(Vector2(34, y), lado), false, tinte)
		# A la derecha, las mismas flechas dadas vuelta.
		b.draw_set_transform(Vector2(b.size.x - 34, 0), 0.0, Vector2(-1, 1))
		b.draw_texture_rect(flechas, Rect2(Vector2(0, y), lado), false, tinte)
		b.draw_set_transform(Vector2.ZERO))


## De metal, con letra clara y un ícono («libro» u «otra_vez»).
func _boton_secundario(b: Button) -> void:
	b.text = b.text.to_upper()
	Marcos.boton_metal(b)
	b.custom_minimum_size = Vector2(0, 78)
	b.add_theme_font_override("font", Tema.fuente(Tema.FUENTE_TITULO, 800))
	b.add_theme_font_size_override("font_size", 32)
	for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(estado, Marcos.TEXTO_CLARO)
	b.add_theme_constant_override("h_separation", 12)
	b.add_theme_constant_override("icon_max_width", 40)
	match str(b.get_meta("icono", "")):
		"libro":
			b.icon = Marcos.textura("icono_libro")
		"otra_vez":
			b.icon = _textura_otra_vez()


## Una flecha en círculo («jugar de nuevo»), dibujada píxel a píxel.
func _textura_otra_vez() -> Texture2D:
	var lado := 64
	var imagen := Image.create(lado, lado, false, Image.FORMAT_RGBA8)
	var c := Vector2(lado, lado) / 2.0
	var color := Marcos.TEXTO_CLARO
	# El aro tiene un hueco arriba a la derecha; la punta de la flecha va en un extremo.
	var fin := -0.35
	var p := c + Vector2(cos(fin), sin(fin)) * 21.0
	var hacia := Vector2(sin(fin), -cos(fin))
	var normal := Vector2(cos(fin), sin(fin))
	var punta := PackedVector2Array([p + hacia * 13.0, p + normal * 12.0 - hacia * 3.0, p - normal * 12.0 - hacia * 3.0])
	for y in lado:
		for x in lado:
			var q := Vector2(x + 0.5, y + 0.5)
			var d := q.distance_to(c)
			var a := (q - c).angle()
			var cobertura := 0.0
			if a < fin - 0.05 or a > fin + 1.15:
				cobertura = clampf(1.0 - (absf(d - 21.0) - 4.5), 0.0, 1.0)
			if Geometry2D.point_is_inside_triangle(q, punta[0], punta[1], punta[2]):
				cobertura = 1.0
			if cobertura > 0.0:
				imagen.set_pixel(x, y, Color(color, cobertura))
	return ImageTexture.create_from_image(imagen)


# --- Ayudas -------------------------------------------------------------------

func _etiqueta(texto: String, ruta_fuente: String, grosor: int, tamano: int, color: Color) -> Label:
	var e := Label.new()
	e.text = texto
	e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.add_theme_font_override("font", Tema.fuente(ruta_fuente, grosor))
	e.add_theme_font_size_override("font_size", tamano)
	e.add_theme_color_override("font_color", color)
	return e


func _icono(textura: Texture2D, lado: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = textura
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(lado, lado)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t
