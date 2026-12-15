extends Control
## El Laboratorio: donde cada país gasta lo que ganó en las batallas. Mismo estilo que la
## interfaz de las batallas y el inicio (metal oscuro, bronce y botón dorado; ver marcos.gd).
## - Arriba: el título y, más abajo, una pestaña por país con su bandera.
## - Puntos de mando y botín de guerra del país elegido.
## - Experiencia: cuánto subió cada tipo de unidad (sube sola, no se compra).
## - Mejoras: se compran con puntos de mando.
## - Refuerzos: unidades extra para la próxima batalla, se piden con botín.
## Las reglas de compra están en reglas/laboratorio.gd.

const Tema = preload("res://scripts/tema.gd")
const Marcos = preload("res://scripts/marcos.gd")
const Iconos = preload("res://scripts/iconos.gd")
const Reglas = preload("res://scripts/reglas/laboratorio.gd")
const Recompensas = preload("res://scripts/reglas/recompensas.gd")
const Fechas = preload("res://scripts/reglas/fechas.gd")
const INICIO := "res://scenes/inicio.tscn"

const FONDO := Color("#1b1d21")
const CLARO := Color("#eadfc4")
const BRONCE := Color("#a8783a")
const PAPEL := Color("#d8c59a")
## Las figuras de las fichas de batalla, por tipo de unidad (si el país no tiene la suya).
const FIGURAS := "res://assets/batalla/figura_%s_%s.png"
const FIGURA_DE_RESERVA := {"infanteria": "de", "tanque": "de", "artilleria": "de", "caballeria": "pl"}

var _textos: Dictionary = {}
var _datos_mejoras: Dictionary = {}
var _pais: String = ""
var _pestanas: HBoxContainer
var _chip_mando: Label
var _chip_botin: Label
var _aviso: Control
var _contenido: VBoxContainer
var _recortes: Dictionary = {}


func _ready() -> void:
	theme = Tema.crear(Tema.NEUTRO)
	_textos = Contenido.textos_laboratorio()
	_datos_mejoras = Contenido.mejoras()
	Juego.cargar()

	var fondo := ColorRect.new()
	fondo.color = FONDO
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	var desplazable := ScrollContainer.new()
	desplazable.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	desplazable.offset_top = 150
	desplazable.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(desplazable)
	var margen := MarginContainer.new()
	margen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for lado in ["left", "right"]:
		margen.add_theme_constant_override("margin_" + lado, 22)
	margen.add_theme_constant_override("margin_top", 22)
	margen.add_theme_constant_override("margin_bottom", 40)
	desplazable.add_child(margen)
	var columna := VBoxContainer.new()
	columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columna.add_theme_constant_override("separation", 16)
	margen.add_child(columna)

	_pestanas = HBoxContainer.new()
	_pestanas.add_theme_constant_override("separation", 14)
	columna.add_child(_pestanas)

	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 14)
	columna.add_child(chips)
	_chip_mando = _chip(chips, _textos.get("mando", ""), _icono_imagen(Marcos.textura("estrella_llena"), 66))
	_chip_botin = _chip(chips, _textos.get("botin", ""), _icono_cofre())

	_aviso = _caja_aviso(_textos.get("sin_nada", ""))
	columna.add_child(_aviso)

	_contenido = VBoxContainer.new()
	_contenido.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_contenido.add_theme_constant_override("separation", 12)
	columna.add_child(_contenido)

	_armar_cabeza()
	_elegir_pais(_pais_inicial())


## La placa de arriba: volver, el matraz y el título. Queda fija aunque baje la lista.
func _armar_cabeza() -> void:
	var cabeza := PanelContainer.new()
	cabeza.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	cabeza.offset_left = -10
	cabeza.offset_right = 10
	cabeza.offset_top = -10
	cabeza.offset_bottom = 152
	var caja := Marcos.caja("panel")
	caja.content_margin_top = 34
	cabeza.add_theme_stylebox_override("panel", caja)
	add_child(cabeza)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	cabeza.add_child(fila)
	var volver := Button.new()
	Marcos.boton_metal(volver)
	volver.custom_minimum_size = Vector2(84, 84)
	volver.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	volver.focus_mode = Control.FOCUS_NONE
	volver.draw.connect(func() -> void:
		Iconos.volver(volver, volver.size / 2.0 + Vector2(0, 2.0 if volver.is_pressed() else 0.0), Marcos.TEXTO_CLARO, 0.9))
	volver.pressed.connect(func() -> void: get_tree().change_scene_to_file(INICIO))
	fila.add_child(volver)
	var centro := VBoxContainer.new()
	centro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centro.alignment = BoxContainer.ALIGNMENT_CENTER
	centro.add_theme_constant_override("separation", -6)
	fila.add_child(centro)
	var linea_titulo := HBoxContainer.new()
	linea_titulo.alignment = BoxContainer.ALIGNMENT_CENTER
	linea_titulo.add_theme_constant_override("separation", 12)
	centro.add_child(linea_titulo)
	linea_titulo.add_child(_icono_imagen(Marcos.textura("icono_matraz"), 52))
	linea_titulo.add_child(_etiqueta(str(_textos.get("titulo", "")).to_upper(), Tema.FUENTE_TITULO, 800, 64, CLARO))
	var subtitulo := _etiqueta(str(_textos.get("subtitulo", "")).to_upper(), Tema.FUENTE_TEXTO, 600, 21, Marcos.TEXTO_SUAVE)
	subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	centro.add_child(subtitulo)
	# Un hueco a la derecha del mismo ancho que «volver», para que el título quede al centro.
	var hueco := Control.new()
	hueco.custom_minimum_size = Vector2(84, 0)
	fila.add_child(hueco)


## Empieza en el primer país que tenga algo para gastar (o en el primero de la lista).
func _pais_inicial() -> String:
	var paises := Contenido.paises_jugables()
	for p: Dictionary in paises:
		var e := Juego.ejercito(p.get("id", ""))
		if int(e.get("mando", 0)) > 0 or int(e.get("botin", 0)) > 0:
			return p.get("id", "")
	return paises[0].get("id", "") if not paises.is_empty() else ""


func _elegir_pais(id: String) -> void:
	_pais = id
	for hijo in _pestanas.get_children():
		hijo.queue_free()
	for p: Dictionary in Contenido.paises_jugables():
		var id_pais: String = p.get("id", "")
		var pestana := Button.new()
		pestana.custom_minimum_size = Vector2(0, 92)
		pestana.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pestana.focus_mode = Control.FOCUS_NONE
		var elegida := id_pais == id
		if elegida:
			Marcos.boton_dorado(pestana)
		else:
			Marcos.boton_metal(pestana)
		pestana.pressed.connect(_elegir_pais.bind(id_pais))
		_pestanas.add_child(pestana)
		# La bandera y el nombre van juntos al centro (el ícono de Button se iría al borde).
		var dentro := HBoxContainer.new()
		dentro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dentro.alignment = BoxContainer.ALIGNMENT_CENTER
		dentro.add_theme_constant_override("separation", 12)
		dentro.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pestana.add_child(dentro)
		var ruta := "res://assets/interfaz/bandera_%s.png" % id_pais
		if ResourceLoader.exists(ruta):
			dentro.add_child(_icono_imagen(load(ruta), 50))
		var color := Marcos.TINTA_DORADO if elegida else Marcos.TEXTO_CLARO
		dentro.add_child(_etiqueta(str(p.get("nombre", "")).to_upper(), Tema.FUENTE_TITULO, 800, 40, color))
	_llenar()


## Una placa con el nombre arriba y, abajo, un ícono, el número grande y el nombre otra vez chico.
func _chip(padre: Control, nombre: String, icono: Control) -> Label:
	var caja := PanelContainer.new()
	caja.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caja.add_theme_stylebox_override("panel", Marcos.caja("panel"))
	padre.add_child(caja)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 0)
	caja.add_child(columna)
	columna.add_child(_etiqueta(nombre.to_upper(), Tema.FUENTE_TITULO, 800, 30, CLARO))
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 14)
	columna.add_child(fila)
	icono.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(icono)
	var numeros := VBoxContainer.new()
	numeros.add_theme_constant_override("separation", -10)
	fila.add_child(numeros)
	var numero := _etiqueta("0", Tema.FUENTE_TITULO, 800, 64, CLARO)
	numeros.add_child(numero)
	var debajo := _etiqueta(nombre, Tema.FUENTE_TEXTO, 400, 20, Marcos.TEXTO_SUAVE)
	numeros.add_child(debajo)
	return numero


func _llenar() -> void:
	for hijo in _contenido.get_children():
		hijo.queue_free()
	var ejercito := Juego.ejercito(_pais)
	_chip_mando.text = str(int(ejercito.get("mando", 0)))
	_chip_botin.text = str(int(ejercito.get("botin", 0)))
	_aviso.visible = Juego.ejercitos.get(_pais, {}).is_empty()
	_llenar_experiencia(ejercito)
	_llenar_mejoras(ejercito)
	_llenar_refuerzos(ejercito)


func _llenar_experiencia(ejercito: Dictionary) -> void:
	var textos: Dictionary = _textos.get("experiencia", {})
	_seccion(textos)
	var experiencia: Dictionary = ejercito.get("experiencia", {})
	for tipo: Dictionary in Contenido.tipos_de_unidad().values():
		var id_tipo: String = tipo.get("id", "")
		var puntos := int(experiencia.get(id_tipo, 0))
		var nivel := Recompensas.nivel_de_experiencia(puntos)
		var maximo := nivel >= Recompensas.NIVEL_MAXIMO
		var fila := _fila_metal(id_tipo, tipo.get("nombre", ""))
		var en_nivel := Recompensas.EXPERIENCIA_POR_NIVEL if maximo else puntos % Recompensas.EXPERIENCIA_POR_NIVEL
		var plantilla_barra: String = textos.get("puntos", "{p} / {max}")
		fila.add_child(_barra(float(en_nivel) / Recompensas.EXPERIENCIA_POR_NIVEL,
				plantilla_barra.format({"p": en_nivel, "max": Recompensas.EXPERIENCIA_POR_NIVEL})))
		var plantilla: String = textos.get("maximo", "") if maximo else textos.get("nivel", "")
		fila.add_child(_insignia(plantilla.format({"n": nivel}).to_upper()))


func _llenar_mejoras(ejercito: Dictionary) -> void:
	var textos: Dictionary = _textos.get("mejoras", {})
	_seccion(textos)
	var fecha := Reglas.fecha_del_pais(_pais, Contenido.batallas_con_fecha(), Juego.mejores)
	var meses: Array = Contenido.textos_batalla().get("meses", [])
	var lista := Reglas.mejoras_de(_datos_mejoras.get("mejoras", []), _pais)
	if lista.is_empty():
		_contenido.add_child(_caja_aviso(textos.get("sin_mejoras", "")))
	var tipos := Contenido.tipos_de_unidad()
	var campos: Dictionary = textos.get("campos", {})
	for mejora: Dictionary in lista:
		var existe := Reglas.disponible(mejora, fecha)
		var nivel := Reglas.nivel(ejercito, mejora)
		var maximo := int(mejora.get("niveles", 1))
		var tarjeta := PanelContainer.new()
		tarjeta.add_theme_stylebox_override("panel", Marcos.caja("panel"))
		_contenido.add_child(tarjeta)
		var columna := VBoxContainer.new()
		columna.add_theme_constant_override("separation", 12)
		tarjeta.add_child(columna)
		var arriba := HBoxContainer.new()
		arriba.add_theme_constant_override("separation", 18)
		columna.add_child(arriba)
		arriba.add_child(_lamina(str(mejora.get("tipo", ""))))
		var textos_mejora := VBoxContainer.new()
		textos_mejora.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		textos_mejora.add_theme_constant_override("separation", 2)
		arriba.add_child(textos_mejora)
		var nombre := _etiqueta(mejora.get("nombre", ""), Tema.FUENTE_TITULO, 800, 36, CLARO)
		nombre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		textos_mejora.add_child(nombre)
		var de_tipo: String = textos.get("de_tipo", "")
		var tipo: String = tipos.get(mejora.get("tipo", ""), {}).get("nombre", "")
		textos_mejora.add_child(_etiqueta(de_tipo.format({"tipo": tipo}), Tema.FUENTE_TEXTO, 600, 22, Marcos.TEXTO_SUAVE))
		var efecto: String = textos.get("efecto", "")
		textos_mejora.add_child(_etiqueta(efecto.format({"suma": int(mejora.get("suma", 1)),
				"campo": campos.get(mejora.get("campo", ""), mejora.get("campo", ""))}), Tema.FUENTE_TEXTO, 700, 22, Marcos.DORADO))
		var descripcion := _etiqueta(mejora.get("descripcion", ""), Tema.FUENTE_TEXTO, 400, 22, Marcos.TEXTO_CLARO)
		descripcion.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		textos_mejora.add_child(descripcion)

		# Abajo, separado por una raya: en qué nivel va (o cuándo llega) y el botón.
		var raya := ColorRect.new()
		raya.color = Color(BRONCE, 0.45)
		raya.custom_minimum_size = Vector2(0, 2)
		columna.add_child(raya)
		var abajo := HBoxContainer.new()
		abajo.add_theme_constant_override("separation", 12)
		columna.add_child(abajo)
		var estado := ""
		if existe:
			var nivel_texto: String = textos.get("nivel", "")
			estado = nivel_texto.format({"n": nivel, "max": maximo})
		else:
			estado = Fechas.en_palabras(mejora.get("desde", ""), textos.get("llega", ""), meses)
		var etiqueta_estado := _etiqueta(estado, Tema.FUENTE_TEXTO, 600, 22, Marcos.DORADO)
		etiqueta_estado.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		etiqueta_estado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		etiqueta_estado.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		abajo.add_child(etiqueta_estado)
		var boton := Button.new()
		boton.custom_minimum_size = Vector2(250, 76)
		boton.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		boton.focus_mode = Control.FOCUS_NONE
		if not existe:
			_boton_bloqueado(boton, textos.get("bloqueada", ""))
			tarjeta.modulate = Color(1, 1, 1, 0.7)
		elif nivel >= maximo:
			_boton_bloqueado(boton, textos.get("completa", ""), false)
		else:
			var plantilla: String = textos.get("mejorar", "")
			var texto := plantilla.format({"costo": Reglas.costo_mejora(mejora, nivel)})
			if Reglas.puede_mejorar(ejercito, mejora):
				Marcos.boton_dorado(boton, 30)
				boton.text = texto.to_upper()
			else:
				_boton_bloqueado(boton, texto)
		boton.pressed.connect(_mejorar.bind(mejora))
		abajo.add_child(boton)


func _llenar_refuerzos(ejercito: Dictionary) -> void:
	var textos: Dictionary = _textos.get("refuerzos", {})
	_seccion(textos)
	var maximo := int(_datos_mejoras.get("refuerzos_maximos", 3))
	var pedidos: String = textos.get("pedidos", "")
	_contenido.add_child(_etiqueta(pedidos.format({"n": Reglas.refuerzos_pedidos(ejercito), "max": maximo}),
			Tema.FUENTE_TEXTO, 600, 23, Marcos.DORADO))
	var tipos := Contenido.tipos_de_unidad()
	for refuerzo: Dictionary in _datos_mejoras.get("refuerzos", []):
		var id_tipo: String = refuerzo.get("tipo", "")
		var fila := _fila_metal(id_tipo, tipos.get(id_tipo, {}).get("nombre", ""))
		var espacio := Control.new()
		espacio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila.add_child(espacio)
		var boton := Button.new()
		boton.custom_minimum_size = Vector2(190, 64)
		boton.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		boton.focus_mode = Control.FOCUS_NONE
		var plantilla: String = textos.get("pedir", "")
		var texto := plantilla.format({"costo": int(refuerzo.get("costo", 1))})
		if Reglas.puede_pedir(ejercito, refuerzo, maximo):
			Marcos.boton_dorado(boton, 28)
			boton.text = texto.to_upper()
		else:
			_boton_bloqueado(boton, texto)
		boton.pressed.connect(_pedir.bind(refuerzo))
		fila.add_child(boton)


func _mejorar(mejora: Dictionary) -> void:
	var nuevo := Reglas.mejorar(Juego.ejercito(_pais), mejora)
	if nuevo.is_empty():
		return
	_guardar(nuevo, _chip_mando)


func _pedir(refuerzo: Dictionary) -> void:
	var nuevo := Reglas.pedir(Juego.ejercito(_pais), refuerzo, int(_datos_mejoras.get("refuerzos_maximos", 3)))
	if nuevo.is_empty():
		return
	_guardar(nuevo, _chip_botin)


## Guarda la compra, vuelve a dibujar todo y hace saltar el número que bajó.
func _guardar(nuevo: Dictionary, chip: Label) -> void:
	Juego.poner_ejercito(_pais, nuevo)
	Juego.guardar()
	_llenar()
	chip.pivot_offset = chip.size / 2.0
	var tween := chip.create_tween()
	tween.tween_property(chip, "scale", Vector2(1.25, 1.25), 0.1)
	tween.tween_property(chip, "scale", Vector2.ONE, 0.2)


## Título de sección en mayúsculas y su ayuda debajo.
func _seccion(textos: Dictionary) -> void:
	var espacio := Control.new()
	espacio.custom_minimum_size = Vector2(0, 14)
	_contenido.add_child(espacio)
	var bloque := VBoxContainer.new()
	bloque.add_theme_constant_override("separation", -2)
	_contenido.add_child(bloque)
	bloque.add_child(_etiqueta(str(textos.get("titulo", "")).to_upper(), Tema.FUENTE_TITULO, 800, 48, CLARO))
	var ayuda := _etiqueta(textos.get("ayuda", ""), Tema.FUENTE_TEXTO, 400, 22, Marcos.TEXTO_SUAVE)
	ayuda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bloque.add_child(ayuda)


func _etiqueta(texto: String, ruta_fuente: String, grosor: int, tamano: int, color: Color) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.add_theme_font_override("font", Tema.fuente(ruta_fuente, grosor))
	etiqueta.add_theme_font_size_override("font_size", tamano)
	etiqueta.add_theme_color_override("font_color", color)
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return etiqueta


func _icono_imagen(textura: Texture2D, lado: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = textura
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(lado, lado)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## La figura de la ficha de batalla de ese tipo, recortada a lo que tiene dibujo.
func _figura(id_tipo: String) -> Texture2D:
	var clave := _pais + "/" + id_tipo
	if _recortes.has(clave):
		return _recortes[clave]
	var ruta := FIGURAS % [_pais, id_tipo]
	if not ResourceLoader.exists(ruta):
		ruta = FIGURAS % [FIGURA_DE_RESERVA.get(id_tipo, "de"), id_tipo]
	if not ResourceLoader.exists(ruta):
		_recortes[clave] = null
		return null
	var textura: Texture2D = load(ruta)
	var recorte := AtlasTexture.new()
	recorte.atlas = textura
	recorte.region = Rect2(textura.get_image().get_used_rect())
	_recortes[clave] = recorte
	return recorte


## Una fila de metal con la figura del tipo de unidad y su nombre. Lo demás se agrega a la fila.
func _fila_metal(id_tipo: String, nombre: String) -> HBoxContainer:
	var caja := PanelContainer.new()
	var estilo := Marcos.caja("boton_cuadrado")
	estilo.content_margin_top = 4
	estilo.content_margin_bottom = 4
	estilo.content_margin_left = 16
	estilo.content_margin_right = 14
	caja.add_theme_stylebox_override("panel", estilo)
	_contenido.add_child(caja)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 12)
	caja.add_child(fila)
	var figura := _icono_imagen(_figura(id_tipo), 78)
	fila.add_child(figura)
	var etiqueta := _etiqueta(nombre, Tema.FUENTE_TEXTO, 700, 26, CLARO)
	etiqueta.custom_minimum_size = Vector2(140, 0)
	etiqueta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fila.add_child(etiqueta)
	return fila


## Barra de experiencia: canal oscuro, relleno dorado y el texto encima.
func _barra(fraccion: float, texto: String) -> Control:
	var barra := Control.new()
	barra.custom_minimum_size = Vector2(0, 34)
	barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fuente := Tema.fuente(Tema.FUENTE_TEXTO, 600)
	barra.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, barra.size)
		var canal := StyleBoxFlat.new()
		canal.bg_color = Color("#121417")
		canal.set_corner_radius_all(17)
		canal.set_border_width_all(2)
		canal.border_color = Color("#454c55")
		barra.draw_style_box(canal, r)
		if fraccion > 0.0:
			var lleno := StyleBoxFlat.new()
			lleno.bg_color = Color("#d9a63a")
			lleno.set_corner_radius_all(15)
			barra.draw_style_box(lleno, Rect2(Vector2(2, 2), Vector2(maxf(30.0, (barra.size.x - 4) * fraccion), barra.size.y - 4)))
		var ancho := fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		var base := Vector2((barra.size.x - ancho) / 2.0, barra.size.y / 2.0 + 7)
		barra.draw_string_outline(fuente, base, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 4, Color(0, 0, 0, 0.6))
		barra.draw_string(fuente, base, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Marcos.TEXTO_CLARO))
	return barra


## «NIVEL 0» en una placa con borde de bronce.
func _insignia(texto: String) -> Control:
	var caja := PanelContainer.new()
	caja.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("#2a2620")
	estilo.set_border_width_all(2)
	estilo.border_color = BRONCE
	estilo.set_corner_radius_all(8)
	estilo.content_margin_left = 12
	estilo.content_margin_right = 12
	estilo.content_margin_top = 2
	estilo.content_margin_bottom = 2
	caja.add_theme_stylebox_override("panel", estilo)
	caja.add_child(_etiqueta(texto, Tema.FUENTE_TITULO, 800, 24, CLARO))
	return caja


## La lámina de papel de una mejora, con la figura de su tipo de unidad.
func _lamina(id_tipo: String) -> Control:
	var lamina := PanelContainer.new()
	lamina.custom_minimum_size = Vector2(140, 140)
	lamina.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	lamina.rotation_degrees = -2.0
	lamina.pivot_offset = Vector2(70, 70)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = PAPEL
	estilo.set_border_width_all(3)
	estilo.border_color = Color("#8a7046")
	estilo.set_corner_radius_all(4)
	estilo.shadow_color = Color(0, 0, 0, 0.45)
	estilo.shadow_size = 6
	estilo.shadow_offset = Vector2(3, 4)
	estilo.set_content_margin_all(10)
	lamina.add_theme_stylebox_override("panel", estilo)
	lamina.add_child(_icono_imagen(_figura(id_tipo), 116))
	return lamina


## Botón de metal apagado con un candado delante del texto (o un visto si ya está completa).
func _boton_bloqueado(boton: Button, texto: String, con_candado: bool = true) -> void:
	Marcos.boton_metal(boton)
	boton.disabled = true
	boton.text = texto.to_upper()
	boton.add_theme_font_override("font", Tema.fuente(Tema.FUENTE_TITULO, 800))
	boton.add_theme_font_size_override("font_size", 28)
	boton.add_theme_color_override("font_disabled_color", Marcos.TEXTO_SUAVE)
	boton.add_theme_constant_override("h_separation", 10)
	if con_candado:
		boton.icon = _candado()
	else:
		boton.icon = Marcos.textura("icono_visto")
		boton.expand_icon = true
		boton.add_theme_constant_override("icon_max_width", 30)
	boton.add_theme_color_override("icon_disabled_color", Marcos.TEXTO_SUAVE)


var _textura_candado: Texture2D

## Un candado chico dibujado en una imagen (no hay ícono en la hoja de Gemini).
func _candado() -> Texture2D:
	if _textura_candado != null:
		return _textura_candado
	var img := Image.create(24, 28, false, Image.FORMAT_RGBA8)
	var color := Color.WHITE
	# El cuerpo.
	for y in range(12, 28):
		for x in range(1, 23):
			img.set_pixel(x, y, color)
	# El arco.
	for y in range(0, 13):
		for x in range(0, 24):
			var d := Vector2(x - 11.5, y - 11.0).length()
			if d >= 6.5 and d <= 10.0 and y <= 11:
				img.set_pixel(x, y, color)
	# La cerradura.
	for y in range(17, 24):
		for x in range(10, 14):
			img.set_pixel(x, y, Color(0, 0, 0, 0))
	_textura_candado = ImageTexture.create_from_image(img)
	return _textura_candado


## Un cofre de botín dibujado en código (no hay ícono en la hoja de Gemini).
func _icono_cofre() -> Control:
	var cofre := Control.new()
	cofre.custom_minimum_size = Vector2(70, 66)
	cofre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cofre.draw.connect(func() -> void:
		var madera := Color("#6b5a3a")
		var oscuro := Color("#2e271b")
		var metal := Color("#9a8a6a")
		var tapa := PackedVector2Array([Vector2(6, 26), Vector2(10, 12), Vector2(60, 12), Vector2(64, 26)])
		cofre.draw_colored_polygon(tapa, madera.lightened(0.1))
		cofre.draw_rect(Rect2(6, 26, 58, 34), madera)
		cofre.draw_polyline(PackedVector2Array([Vector2(6, 26), Vector2(10, 12), Vector2(60, 12), Vector2(64, 26), Vector2(64, 60), Vector2(6, 60), Vector2(6, 26), Vector2(64, 26)]), oscuro, 3.0, true)
		for x in [16.0, 54.0]:
			cofre.draw_line(Vector2(x, 12), Vector2(x, 60), metal, 5.0)
		cofre.draw_rect(Rect2(29, 22, 12, 14), metal)
		cofre.draw_rect(Rect2(29, 22, 12, 14), oscuro, false, 2.0))
	return cofre


## Recuadro de aviso: ícono de información y un texto.
func _caja_aviso(texto: String) -> Control:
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
	fila.add_child(_icono_imagen(Marcos.textura("icono_info"), 40))
	var etiqueta := _etiqueta(texto, Tema.FUENTE_TEXTO, 400, 23, Marcos.TEXTO_CLARO)
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(etiqueta)
	return caja
