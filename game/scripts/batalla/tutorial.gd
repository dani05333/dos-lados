extends Node
## Tutorial de la primera batalla: un globo arriba con lo que hay que hacer y una flecha
## dorada que señala qué tocar. Cada paso avanza cuando pasa lo que espera
## (ver data/tutorial.json): «boton» (tocar Entendido), «elegir», «mover», «atacar»,
## «terminar_turno» o «turno_nuevo». La batalla avisa esos eventos con la señal «paso_tutorial».
## Al terminar o saltarlo, marca Juego.vio_tutorial y lo guarda.

const Tema = preload("res://scripts/tema.gd")
const Marcos = preload("res://scripts/marcos.gd")
const AMARILLO := Color("#ffd34d")

var _batalla: Node
var _hud: CanvasLayer
var _textos: Dictionary = {}
var _pasos: Array = []
var _actual: int = -1
var _globo: PanelContainer
var _texto: Label
var _boton: Button
var _senales: Array[Node2D] = []
var _terminado: bool = false

## Al cerrarse (terminado o saltado).
signal cerrado


## Arranca el tutorial sobre la batalla (sus unidades, mapa y botones) y su capa de pantalla.
func empezar(batalla: Node, hud: CanvasLayer) -> void:
	_batalla = batalla
	_hud = hud
	_textos = Contenido.tutorial()
	_pasos = _textos.get("pasos", [])
	_armar_globo()
	_batalla.connect("paso_tutorial", _al_evento)
	_ir_a(0)


func _armar_globo() -> void:
	_globo = PanelContainer.new()
	_globo.theme = Tema.crear(Tema.NEUTRO)
	_globo.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_globo.offset_left = 128
	_globo.offset_right = -20
	# Debajo del contador de turnos (banderín y cartel), en un panel de metal.
	_globo.offset_top = 140
	_globo.add_theme_stylebox_override("panel", Marcos.caja("panel"))
	_hud.add_child(_globo)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 16)
	_globo.add_child(columna)
	_texto = Label.new()
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.custom_minimum_size = Vector2(500, 0)
	columna.add_child(_texto)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 12)
	columna.add_child(fila)
	var saltar := Button.new()
	Marcos.boton_metal(saltar)
	saltar.add_theme_color_override("font_color", Marcos.TEXTO_CLARO)
	saltar.add_theme_color_override("font_pressed_color", Marcos.TEXTO_CLARO)
	saltar.add_theme_color_override("font_hover_color", Marcos.TEXTO_CLARO)
	saltar.text = _textos.get("saltar", "")
	saltar.custom_minimum_size = Vector2(0, 88)
	saltar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	saltar.pressed.connect(terminar)
	fila.add_child(saltar)
	_boton = Button.new()
	Marcos.boton_dorado(_boton, 34)
	_boton.custom_minimum_size = Vector2(0, 88)
	_boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boton.pressed.connect(func() -> void: _ir_a(_actual + 1))
	fila.add_child(_boton)


## Muestra el paso «indice» (saltando los que no corresponden, ver «solo_si»).
func _ir_a(indice: int) -> void:
	if _terminado:
		return
	var i := indice
	while i < _pasos.size() and not _corresponde(_pasos[i]):
		i += 1
	if i >= _pasos.size():
		terminar()
		return
	_actual = i
	var paso: Dictionary = _pasos[i]
	_texto.text = str(paso.get("texto", "")).format({"bando": _nombre_bando(), "objetivo": _nombre_objetivo()})
	var con_boton: bool = paso.get("espera", "") == "boton"
	_boton.visible = con_boton
	_boton.text = paso.get("boton", _textos.get("entendido", ""))
	_senalar(str(paso.get("senala", "nada")))
	# Un pequeño salto del globo para que se note el cambio.
	_globo.pivot_offset = Vector2(_globo.size.x / 2.0, 0)
	var tween := _globo.create_tween()
	tween.tween_property(_globo, "scale", Vector2(1.03, 1.03), 0.1)
	tween.tween_property(_globo, "scale", Vector2.ONE, 0.15)


func _corresponde(paso: Dictionary) -> bool:
	match str(paso.get("solo_si", "")):
		"hay_blanco":
			return _hay_blanco()
		"no_hay_blanco":
			return not _hay_blanco()
	return true


func _hay_blanco() -> bool:
	var elegida: Variant = _batalla.get("_elegida")
	return elegida != null and is_instance_valid(elegida) and not (_batalla.get("_blancos") as Dictionary).is_empty()


## Pasó algo en la batalla: si es lo que espera este paso (o uno de los siguientes), avanza.
func _al_evento(evento: String) -> void:
	if _terminado or _actual < 0:
		return
	for j in range(_actual, _pasos.size()):
		var paso: Dictionary = _pasos[j]
		if paso.get("espera", "") == evento:
			_ir_a(j + 1)
			return


## Cierra el tutorial (al terminar o con «Saltar») y recuerda que ya se vio.
func terminar() -> void:
	if _terminado:
		return
	_terminado = true
	_quitar_senales()
	Juego.vio_tutorial = true
	Juego.guardar()
	cerrado.emit()
	if _globo != null:
		var salida := _globo.create_tween()
		salida.tween_property(_globo, "modulate:a", 0.0, 0.25)
		salida.tween_callback(_globo.queue_free)


# --- Qué se señala --------------------------------------------------------------

func _senalar(que: String) -> void:
	_quitar_senales()
	var camara: Node = _batalla.get("camara")
	match que:
		"tuyas":
			for u: Node in _unidades_tuyas():
				if u.get("lista"):
					_nueva_senal(u, Vector2.ZERO, false, false)
		"tanque":
			var elegida := _unidad_para_senalar()
			if elegida != null:
				_nueva_senal(elegida, Vector2.ZERO, true, false)
				camara.call("seguir", elegida.get("position"))
		"blanco":
			var blancos: Dictionary = _batalla.get("_blancos")
			if not blancos.is_empty():
				_nueva_senal(blancos.values()[0], Vector2.ZERO, true, false)
		"objetivo":
			var mapa: Node = _batalla.get("mapa")
			var donde: Variant = mapa.call("centro_de", mapa.get("objetivo"))
			_nueva_senal(null, donde, true, false)
			camara.call("seguir", donde)
		"terminar_turno":
			var boton: Button = _batalla.get("_boton_terminar")
			_nueva_senal(null, boton.position + Vector2(boton.size.x / 2.0, -10), true, true)
		"diario":
			_nueva_senal(null, Vector2(64, 222), true, true, true)


## Una unidad tuya que todavía puede actuar; mejor un tanque, porque llega lejos.
func _unidad_para_senalar() -> Node:
	var elegida: Node = null
	for u: Node in _unidades_tuyas():
		if not u.get("lista"):
			continue
		if elegida == null or (u.get("tipo") as Dictionary).get("id", "") == "tanque":
			elegida = u
	return elegida


func _unidades_tuyas() -> Array[Node]:
	var tuyas: Array[Node] = []
	for u: Node in _batalla.get("unidades"):
		if is_instance_valid(u) and u.get("bando") == _batalla.get("jugador"):
			tuyas.append(u)
	return tuyas


## «sigue»: la unidad a la que acompaña (o null para un punto fijo «donde»).
## «en_pantalla»: va en la capa de botones (true) o sobre el mapa (false).
## «donde» es un punto de la pantalla, o del mapa (Vector2 en la 2D, Vector3 en la 3D).
## Sobre el mapa, la batalla decide cómo ponerla (poner_senal_en_mapa).
func _nueva_senal(sigue: Node, donde: Variant, con_flecha: bool, en_pantalla: bool, hacia_arriba: bool = false) -> void:
	var senal := Senal.new()
	senal.sigue = sigue
	senal.punto = donde
	if donde is Vector2:
		senal.position = donde
	senal.con_flecha = con_flecha
	senal.con_aro = not en_pantalla
	senal.hacia_arriba = hacia_arriba
	if en_pantalla:
		_hud.add_child(senal)
	else:
		_batalla.call("poner_senal_en_mapa", senal)
	_senales.append(senal)


func _quitar_senales() -> void:
	for s in _senales:
		if is_instance_valid(s):
			s.queue_free()
	_senales.clear()


func _nombre_bando() -> String:
	var datos: Dictionary = _batalla.get("_datos")
	for b: Dictionary in datos.get("bandos", []):
		if b.get("id", "") == _batalla.get("jugador"):
			return b.get("nombre", "")
	return ""


## El nombre del lugar en la casilla objetivo (por ejemplo «Sochaczew»).
func _nombre_objetivo() -> String:
	var datos: Dictionary = _batalla.get("_datos")
	var objetivo: Array = datos.get("objetivo", {}).get("casilla", [])
	for lugar: Dictionary in datos.get("lugares", []):
		if lugar.get("casilla", []) == objetivo:
			return lugar.get("nombre", "")
	return ""


## Un aro dorado que late y una flecha que sube y baja apuntando al lugar.
class Senal extends Node2D:
	## Lo que se aplasta el mapa 2D en vertical (igual que mapa_hex.gd).
	const APLASTADO_2D := 0.59
	var sigue: Node = null
	## El punto del mapa que señala, si no sigue a una unidad.
	var punto: Variant = Vector2.ZERO
	## En la 3D: pasa de un punto del mundo a la pantalla (si no, se usa el punto tal cual).
	var proyectar: Callable
	var con_flecha: bool = true
	var con_aro: bool = true
	var hacia_arriba: bool = false

	func _process(_delta: float) -> void:
		var p: Variant = punto
		if sigue != null:
			if not is_instance_valid(sigue):
				queue_free()
				return
			p = sigue.get("position")
		if proyectar.is_valid():
			position = proyectar.call(p)
		elif p is Vector2:
			position = p
		queue_redraw()

	func _draw() -> void:
		var t := Time.get_ticks_msec() / 1000.0
		var latido := 0.5 + 0.5 * sin(t * TAU / 1.2)
		if con_aro:
			var radio := 64.0 + 8.0 * latido
			var tinta := Color(AMARILLO, 0.55 + 0.45 * latido)
			if proyectar.is_valid():
				draw_arc(Vector2.ZERO, radio, 0.0, TAU, 48, tinta, 7.0, true)
			else:
				# En el mapa 2D, un hexágono aplastado como las casillas.
				var puntos := PackedVector2Array()
				for i in 7:
					var a := deg_to_rad(60.0 * i)
					puntos.append(Vector2(cos(a), sin(a) * APLASTADO_2D) * radio)
				draw_polyline(puntos, tinta, 7.0, true)
		if con_flecha:
			# La flecha queda arriba del punto y apunta hacia abajo (o al revés).
			var lado := 1.0 if hacia_arriba else -1.0
			var punta := Vector2(0, lado * ((72.0 if con_aro else 4.0) + 14.0 * latido))
			var largo := 70.0
			var cola := punta + Vector2(0, lado * largo)
			var ancho := 30.0
			var base := punta + Vector2(0, lado * 36.0)
			var negro := Color(0, 0, 0, 0.6)
			draw_line(cola, base, negro, 22.0)
			draw_colored_polygon(PackedVector2Array([punta + Vector2(0, -lado * 4), base + Vector2(-ancho - 4, 0), base + Vector2(ancho + 4, 0)]), negro)
			draw_line(cola, base, AMARILLO, 14.0)
			draw_colored_polygon(PackedVector2Array([punta, base + Vector2(-ancho, 0), base + Vector2(ancho, 0)]), AMARILLO)
