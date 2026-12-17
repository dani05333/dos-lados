extends VBoxContainer
## La tarjeta de abajo con los datos de la unidad tocada (tuya o enemiga): un panel de metal
## con el retrato y el nombre a la izquierda, ataque y defensa al medio, vida (con una barra
## por puntos) y movimiento a la derecha, y abajo una línea que dice qué hace. Arriba a la
## derecha, una plaquita con la bandera y el nombre del país. El borde de la plaquita es
## dorado si la unidad es tuya y rojo si es enemiga.
## Los textos vienen de data/textos_batalla.json («ficha»). Se usa en la 2D y en la 3D
## (en la 3D no hay figura para el retrato: va solo el nombre).

const Tema = preload("res://scripts/tema.gd")
const Marcos = preload("res://scripts/marcos.gd")

const COLOR_TUYA := Color("#ffcf4a")
const COLOR_ENEMIGA := Color("#e5533d")
const COLOR_VIDA := Color("#5cc24f")
const COLOR_VIDA_BAJA := Color("#e5533d")
const COLOR_HUECO := Color("#1d2023")
## Banderas que hay en assets/interfaz/ (bandera_<bando>.png).
const BANDERAS := ["de", "pl", "fi", "no", "gb", "fr", "it", "gr", "su", "cn", "jp", "us"]

var _textos: Dictionary = {}
var _plaquita: PanelContainer
var _estilo_plaquita: StyleBoxFlat
var _bandera: TextureRect
var _bando: Label
var _figura: TextureRect
var _nombre: Label
var _ataque: Label
var _defensa: Label
var _vida: Label
var _barra: Control
var _vida_actual := 0
var _vida_maxima := 1
var _movimiento: Label
var _descripcion: Label


func armar(textos: Dictionary) -> void:
	_textos = textos
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", -26)

	# La plaquita del país, montada sobre el borde de arriba del panel.
	_plaquita = PanelContainer.new()
	_plaquita.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plaquita.size_flags_horizontal = Control.SIZE_SHRINK_END
	_plaquita.z_index = 1
	_estilo_plaquita = StyleBoxFlat.new()
	_estilo_plaquita.bg_color = Color("#2a2e32")
	_estilo_plaquita.set_border_width_all(3)
	_estilo_plaquita.border_color = COLOR_TUYA
	_estilo_plaquita.set_corner_radius_all(6)
	_estilo_plaquita.content_margin_left = 10
	_estilo_plaquita.content_margin_right = 18
	_estilo_plaquita.content_margin_top = 2
	_estilo_plaquita.content_margin_bottom = 2
	_estilo_plaquita.shadow_color = Color(0, 0, 0, 0.5)
	_estilo_plaquita.shadow_size = 4
	_plaquita.add_theme_stylebox_override("panel", _estilo_plaquita)
	var fila_bando := HBoxContainer.new()
	fila_bando.add_theme_constant_override("separation", 8)
	_plaquita.add_child(fila_bando)
	_bandera = TextureRect.new()
	_bandera.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bandera.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_bandera.custom_minimum_size = Vector2(34, 40)
	fila_bando.add_child(_bandera)
	_bando = _etiqueta(Tema.fuente(Tema.FUENTE_TITULO, 700), 28, Marcos.TEXTO_CLARO)
	fila_bando.add_child(_bando)
	add_child(_plaquita)

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", Marcos.caja("panel"))
	add_child(panel)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 12)
	panel.add_child(columna)

	var arriba := HBoxContainer.new()
	arriba.add_theme_constant_override("separation", 12)
	columna.add_child(arriba)

	# Retrato: la figura sobre un fondo oliva, con el nombre debajo.
	var retrato := PanelContainer.new()
	retrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var caja_retrato := Marcos.caja("boton_cuadrado")
	caja_retrato.set_content_margin_all(10)
	retrato.add_theme_stylebox_override("panel", caja_retrato)
	retrato.custom_minimum_size = Vector2(132, 0)
	arriba.add_child(retrato)
	var dentro_retrato := VBoxContainer.new()
	dentro_retrato.add_theme_constant_override("separation", 0)
	dentro_retrato.alignment = BoxContainer.ALIGNMENT_CENTER
	retrato.add_child(dentro_retrato)
	_figura = TextureRect.new()
	_figura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_figura.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_figura.custom_minimum_size = Vector2(108, 70)
	_figura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dentro_retrato.add_child(_figura)
	_nombre = _etiqueta(Tema.fuente(Tema.FUENTE_TITULO, 800), 28, Marcos.TEXTO_CLARO)
	_nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dentro_retrato.add_child(_nombre)

	# Ataque y defensa.
	var medio := VBoxContainer.new()
	medio.alignment = BoxContainer.ALIGNMENT_CENTER
	medio.add_theme_constant_override("separation", 6)
	arriba.add_child(medio)
	_ataque = _dato(medio, "espadas", _textos.get("ataque", ""))
	medio.add_child(_raya(false))
	_defensa = _dato(medio, "escudo", _textos.get("defensa", ""))
	arriba.add_child(_raya(true))

	# Vida (con su barra) y movimiento.
	var derecha := VBoxContainer.new()
	derecha.alignment = BoxContainer.ALIGNMENT_CENTER
	derecha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	derecha.add_theme_constant_override("separation", 6)
	arriba.add_child(derecha)
	_vida = _dato(derecha, "corazon", _textos.get("vida", ""), true)
	_barra = Control.new()
	_barra.custom_minimum_size = Vector2(0, 18)
	_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra.draw.connect(_dibujar_barra)
	derecha.add_child(_barra)
	_movimiento = _dato(derecha, "bota", _textos.get("movimiento_titulo", "Movimiento"))

	# La línea de abajo: qué hace.
	var linea := PanelContainer.new()
	linea.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hundido := StyleBoxFlat.new()
	hundido.bg_color = Color(0.07, 0.08, 0.09, 0.75)
	hundido.set_border_width_all(1)
	hundido.border_color = Color(1, 1, 1, 0.08)
	hundido.set_corner_radius_all(6)
	hundido.content_margin_left = 16
	hundido.content_margin_right = 16
	hundido.content_margin_top = 6
	hundido.content_margin_bottom = 8
	linea.add_theme_stylebox_override("panel", hundido)
	columna.add_child(linea)
	_descripcion = _etiqueta(Tema.fuente(Tema.FUENTE_TEXTO, 400), 25, Marcos.TEXTO_SUAVE)
	_descripcion.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	linea.add_child(_descripcion)
	# La ficha solo se mira: los toques pasan de largo al mapa que está debajo.
	_no_atajar_toques(self)
	visible = false


func _no_atajar_toques(nodo: Node) -> void:
	if nodo is Control:
		(nodo as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for hijo in nodo.get_children():
		_no_atajar_toques(hijo)


## «tuya»: si es del jugador (plaquita dorada) o enemiga (plaquita roja).
func mostrar(unidad: Variant, nombre_bando: String, tuya: bool) -> void:
	_estilo_plaquita.border_color = COLOR_TUYA if tuya else COLOR_ENEMIGA
	var id_bando: String = unidad.bando
	_bandera.visible = id_bando in BANDERAS
	if _bandera.visible:
		_bandera.texture = Marcos.textura("bandera_" + id_bando)
	_bando.text = nombre_bando.to_upper()
	var figura: Variant = unidad.get("figura")
	_figura.texture = _recortada(figura) if figura is Texture2D else null
	_figura.visible = _figura.texture != null
	_nombre.text = str(unidad.tipo.get("nombre", "")).to_upper()
	_ataque.text = str(unidad.valor("ataque"))
	_defensa.text = str(unidad.valor("defensa"))
	_vida_actual = unidad.vida
	_vida_maxima = maxi(1, unidad.vida_maxima())
	_vida.text = str(_textos.get("vida_valor", "{vida}/{maximo}")).format({
		"vida": _vida_actual, "maximo": _vida_maxima})
	_barra.queue_redraw()
	var pasos: int = unidad.puntos_de_movimiento()
	_movimiento.text = str(_textos.get("casillas", "{n} casillas")).format({"n": pasos})
	var alcance: int = unidad.valor("alcance")
	var ataca := str(_textos.get("alcance_1" if alcance <= 1 else "alcance_n", "")).format({"n": alcance})
	_descripcion.text = str(_textos.get("movimiento", "")).format({"n": pasos}) + " · " + ataca.left(1).to_upper() + ataca.substr(1)
	if not visible:
		visible = true
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.15)


## La figura sin el borde transparente que la rodea (para que llene el retrato).
func _recortada(figura: Texture2D) -> Texture2D:
	if not _recortes.has(figura):
		var atlas := AtlasTexture.new()
		atlas.atlas = figura
		atlas.region = Rect2(figura.get_image().get_used_rect())
		_recortes[figura] = atlas
	return _recortes[figura]


static var _recortes: Dictionary = {}


func ocultar() -> void:
	visible = false


## Una línea de dato: ícono, «ATAQUE:» y la cifra. Con «cifra_a_la_derecha», la cifra se va al
## borde derecho (para la vida, que tiene la barra debajo). Devuelve la etiqueta de la cifra.
func _dato(padre: Container, icono: String, nombre: String, cifra_a_la_derecha: bool = false) -> Label:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 6)
	padre.add_child(fila)
	fila.add_child(Marcos.icono(icono, 36))
	var titulo := _etiqueta(Tema.fuente(Tema.FUENTE_TITULO, 700), 24, Marcos.TEXTO_SUAVE, nombre.to_upper() + ":")
	titulo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(titulo)
	if cifra_a_la_derecha:
		titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cifra := _etiqueta(Tema.fuente(Tema.FUENTE_TITULO, 800), 34, Color.WHITE)
	cifra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(cifra)
	return cifra


## Una rayita que separa: vertical entre columnas, horizontal entre ataque y defensa.
func _raya(vertical: bool) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(1, 1, 1, 0.12)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.custom_minimum_size = Vector2(2, 0) if vertical else Vector2(0, 2)
	return r


## La barra de vida: un cuadrito por cada punto, verdes los que quedan.
func _dibujar_barra() -> void:
	var ancho := _barra.size.x
	var alto := _barra.size.y
	_barra.draw_rect(Rect2(Vector2.ZERO, Vector2(ancho, alto)), Color("#0e0f10"))
	var n := _vida_maxima
	var hueco := 3.0
	var paso := (ancho - 4.0 - hueco * (n - 1)) / n
	var tinta := COLOR_VIDA if float(_vida_actual) / n > 0.35 else COLOR_VIDA_BAJA
	for i in n:
		var r := Rect2(2.0 + i * (paso + hueco), 2.0, paso, alto - 4.0)
		_barra.draw_rect(r, tinta if i < _vida_actual else COLOR_HUECO)
		if i < _vida_actual:
			_barra.draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), Color(1, 1, 1, 0.25))


func _etiqueta(fuente: Font, tamano: int, color: Color, texto: String = "") -> Label:
	var e := Label.new()
	e.text = texto
	e.add_theme_font_override("font", fuente)
	e.add_theme_font_size_override("font_size", tamano)
	e.add_theme_color_override("font_color", color)
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return e
