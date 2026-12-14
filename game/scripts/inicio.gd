extends Control
## Pantalla de inicio: el mapa de Europa con un marcador por batalla.
## Tocas un marcador y abajo aparece su tarjeta (fecha, nombre, con qué bando juegas).
## «Jugar» acerca el mapa al lugar de la batalla y la abre.
## Sobre el mapa están los ejércitos de la fecha que se ve: al tocar uno se abre su ficha.
## Al costado: Laboratorio (mejorar el ejército de cada país), Fuentes y Pruebas (prototipos y versiones viejas).
## Siempre se juega con el bando que ganó la batalla en la realidad.

const Tema = preload("res://scripts/tema.gd")
const Iconos = preload("res://scripts/iconos.gd")
const MapaEuropa = preload("res://scripts/inicio/mapa_europa.gd")
const Campana = preload("res://scripts/reglas/campana.gd")
const Fronteras = preload("res://scripts/reglas/fronteras.gd")
const Bienvenida = preload("res://scripts/inicio/bienvenida.gd")
const Introduccion = preload("res://scripts/inicio/introduccion.gd")
const EjercitoEnMapa = preload("res://scripts/inicio/ejercito_en_mapa.gd")
const Ejercitos = preload("res://scripts/reglas/ejercitos.gd")

const BATALLA := "res://scenes/batalla3d/batalla_3d.tscn"
const LABORATORIO := "res://scenes/laboratorio.tscn"
const ESCENA := "res://scenes/escena.tscn"
const PROTOTIPO := "res://scenes/prototipo/escena_animada.tscn"
const PROTOTIPO_BASE := "res://scenes/prototipo/base_red.tscn"
const FONDO := Color("#15161a")

var _textos: Dictionary = {}
var _mapa: MapaEuropa
var _tarjeta: PanelContainer
var _fecha: Label
var _nombre: Label
var _bando: Label
var _boton_jugar: Button
var _estados: Dictionary = {}
var _elegida: String = ""
var _capa_hojas: Control
var _titulo: Control
var _iconos: Array[Button] = []
var _saludo: Label


func _ready() -> void:
	theme = Tema.crear(Tema.NEUTRO)
	Juego.cargar()
	_textos = Contenido.textos_inicio()

	var fondo := ColorRect.new()
	fondo.color = FONDO
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	_armar_mapa()
	_armar_titulo()
	_armar_iconos()
	_armar_tarjeta()
	# Los ejércitos del mapa no se ponen debajo de los botones redondos.
	var zonas: Array[Rect2] = []
	for icono in _iconos:
		zonas.append(Rect2(icono.position - Vector2(_mapa.offset_left, _mapa.offset_top), icono.size))
	_mapa.obstaculos_extra = zonas

	_capa_hojas = Control.new()
	_capa_hojas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_capa_hojas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_capa_hojas)

	# Empieza elegida la batalla que toca jugar.
	var ids := _ids_campana()
	if not ids.is_empty():
		_elegir_batalla(Campana.la_que_toca(ids, Juego.mejores))

	# Quien entra por primera vez ve la bienvenida y después la introducción histórica.
	if not Juego.vio_bienvenida:
		_abrir_bienvenida()
	elif not Juego.vio_introduccion:
		_abrir_introduccion.call_deferred()


func _armar_titulo() -> void:
	var columna := VBoxContainer.new()
	columna.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	columna.offset_left = 40
	columna.offset_right = -40
	columna.offset_top = 28
	_titulo = columna
	columna.add_theme_constant_override("separation", 4)
	columna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(columna)
	_saludo = Label.new()
	_saludo.theme_type_variation = "Lugar"
	columna.add_child(_saludo)
	_poner_saludo()
	var titulo := Label.new()
	titulo.theme_type_variation = "Titulo"
	titulo.text = _textos.get("titulo", "")
	columna.add_child(titulo)
	var subtitulo := Label.new()
	subtitulo.theme_type_variation = "TextoSuave"
	subtitulo.add_theme_font_size_override("font_size", 26)
	subtitulo.text = _textos.get("subtitulo", "")
	subtitulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	columna.add_child(subtitulo)


## «Hola, Ana» arriba del título (o «Hola, Comandante» si no puso nombre).
## No se ve hasta que pasó por la bienvenida.
func _poner_saludo() -> void:
	var textos := Contenido.textos_bienvenida()
	var plantilla: String = textos.get("saludo_inicio", "")
	_saludo.text = plantilla.format({"nombre": Juego.nombre_para_mostrar(textos.get("nombre_de_reserva", ""))})
	_saludo.visible = Juego.vio_bienvenida


func _armar_mapa() -> void:
	_mapa = MapaEuropa.new()
	_mapa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mapa.offset_top = 200
	_mapa.offset_bottom = -356
	add_child(_mapa)
	_mapa.cargar(Contenido.mapa_europa())
	_mapa.cargar_fronteras(Contenido.fronteras())
	for b: Dictionary in Contenido.campana():
		_mapa.agregar_marcador(b.get("id", ""), b.get("lugar", [0, 0]), b.get("rotulo", ""), b.get("rotulo_a_la_izquierda", false))
	_estados = Campana.estados(_ids_campana(), Juego.mejores)
	_mapa.poner_estados(_estados)
	_mapa.batalla_elegida.connect(_elegir_batalla)
	_mapa.cargar_ejercitos(Contenido.ejercitos())
	_mapa.ejercito_elegido.connect(_abrir_ficha_ejercito)
	_mostrar_foto_de_la_guerra()


## El mapa muestra Europa en la fecha de la próxima batalla. Si desde la última visita la
## campaña avanzó, primero se ve la foto vieja y después aparece la nueva.
func _mostrar_foto_de_la_guerra() -> void:
	var fechas := _mapa.fechas_de_fotos()
	if fechas.is_empty():
		return
	var batallas: Array = []
	for id: String in _ids_campana():
		batallas.append({"id": id, "fecha_inicio": Contenido.batalla(id).get("fecha_inicio", "")})
	var nueva := Fronteras.foto_para(fechas, Fronteras.fecha_de_la_guerra(batallas, Juego.mejores))
	var vista := fechas.find(Juego.fecha_mapa)
	if vista != -1 and vista != nueva:
		_mapa.mostrar_foto(vista)
		_mapa.mostrar_foto(nueva, true)
	else:
		_mapa.mostrar_foto(nueva)
	if Juego.fecha_mapa != fechas[nueva]:
		Juego.fecha_mapa = fechas[nueva]
		Juego.guardar()


func _ids_campana() -> Array:
	return Contenido.campana().map(func(b: Dictionary) -> String: return b.get("id", ""))


## Los iconos redondos del costado derecho, sobre el mapa.
func _armar_iconos() -> void:
	var x := get_viewport_rect().size.x - 120
	var laboratorio := _boton_icono(Iconos.matraz, func() -> void: get_tree().change_scene_to_file(LABORATORIO))
	laboratorio.position = Vector2(x, 230)
	# Un punto dorado si algún país tiene algo para gastar.
	if _hay_algo_para_gastar():
		laboratorio.draw.connect(func() -> void: laboratorio.draw_circle(Vector2(76, 14), 10.0, Color(Tema.NEUTRO["acento"])))
	var fuentes := _boton_icono(Iconos.info, _abrir_info)
	fuentes.position = Vector2(x, 336)
	var pruebas := _boton_icono(Iconos.engranaje, _abrir_pruebas)
	pruebas.position = Vector2(x, 442)


func _hay_algo_para_gastar() -> bool:
	Juego.cargar()
	for id: String in Juego.ejercitos:
		var e: Dictionary = Juego.ejercitos[id]
		if int(e.get("mando", 0)) > 0 or int(e.get("botin", 0)) > 0:
			return true
	return false


func _boton_icono(dibujo: Callable, al_tocar: Callable) -> Button:
	var boton := Button.new()
	boton.flat = true
	boton.custom_minimum_size = Vector2(88, 88)
	boton.size = Vector2(88, 88)
	boton.focus_mode = Control.FOCUS_NONE
	boton.pressed.connect(al_tocar)
	_iconos.append(boton)
	boton.draw.connect(func() -> void:
		var c := boton.size / 2.0
		boton.draw_circle(c, 42.0, Color(FONDO, 0.85))
		boton.draw_arc(c, 42.0, 0.0, TAU, 48, Color(1, 1, 1, 0.25), 2.0, true)
		dibujo.call(boton, c, Color.WHITE))
	add_child(boton)
	return boton


func _armar_tarjeta() -> void:
	_tarjeta = PanelContainer.new()
	_tarjeta.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_tarjeta.offset_left = 24
	_tarjeta.offset_right = -24
	_tarjeta.offset_top = -344
	_tarjeta.offset_bottom = -24
	add_child(_tarjeta)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 6)
	_tarjeta.add_child(columna)
	_fecha = Label.new()
	_fecha.theme_type_variation = "Lugar"
	columna.add_child(_fecha)
	_nombre = Label.new()
	_nombre.theme_type_variation = "Titulo"
	_nombre.add_theme_font_size_override("font_size", 48)
	columna.add_child(_nombre)
	_bando = Label.new()
	_bando.theme_type_variation = "TextoSuave"
	_bando.add_theme_font_size_override("font_size", 26)
	_bando.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	columna.add_child(_bando)
	var espacio := Control.new()
	espacio.custom_minimum_size = Vector2(0, 10)
	columna.add_child(espacio)
	_boton_jugar = Button.new()
	_boton_jugar.text = _textos.get("jugar", "Jugar")
	_boton_jugar.custom_minimum_size = Vector2(0, 96)
	_boton_jugar.pressed.connect(_jugar)
	columna.add_child(_boton_jugar)


## Llena la tarjeta con los datos de la batalla (de su propio JSON).
func _elegir_batalla(id: String) -> void:
	_elegida = id
	_mapa.elegir(id)
	var datos := Contenido.batalla(id)
	var nombre_bando := ""
	for b: Dictionary in datos.get("bandos", []):
		if b.get("id", "") == datos.get("jugador", ""):
			nombre_bando = b.get("nombre", "")
	_fecha.text = datos.get("fecha", "")
	_nombre.text = datos.get("nombre", "")
	var plantilla: String = _textos.get("juegas_con", "")
	_bando.text = plantilla.format({"bando": nombre_bando})
	_boton_jugar.disabled = false
	_boton_jugar.text = _textos.get("jugar", "Jugar")
	match _estados.get(id, ""):
		Campana.GANADA:
			_boton_jugar.text = _textos.get("jugar_otra_vez", "")
		Campana.BLOQUEADA:
			var anterior := Contenido.batalla(Campana.anterior(_ids_campana(), id))
			var aviso: String = _textos.get("bloqueada", "")
			_bando.text = aviso.format({"anterior": anterior.get("nombre", "")})
			_boton_jugar.text = _textos.get("boton_bloqueada", "")
			_boton_jugar.disabled = true
	# Un pequeño salto para que se note el cambio.
	_tarjeta.pivot_offset = _tarjeta.size / 2.0
	var tween := _tarjeta.create_tween()
	tween.tween_property(_tarjeta, "scale", Vector2(1.03, 1.03), 0.1)
	tween.tween_property(_tarjeta, "scale", Vector2.ONE, 0.15)


## Acerca el mapa al marcador, oscurece la pantalla y abre la batalla.
func _jugar() -> void:
	if _elegida.is_empty() or _boton_jugar.disabled:
		return
	var lugar: Array = [0, 0]
	for b: Dictionary in Contenido.campana():
		if b.get("id", "") == _elegida:
			lugar = b.get("lugar", [0, 0])
	_mapa.pivot_offset = _mapa.proyectar(lugar[1], lugar[0])
	var negro := ColorRect.new()
	negro.color = Color(0, 0, 0, 0)
	negro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(negro)
	var tween := create_tween().set_parallel()
	tween.tween_property(_mapa, "scale", Vector2(5, 5), 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_property(negro, "color:a", 1.0, 0.7).set_ease(Tween.EASE_IN)
	for otro: Control in [_tarjeta, _titulo, _iconos[0], _iconos[1]]:
		tween.tween_property(otro, "modulate:a", 0.0, 0.25)
	await tween.finished
	_abrir_batalla(_elegida)


func _abrir_batalla(id: String, de_prueba: bool = false) -> void:
	Juego.batalla = id
	Juego.de_prueba = de_prueba
	get_tree().change_scene_to_file(BATALLA)


# --- Hojas que suben desde abajo ------------------------------------------------

func _abrir_pruebas() -> void:
	var lab: Dictionary = _textos.get("pruebas", {})
	var opciones: Dictionary = lab.get("opciones", {}).duplicate()
	var contenido := VBoxContainer.new()
	contenido.add_theme_constant_override("separation", 16)
	contenido.add_child(_parrafo(lab.get("texto", ""), "TextoSuave"))
	var acciones := {}
	# Cada batalla de la campaña, para probarla sin haber ganado las anteriores.
	var plantilla: String = opciones.get("batalla", "{nombre}")
	for id: String in _ids_campana():
		opciones["batalla_" + id] = plantilla.format({"nombre": Contenido.batalla(id).get("nombre", id)})
		acciones["batalla_" + id] = _abrir_batalla.bind(id, true)
	acciones.merge({
		"prueba": _abrir_batalla.bind("", true),
		"tren": func() -> void: get_tree().change_scene_to_file(PROTOTIPO),
		"red": func() -> void: get_tree().change_scene_to_file(PROTOTIPO_BASE),
		"prologo_de": _prologo.bind("de"),
		"prologo_pl": _prologo.bind("pl"),
		"tutorial": _repetir_tutorial,
		"como_alguien_nuevo": _como_alguien_nuevo,
	})
	for clave: String in acciones:
		var boton := Button.new()
		boton.theme_type_variation = "BotonSecundario"
		boton.text = opciones.get(clave, clave)
		boton.custom_minimum_size = Vector2(0, 88)
		boton.pressed.connect(acciones[clave])
		contenido.add_child(boton)
	_abrir_hoja(lab.get("titulo", ""), contenido)


## El botón de información: «Cómo se juega» (la bienvenida otra vez), la introducción y «Fuentes».
func _abrir_info() -> void:
	var info: Dictionary = _textos.get("info", {})
	var contenido := VBoxContainer.new()
	contenido.add_theme_constant_override("separation", 16)
	var acciones := {
		"como_se_juega": func() -> void:
			_cerrar_hojas()
			_abrir_bienvenida(),
		"introduccion": func() -> void:
			_cerrar_hojas()
			_abrir_introduccion(),
		"fuentes": func() -> void:
			_cerrar_hojas()
			_abrir_fuentes(),
	}
	for clave: String in acciones:
		var boton := Button.new()
		boton.theme_type_variation = "BotonSecundario"
		boton.text = info.get(clave, clave)
		boton.custom_minimum_size = Vector2(0, 88)
		boton.pressed.connect(acciones[clave])
		contenido.add_child(boton)
	_abrir_hoja(info.get("titulo", ""), contenido)


func _abrir_bienvenida() -> void:
	var bienvenida := Bienvenida.new()
	bienvenida.terminada.connect(_al_terminar_bienvenida)
	add_child(bienvenida)


func _al_terminar_bienvenida() -> void:
	_poner_saludo()
	if not Juego.vio_introduccion:
		_abrir_introduccion()


## La introducción histórica sobre el mapa. Mientras dura se esconden la tarjeta,
## el título, los iconos y los marcadores.
func _abrir_introduccion() -> void:
	_mostrar_interfaz(false)
	var intro := Introduccion.new()
	intro.mapa = _mapa
	intro.terminada.connect(_al_terminar_introduccion)
	add_child(intro)


## Al terminar vuelve todo. Con «Empezar la batalla» elige la primera batalla y la abre.
func _al_terminar_introduccion(empezar: bool) -> void:
	var ids := _ids_campana()
	if empezar and not ids.is_empty():
		_mapa.mostrar_marcadores(true)
		_elegir_batalla(ids[0])
		_jugar()
	else:
		_mostrar_interfaz(true)


func _mostrar_interfaz(mostrar: bool) -> void:
	_mapa.mostrar_marcadores(mostrar)
	var tween := create_tween().set_parallel()
	var controles: Array[Control] = [_tarjeta, _titulo]
	controles.append_array(_iconos)
	for control in controles:
		control.visible = true
		tween.tween_property(control, "modulate:a", 1.0 if mostrar else 0.0, 0.3)
	if not mostrar:
		await tween.finished
		for control in controles:
			control.visible = false


## Abre la primera batalla de la campaña con el tutorial otra vez (de prueba: sin recompensas).
func _repetir_tutorial() -> void:
	Juego.vio_tutorial = false
	Juego.guardar()
	var ids := _ids_campana()
	if not ids.is_empty():
		_abrir_batalla(ids[0], true)


## Borra el nombre y vuelve a mostrar la bienvenida y el tutorial (lo demás de la partida se queda).
func _como_alguien_nuevo() -> void:
	Juego.poner_nombre("")
	Juego.vio_bienvenida = false
	Juego.vio_introduccion = false
	Juego.vio_tutorial = false
	Juego.guardar()
	get_tree().reload_current_scene()


## Quita al instante las hojas abiertas (para abrir otra cosa en su lugar).
func _cerrar_hojas() -> void:
	for hijo in _capa_hojas.get_children():
		hijo.queue_free()


func _abrir_fuentes() -> void:
	var fuentes: Dictionary = _textos.get("fuentes", {})
	var contenido := VBoxContainer.new()
	contenido.add_theme_constant_override("separation", 16)
	for p: String in fuentes.get("parrafos", []):
		contenido.add_child(_parrafo(p, ""))
	_abrir_hoja(fuentes.get("titulo", ""), contenido)


func _parrafo(texto: String, variacion: String) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.theme_type_variation = variacion
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	etiqueta.custom_minimum_size = Vector2(600, 0)
	return etiqueta


## Una hoja con título, contenido y «Cerrar», que sube desde abajo sobre un velo oscuro.
func _abrir_hoja(titulo: String, contenido: Control) -> void:
	var velo := ColorRect.new()
	velo.color = Color(0, 0, 0, 0)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_capa_hojas.add_child(velo)

	var hoja := PanelContainer.new()
	hoja.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hoja.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_capa_hojas.add_child(hoja)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 20)
	hoja.add_child(columna)
	var cabeza := Label.new()
	cabeza.theme_type_variation = "Titulo"
	cabeza.add_theme_font_size_override("font_size", 48)
	cabeza.text = titulo
	columna.add_child(cabeza)
	columna.add_child(contenido)
	var cerrar := Button.new()
	cerrar.text = _textos.get("cerrar", "Cerrar")
	cerrar.custom_minimum_size = Vector2(0, 96)
	columna.add_child(cerrar)

	var cerrar_hoja := func() -> void:
		var salida := create_tween().set_parallel()
		salida.tween_property(velo, "color:a", 0.0, 0.25)
		salida.tween_property(hoja, "position:y", get_viewport_rect().size.y, 0.25).set_ease(Tween.EASE_IN)
		await salida.finished
		velo.queue_free()
		hoja.queue_free()
	cerrar.pressed.connect(cerrar_hoja)
	velo.gui_input.connect(func(evento: InputEvent) -> void:
		if evento is InputEventMouseButton and (evento as InputEventMouseButton).pressed:
			cerrar_hoja.call())

	# Espera un cuadro para conocer la altura de la hoja y la hace subir.
	await get_tree().process_frame
	var destino := hoja.position.y
	hoja.position.y = get_viewport_rect().size.y
	var entrada := create_tween().set_parallel()
	entrada.tween_property(velo, "color:a", 0.55, 0.3)
	entrada.tween_property(hoja, "position:y", destino, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## La ficha de un ejército tocado en el mapa: su fichita en grande, el país, el nombre y el texto.
## Queda justo arriba de la tarjeta de la batalla. Se cierra con «Cerrar» o tocando fuera.
func _abrir_ficha_ejercito(ejercito: Dictionary, pais: Dictionary) -> void:
	_cerrar_hojas()
	var capa := Control.new()
	capa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capa.mouse_filter = Control.MOUSE_FILTER_STOP
	_capa_hojas.add_child(capa)
	var velo := ColorRect.new()
	velo.color = Color(0, 0, 0, 0.3)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(velo)

	var color_pais: Color = pais.get("color", Color("#8c99a6"))
	var ficha := PanelContainer.new()
	ficha.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	ficha.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ficha.offset_left = 24
	ficha.offset_right = -24
	ficha.offset_top = _tarjeta.offset_top - 16
	ficha.offset_bottom = _tarjeta.offset_top - 16
	# El mismo fondo que las otras tarjetas, con una franja del color del país a la izquierda.
	var caja := get_theme_stylebox("panel", "PanelContainer").duplicate() as StyleBoxFlat
	if caja != null:
		caja.border_width_left = 10
		caja.border_color = color_pais
		ficha.add_theme_stylebox_override("panel", caja)
	capa.add_child(ficha)

	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 14)
	ficha.add_child(columna)
	var cabeza := HBoxContainer.new()
	cabeza.add_theme_constant_override("separation", 18)
	columna.add_child(cabeza)
	var dibujo := EjercitoEnMapa.new()
	dibujo.tipo = str(ejercito.get("tipo", ""))
	dibujo.fondo = Ejercitos.color_de_ficha(color_pais)
	dibujo.aumento = 2.2
	dibujo.custom_minimum_size = Vector2(100, 76)
	dibujo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dibujo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cabeza.add_child(dibujo)
	var titulos := VBoxContainer.new()
	titulos.add_theme_constant_override("separation", 2)
	titulos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titulos.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cabeza.add_child(titulos)
	var nombre_pais := Label.new()
	nombre_pais.theme_type_variation = "Lugar"
	nombre_pais.text = str(pais.get("nombre", ""))
	titulos.add_child(nombre_pais)
	var nombre := Label.new()
	nombre.theme_type_variation = "Titulo"
	nombre.add_theme_font_size_override("font_size", 40)
	nombre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nombre.text = str(ejercito.get("nombre", ""))
	titulos.add_child(nombre)
	var texto := Label.new()
	texto.add_theme_font_size_override("font_size", 28)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.custom_minimum_size = Vector2(560, 0)
	texto.text = str(ejercito.get("texto", ""))
	columna.add_child(texto)
	var cerrar := Button.new()
	cerrar.theme_type_variation = "BotonSecundario"
	cerrar.text = _textos.get("cerrar", "Cerrar")
	cerrar.custom_minimum_size = Vector2(0, 88)
	columna.add_child(cerrar)

	var cerrar_ficha := func() -> void:
		if capa.is_queued_for_deletion():
			return
		capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mapa.elegir_ejercito("")
		var salida := capa.create_tween()
		salida.tween_property(capa, "modulate:a", 0.0, 0.18)
		salida.tween_callback(capa.queue_free)
	cerrar.pressed.connect(cerrar_ficha)
	capa.gui_input.connect(func(evento: InputEvent) -> void:
		var boton := evento as InputEventMouseButton
		if boton != null and boton.pressed:
			cerrar_ficha.call())

	# Aparece con un fundido.
	capa.modulate.a = 0.0
	capa.create_tween().tween_property(capa, "modulate:a", 1.0, 0.2)


## El prólogo antiguo (de cuando se elegía país), guardado en el laboratorio.
func _prologo(id_pais: String) -> void:
	Juego.nueva_partida(id_pais)
	Juego.guardar()
	get_tree().change_scene_to_file(ESCENA)
