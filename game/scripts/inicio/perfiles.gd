extends ScrollContainer
## Lo que va dentro de la pantalla «Perfiles de jugador» del mapa de inicio:
## arriba la cuenta (entrar con Google o salir), después una tarjeta de metal por perfil
## (la del perfil con que juegas, con borde dorado) y abajo «Nuevo perfil».
## Se arma de nuevo cada vez que la Cuenta avisa un cambio.
## Los textos vienen de data/textos_inicio.json («perfiles»).

const Tema = preload("res://scripts/tema.gd")
const Marcos = preload("res://scripts/marcos.gd")
const CuentaScript = preload("res://scripts/autoload/cuenta.gd")
const Pantallas = preload("res://scripts/inicio/pantallas.gd")
const NARANJO := Color("#e8a36a")

var _t: Dictionary = {}
var _columna: VBoxContainer
## Lo último que salió mal en esta hoja (se muestra arriba, debajo de la cuenta).
var _aviso_texto: String = ""
## Id del perfil que pidió borrar (el segundo toque lo borra de verdad).
var _por_borrar: String = ""
var _ocupado: bool = false
## Lo de adentro de la tarjeta de la cuenta.
var _cuenta: VBoxContainer


func _ready() -> void:
	_t = Contenido.textos_inicio().get("perfiles", {})
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_columna = VBoxContainer.new()
	_columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_columna.add_theme_constant_override("separation", 22)
	var margen := MarginContainer.new()
	margen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for lado in ["left", "right"]:
		margen.add_theme_constant_override("margin_" + lado, 26)
	margen.add_theme_constant_override("margin_top", 26)
	margen.add_theme_constant_override("margin_bottom", 30)
	margen.add_child(_columna)
	add_child(margen)
	Cuenta.cambio.connect(_armar)
	_armar()


func _armar() -> void:
	for hijo in _columna.get_children():
		hijo.queue_free()
	var tarjeta := _tarjeta(false)
	_cuenta = tarjeta.get_child(0)
	_armar_cuenta()
	if not _aviso_texto.is_empty():
		_cuenta.add_child(_texto(_aviso_texto, 26, NARANJO, true))
	for perfil: Dictionary in Cuenta.perfiles:
		_fila(perfil)
	_armar_nuevo()


# --- La cuenta ----------------------------------------------------------------

func _armar_cuenta() -> void:
	if Cuenta.conectado():
		_cuenta.add_child(_texto(str(_t.get("conectado_como", "")).format({"email": Cuenta.email()}), 30, Marcos.TEXTO_CLARO, true))
		var con_error: bool = Cuenta.estado in [CuentaScript.Estado.ERROR_NUBE, CuentaScript.Estado.SIN_CONEXION]
		_cuenta.add_child(_texto(_estado(), 26, NARANJO if con_error else Marcos.TEXTO_SUAVE))
		if con_error and not Cuenta.ultimo_error.is_empty():
			_cuenta.add_child(_texto(Cuenta.ultimo_error, 22, Marcos.TEXTO_SUAVE))
		var salir := _boton(_t.get("salir", ""), true)
		salir.pressed.connect(func() -> void:
			if _ocupado:
				return
			_ocupado = true
			await Cuenta.salir()
			get_tree().reload_current_scene())
		_cuenta.add_child(salir)
		return
	if not Cuenta.configurado():
		_cuenta.add_child(_texto(_t.get("no_configurado", ""), 26, Marcos.TEXTO_SUAVE))
		return
	var estado := _estado()
	if not estado.is_empty():
		_cuenta.add_child(_texto(estado, 26, NARANJO))
	_cuenta.add_child(_texto(_t.get("sin_cuenta" if Cuenta.puede_entrar() else "solo_web", ""), 26, Marcos.TEXTO_SUAVE))
	if Cuenta.puede_entrar():
		var entrar := _boton(_t.get("entrar", ""), false)
		entrar.icon = _logo_google()
		entrar.add_theme_constant_override("icon_max_width", 44)
		entrar.disabled = Cuenta.estado == CuentaScript.Estado.CONECTANDO
		entrar.pressed.connect(Cuenta.entrar_con_google)
		_cuenta.add_child(entrar)


func _estado() -> String:
	var estados: Dictionary = _t.get("estados", {})
	match Cuenta.estado:
		CuentaScript.Estado.AL_DIA:
			return estados.get("al_dia", "") if Cuenta.conectado() else ""
		CuentaScript.Estado.SUBIENDO:
			return estados.get("subiendo", "")
		CuentaScript.Estado.SIN_CONEXION:
			return estados.get("sin_conexion", "")
		CuentaScript.Estado.SESION_VENCIDA:
			return estados.get("sesion_vencida", "")
		CuentaScript.Estado.ERROR_GOOGLE:
			return estados.get("error_google", "")
		CuentaScript.Estado.CONECTANDO:
			return estados.get("conectando", "")
		CuentaScript.Estado.ERROR_NUBE:
			return estados.get("error_nube", "")
	return ""


# --- Cada perfil ----------------------------------------------------------------

func _fila(perfil: Dictionary) -> Control:
	var id := str(perfil["id"])
	var es_activo := id == Cuenta.activo
	var caja := _tarjeta(es_activo)
	var columna: VBoxContainer = caja.get_child(0)
	var donde := ""
	if Cuenta.conectado() or perfil.get("nube", false):
		donde = " (%s)" % _t.get("en_la_cuenta" if perfil.get("nube", false) else "solo_aqui", "")
	var nombre := Pantallas.etiqueta(str(perfil.get("nombre", "")) + donde, Tema.FUENTE_TITULO, 800, 40,
		Pantallas.DORADO_TITULO if es_activo else Marcos.TEXTO_CLARO)
	columna.add_child(nombre)
	var detalle := [_ganadas(int(perfil.get("ganadas", 0)))]
	if es_activo:
		detalle.append(_t.get("jugando", ""))
	columna.add_child(_texto(" · ".join(detalle), 26, Marcos.TEXTO_SUAVE))

	if Cuenta.conectado() and not perfil.get("nube", false):
		var subir := _boton(_t.get("subir", ""), true)
		subir.pressed.connect(func() -> void:
			if _ocupado:
				return
			_ocupado = true
			_aviso_texto = ""
			subir.text = str(_t.get("subiendo_perfil", "")).to_upper()
			subir.disabled = true
			var bien: bool = await Cuenta.subir_a_la_cuenta(id)
			_ocupado = false
			if not bien:
				_avisar(_t.get("no_se_pudo", ""))
			else:
				_armar())
		columna.add_child(subir)
	var botones := HBoxContainer.new()
	botones.add_theme_constant_override("separation", 14)
	if not es_activo:
		var usar := _boton(_t.get("usar", ""), false)
		usar.pressed.connect(func() -> void:
			Cuenta.elegir(id)
			get_tree().reload_current_scene())
		botones.add_child(usar)
		var borrar := _boton(_t.get("seguro" if _por_borrar == id else "borrar", ""), true)
		if _por_borrar == id:
			borrar.add_theme_font_size_override("font_size", 28)
		borrar.pressed.connect(_borrar.bind(id))
		botones.add_child(borrar)
	if botones.get_child_count() > 0:
		columna.add_child(botones)
	return caja


func _borrar(id: String) -> void:
	if _ocupado:
		return
	if _por_borrar != id:
		_por_borrar = id
		_armar()
		return
	_por_borrar = ""
	_ocupado = true
	var bien: bool = await Cuenta.borrar_perfil(id)
	_ocupado = false
	if not bien:
		_avisar(_t.get("no_se_pudo", ""))


func _ganadas(n: int) -> String:
	if n == 0:
		return _t.get("ganadas_0", "")
	if n == 1:
		return _t.get("ganadas_1", "")
	return str(_t.get("ganadas_n", "")).format({"n": n})


# --- Perfil nuevo ---------------------------------------------------------------

func _armar_nuevo() -> void:
	var tarjeta := _tarjeta(false)
	var dentro: VBoxContainer = tarjeta.get_child(0)
	var titulo := Pantallas.etiqueta(str(_t.get("nuevo", "")).to_upper(), Tema.FUENTE_TITULO, 800, 40, Pantallas.DORADO_TITULO)
	dentro.add_child(titulo)
	if Cuenta.perfiles.size() >= CuentaScript.MAX_PERFILES:
		dentro.add_child(_texto(str(_t.get("maximo", "")).format({"n": CuentaScript.MAX_PERFILES}), 26, Marcos.TEXTO_SUAVE))
		return
	dentro.add_child(_texto(_t.get("nuevo_texto", ""), 26, Marcos.TEXTO_SUAVE))
	if _en_la_web():
		# En el iPhone el teclado tapaba el campo y el botón de crear quedaba fuera de la hoja:
		# en la web el nombre se pide con la ventanita del propio navegador.
		var nuevo := _boton(_t.get("crear_nuevo", ""), true)
		nuevo.pressed.connect(func() -> void:
			var pregunta := JSON.stringify(str(_t.get("pregunta_nombre", "")))
			var nombre: Variant = JavaScriptBridge.eval("window.prompt(%s, '')" % pregunta, true)
			if nombre == null:
				return   # tocó Cancelar
			_crear(str(nombre), nuevo))
		dentro.add_child(nuevo)
		return
	var campo := LineEdit.new()
	Pantallas.campo(campo)
	campo.placeholder_text = _t.get("pista_nombre", "")
	campo.max_length = 20
	campo.custom_minimum_size = Vector2(0, 96)
	campo.add_theme_font_size_override("font_size", 32)
	dentro.add_child(campo)
	var crear := _boton(_t.get("crear", ""), false)
	crear.size_flags_horizontal = Control.SIZE_FILL
	crear.pressed.connect(func() -> void: _crear(campo.text, crear))
	campo.text_submitted.connect(func(texto: String) -> void: _crear(texto, crear))
	dentro.add_child(crear)


func _crear(nombre: String, boton: Button) -> void:
	if _ocupado:
		return
	if nombre.strip_edges().is_empty():
		_avisar(_t.get("falta_nombre", ""))
		return
	_ocupado = true
	_aviso_texto = ""
	boton.text = str(_t.get("creando", "")).to_upper()
	boton.disabled = true
	var id: String = await Cuenta.crear_perfil(nombre)
	_ocupado = false
	if id.is_empty():
		_avisar(_t.get("no_se_pudo", ""))
		return
	Cuenta.elegir(id)
	get_tree().reload_current_scene()


func _en_la_web() -> bool:
	return OS.has_feature("web") or Cuenta.como_en_la_web


# --- Piezas -------------------------------------------------------------------

func _texto(texto: String, tamano: int, color: Color, negrita: bool = false) -> Label:
	var etiqueta := Pantallas.etiqueta(texto, Tema.FUENTE_TEXTO, 700 if negrita else 500, tamano, color)
	etiqueta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return etiqueta


## Una tarjeta de metal con remaches en la lista. La del perfil con que juegas lleva borde dorado.
func _tarjeta(dorada: bool) -> PanelContainer:
	var caja := Pantallas.panel()
	var estilo: StyleBoxTexture = caja.get_theme_stylebox("panel").duplicate()
	estilo.content_margin_left = 34
	estilo.content_margin_right = 34
	estilo.content_margin_top = 30
	estilo.content_margin_bottom = 32
	caja.add_theme_stylebox_override("panel", estilo)
	if dorada:
		var borde := StyleBoxFlat.new()
		borde.draw_center = false
		borde.set_border_width_all(4)
		borde.border_color = Pantallas.DORADO_TITULO
		borde.set_corner_radius_all(14)
		borde.shadow_color = Color(Pantallas.DORADO_TITULO, 0.35)
		borde.shadow_size = 8
		caja.draw.connect(func() -> void:
			caja.draw_style_box(borde, Rect2(Vector2(4, 4), caja.size - Vector2(8, 8))))
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 12)
	caja.add_child(columna)
	_columna.add_child(caja)
	return caja


## Botón de la lista: dorado para la acción principal, de metal para las demás.
func _boton(texto: String, secundario: bool) -> Button:
	var boton := Button.new()
	if secundario:
		Pantallas.boton_metal(boton, texto, 32, 88)
	else:
		Pantallas.boton_avanzar(boton, texto, false)
		boton.add_theme_font_size_override("font_size", 36)
		boton.custom_minimum_size.y = 88
	boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Que arrastrar sobre un botón también mueva la lista (en el iPhone se pegaba).
	boton.mouse_filter = Control.MOUSE_FILTER_PASS
	return boton


## Muestra arriba qué salió mal y sube la hoja para verlo.
func _avisar(texto: String) -> void:
	_aviso_texto = texto   # el porqué (lo que dijo la nube) queda debajo de «Conectado como»
	_armar()
	await get_tree().process_frame
	scroll_vertical = 0


## La «G» de Google en cuatro colores, dibujada (no hay imagen en el juego).
func _logo_google() -> Texture2D:
	var lado := 44
	var imagen := Image.create(lado, lado, false, Image.FORMAT_RGBA8)
	var centro := Vector2(lado / 2.0, lado / 2.0)
	var colores := [Color("#ea4335"), Color("#fbbc05"), Color("#34a853"), Color("#4285f4")]
	for y in lado:
		for x in lado:
			var d := Vector2(x + 0.5, y + 0.5) - centro
			var r := d.length()
			var angulo := fposmod(rad_to_deg(atan2(d.y, d.x)), 360.0)
			var color := Color(0, 0, 0, 0)
			if r > 13.0 and r < 21.0:
				if angulo >= 315.0 or angulo < 40.0:
					color = Color(0, 0, 0, 0) if d.y < -3.5 else colores[3]   # la abertura y el azul
				elif angulo < 140.0:
					color = colores[2]
				elif angulo < 215.0:
					color = colores[1]
				else:
					color = colores[0]
			if d.x > 0.0 and d.x < 21.0 and absf(d.y) < 3.5:
				color = colores[3]   # la barra del medio
			imagen.set_pixel(x, y, color)
	return ImageTexture.create_from_image(imagen)
