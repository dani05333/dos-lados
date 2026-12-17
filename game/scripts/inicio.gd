extends Control
## Pantalla de inicio: el mapa de Europa con un marcador por batalla.
## Tocas un marcador y abajo aparece su tarjeta (fecha, nombre, con qué bando juegas).
## «Jugar» acerca el mapa al lugar de la batalla y la abre.
## Sobre el mapa están los ejércitos de la fecha que se ve: al tocar uno se abre su ficha.
## Al costado: Laboratorio (mejorar el ejército de cada país), Fuentes y Pruebas (prototipos y versiones viejas).
## Se juega con el bando que ganó la batalla en la realidad, o, en las de «resistir», con el
## que la perdió pero aguantó más de lo que nadie esperaba (Westerplatte, Varsovia...). Alguna,
## como Arras, se juega con el bando que contraatacó, y lo dice en su «textos.juegas_con». Si el
## objetivo no es «tomar» un lugar, la batalla lo dice en su «textos.objetivo_tarjeta».

const Tema = preload("res://scripts/tema.gd")
const Iconos = preload("res://scripts/iconos.gd")
const MapaEuropa = preload("res://scripts/inicio/mapa_europa.gd")
const Campana = preload("res://scripts/reglas/campana.gd")
const Fronteras = preload("res://scripts/reglas/fronteras.gd")
const Bienvenida = preload("res://scripts/inicio/bienvenida.gd")
const Introduccion = preload("res://scripts/inicio/introduccion.gd")
const EjercitoEnMapa = preload("res://scripts/inicio/ejercito_en_mapa.gd")
const Ejercitos = preload("res://scripts/reglas/ejercitos.gd")
const Marcos = preload("res://scripts/marcos.gd")
const AjustesSonido = preload("res://scripts/ajustes_sonido.gd")
const Hechos = preload("res://scripts/reglas/hechos.gd")
const Noticias = preload("res://scripts/inicio/noticias.gd")
const LibroDeLaGuerra = preload("res://scripts/inicio/libro.gd")
const Perfiles = preload("res://scripts/inicio/perfiles.gd")
const Pantallas = preload("res://scripts/inicio/pantallas.gd")
const BarraGuerra = preload("res://scripts/inicio/barra_guerra.gd")
const Fechas = preload("res://scripts/reglas/fechas.gd")

const BATALLA := "res://scenes/batalla/batalla.tscn"
const LABORATORIO := "res://scenes/laboratorio.tscn"
const ESCENA := "res://scenes/escena.tscn"
const PROTOTIPO := "res://scenes/prototipo/escena_animada.tscn"
const PROTOTIPO_BASE := "res://scenes/prototipo/base_red.tscn"
const FONDO := Color("#15161a")
## Lo alto de la placa del título y del panel de abajo: el mapa queda entre los dos.
const ALTO_TITULO := 244.0
const ALTO_PANEL := 440.0
## Distancia entre los botones redondos del costado (caben seis entre el título y la tarjeta).
const PASO_ICONOS := 98.0
## Tamaños del nombre de la batalla: el más grande que quepa en una línea.
## El bando, como mucho así de ancho; si es más largo, en dos líneas.
const ANCHO_MAX_BANDO := 210.0
const TAMANOS_NOMBRE: Array[int] = [50, 46, 42, 38, 34, 30]
const DORADO_SALUDO := Color("#e8c25a")
const SEPARADOR := Color(0.79, 0.62, 0.35, 0.55)

var _textos: Dictionary = {}
var _mapa: MapaEuropa
var _tarjeta: PanelContainer
var _fecha: Label
var _nombre: Label
var _bando: Label
var _juegas_con: Label
var _bandera: TextureRect
var _bandera_color: ColorRect
var _objetivo: Label
var _estrellas: Array[TextureRect] = []
var _cinta_fecha: PanelContainer
var _etiqueta_dificultad: Label
var _texto_cinta: Label
var _boton_jugar: Button
var _estados: Dictionary = {}
var _elegida: String = ""
var _capa_hojas: Control
var _titulo: Control
var _iconos: Array[Button] = []
var _saludo: Label
var _fila_saludo: HBoxContainer
var _boton_frente: Button
var _boton_mi_batalla: Button
var _texto_progreso: Label
var _barra_guerra: BarraGuerra
var _frente: String = "europa"
## Zonas del mapa que tapan los botones (los ejércitos no se ponen ahí).
var _zonas_mapa: Array[Rect2] = []
## La fecha de la campaña (la de la próxima batalla, o el final de la última si ganó todas).
var _fecha_guerra: String = ""
## Si al entrar el mapa pasa de la foto vieja a la nueva (las noticias esperan a que termine).
var _mapa_cambia: bool = false


func _ready() -> void:
	theme = Tema.crear(Tema.NEUTRO)
	Juego.cargar()
	_textos = Contenido.textos_inicio()
	Sonido.musica("inicio")
	# Si llega de la nube una partida más nueva de tu perfil (jugaste en otro aparato), se vuelve a armar.
	Cuenta.partida_recargada.connect(func() -> void: get_tree().reload_current_scene())

	var fondo := ColorRect.new()
	fondo.color = FONDO
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	# El mapa abre en el frente de la batalla que toca (la campaña empieza en China en 1937).
	var ids_al_entrar := _ids_campana()
	if not ids_al_entrar.is_empty():
		_frente = Contenido.frente_de_batalla(Campana.la_que_toca(ids_al_entrar, Juego.mejores))
	_armar_mapa()
	_armar_titulo()
	_armar_iconos()
	_armar_tarjeta()
	_armar_boton_frente()
	_armar_boton_mi_batalla()
	# Los ejércitos del mapa no se ponen debajo de los botones redondos ni de los de arriba.
	for icono: Control in _iconos + [_boton_frente, _boton_mi_batalla]:
		_zonas_mapa.append(Rect2(icono.position - Vector2(_mapa.offset_left, _mapa.offset_top), icono.size))
	_mapa.obstaculos_extra = _zonas_mapa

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
	else:
		_contar_noticias()


## La placa de metal con el saludo y el título, y la cinta oscura con el subtítulo.
func _armar_titulo() -> void:
	var titulo_entero := Control.new()
	titulo_entero.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	titulo_entero.offset_bottom = ALTO_TITULO
	titulo_entero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_titulo = titulo_entero
	add_child(titulo_entero)

	var placa := PanelContainer.new()
	placa.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	placa.offset_left = 6
	placa.offset_right = -6
	placa.offset_top = 6
	placa.offset_bottom = 172
	placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placa.add_theme_stylebox_override("panel", Marcos.caja("placa_titulo"))
	titulo_entero.add_child(placa)
	var columna := VBoxContainer.new()
	columna.alignment = BoxContainer.ALIGNMENT_CENTER
	columna.add_theme_constant_override("separation", -6)
	columna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placa.add_child(columna)
	# Las estrellas son imágenes: el carácter ★ no está en las fuentes del juego y en la web
	# salía como un cuadrito.
	_fila_saludo = HBoxContainer.new()
	_fila_saludo.alignment = BoxContainer.ALIGNMENT_CENTER
	_fila_saludo.add_theme_constant_override("separation", 12)
	_fila_saludo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columna.add_child(_fila_saludo)
	_fila_saludo.add_child(_estrella_saludo())
	_saludo = Label.new()
	_saludo.add_theme_font_override("font", Tema.fuente(Tema.FUENTE_TEXTO, 700))
	_saludo.add_theme_font_size_override("font_size", 28)
	_saludo.add_theme_color_override("font_color", DORADO_SALUDO)
	_fila_saludo.add_child(_saludo)
	_fila_saludo.add_child(_estrella_saludo())
	_poner_saludo()
	var titulo := Label.new()
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_override("font", Tema.fuente(Tema.FUENTE_TITULO, 800))
	titulo.add_theme_font_size_override("font_size", 70)
	titulo.add_theme_color_override("font_color", Color("#eadfc4"))
	titulo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	titulo.add_theme_constant_override("shadow_offset_y", 3)
	titulo.text = str(_textos.get("titulo", "")).to_upper()
	columna.add_child(titulo)

	var cinta := PanelContainer.new()
	cinta.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	cinta.offset_left = -330
	cinta.offset_right = 330
	cinta.offset_top = 148
	cinta.offset_bottom = ALTO_TITULO
	cinta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cinta.add_theme_stylebox_override("panel", Marcos.caja("cinta_oscura"))
	titulo_entero.add_child(cinta)
	# En la cinta, en vez del subtítulo, cuánto llevas de la guerra: la fecha y la batalla
	# que tocan, y una barra de 1937 a 1945.
	var avance := VBoxContainer.new()
	avance.alignment = BoxContainer.ALIGNMENT_CENTER
	avance.add_theme_constant_override("separation", 2)
	avance.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cinta.add_child(avance)
	_texto_progreso = Label.new()
	_texto_progreso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto_progreso.add_theme_font_override("font", Tema.fuente(Tema.FUENTE_TEXTO, 600))
	_texto_progreso.add_theme_font_size_override("font_size", 21)
	_texto_progreso.add_theme_color_override("font_color", Marcos.TEXTO_CLARO)
	avance.add_child(_texto_progreso)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	avance.add_child(fila)
	var anio_inicio := _etiqueta(Tema.fuente(Tema.FUENTE_TEXTO, 700), 17, Marcos.TEXTO_SUAVE)
	fila.add_child(anio_inicio)
	_barra_guerra = BarraGuerra.new()
	_barra_guerra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_barra_guerra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(_barra_guerra)
	var anio_fin := _etiqueta(Tema.fuente(Tema.FUENTE_TEXTO, 700), 17, Marcos.TEXTO_SUAVE)
	fila.add_child(anio_fin)
	_poner_progreso()
	anio_inicio.text = _barra_guerra.inicio.substr(0, 4)
	anio_fin.text = _barra_guerra.fin.substr(0, 4)


## «Hola, Ana» arriba del título (o «Hola, Comandante» si no puso nombre).
## No se ve hasta que pasó por la bienvenida.
func _poner_saludo() -> void:
	var textos := Contenido.textos_bienvenida()
	var plantilla: String = textos.get("saludo_inicio", "")
	_saludo.text = plantilla.format({"nombre": Juego.nombre_para_mostrar(textos.get("nombre_de_reserva", ""))})
	# Sin bienvenida todavía no hay saludo, pero el lugar queda para que el título no salte.
	_fila_saludo.modulate.a = 1.0 if Juego.vio_bienvenida else 0.0


func _estrella_saludo() -> TextureRect:
	var estrella := TextureRect.new()
	estrella.texture = Marcos.textura("estrella_llena")
	estrella.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	estrella.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	estrella.custom_minimum_size = Vector2(26, 26)
	estrella.mouse_filter = Control.MOUSE_FILTER_IGNORE
	estrella.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return estrella


## El mapa del frente que se está mirando, con sus batallas.
func _armar_mapa() -> void:
	var datos := Contenido.mapa_del_frente(_frente)
	_mapa = MapaEuropa.new()
	_mapa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mapa.offset_top = ALTO_TITULO - 30
	_mapa.offset_bottom = -ALTO_PANEL + 26
	add_child(_mapa)
	_mapa.cargar(datos["costas"])
	_mapa.cargar_fondo(datos["fondo"])
	_mapa.cargar_fronteras(datos["fronteras"])
	var centro: Array = Contenido.frente(_frente).get("centro", [])
	if centro.size() == 2:
		_mapa.centrar_al_inicio_en(centro[1], centro[0])
	for b: Dictionary in Contenido.campana():
		if Contenido.batalla_en_frente(b, _frente):
			_mapa.agregar_marcador(b.get("id", ""), b.get("lugar", [0, 0]), b.get("rotulo", ""), b.get("rotulo_a_la_izquierda", false))
	_estados = Campana.estados(_ids_campana(), Juego.mejores)
	_mapa.poner_estados(_estados)
	# Que se vea la batalla que toca, aunque quede lejos del centro del frente.
	for b: Dictionary in Contenido.campana():
		var lugar: Array = b.get("lugar", [])
		if _estados.get(b.get("id", ""), "") == "actual" and lugar.size() == 2 and Contenido.batalla_en_frente(b, _frente):
			_mapa.mostrar_al_inicio(lugar[1], lugar[0])
			break
	_mapa.batalla_elegida.connect(_elegir_batalla)
	_mapa.foto_mostrada.connect(_poner_fecha_del_mapa)
	if Contenido.frente(_frente).get("ejercitos", false):
		_mapa.cargar_ejercitos(Contenido.ejercitos())
	_mapa.ejercito_elegido.connect(_abrir_ficha_ejercito)
	_mostrar_foto_de_la_guerra()


## Cambia el mapa por el de otro frente, en el mismo lugar (debajo de todo lo demás).
func _cambiar_frente(id: String) -> void:
	if id == _frente:
		_mapa.alejar_todo()
		return
	_frente = id
	_boton_frente.text = _nombre_frente(id).to_upper()
	_boton_frente.reset_size()
	var viejo := _mapa
	var lugar := viejo.get_index()
	remove_child(viejo)
	viejo.queue_free()
	_armar_mapa()
	move_child(_mapa, lugar)
	_mapa.obstaculos_extra = _zonas_mapa
	_mapa.elegir(_elegida)


## La cinta del título: en qué fecha de la guerra vas (la de la batalla que toca) y cuántas
## batallas llevas. Con todas ganadas, la barra llega al fin de la guerra.
func _poner_progreso() -> void:
	var ids := _ids_campana()
	if ids.is_empty():
		return
	var ganadas := 0
	for id: String in ids:
		if Juego.mejores.has(id):
			ganadas += 1
	var toca := Campana.la_que_toca(ids, Juego.mejores)
	var fecha := str(Contenido.batalla(toca).get("fecha_inicio", ""))
	_barra_guerra.inicio = str(Contenido.batalla(ids[0]).get("fecha_inicio", ""))
	_barra_guerra.fin = Contenido.fin_de_la_guerra()
	var meses: Array = Contenido.textos_batalla().get("meses", [])
	if ganadas >= ids.size():
		_barra_guerra.fecha = _barra_guerra.fin
		_texto_progreso.text = str(_textos.get("progreso_fin", "")).format({"total": ids.size()})
	else:
		_barra_guerra.fecha = fecha
		var partes := fecha.split("-")
		var mes: String = meses[int(partes[1]) - 1] if partes.size() == 3 and meses.size() == 12 else ""
		_texto_progreso.text = str(_textos.get("progreso", "")).format({"mes": mes, "anio": partes[0],
			"n": ids.find(toca) + 1, "total": ids.size()})
	_barra_guerra.queue_redraw()


## Te lleva a la batalla que toca: cambia al frente donde está, la muestra en el mapa y la
## elige en la tarjeta. Para cuando uno se va mirando otras partes del mapa.
func _ir_a_mi_batalla() -> void:
	var ids := _ids_campana()
	if ids.is_empty():
		return
	var toca := Campana.la_que_toca(ids, Juego.mejores)
	var frente := Contenido.frente_de_batalla(toca)
	if frente != _frente:
		_cambiar_frente(frente)
	else:
		_mapa.alejar_todo()
		for b: Dictionary in Contenido.campana():
			var lugar: Array = b.get("lugar", [])
			if b.get("id", "") == toca and lugar.size() == 2:
				_mapa.mostrar_al_inicio(lugar[1], lugar[0])
	_elegir_batalla(toca)


## El mapa muestra Europa en la fecha de la próxima batalla. Si desde la última visita la
## campaña avanzó, primero se ve la foto vieja y después aparece la nueva.
func _mostrar_foto_de_la_guerra() -> void:
	var batallas: Array = []
	for id: String in _ids_campana():
		var datos: Dictionary = Contenido.batalla(id)
		batallas.append({"id": id, "fecha_inicio": datos.get("fecha_inicio", ""), "fecha_fin": datos.get("fecha_fin", "")})
	_fecha_guerra = Fronteras.fecha_de_la_guerra(batallas, Juego.mejores, Contenido.fin_de_la_guerra())
	var fechas := _mapa.fechas_de_fotos()
	if fechas.is_empty():
		return
	var nueva := Fronteras.foto_para(fechas, _fecha_guerra)
	var vista := fechas.find(Juego.fecha_mapa)
	if vista != -1 and vista != nueva:
		_mapa.mostrar_foto(vista)
		_mapa.mostrar_foto(nueva, true)
		_mapa_cambia = true
	else:
		_mapa.mostrar_foto(nueva)
	if Juego.fecha_mapa != fechas[nueva]:
		Juego.fecha_mapa = fechas[nueva]
		Juego.guardar()


## Cuenta los hechos de la guerra (capitulaciones y otros) que pasaron desde la última vez
## que el jugador vio las noticias hasta la fecha de la campaña. Nunca adelanta nada.
func _contar_noticias() -> void:
	if _fecha_guerra.is_empty() or _fecha_guerra == Fronteras.FIN:
		return
	var nuevos := Hechos.nuevos(Contenido.hechos(), Juego.fecha_noticias, _fecha_guerra)
	if nuevos.is_empty():
		_marcar_noticias_vistas()
		return
	# Primero se deja ver el mapa (y su cambio de foto, si lo hay).
	await get_tree().create_timer(MapaEuropa.DURACION_CAMBIO + 0.3 if _mapa_cambia else 0.6).timeout
	var noticias := Noticias.new()
	noticias.hechos = nuevos
	noticias.fecha = _fecha_guerra
	noticias.paises = Contenido.paises_de_la_guerra()
	noticias.arriba = ALTO_TITULO
	noticias.terminada.connect(_marcar_noticias_vistas)
	_capa_hojas.add_child(noticias)


func _marcar_noticias_vistas() -> void:
	if Juego.fecha_noticias != _fecha_guerra:
		Juego.fecha_noticias = _fecha_guerra
		Juego.guardar()


## El libro de la guerra: batallas ganadas, sus ciudades y personas, y la crónica.
func _abrir_libro(seccion: String = "batallas") -> void:
	_cerrar_hojas()
	var libro := LibroDeLaGuerra.new()
	libro.paises = Contenido.paises_de_la_guerra()
	libro.seccion = seccion
	_capa_hojas.add_child(libro)


func _ids_campana() -> Array:
	return Contenido.campana().map(func(b: Dictionary) -> String: return b.get("id", ""))


## Los botones redondos de metal del costado derecho, sobre el mapa.
func _armar_iconos() -> void:
	var x := get_viewport_rect().size.x - 114
	var y := ALTO_TITULO + 12
	var laboratorio := _boton_icono("matraz", func() -> void: get_tree().change_scene_to_file(LABORATORIO))
	laboratorio.position = Vector2(x, y)
	# Un punto dorado si algún país tiene algo para gastar.
	if _hay_algo_para_gastar():
		laboratorio.draw.connect(func() -> void:
			laboratorio.draw_circle(Vector2(82, 16), 12.0, Color("#3a2a14"))
			laboratorio.draw_circle(Vector2(82, 16), 9.0, Color(Tema.NEUTRO["acento"])))
	var fuentes := _boton_icono("info", _abrir_info)
	fuentes.position = Vector2(x, y + PASO_ICONOS)
	var pruebas := _boton_icono("engranaje", _abrir_pruebas)
	pruebas.position = Vector2(x, y + PASO_ICONOS * 2)
	var sonido := _boton_icono("sonido", func() -> void: add_child(AjustesSonido.new()))
	sonido.position = Vector2(x, y + PASO_ICONOS * 3)
	var libro := _boton_icono("libro", _abrir_libro)
	libro.position = Vector2(x, y + PASO_ICONOS * 4)
	var perfiles := _boton_icono("perfil", _abrir_perfiles)
	perfiles.position = Vector2(x, y + PASO_ICONOS * 5)


## Arriba a la izquierda del mapa: el frente que se ve. Al tocarlo se elige otro.
func _armar_boton_frente() -> void:
	_boton_frente = Button.new()
	Pantallas.boton_metal(_boton_frente, _nombre_frente(_frente), 30, 72)
	_boton_frente.position = Vector2(16, ALTO_TITULO + 14)
	_boton_frente.size = Vector2(0, 72)
	var estilo: StyleBoxTexture = _boton_frente.get_theme_stylebox("normal")
	for estado in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var s: StyleBoxTexture = _boton_frente.get_theme_stylebox(estado).duplicate()
		s.content_margin_right = estilo.content_margin_right + 30
		_boton_frente.add_theme_stylebox_override(estado, s)
	_boton_frente.draw.connect(func() -> void:
		var x := _boton_frente.size.x - 36.0
		var y := _boton_frente.size.y / 2.0 + (2.0 if _boton_frente.is_pressed() else 0.0)
		_boton_frente.draw_colored_polygon(PackedVector2Array([Vector2(x - 10, y - 5), Vector2(x + 10, y - 5), Vector2(x, y + 7)]),
			Pantallas.LETRA_METAL))
	_boton_frente.pressed.connect(_abrir_frentes)
	add_child(_boton_frente)
	_boton_frente.reset_size()


## Al lado del frente: «Mi batalla», que te lleva a la batalla que toca jugar.
func _armar_boton_mi_batalla() -> void:
	_boton_mi_batalla = Button.new()
	Pantallas.boton_metal(_boton_mi_batalla, str(_textos.get("mi_batalla", "Mi batalla")), 30, 72)
	_boton_mi_batalla.icon = Marcos.textura("icono_mira")
	_boton_mi_batalla.expand_icon = false
	_boton_mi_batalla.add_theme_constant_override("icon_max_width", 36)
	_boton_mi_batalla.add_theme_constant_override("h_separation", 10)
	_boton_mi_batalla.pressed.connect(_ir_a_mi_batalla)
	add_child(_boton_mi_batalla)
	_boton_mi_batalla.reset_size()
	_acomodar_boton_mi_batalla()
	_boton_frente.resized.connect(_acomodar_boton_mi_batalla)


func _acomodar_boton_mi_batalla() -> void:
	if _boton_mi_batalla != null:
		_boton_mi_batalla.position = Vector2(_boton_frente.position.x + _boton_frente.size.x + 10, _boton_frente.position.y)


func _nombre_frente(id: String) -> String:
	for f: Dictionary in Contenido.frentes():
		if f.get("id", "") == id:
			return str(f.get("nombre", id))
	return id


## La hoja con los frentes de la guerra. Los que aún no tienen mapa salen apagados.
func _abrir_frentes() -> void:
	var textos: Dictionary = _textos.get("frentes", {})
	var contenido := VBoxContainer.new()
	contenido.add_theme_constant_override("separation", 14)
	contenido.add_child(_parrafo(textos.get("texto", ""), "TextoSuave"))
	for f: Dictionary in Contenido.frentes():
		var id := str(f.get("id", ""))
		var listo := bool(f.get("listo", false))
		var boton := Button.new()
		var nombre := str(f.get("nombre", id))
		if id == _frente:
			Pantallas.boton_avanzar(boton, nombre, false)
			boton.add_theme_font_size_override("font_size", 34)
			boton.custom_minimum_size.y = 88
		else:
			Pantallas.boton_metal(boton, nombre if listo else str(textos.get("pronto", "{nombre}")).format({"nombre": nombre}), 32, 88)
		boton.disabled = not listo
		boton.pressed.connect(func() -> void:
			_cerrar_hojas()
			_cambiar_frente(id))
		contenido.add_child(boton)
	_abrir_hoja(textos.get("titulo", ""), contenido)


## Perfiles y cuenta: entrar con Google, elegir con quién juegas y crear un perfil nuevo.
func _abrir_perfiles() -> void:
	_cerrar_hojas()
	_abrir_pantalla(_textos.get("perfiles", {}).get("titulo", ""), Perfiles.new(), "", true, false)


func _hay_algo_para_gastar() -> bool:
	Juego.cargar()
	for id: String in Juego.ejercitos:
		var e: Dictionary = Juego.ejercitos[id]
		if int(e.get("mando", 0)) > 0 or int(e.get("botin", 0)) > 0:
			return true
	return false


func _boton_icono(icono: String, al_tocar: Callable) -> Button:
	var boton := Button.new()
	Marcos.boton_redondo(boton, icono, 96.0)
	boton.focus_mode = Control.FOCUS_NONE
	boton.pressed.connect(al_tocar)
	_iconos.append(boton)
	add_child(boton)
	return boton


## El panel de metal de abajo: fecha en un banderín, nombre, bando, objetivo, dificultad y JUGAR.
## Arriba, sobre el mapa, la cinta de papel con la fecha del mapa.
func _armar_tarjeta() -> void:
	_cinta_fecha = PanelContainer.new()
	_cinta_fecha.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_cinta_fecha.offset_left = -8
	_cinta_fecha.offset_right = 380
	_cinta_fecha.offset_top = -ALTO_PANEL - 50
	_cinta_fecha.offset_bottom = -ALTO_PANEL + 22
	_cinta_fecha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cinta_fecha.add_theme_stylebox_override("panel", Marcos.caja("cinta_clara"))
	add_child(_cinta_fecha)
	_texto_cinta = Label.new()
	_texto_cinta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_texto_cinta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_texto_cinta.add_theme_font_override("font", Tema.fuente(Tema.FUENTE_TEXTO, 700))
	_texto_cinta.add_theme_font_size_override("font_size", 25)
	_texto_cinta.add_theme_color_override("font_color", Color("#3a2a14"))
	_cinta_fecha.add_child(_texto_cinta)
	_poner_fecha_del_mapa(_mapa.nombre_de_la_foto())

	_tarjeta = PanelContainer.new()
	_tarjeta.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_tarjeta.offset_left = 6
	_tarjeta.offset_right = -6
	_tarjeta.offset_top = -ALTO_PANEL + 8
	_tarjeta.offset_bottom = -6
	# Si algún día no cabe, que crezca hacia arriba (sobre el mapa) y no por debajo de la pantalla.
	_tarjeta.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var caja_tarjeta := Marcos.caja("panel")
	caja_tarjeta.content_margin_top = 20
	caja_tarjeta.content_margin_bottom = 20
	_tarjeta.add_theme_stylebox_override("panel", caja_tarjeta)
	add_child(_tarjeta)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 5)
	_tarjeta.add_child(columna)

	# La fecha de la batalla en el banderín, con el calendario.
	var banderin := PanelContainer.new()
	banderin.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var caja_banderin := Marcos.caja("banderin")
	caja_banderin.content_margin_left = 64
	caja_banderin.content_margin_right = 70
	banderin.add_theme_stylebox_override("panel", caja_banderin)
	# A la derecha del banderín, la dificultad en estrellas (así el objetivo cabe en una línea).
	var fila_arriba := HBoxContainer.new()
	fila_arriba.add_theme_constant_override("separation", 8)
	columna.add_child(fila_arriba)
	fila_arriba.add_child(banderin)
	var hueco := Control.new()
	hueco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hueco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila_arriba.add_child(hueco)
	_etiqueta_dificultad = _etiqueta(Tema.fuente(Tema.FUENTE_TEXTO, 400), 22, Marcos.TEXTO_CLARO, _textos.get("dificultad", ""))
	_etiqueta_dificultad.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila_arriba.add_child(_etiqueta_dificultad)
	for i in 3:
		var estrella := TextureRect.new()
		estrella.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		estrella.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		estrella.custom_minimum_size = Vector2(26, 26)
		estrella.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		fila_arriba.add_child(estrella)
		_estrellas.append(estrella)
	var margen_derecho := Control.new()
	margen_derecho.custom_minimum_size = Vector2(4, 0)
	fila_arriba.add_child(margen_derecho)
	var fila_fecha := HBoxContainer.new()
	fila_fecha.add_theme_constant_override("separation", 12)
	banderin.add_child(fila_fecha)
	fila_fecha.add_child(Marcos.icono("calendario", 32))
	_fecha = _etiqueta(Tema.fuente(Tema.FUENTE_TEXTO, 700), 24, Marcos.DORADO)
	fila_fecha.add_child(_fecha)

	# El nombre en grande y, al lado, el bando con su bandera.
	var fila_nombre := HBoxContainer.new()
	fila_nombre.add_theme_constant_override("separation", 16)
	columna.add_child(fila_nombre)
	_nombre = _etiqueta(Tema.fuente(Tema.FUENTE_TITULO, 800), 50, Color("#eadfc4"))
	_nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nombre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_nombre.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_nombre.max_lines_visible = 2
	_nombre.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	fila_nombre.add_child(_nombre)
	var raya := ColorRect.new()
	raya.color = SEPARADOR
	raya.custom_minimum_size = Vector2(2, 56)
	raya.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila_nombre.add_child(raya)
	var marco_bandera := Control.new()
	marco_bandera.custom_minimum_size = Vector2(52, 52)
	marco_bandera.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila_nombre.add_child(marco_bandera)
	_bandera_color = ColorRect.new()
	_bandera_color.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_bandera_color.offset_left = -20
	_bandera_color.offset_right = 20
	_bandera_color.offset_top = -16
	_bandera_color.offset_bottom = 16
	marco_bandera.add_child(_bandera_color)
	_bandera = TextureRect.new()
	_bandera.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bandera.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bandera.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	marco_bandera.add_child(_bandera)
	var columna_bando := VBoxContainer.new()
	columna_bando.add_theme_constant_override("separation", -4)
	columna_bando.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila_nombre.add_child(columna_bando)
	columna_bando.add_child(_etiqueta(Tema.fuente(Tema.FUENTE_TITULO, 700), 22, Marcos.TEXTO_SUAVE,
			str(_textos.get("bando", "")).to_upper()))
	_bando = _etiqueta(Tema.fuente(Tema.FUENTE_TEXTO, 600), 26, Marcos.TEXTO_CLARO)
	# Un bando largo («Nueva Zelanda, Reino Unido y Grecia») va en dos líneas y no le quita el lugar al nombre.
	_bando.max_lines_visible = 2
	_bando.add_theme_constant_override("line_spacing", -6)
	_bando.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	columna_bando.add_child(_bando)

	_juegas_con = _etiqueta(Tema.fuente(Tema.FUENTE_TEXTO, 400), 25, Marcos.TEXTO_SUAVE)
	_juegas_con.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Dos líneas como mucho, para que JUGAR quede siempre dentro de la pantalla.
	_juegas_con.max_lines_visible = 2
	_juegas_con.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	columna.add_child(_juegas_con)

	# El objetivo con la mira y, a la derecha, la dificultad en estrellas.
	var fila_objetivo := HBoxContainer.new()
	fila_objetivo.add_theme_constant_override("separation", 8)
	columna.add_child(fila_objetivo)
	fila_objetivo.add_child(Marcos.icono("mira", 30))
	_objetivo = _etiqueta(Tema.fuente(Tema.FUENTE_TEXTO, 400), 22, Marcos.TEXTO_CLARO)
	_objetivo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_objetivo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objetivo.max_lines_visible = 2
	_objetivo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	fila_objetivo.add_child(_objetivo)

	# Lo que sobre de alto va antes de JUGAR, así el botón queda siempre abajo de la tarjeta.
	var empuje := Control.new()
	empuje.size_flags_vertical = Control.SIZE_EXPAND_FILL
	empuje.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columna.add_child(empuje)
	_boton_jugar = Button.new()
	Marcos.boton_dorado(_boton_jugar, 40)
	_boton_jugar.custom_minimum_size = Vector2(0, 86)
	_boton_jugar.pressed.connect(_jugar)
	# Las flechas van pegadas a la palabra, como en la imagen (el ícono de Button se iría al borde).
	var flechas := Marcos.textura("icono_avanzar")
	_boton_jugar.draw.connect(func() -> void:
		var fuente := _boton_jugar.get_theme_font("font")
		var tamano := _boton_jugar.get_theme_font_size("font_size")
		var ancho := fuente.get_string_size(_boton_jugar.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano).x
		var hundido := 3.0 if _boton_jugar.is_pressed() else 0.0
		var lado := Vector2(44, 36)
		var punto := Vector2(_boton_jugar.size.x / 2.0 - ancho / 2.0 - lado.x - 10.0, (_boton_jugar.size.y - lado.y) / 2.0 - 2.0 + hundido)
		var tinte := Color(1, 1, 1, 0.45) if _boton_jugar.disabled else Color.WHITE
		_boton_jugar.draw_texture_rect(flechas, Rect2(punto, lado), false, tinte))
	columna.add_child(_boton_jugar)


func _etiqueta(fuente: Font, tamano: int, color: Color, texto: String = "") -> Label:
	var etiqueta := Label.new()
	etiqueta.add_theme_font_override("font", fuente)
	etiqueta.add_theme_font_size_override("font_size", tamano)
	etiqueta.add_theme_color_override("font_color", color)
	etiqueta.text = texto
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return etiqueta


## La cinta de papel muestra la fecha de la foto del mapa que se está viendo.
func _poner_fecha_del_mapa(nombre: String) -> void:
	if _texto_cinta == null:
		return
	_texto_cinta.text = nombre
	_cinta_fecha.visible = not nombre.is_empty()


## Llena la tarjeta con los datos de la batalla (de su propio JSON).
func _elegir_batalla(id: String) -> void:
	_elegida = id
	_mapa.elegir(id)
	var datos := Contenido.batalla(id)
	var nombre_bando := ""
	var color_bando := Color("#8c99a6")
	for b: Dictionary in datos.get("bandos", []):
		if b.get("id", "") == datos.get("jugador", ""):
			nombre_bando = b.get("nombre", "")
			color_bando = Color(str(b.get("color", "#8c99a6")))
	_fecha.text = datos.get("fecha", "")
	_ajustar_fila_de_arriba()
	_nombre.text = str(datos.get("nombre", "")).to_upper()
	_bando.text = nombre_bando
	var ancho_bando := _bando.get_theme_font("font").get_string_size(nombre_bando, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	var largo := ancho_bando > ANCHO_MAX_BANDO
	_bando.add_theme_font_size_override("font_size", 21 if largo else 26)
	_bando.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if largo else TextServer.AUTOWRAP_OFF
	# Con el recorte de texto activado, la etiqueta no reserva su ancho: se lo damos a mano.
	_bando.custom_minimum_size.x = ANCHO_MAX_BANDO if largo else ceilf(ancho_bando) + 4.0
	_ajustar_nombre()
	_poner_bandera(str(datos.get("jugador", "")), color_bando)
	var resistir: bool = datos.get("objetivo", {}).get("tipo", "") == "resistir"
	var plantilla: String = _textos.get("juegas_con_resistir" if resistir else "juegas_con", "")
	# Una batalla puede decir otra cosa (Arras: el bando que contraatacó, aunque no ganó).
	plantilla = str(datos.get("textos", {}).get("juegas_con", plantilla))
	_juegas_con.text = plantilla.format({"bando": nombre_bando})
	_objetivo.text = _texto_objetivo(datos)
	_ajustar_objetivo()
	var dificultad := 0
	for b: Dictionary in Contenido.campana():
		if b.get("id", "") == id:
			dificultad = int(b.get("dificultad", 0))
	for i in _estrellas.size():
		_estrellas[i].texture = Marcos.textura("estrella_llena" if i < dificultad else "estrella_vacia")
		_estrellas[i].visible = dificultad > 0
	_boton_jugar.disabled = false
	_boton_jugar.text = str(_textos.get("jugar", "Jugar")).to_upper()
	match _estados.get(id, ""):
		Campana.GANADA:
			_boton_jugar.text = str(_textos.get("jugar_otra_vez", "")).to_upper()
		Campana.BLOQUEADA:
			var anterior := Contenido.batalla(Campana.anterior(_ids_campana(), id))
			var aviso: String = _textos.get("bloqueada", "")
			_juegas_con.text = aviso.format({"anterior": anterior.get("nombre", "")})
			_boton_jugar.text = str(_textos.get("boton_bloqueada", "")).to_upper()
			_boton_jugar.disabled = true
	# Un pequeño salto para que se note el cambio.
	_tarjeta.pivot_offset = _tarjeta.size / 2.0
	var tween := _tarjeta.create_tween()
	tween.tween_property(_tarjeta, "scale", Vector2(1.03, 1.03), 0.1)
	tween.tween_property(_tarjeta, "scale", Vector2.ONE, 0.15)


## El nombre va en el tamaño más grande que quepa en una línea. Si ni el más chico cabe, va en
## dos líneas con ese tamaño. Así la tarjeta no crece y JUGAR no se sale por abajo de la pantalla
## (en el iPhone, «Batalla del puente Marco Polo» lo empujaba bajo la barra de Safari).
func _ajustar_nombre() -> void:
	var fuente := _nombre.get_theme_font("font")
	var ancho := _ancho_para_el_nombre()
	var elegido: int = TAMANOS_NOMBRE.back()
	for tamano: int in TAMANOS_NOMBRE:
		if fuente.get_string_size(_nombre.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano).x <= ancho:
			elegido = tamano
			break
	_nombre.add_theme_font_size_override("font_size", elegido)


## Lo que queda para el nombre en su fila: el ancho de la tarjeta menos la raya, la bandera y el bando.
func _ancho_para_el_nombre() -> float:
	var caja := _tarjeta.get_theme_stylebox("panel")
	var fila := _nombre.get_parent() as HBoxContainer
	var ancho := get_viewport_rect().size.x - 12.0 - caja.get_margin(SIDE_LEFT) - caja.get_margin(SIDE_RIGHT)
	var separacion := fila.get_theme_constant("separation")
	for hijo: Control in fila.get_children():
		if hijo == _nombre:
			continue
		ancho -= _ancho_minimo(hijo) + separacion
	# Un poco de holgura: el ancho de la letra no siempre coincide al pixel.
	return ancho - 6.0


## La fecha en el banderín y la dificultad tienen que caber a lo ancho: con una fecha larga
## («27 al 30 de octubre de 1937») se saca la palabra «Dificultad» y, si no alcanza, la fecha
## va más chica. Si no, la tarjeta se ensancha y se sale por la derecha de la pantalla.
func _ajustar_fila_de_arriba() -> void:
	var caja := _tarjeta.get_theme_stylebox("panel")
	var ancho := get_viewport_rect().size.x - 12.0 - caja.get_margin(SIDE_LEFT) - caja.get_margin(SIDE_RIGHT)
	var banderin := _fecha.get_parent().get_parent() as PanelContainer
	var caja_banderin := banderin.get_theme_stylebox("panel")
	var fija := caja_banderin.get_margin(SIDE_LEFT) + caja_banderin.get_margin(SIDE_RIGHT) + 32.0 + 12.0
	var estrellas := 3.0 * 26.0 + 4.0 * 8.0 + 4.0 + 8.0
	var fuente := _fecha.get_theme_font("font")
	var palabra := fuente.get_string_size(_etiqueta_dificultad.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 8.0
	var tamano := 24
	var texto := fuente.get_string_size(_fecha.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano).x
	_etiqueta_dificultad.visible = fija + texto + estrellas + palabra + 8.0 <= ancho
	while tamano > 16 and fija + texto + estrellas + 8.0 > ancho:
		tamano -= 1
		texto = fuente.get_string_size(_fecha.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tamano).x
	_fecha.add_theme_font_size_override("font_size", tamano)


## Un objetivo largo va un punto más chico, para que quepa en una línea si se puede.
func _ajustar_objetivo() -> void:
	var fila := _objetivo.get_parent() as HBoxContainer
	var caja := _tarjeta.get_theme_stylebox("panel")
	var ancho := get_viewport_rect().size.x - 12.0 - caja.get_margin(SIDE_LEFT) - caja.get_margin(SIDE_RIGHT)
	ancho -= 30.0 + fila.get_theme_constant("separation") + 6.0
	var largo := _objetivo.get_theme_font("font").get_string_size(_objetivo.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	_objetivo.add_theme_font_size_override("font_size", 22 if largo <= ancho else 20)


## El ancho mínimo, medido en el momento (el de los contenedores se actualiza recién al dibujar).
func _ancho_minimo(control: Control) -> float:
	var ancho := maxf(control.custom_minimum_size.x, control.get_minimum_size().x)
	if control is VBoxContainer:
		for hijo: Control in control.get_children():
			ancho = maxf(ancho, _ancho_minimo(hijo))
	return ancho


## La bandera del bando si hay dibujo (assets/interfaz/bandera_<id>.png); si no, un recuadro de su color.
func _poner_bandera(id_bando: String, color: Color) -> void:
	var ruta := "res://assets/interfaz/bandera_%s.png" % id_bando
	var hay := ResourceLoader.exists(ruta)
	_bandera.texture = load(ruta) if hay else null
	_bandera_color.visible = not hay
	_bandera_color.color = color


## «Objetivo: tomar Świecie en 8 turnos», con el lugar de la casilla objetivo de la batalla.
func _texto_objetivo(datos: Dictionary) -> String:
	var objetivo: Dictionary = datos.get("objetivo", {})
	var casilla: Array = objetivo.get("casilla", [])
	for lugar: Dictionary in datos.get("lugares", []):
		if lugar.get("casilla", []) == casilla:
			var clave := "objetivo_resistir" if objetivo.get("tipo", "") == "resistir" else "objetivo"
			var plantilla: String = _textos.get(clave, "")
			# Una batalla puede decirlo a su manera (Mers-el-Kébir: salir del puerto, no tomar un lugar).
			plantilla = str(datos.get("textos", {}).get("objetivo_tarjeta", plantilla))
			return plantilla.format({"lugar": lugar.get("nombre", ""), "turnos": int(objetivo.get("turnos", 0))})
	return ""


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
	var a_esconder: Array[Control] = [_tarjeta, _titulo, _cinta_fecha, _boton_frente, _boton_mi_batalla]
	a_esconder.append_array(_iconos)
	for otro: Control in a_esconder:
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
		Pantallas.boton_metal(boton, info.get(clave, clave), 34, 96)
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
	intro.frente_actual = _frente
	intro.cambiar_frente = _frente_para_introduccion
	intro.terminada.connect(_al_terminar_introduccion)
	add_child(intro)


## Al terminar vuelve todo. Con «Empezar la batalla» elige la primera batalla y la abre.
func _al_terminar_introduccion(empezar: bool) -> void:
	var ids := _ids_campana()
	if empezar and not ids.is_empty():
		var frente := Contenido.frente_de_batalla(ids[0])
		if frente != _frente:
			_cambiar_frente(frente)
		_mapa.mostrar_marcadores(true)
		_elegir_batalla(ids[0])
		_jugar()
	else:
		_mostrar_interfaz(true)


## Cuando una tarjeta de la introducción es de otro frente (Asia o Europa), cambia el mapa
## y se lo devuelve, sin marcadores (la introducción los esconde).
func _frente_para_introduccion(id: String) -> MapaEuropa:
	_cambiar_frente(id)
	_mapa.mostrar_marcadores(false)
	return _mapa


func _mostrar_interfaz(mostrar: bool) -> void:
	_mapa.mostrar_marcadores(mostrar)
	var tween := create_tween().set_parallel()
	var controles: Array[Control] = [_tarjeta, _titulo, _boton_frente, _boton_mi_batalla]
	controles.append_array(_iconos)
	if not _texto_cinta.text.is_empty():
		controles.append(_cinta_fecha)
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
	var papel := Pantallas.pergamino()
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 26)
	papel.add_child(columna)
	for p: String in fuentes.get("parrafos", []):
		columna.add_child(Pantallas.parrafo(p, true, 30))
	_abrir_pantalla(fuentes.get("titulo", ""), papel, "documento", false, true)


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
	hoja.add_theme_stylebox_override("panel", Marcos.caja("panel"))
	hoja.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hoja.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_capa_hojas.add_child(hoja)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 20)
	hoja.add_child(columna)
	columna.add_child(Pantallas.titulo_dorado(titulo, 52))
	columna.add_child(contenido)
	var cerrar := Button.new()
	Pantallas.boton_avanzar(cerrar, _textos.get("cerrar", "Cerrar"), false)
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


## Una pantalla entera al estilo de la maqueta: barra de metal arriba con «volver» y el título,
## el contenido al medio (con su propio desplazamiento) y abajo un «Cerrar» dorado.
## «sobre_mapa» deja ver el mapa oscurecido detrás; si no, el fondo es liso.
func _abrir_pantalla(titulo: String, contenido: Control, icono: String, con_emblema: bool, sobre_mapa: bool) -> void:
	var pantalla := Control.new()
	pantalla.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pantalla.mouse_filter = Control.MOUSE_FILTER_STOP
	pantalla.modulate.a = 0.0
	_capa_hojas.add_child(pantalla)
	var fondo := ColorRect.new()
	fondo.color = Color(Pantallas.FONDO, 0.96) if sobre_mapa else Pantallas.FONDO
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pantalla.add_child(fondo)

	var medio := MarginContainer.new()
	medio.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	medio.offset_top = Pantallas.ALTO_CABECERA
	medio.offset_bottom = -Pantallas.ALTO_PIE
	pantalla.add_child(medio)
	if contenido is ScrollContainer:
		medio.add_child(contenido)
	else:
		var desliza := ScrollContainer.new()
		desliza.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		var margen := MarginContainer.new()
		margen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for lado in ["left", "right", "top", "bottom"]:
			margen.add_theme_constant_override("margin_" + lado, 30)
		contenido.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		margen.add_child(contenido)
		desliza.add_child(margen)
		medio.add_child(desliza)

	var cerrar_pantalla := func() -> void:
		var salida := create_tween()
		salida.tween_property(pantalla, "modulate:a", 0.0, 0.2)
		await salida.finished
		pantalla.queue_free()
	pantalla.add_child(Pantallas.cabecera(titulo, cerrar_pantalla, icono, con_emblema))
	var pie := Pantallas.pie(pantalla)
	var cerrar := Button.new()
	Pantallas.boton_avanzar(cerrar, _textos.get("cerrar", "Cerrar"), false)
	cerrar.pressed.connect(cerrar_pantalla)
	pie.add_child(cerrar)
	create_tween().tween_property(pantalla, "modulate:a", 1.0, 0.25)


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
	# El mismo marco de metal que el panel de la batalla; el color del país va en la fichita.
	ficha.add_theme_stylebox_override("panel", Marcos.caja("panel"))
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
	nombre_pais.add_theme_color_override("font_color", Marcos.DORADO)
	nombre_pais.text = str(pais.get("nombre", ""))
	titulos.add_child(nombre_pais)
	var nombre := Label.new()
	nombre.theme_type_variation = "Titulo"
	nombre.add_theme_font_size_override("font_size", 40)
	nombre.add_theme_color_override("font_color", Color("#eadfc4"))
	nombre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nombre.text = str(ejercito.get("nombre", ""))
	titulos.add_child(nombre)
	var texto := Label.new()
	texto.add_theme_font_size_override("font_size", 28)
	texto.add_theme_color_override("font_color", Marcos.TEXTO_CLARO)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.custom_minimum_size = Vector2(560, 0)
	texto.text = str(ejercito.get("texto", ""))
	columna.add_child(texto)
	var cerrar := Button.new()
	Marcos.boton_metal(cerrar)
	for estado in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		cerrar.add_theme_color_override(estado, Marcos.TEXTO_CLARO)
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
