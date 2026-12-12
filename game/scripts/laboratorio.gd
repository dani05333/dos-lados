extends Control
## El Laboratorio: donde cada país gasta lo que ganó en las batallas.
## - Arriba: una pestaña por país (la pantalla toma sus colores) y sus puntos de mando y botín.
## - Experiencia: cuánto subió cada tipo de unidad (sube sola, no se compra).
## - Mejoras: se compran con puntos de mando.
## - Refuerzos: unidades extra para la próxima batalla, se piden con botín.
## Las reglas de compra están en reglas/laboratorio.gd.

const Tema = preload("res://scripts/tema.gd")
const Reglas = preload("res://scripts/reglas/laboratorio.gd")
const Recompensas = preload("res://scripts/reglas/recompensas.gd")
const Fechas = preload("res://scripts/reglas/fechas.gd")
const INICIO := "res://scenes/inicio.tscn"

var _textos: Dictionary = {}
var _datos_mejoras: Dictionary = {}
var _pais: String = ""
var _fondo: Panel
var _pestanas: HBoxContainer
var _chip_mando: Label
var _chip_botin: Label
var _contenido: VBoxContainer


func _ready() -> void:
	_textos = Contenido.textos_laboratorio()
	_datos_mejoras = Contenido.mejoras()
	Juego.cargar()

	_fondo = Panel.new()
	_fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fondo)

	var margen := MarginContainer.new()
	margen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lado in ["left", "right", "top", "bottom"]:
		margen.add_theme_constant_override("margin_" + lado, 32)
	add_child(margen)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 20)
	margen.add_child(columna)

	var cabeza := HBoxContainer.new()
	cabeza.add_theme_constant_override("separation", 20)
	columna.add_child(cabeza)
	var volver := Button.new()
	volver.theme_type_variation = "BotonSecundario"
	volver.text = "‹"
	volver.custom_minimum_size = Vector2(88, 88)
	volver.pressed.connect(func() -> void: get_tree().change_scene_to_file(INICIO))
	cabeza.add_child(volver)
	var titulo := Label.new()
	titulo.theme_type_variation = "Titulo"
	titulo.text = _textos.get("titulo", "")
	cabeza.add_child(titulo)

	_pestanas = HBoxContainer.new()
	_pestanas.add_theme_constant_override("separation", 12)
	columna.add_child(_pestanas)

	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 12)
	columna.add_child(chips)
	_chip_mando = _chip(chips, _textos.get("mando", ""))
	_chip_botin = _chip(chips, _textos.get("botin", ""))

	var desplazable := ScrollContainer.new()
	desplazable.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desplazable.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	columna.add_child(desplazable)
	# Un margen a la derecha para que la barra de desplazamiento no tape el texto.
	var con_margen := MarginContainer.new()
	con_margen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	con_margen.add_theme_constant_override("margin_right", 20)
	desplazable.add_child(con_margen)
	_contenido = VBoxContainer.new()
	_contenido.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_contenido.add_theme_constant_override("separation", 14)
	con_margen.add_child(_contenido)

	_elegir_pais(_pais_inicial())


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
	theme = Tema.crear(Contenido.pais(id).get("colores", {}))
	for hijo in _pestanas.get_children():
		hijo.queue_free()
	for p: Dictionary in Contenido.paises_jugables():
		var pestana := Button.new()
		pestana.text = p.get("nombre", "")
		pestana.custom_minimum_size = Vector2(0, 88)
		pestana.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if p.get("id", "") != id:
			pestana.theme_type_variation = "BotonSecundario"
		pestana.pressed.connect(_elegir_pais.bind(p.get("id", "")))
		_pestanas.add_child(pestana)
	_llenar()


## Una cajita con un nombre chico arriba y un número grande abajo.
func _chip(padre: Control, nombre: String) -> Label:
	var caja := PanelContainer.new()
	caja.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	padre.add_child(caja)
	var columna := VBoxContainer.new()
	caja.add_child(columna)
	var etiqueta := Label.new()
	etiqueta.theme_type_variation = "TextoSuave"
	etiqueta.add_theme_font_size_override("font_size", 26)
	etiqueta.text = nombre
	columna.add_child(etiqueta)
	var numero := Label.new()
	numero.theme_type_variation = "Titulo"
	numero.add_theme_font_size_override("font_size", 56)
	columna.add_child(numero)
	return numero


func _llenar() -> void:
	for hijo in _contenido.get_children():
		hijo.queue_free()
	var ejercito := Juego.ejercito(_pais)
	_chip_mando.text = str(int(ejercito.get("mando", 0)))
	_chip_botin.text = str(int(ejercito.get("botin", 0)))
	if Juego.ejercitos.get(_pais, {}).is_empty():
		_contenido.add_child(_texto(_textos.get("sin_nada", ""), "TextoSuave"))
	_llenar_experiencia(ejercito)
	_llenar_mejoras(ejercito)
	_llenar_refuerzos(ejercito)


func _llenar_experiencia(ejercito: Dictionary) -> void:
	var textos: Dictionary = _textos.get("experiencia", {})
	_seccion(textos)
	var experiencia: Dictionary = ejercito.get("experiencia", {})
	for tipo: Dictionary in Contenido.tipos_de_unidad().values():
		var puntos := int(experiencia.get(tipo.get("id", ""), 0))
		var nivel := Recompensas.nivel_de_experiencia(puntos)
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 16)
		_contenido.add_child(fila)
		var nombre := _texto(tipo.get("nombre", ""), "")
		nombre.custom_minimum_size = Vector2(200, 0)
		nombre.autowrap_mode = TextServer.AUTOWRAP_OFF
		fila.add_child(nombre)
		var barra := ProgressBar.new()
		barra.show_percentage = false
		barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		barra.custom_minimum_size = Vector2(0, 18)
		barra.max_value = Recompensas.EXPERIENCIA_POR_NIVEL
		barra.value = Recompensas.EXPERIENCIA_POR_NIVEL if nivel >= Recompensas.NIVEL_MAXIMO \
			else puntos % Recompensas.EXPERIENCIA_POR_NIVEL
		barra.add_theme_stylebox_override("fill", _caja_barra(Color(Contenido.pais(_pais).get("colores", {}).get("acento", "#f2c230"))))
		barra.add_theme_stylebox_override("background", _caja_barra(Color(0, 0, 0, 0.3)))
		fila.add_child(barra)
		var plantilla: String = textos.get("maximo", "") if nivel >= Recompensas.NIVEL_MAXIMO else textos.get("nivel", "")
		var etiqueta := _texto(plantilla.format({"n": nivel}), "TextoSuave")
		etiqueta.autowrap_mode = TextServer.AUTOWRAP_OFF
		fila.add_child(etiqueta)


func _llenar_mejoras(ejercito: Dictionary) -> void:
	var textos: Dictionary = _textos.get("mejoras", {})
	_seccion(textos)
	var fecha := Reglas.fecha_del_pais(_pais, Contenido.batallas_con_fecha(), Juego.mejores)
	var meses: Array = Contenido.textos_batalla().get("meses", [])
	var lista := Reglas.mejoras_de(_datos_mejoras.get("mejoras", []), _pais)
	if lista.is_empty():
		_contenido.add_child(_texto(textos.get("sin_mejoras", ""), "TextoSuave"))
	for mejora: Dictionary in lista:
		var existe := Reglas.disponible(mejora, fecha)
		var nivel := Reglas.nivel(ejercito, mejora)
		var maximo := int(mejora.get("niveles", 1))
		var tarjeta := PanelContainer.new()
		_contenido.add_child(tarjeta)
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 16)
		tarjeta.add_child(fila)
		var izquierda := VBoxContainer.new()
		izquierda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila.add_child(izquierda)
		var nombre := _texto(mejora.get("nombre", ""), "Titulo")
		nombre.add_theme_font_size_override("font_size", 36)
		izquierda.add_child(nombre)
		izquierda.add_child(_texto(mejora.get("descripcion", ""), "TextoSuave"))
		if existe:
			var nivel_texto: String = textos.get("nivel", "")
			izquierda.add_child(_texto(nivel_texto.format({"n": nivel, "max": maximo}), "Lugar"))
		else:
			izquierda.add_child(_texto(Fechas.en_palabras(mejora.get("desde", ""), textos.get("llega", ""), meses), "Lugar"))
		var boton := Button.new()
		boton.custom_minimum_size = Vector2(190, 88)
		boton.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if not existe:
			boton.text = textos.get("bloqueada", "")
			boton.disabled = true
			tarjeta.modulate.a = 0.6
		elif nivel >= maximo:
			boton.text = textos.get("completa", "")
			boton.disabled = true
		else:
			var plantilla: String = textos.get("mejorar", "")
			boton.text = plantilla.format({"costo": Reglas.costo_mejora(mejora, nivel)})
			boton.disabled = not Reglas.puede_mejorar(ejercito, mejora)
		boton.pressed.connect(_mejorar.bind(mejora))
		fila.add_child(boton)


func _llenar_refuerzos(ejercito: Dictionary) -> void:
	var textos: Dictionary = _textos.get("refuerzos", {})
	_seccion(textos)
	var maximo := int(_datos_mejoras.get("refuerzos_maximos", 3))
	var pedidos: String = textos.get("pedidos", "")
	_contenido.add_child(_texto(pedidos.format({"n": Reglas.refuerzos_pedidos(ejercito), "max": maximo}), "Lugar"))
	var tipos := Contenido.tipos_de_unidad()
	for refuerzo: Dictionary in _datos_mejoras.get("refuerzos", []):
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 16)
		_contenido.add_child(fila)
		var nombre := _texto(tipos.get(refuerzo.get("tipo", ""), {}).get("nombre", ""), "")
		nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila.add_child(nombre)
		var boton := Button.new()
		boton.theme_type_variation = "BotonSecundario"
		boton.custom_minimum_size = Vector2(190, 88)
		var plantilla: String = textos.get("pedir", "")
		boton.text = plantilla.format({"costo": int(refuerzo.get("costo", 1))})
		boton.disabled = not Reglas.puede_pedir(ejercito, refuerzo, maximo)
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


func _seccion(textos: Dictionary) -> void:
	var espacio := Control.new()
	espacio.custom_minimum_size = Vector2(0, 12)
	_contenido.add_child(espacio)
	var titulo := _texto(textos.get("titulo", ""), "Titulo")
	titulo.add_theme_font_size_override("font_size", 44)
	_contenido.add_child(titulo)
	_contenido.add_child(_texto(textos.get("ayuda", ""), "TextoSuave"))


func _texto(contenido: String, variacion: String) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = contenido
	etiqueta.theme_type_variation = variacion
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if variacion == "TextoSuave" or variacion == "Lugar":
		etiqueta.add_theme_font_size_override("font_size", 26)
	return etiqueta


func _caja_barra(color: Color) -> StyleBoxFlat:
	var caja := StyleBoxFlat.new()
	caja.bg_color = color
	caja.set_corner_radius_all(9)
	return caja
