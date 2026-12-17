extends Control
## La introducción histórica, estilo noticiero: unas tarjetas (de 1918 a la primera batalla)
## que se pasan con «Siguiente» y «Atrás». En cada una, el mapa (de Europa o de Asia, según
## la tarjeta) se acerca al lugar y marca el punto con un pulso. Los textos vienen de data/introduccion.json.
## Al terminar o saltar, el mapa vuelve a su vista normal, se marca Juego.vio_introduccion
## y avisa con «terminada» (empezar = true si tocó «Empezar la batalla» en la última tarjeta).
##
## Uso:  var intro := Introduccion.new(); intro.mapa = _mapa; add_child(intro)

signal terminada(empezar: bool)

const Tema = preload("res://scripts/tema.gd")
const MapaEuropa = preload("res://scripts/inicio/mapa_europa.gd")
const Pantallas = preload("res://scripts/inicio/pantallas.gd")
## Foto de cada tarjeta, si hay: assets/introduccion/<id de la tarjeta>.jpg (se ve en sepia).
const FOTOS := "res://assets/introduccion/%s.jpg"

const ZOOM := 3.0             ## cuánto se acerca el mapa en cada tarjeta
const ALTO_VISTA := 0.32      ## a qué altura de la pantalla (0 arriba, 1 abajo) queda el lugar
const PULSO := 1.4            ## segundos que dura cada latido del punto en el mapa

## El mapa de la pantalla de inicio (hay que ponerlo antes de add_child).
var mapa: MapaEuropa
## El frente que muestra «mapa». Cada tarjeta dice su frente («frente», Europa si no dice).
var frente_actual: String = "europa"
## (id del frente) -> MapaEuropa: cambia el mapa de la pantalla por el de ese frente y lo
## devuelve. Sin esto, el mapa no cambia de frente.
var cambiar_frente: Callable

var _datos: Dictionary = {}
var _tarjetas: Array = []
var _numero: int = 0
var _panel: PanelContainer
var _contenido: VBoxContainer
var _foto: Control
var _fecha: Label
var _titulo: PanelContainer
var _pie: Control
var _texto: Label
var _puntos: Control
var _atras: Button
var _siguiente: Button
var _posicion_original := Vector2.ZERO
var _escala_original := Vector2.ONE
var _tween_mapa: Tween
var _tiempo: float = 0.0
var _terminando: bool = false
var _cambiando_frente: bool = false


func _ready() -> void:
	_datos = Contenido.introduccion()
	_tarjetas = _datos.get("tarjetas", [])
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP   # que no se toquen los marcadores de atrás
	if mapa != null:
		mapa.pivot_offset = Vector2.ZERO
		_posicion_original = mapa.position
		_escala_original = mapa.scale

	_armar_saltar()
	_armar_panel()
	_mostrar_tarjeta()

	# Entra con un fundido y el panel sube desde abajo.
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.3)
	await get_tree().process_frame
	await _ir_al_frente(_frente_de_tarjeta())
	_enfocar(_tarjeta_actual().get("lugar", []))


func _armar_saltar() -> void:
	var saltar := Button.new()
	Pantallas.boton_metal(saltar, _datos.get("saltar", ""))
	saltar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	saltar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	saltar.offset_left = -28
	saltar.offset_right = -28
	saltar.offset_top = 28
	saltar.offset_bottom = 28 + 88
	saltar.pressed.connect(_terminar.bind(false))
	add_child(saltar)


## El panel de metal: foto (si hay), fecha dorada, la cinta con el titular y el texto.
## Debajo, los puntitos; y abajo de todo, la banda con «Atrás» y «Siguiente».
func _armar_panel() -> void:
	var fila := Pantallas.pie(self)
	_pie = fila.get_parent().get_parent()
	_atras = Button.new()
	Pantallas.boton_metal(_atras, _datos.get("atras", ""), 36, Pantallas.ALTO_BOTON)
	_atras.custom_minimum_size.x = 200
	_atras.pressed.connect(_ir_a.bind(-1))
	fila.add_child(_atras)
	_siguiente = Button.new()
	Pantallas.boton_avanzar(_siguiente, "")
	_siguiente.pressed.connect(_ir_a.bind(1))
	fila.add_child(_siguiente)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.offset_left = 22
	_panel.offset_right = -22
	_panel.offset_top = -Pantallas.ALTO_PIE - 18
	_panel.offset_bottom = -Pantallas.ALTO_PIE - 18
	_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(_panel)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 16)
	_panel.add_child(columna)
	var metal := Pantallas.panel(10)
	columna.add_child(metal)

	_contenido = VBoxContainer.new()
	_contenido.add_theme_constant_override("separation", 12)
	metal.add_child(_contenido)
	_foto = Control.new()
	_contenido.add_child(_foto)
	# La fecha, como el titular de un noticiero: grande y dorada.
	_fecha = Pantallas.titulo_dorado("", 56)
	_contenido.add_child(_fecha)
	_titulo = Pantallas.cinta("")
	_contenido.add_child(_titulo)
	_texto = Pantallas.parrafo("", false, 28)
	_texto.custom_minimum_size = Vector2(0, 280)   # el mismo alto en todas: el panel no salta
	_contenido.add_child(_texto)

	_puntos = Pantallas.puntos(_tarjetas.size())
	columna.add_child(_puntos)


func _tarjeta_actual() -> Dictionary:
	if _tarjetas.is_empty():
		return {}
	return _tarjetas[_numero]


## Avanza (+1) o retrocede (-1). Pasada la última tarjeta, termina y pide empezar la batalla.
func _ir_a(paso: int) -> void:
	if _terminando or _cambiando_frente:
		return
	var nueva := _numero + paso
	if nueva >= _tarjetas.size():
		_terminar(true)
		return
	if nueva < 0:
		return
	_numero = nueva
	await _ir_al_frente(_frente_de_tarjeta())
	_enfocar(_tarjeta_actual().get("lugar", []))
	var salida := create_tween()
	salida.tween_property(_contenido, "modulate:a", 0.0, 0.12)
	await salida.finished
	_mostrar_tarjeta()
	create_tween().tween_property(_contenido, "modulate:a", 1.0, 0.18)


func _mostrar_tarjeta() -> void:
	var tarjeta := _tarjeta_actual()
	_fecha.text = str(tarjeta.get("fecha", "")).to_upper()
	(_titulo.get_meta("texto") as Label).text = str(tarjeta.get("titulo", "")).to_upper()
	# Lo que queda dentro del panel de metal, para que un titular largo no lo saque de la pantalla.
	var metal := _contenido.get_parent() as PanelContainer
	var caja := metal.get_theme_stylebox("panel")
	Pantallas.ajustar_cinta(_titulo, get_viewport_rect().size.x - 44.0 - caja.get_margin(SIDE_LEFT) - caja.get_margin(SIDE_RIGHT))
	_texto.text = tarjeta.get("texto", "")
	_poner_foto(str(tarjeta.get("id", "")))
	_atras.visible = _numero > 0
	var ultima := _numero >= _tarjetas.size() - 1
	_siguiente.text = str(_datos.get("empezar" if ultima else "siguiente", "")).to_upper()
	Pantallas.marcar_punto(_puntos, _numero)
	_tiempo = 0.0


func _frente_de_tarjeta() -> String:
	return str(_tarjeta_actual().get("frente", "europa"))


## Si la tarjeta es de otro frente, pone el mapa de ese frente (aparece con un fundido).
func _ir_al_frente(id: String) -> void:
	if id == frente_actual or not cambiar_frente.is_valid():
		return
	_cambiando_frente = true
	if _tween_mapa != null and _tween_mapa.is_valid():
		_tween_mapa.kill()
	mapa = cambiar_frente.call(id)
	frente_actual = id
	mapa.pivot_offset = Vector2.ZERO
	mapa.modulate.a = 0.0
	# El mapa nuevo toma su lugar en la pantalla en el cuadro siguiente.
	await get_tree().process_frame
	_posicion_original = mapa.position
	_escala_original = mapa.scale
	mapa.create_tween().tween_property(mapa, "modulate:a", 1.0, 0.35)
	_cambiando_frente = false


## Mueve y agranda el mapa (con un tween suave) para que el lugar quede arriba del panel.
## Sin lugar, el mapa vuelve a su vista normal.
func _enfocar(lugar: Array, al_terminar: bool = false) -> Tween:
	if mapa == null:
		return null
	var destino_pos := _posicion_original
	var destino_escala := _escala_original
	if lugar.size() == 2 and not al_terminar:
		destino_escala = _escala_original * ZOOM
		var punto := mapa.proyectar(float(lugar[1]), float(lugar[0])) * destino_escala
		var centro := Vector2(size.x / 2.0, size.y * ALTO_VISTA)
		destino_pos = centro - punto
		# Que el mapa agrandado siga tapando toda la pantalla (sin bordes vacíos).
		var tamano := mapa.size * destino_escala
		destino_pos.x = clampf(destino_pos.x, size.x - tamano.x, 0.0)
		destino_pos.y = clampf(destino_pos.y, size.y - tamano.y, 0.0)
	if _tween_mapa != null and _tween_mapa.is_valid():
		_tween_mapa.kill()
	_tween_mapa = mapa.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween_mapa.tween_property(mapa, "position", destino_pos, 0.9)
	_tween_mapa.tween_property(mapa, "scale", destino_escala, 0.9)
	return _tween_mapa


## La foto de la tarjeta (si hay una), con su marco. Sin foto, el texto puede ser más alto.
func _poner_foto(id: String) -> void:
	var nueva: Control = Control.new()
	var ruta := FOTOS % id
	if ResourceLoader.exists(ruta):
		nueva = Pantallas.foto(load(ruta), 250)
	_contenido.add_child(nueva)
	_contenido.move_child(nueva, 0)
	_foto.queue_free()
	_foto = nueva
	_texto.custom_minimum_size.y = 200 if ResourceLoader.exists(ruta) else 280


## Dónde está hoy el lugar de la tarjeta en la pantalla (sigue al mapa mientras se mueve).
func _punto_en_pantalla() -> Vector2:
	var lugar: Array = _tarjeta_actual().get("lugar", [])
	if mapa == null or lugar.size() != 2:
		return Vector2(-1000, -1000)
	var en_mapa := mapa.proyectar(float(lugar[1]), float(lugar[0]))
	return get_global_transform().affine_inverse() * (mapa.get_global_transform() * en_mapa)


func _process(delta: float) -> void:
	_tiempo += delta
	queue_redraw()


## El punto del lugar: un círculo fijo y un anillo que se agranda y se apaga.
func _draw() -> void:
	if _terminando:
		return
	var p := _punto_en_pantalla()
	var acento := Color(Tema.NEUTRO["acento"])
	var avance := fmod(_tiempo, PULSO) / PULSO
	draw_circle(p, 14.0 + 46.0 * avance, Color(acento, 0.35 * (1.0 - avance)))
	draw_arc(p, 14.0 + 46.0 * avance, 0.0, TAU, 48, Color(acento, 1.0 - avance), 3.0, true)
	draw_circle(p, 13.0, Color("#15161a"))
	draw_circle(p, 9.0, acento)


## Vuelve el mapa a su vista normal, marca que ya se vio y avisa.
func _terminar(empezar: bool) -> void:
	if _terminando:
		return
	_terminando = true
	queue_redraw()
	Juego.vio_introduccion = true
	Juego.guardar()
	var salida := create_tween().set_parallel()
	salida.tween_property(_panel, "modulate:a", 0.0, 0.25)
	salida.tween_property(_pie, "modulate:a", 0.0, 0.25)
	for hijo in get_children():
		if hijo is Button:
			salida.tween_property(hijo, "modulate:a", 0.0, 0.25)
	var vuelta := _enfocar([], true)
	if vuelta != null:
		await vuelta.finished
	else:
		await salida.finished
	terminada.emit(empezar)
	queue_free()
