extends Node2D
## Pantalla de batalla: el mapa, las unidades y los turnos.
## - Tu turno: cada unidad puede moverse y después atacar (atacar termina su turno).
## - Turno del enemigo: lo decide reglas/enemigo.gd.
## - Ganas si una unidad tuya entra a la casilla objetivo (o no quedan enemigos).
##   Pierdes si se acaban los turnos o tus unidades. Si pierdes, reintentas.

const Tema = preload("res://scripts/tema.gd")
const MapaHex = preload("res://scripts/batalla/mapa_hex.gd")
const Unidad = preload("res://scripts/batalla/unidad.gd")
const CamaraMapa = preload("res://scripts/batalla/camara_mapa.gd")
const Movimiento = preload("res://scripts/reglas/movimiento.gd")
const Combate = preload("res://scripts/reglas/combate.gd")
const Enemigo = preload("res://scripts/reglas/enemigo.gd")
const Diario = preload("res://scripts/reglas/diario.gd")
const Fechas = preload("res://scripts/reglas/fechas.gd")
const Recompensas = preload("res://scripts/reglas/recompensas.gd")
const Laboratorio = preload("res://scripts/reglas/laboratorio.gd")
const Avisos = preload("res://scripts/batalla/avisos.gd")
const PanelDiario = preload("res://scripts/batalla/panel_diario.gd")
const Tutorial = preload("res://scripts/batalla/tutorial.gd")

## Para el tutorial: «elegir», «mover», «atacar», «terminar_turno» o «turno_nuevo».
signal paso_tutorial(evento: String)

const COLOR_AVISO_BUENO := Color("#ffd34d")
const COLOR_AVISO_MALO := Color("#ff6b5a")

const SIN_CASILLA := Vector2i(-1, -1)
const COLOR_FONDO := Color("#2b2f26")
const INICIO := "res://scenes/inicio.tscn"

@export var id_batalla: String = "prueba"

var mapa: MapaHex
var camara: CamaraMapa
var unidades: Array[Unidad] = []
## El bando que maneja el jugador (los demás los maneja el juego).
var jugador: String = ""
var turno: int = 1
var turnos_maximos: int = 0
## true cuando la batalla ya terminó (ganada o perdida).
var terminada: bool = false
var ganada: bool = false
var diario := Diario.new()

var _datos: Dictionary = {}
## Textos de esta batalla (de su JSON) y textos generales (de textos_batalla.json).
var _textos: Dictionary = {}
var _textos_generales: Dictionary = {}
var _avisos: Avisos
var _panel_diario: PanelDiario
## Para las recompensas: unidades tuyas perdidas y enemigas destruidas por cada tipo tuyo.
## El ejército guardado del país del jugador (vacío en el mapa de prueba).
var _ejercito: Dictionary = {}
var _colores: Dictionary = {}
## Unidades de la batalla que entran en un turno posterior («llega»: n).
var _por_llegar: Array = []
var _perdidas: int = 0
var _destruidas_por_tipo: Dictionary = {}
## Lo que se ganó al vencer (vacío si no hubo recompensa).
var recompensa: Dictionary = {}
var _hubo_victoria_historica: bool = false
var _capa_unidades: Node2D
var _hud: CanvasLayer
var _boton_terminar: Button
var _etiqueta_turno: Label
## La tarjetita de abajo con los datos de la unidad tocada (tuya o enemiga).
var _tutorial: Tutorial
var _ficha: PanelContainer
var _ficha_titulo: Label
var _ficha_valores: Label
var _ficha_movimiento: Label
var _elegida: Unidad = null
## Casillas adonde puede ir la unidad elegida (ver reglas/movimiento.gd).
var _alcance: Dictionary = {}
## Enemigos que la unidad elegida puede atacar: casilla -> Unidad.
var _blancos: Dictionary = {}
## true mientras algo se anima (una unidad camina, pelea, o juega el enemigo).
var _ocupado: bool = false


func _ready() -> void:
	RenderingServer.set_default_clear_color(COLOR_FONDO)

	if not Juego.batalla.is_empty():
		id_batalla = Juego.batalla
	_datos = Contenido.batalla(id_batalla)
	_textos = _datos.get("textos", {})
	_textos_generales = Contenido.textos_batalla()
	mapa = MapaHex.new()
	mapa.cargar(_datos, Contenido.terrenos())
	var objetivo: Dictionary = _datos.get("objetivo", {})
	var lugar: Array = objetivo.get("casilla", [-1, -1])
	mapa.objetivo = Vector2i(int(lugar[0]), int(lugar[1]))
	turnos_maximos = int(objetivo.get("turnos", 0))
	add_child(mapa)

	_capa_unidades = Node2D.new()
	add_child(_capa_unidades)
	_crear_unidades()

	camara = CamaraMapa.new()
	add_child(camara)
	camara.zoom_cambiado.connect(func(valor: float) -> void: mapa.zoom_camara = valor)
	camara.encuadrar(mapa.tamano())
	camara.tocado.connect(_tocar)

	_armar_hud()
	_empezar.call_deferred()


## Al comenzar: el aviso grande con lo que hay que hacer, y la primera página del diario.
func _empezar() -> void:
	await _esperar(0.4)
	_avisos.mostrar(_textos.get("inicio", ""), COLOR_AVISO_BUENO, true)
	_anotar(_textos.get("diario_inicio", ""))
	await _esperar(1.2)
	_ocupado = true
	await _traer_refuerzos()
	_ocupado = false
	_actualizar_listas()
	if toca_tutorial():
		_tutorial = Tutorial.new()
		add_child(_tutorial)
		_tutorial.empezar(self, _hud)


## El tutorial sale en la primera batalla de la campaña, hasta que se hace (o se salta) una vez.
func toca_tutorial() -> bool:
	var campana := Contenido.campana()
	return not Juego.vio_tutorial and not campana.is_empty() and campana[0].get("id", "") == id_batalla


## Marca qué unidades tuyas todavía pueden hacer algo (brillan) y cuáles ya no (grises).
## En el turno del enemigo, o con la batalla terminada, ninguna brilla ni se ve gris.
## Si ninguna puede hacer nada, el botón «Terminar turno» late para recordarte tocarlo.
func _actualizar_listas(es_tu_turno: bool = true) -> void:
	var quedan := false
	for u in unidades:
		if not is_instance_valid(u) or u.muerta():
			continue
		var tuya := u.bando == jugador and es_tu_turno and not terminada
		u.lista = tuya and puede_actuar(u)
		u.agotada = tuya and not u.lista
		quedan = quedan or u.lista
	_latir_boton_terminar(es_tu_turno and not terminada and not quedan)


var _latido_boton: Tween


func _latir_boton_terminar(encendido: bool) -> void:
	if _latido_boton != null:
		_latido_boton.kill()
		_latido_boton = null
	_boton_terminar.pivot_offset = _boton_terminar.size / 2.0
	_boton_terminar.scale = Vector2.ONE
	if not encendido:
		return
	_latido_boton = create_tween().set_loops()
	_latido_boton.tween_property(_boton_terminar, "scale", Vector2(1.07, 1.07), 0.45).set_trans(Tween.TRANS_SINE)
	_latido_boton.tween_property(_boton_terminar, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE)


# --- Avisos y diario ----------------------------------------------------------

## Un aviso flotante con un texto de textos_batalla.json ({n} y {nombre} se reemplazan).
func _avisar(clave: String, datos: Dictionary = {}, color: Color = Color.WHITE, grande: bool = false) -> void:
	_avisos.mostrar(_texto_aviso(clave, datos), color, grande)


## La fecha del turno actual ("1939-09-10"), o "" si la batalla no trae «fecha_inicio».
## Cada turno avanza «dias_por_turno» días (1 si no se dice).
func fecha_del_turno() -> String:
	var inicio: String = _datos.get("fecha_inicio", "")
	if inicio.is_empty():
		return ""
	return Fechas.del_turno(inicio, turno, int(_datos.get("dias_por_turno", 1)), int(_datos.get("turnos_por_dia", 1)))


## El título del día para el diario y los avisos: «10 de septiembre», o «Turno 2» si no hay fecha.
func titulo_del_turno() -> String:
	var textos_diario: Dictionary = _textos_generales.get("diario", {})
	var fecha := fecha_del_turno()
	if not fecha.is_empty():
		var dia := Fechas.en_palabras(fecha, textos_diario.get("fecha", "{dia} de {mes}"), _textos_generales.get("meses", []))
		var parte := Fechas.parte_del_dia(turno, int(_datos.get("turnos_por_dia", 1)))
		var partes: Array = textos_diario.get("partes_del_dia", [])
		if parte >= 0 and parte < partes.size():
			var con_parte: String = textos_diario.get("fecha_y_parte", "{fecha}, {parte}")
			return con_parte.format({"fecha": dia, "parte": partes[parte]})
		return dia
	var plantilla: String = textos_diario.get("turno", "Turno {n}")
	return plantilla.format({"n": turno})


## Anota en el diario bajo la fecha (o el turno) de hoy, o bajo «titulo» si se da uno.
func _anotar(texto: String, titulo: String = "") -> void:
	diario.anotar(titulo if not titulo.is_empty() else titulo_del_turno(), texto)
	_panel_diario.actualizar()


func _crear_unidades() -> void:
	jugador = _datos.get("jugador", "")
	for b: Dictionary in _datos.get("bandos", []):
		_colores[b.get("id", "")] = Color(b.get("color", "#888888"))
	# Solo en batallas reales, y si el bando del jugador es un país, se usa su ejército guardado.
	if _datos.get("historica", false) and not Contenido.pais(jugador).is_empty():
		Juego.cargar()
		_ejercito = Juego.ejercito(jugador)
	for u: Dictionary in _datos.get("unidades", []):
		# Las que llegan en un turno posterior esperan su momento (ver _llegadas).
		if int(u.get("llega", 1)) > 1:
			_por_llegar.append(u)
			continue
		var lugar: Array = u.get("casilla", [0, 0])
		var unidad := _nueva_unidad(u.get("tipo", ""), u.get("bando", ""), Vector2i(int(lugar[0]), int(lugar[1])))
		unidad.defiende = u.get("defiende", false)


## Crea una unidad en el mapa. Si es del jugador, con las mejoras y la experiencia de su país.
func _nueva_unidad(id_tipo: String, bando: String, casilla: Vector2i) -> Unidad:
	var tipo: Dictionary = Contenido.tipos_de_unidad().get(id_tipo, {})
	var unidad := Unidad.new()
	unidad.base = tipo
	if bando == jugador and not _ejercito.is_empty():
		var nivel := Recompensas.nivel_de_experiencia(int(_ejercito.get("experiencia", {}).get(id_tipo, 0)))
		var fecha: String = _datos.get("fecha_inicio", "")
		var mejoras := Laboratorio.mejoras_de(Contenido.mejoras().get("mejoras", []), jugador).filter(
			func(m: Dictionary) -> bool: return Laboratorio.disponible(m, fecha))
		tipo = Laboratorio.tipo_mejorado(tipo, _ejercito, mejoras, nivel)
	unidad.preparar(tipo, bando, _colores.get(bando, Color.GRAY), casilla, MapaHex.RADIO)
	_capa_unidades.add_child(unidad)
	unidades.append(unidad)
	return unidad


## Los refuerzos pedidos en el Laboratorio caen junto a tus unidades al empezar.
## Se gastan recién al ganar: si pierdes y reintentas, vuelven a llegar.
func _traer_refuerzos() -> void:
	var pedidos: Dictionary = _ejercito.get("refuerzos", {})
	var lista: Array[String] = []
	for tipo: String in pedidos:
		for i in int(pedidos[tipo]):
			lista.append(tipo)
	if lista.is_empty():
		return
	var propias: Array[Vector2i] = []
	var enemigas: Array[Vector2i] = []
	var ocupadas: Dictionary = {}
	for u in unidades:
		ocupadas[u.casilla] = true
		if u.bando == jugador:
			propias.append(u.casilla)
		else:
			enemigas.append(u.casilla)
	var lugares := Movimiento.casillas_libres_cerca(propias, lista.size(), mapa.costos(), ocupadas,
		Movimiento.alrededor(enemigas))
	var tipos := Contenido.tipos_de_unidad()
	for i in mini(lugares.size(), lista.size()):
		var unidad := _nueva_unidad(lista[i], jugador, lugares[i])
		unidad.aparecer()
		_avisar("refuerzo", {"nombre": tipos.get(lista[i], {}).get("nombre", "")}, COLOR_AVISO_BUENO)
		await _esperar(0.35)



## Al empezar un turno, entran las unidades que la batalla trae para ese turno
## (de los dos bandos). Si su casilla está ocupada, caen en la libre más cercana.
func _llegadas() -> void:
	var tipos := Contenido.tipos_de_unidad()
	for u: Dictionary in _por_llegar.duplicate():
		if int(u.get("llega", 1)) != turno:
			continue
		_por_llegar.erase(u)
		var bando: String = u.get("bando", "")
		var lugar: Array = u.get("casilla", [0, 0])
		var ocupadas: Dictionary = {}
		var contrarias: Array[Vector2i] = []
		for otra in unidades:
			ocupadas[otra.casilla] = true
			if otra.bando != bando:
				contrarias.append(otra.casilla)
		var casilla := Vector2i(int(lugar[0]), int(lugar[1]))
		if ocupadas.has(casilla):
			var libres := Movimiento.casillas_libres_cerca([casilla] as Array[Vector2i], 1, mapa.costos(), ocupadas,
				Movimiento.alrededor(contrarias))
			if libres.is_empty():
				continue
			casilla = libres[0]
		var unidad := _nueva_unidad(u.get("tipo", ""), bando, casilla)
		unidad.defiende = u.get("defiende", false)
		camara.seguir(mapa.centro_de(casilla))
		unidad.aparecer()
		var nombre: String = tipos.get(u.get("tipo", ""), {}).get("nombre", "")
		if bando == jugador:
			_avisar("refuerzo", {"nombre": nombre}, COLOR_AVISO_BUENO)
		else:
			_avisar("refuerzo_enemigo", {"nombre": nombre}, COLOR_AVISO_MALO)
		await _esperar(0.5)

func unidad_en(casilla: Vector2i) -> Unidad:
	for u in unidades:
		if u.casilla == casilla:
			return u
	return null


# --- Pantalla (botones y textos encima del mapa) --------------------------

func _armar_hud() -> void:
	_hud = CanvasLayer.new()
	add_child(_hud)
	var tema := Tema.crear(Tema.NEUTRO)

	var volver := Button.new()
	volver.theme = tema
	volver.theme_type_variation = "BotonSecundario"
	volver.text = "‹"
	volver.custom_minimum_size = Vector2(88, 88)
	volver.position = Vector2(20, 20)
	volver.pressed.connect(func() -> void: get_tree().change_scene_to_file(INICIO))
	_hud.add_child(volver)

	_etiqueta_turno = Label.new()
	_etiqueta_turno.theme = tema
	_etiqueta_turno.theme_type_variation = "Titulo"
	_etiqueta_turno.add_theme_font_size_override("font_size", 40)
	_etiqueta_turno.add_theme_color_override("font_outline_color", Color.BLACK)
	_etiqueta_turno.add_theme_constant_override("outline_size", 10)
	_etiqueta_turno.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_etiqueta_turno.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_etiqueta_turno.offset_left = -400
	_etiqueta_turno.offset_right = -24
	_etiqueta_turno.offset_top = 32
	_hud.add_child(_etiqueta_turno)

	_boton_terminar = Button.new()
	_boton_terminar.theme = tema
	_boton_terminar.text = "Terminar turno"
	_boton_terminar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_boton_terminar.offset_left = -320
	_boton_terminar.offset_top = -116
	_boton_terminar.offset_right = -20
	_boton_terminar.offset_bottom = -20
	_boton_terminar.pressed.connect(_terminar_turno)
	_hud.add_child(_boton_terminar)
	_actualizar_turno()

	_avisos = Avisos.new()
	_hud.add_child(_avisos)

	# El diario, debajo del botón de volver.
	_panel_diario = PanelDiario.new()
	_hud.add_child(_panel_diario)
	_panel_diario.armar(diario, _textos_generales.get("diario", {}), Vector2(20, 128))

	# La ficha de la unidad tocada, encima del botón «Terminar turno». Empieza escondida.
	_ficha = PanelContainer.new()
	_ficha.theme = tema
	_ficha.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_ficha.offset_left = 20
	_ficha.offset_right = -20
	_ficha.offset_bottom = -132
	_ficha.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_ficha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ficha.visible = false
	_hud.add_child(_ficha)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 2)
	_ficha.add_child(columna)
	_ficha_titulo = Label.new()
	_ficha_titulo.theme_type_variation = "Titulo"
	_ficha_titulo.add_theme_font_size_override("font_size", 36)
	columna.add_child(_ficha_titulo)
	_ficha_valores = Label.new()
	columna.add_child(_ficha_valores)
	_ficha_movimiento = Label.new()
	_ficha_movimiento.theme_type_variation = "TextoSuave"
	columna.add_child(_ficha_movimiento)


## Muestra en la ficha qué es la unidad: «Tanques · Alemania», sus valores y cuánto se mueve.
func _mostrar_ficha(unidad: Unidad) -> void:
	var textos: Dictionary = _textos_generales.get("ficha", {})
	var nombre_bando := unidad.bando
	for b: Dictionary in _datos.get("bandos", []):
		if b.get("id", "") == unidad.bando:
			nombre_bando = b.get("nombre", unidad.bando)
	_ficha_titulo.text = str(textos.get("titulo", "{tipo} · {bando}")).format({
		"tipo": unidad.tipo.get("nombre", ""), "bando": nombre_bando})
	_ficha_valores.text = str(textos.get("valores", "")).format({
		"ataque": unidad.valor("ataque"), "defensa": unidad.valor("defensa"),
		"vida": unidad.vida, "maximo": unidad.vida_maxima()})
	var alcance := unidad.valor("alcance")
	_ficha_movimiento.text = str(textos.get("movimiento", "")).format({"n": unidad.puntos_de_movimiento()}) \
		+ " · " + str(textos.get("alcance_1" if alcance <= 1 else "alcance_n", "")).format({"n": alcance})
	_ficha.visible = true


func _ocultar_ficha() -> void:
	if _ficha != null:
		_ficha.visible = false


## El contador de turnos de la esquina: «3 / 8». Lo demás se avisa flotando.
func _actualizar_turno() -> void:
	if turnos_maximos > 0:
		_etiqueta_turno.text = "%d / %d" % [turno, turnos_maximos]
	else:
		_etiqueta_turno.text = str(turno)


# --- Tu turno ---------------------------------------------------------------

## Qué hace un toque en el mapa:
## - en un enemigo marcado en rojo: la unidad elegida lo ataca;
## - en una casilla iluminada: la unidad elegida camina hasta ahí;
## - en una unidad tuya que todavía puede hacer algo: la elige;
## - en cualquier otro lado: suelta la unidad y solo marca la casilla.
func _tocar(punto_en_mapa: Vector2) -> void:
	if _ocupado or terminada:
		return
	var casilla := mapa.casilla_en(punto_en_mapa)
	if _elegida != null and _blancos.has(casilla):
		var atacante := _elegida
		var defensor: Unidad = _blancos[casilla]
		_soltar()
		await _atacar(atacante, defensor)
		_revisar_victoria()
		_actualizar_listas()
		paso_tutorial.emit("atacar")
		return
	if _elegida != null and _alcance.has(casilla) and unidad_en(casilla) == null:
		_mover_elegida(casilla)
		return
	var unidad := unidad_en(casilla)
	if unidad != null and unidad != _elegida and puede_actuar(unidad):
		_elegir(unidad)
		return
	_soltar()
	mapa.elegida = casilla if mapa.dentro(casilla) else SIN_CASILLA
	# Tocar una unidad que no se puede elegir (enemiga, o tuya que ya actuó) igual muestra qué es.
	if unidad != null:
		_mostrar_ficha(unidad)


## Una unidad tuya puede actuar si no atacó, y si todavía puede moverse o tiene a quién atacar.
func puede_actuar(unidad: Unidad) -> bool:
	if unidad.bando != jugador or unidad.ataco:
		return false
	return not unidad.movida or not blancos_de(unidad).is_empty()


func _elegir(unidad: Unidad) -> void:
	_soltar()
	_elegida = unidad
	unidad.elegida = true
	mapa.elegida = SIN_CASILLA
	_alcance = {} if unidad.movida else calcular_alcance(unidad)
	_blancos = blancos_de(unidad)
	mapa.alcance = _alcance
	mapa.blancos = _blancos
	_mostrar_ficha(unidad)
	if unidad.bando == jugador:
		paso_tutorial.emit("elegir")


func _soltar() -> void:
	if _elegida != null and is_instance_valid(_elegida):
		_elegida.elegida = false
	_elegida = null
	_alcance = {}
	_blancos = {}
	mapa.alcance = {}
	mapa.blancos = {}
	_ocultar_ficha()


## Casillas adonde puede ir una unidad: no puede terminar sobre otra unidad,
## no pasa por enemigos y se detiene al llegar junto a uno.
func calcular_alcance(unidad: Unidad) -> Dictionary:
	var enemigas: Array[Vector2i] = []
	var bloqueadas: Dictionary = {}
	for u in unidades:
		if u.bando != unidad.bando:
			enemigas.append(u.casilla)
			bloqueadas[u.casilla] = true
	var alcance := Movimiento.alcanzables(unidad.casilla, unidad.puntos_de_movimiento(),
		mapa.costos(), bloqueadas, Movimiento.alrededor(enemigas))
	# Se puede pasar por casillas con unidades propias, pero no terminar ahí.
	# Por eso cada destino guarda su camino completo antes de borrar esas casillas.
	for destino: Vector2i in alcance:
		alcance[destino]["camino"] = Movimiento.ruta(alcance, destino)
	for u in unidades:
		if u != unidad:
			alcance.erase(u.casilla)
	return alcance


## Enemigos a los que una unidad puede atacar desde donde está: casilla -> Unidad.
func blancos_de(unidad: Unidad) -> Dictionary:
	var resultado: Dictionary = {}
	for u in unidades:
		if u.bando != unidad.bando and Combate.a_su_alcance(unidad.casilla, u.casilla, unidad.valor("alcance")):
			resultado[u.casilla] = u
	return resultado


func _mover_elegida(destino: Vector2i) -> void:
	var unidad := _elegida
	var camino := Movimiento.ruta(_alcance, destino)
	_soltar()
	_ocupado = true
	await unidad.mover_por(camino, MapaHex.RADIO)
	unidad.movida = true
	_ocupado = false
	if _revisar_victoria():
		return
	_actualizar_listas()
	# Si después de moverse tiene enemigos a su alcance, queda elegida para atacar.
	if puede_actuar(unidad):
		_elegir(unidad)
	paso_tutorial.emit("mover")


# --- Combate ----------------------------------------------------------------

## Un ataque completo: embestida, daño, y contraataque si el defensor sobrevive y alcanza.
func _atacar(atacante: Unidad, defensor: Unidad) -> void:
	_ocupado = true
	await atacante.embestir(defensor.position)
	var dano := Combate.dano(atacante.valor("ataque"), atacante.vida, atacante.vida_maxima(),
		defensor.valor("defensa"), _defensa_terreno(defensor), randi_range(-1, 1))
	defensor.recibir(dano)
	await _esperar(0.4)
	if defensor.muerta():
		await _quitar(defensor, atacante)
	elif Combate.a_su_alcance(defensor.casilla, atacante.casilla, defensor.valor("alcance")):
		await defensor.embestir(atacante.position)
		var respuesta := Combate.contraataque(defensor.valor("ataque"), defensor.vida, defensor.vida_maxima(),
			atacante.valor("defensa"), _defensa_terreno(atacante), randi_range(-1, 1))
		atacante.recibir(respuesta)
		await _esperar(0.4)
	if atacante.muerta():
		await _quitar(atacante, defensor)
	else:
		atacante.ataco = true
	_ocupado = false


func _defensa_terreno(unidad: Unidad) -> int:
	return int(mapa.terreno(unidad.casilla).get("defensa", 0))


## Saca una unidad destruida. «por» es quien la destruyó (para la experiencia).
func _quitar(unidad: Unidad, por: Unidad) -> void:
	unidades.erase(unidad)
	if unidad.bando == jugador:
		_perdidas += 1
	elif por != null and por.bando == jugador:
		var tipo: String = por.tipo.get("id", "")
		_destruidas_por_tipo[tipo] = int(_destruidas_por_tipo.get(tipo, 0)) + 1
	var datos := {"nombre": unidad.tipo.get("nombre", "")}
	if unidad.bando == jugador:
		_avisar("propia_destruida", datos, COLOR_AVISO_MALO)
	else:
		_avisar("enemiga_destruida", datos, COLOR_AVISO_BUENO)
	_anotar(_texto_aviso("propia_destruida" if unidad.bando == jugador else "enemiga_destruida", datos))
	await unidad.morir()


func _texto_aviso(clave: String, datos: Dictionary) -> String:
	var plantilla: String = _textos_generales.get("avisos", {}).get(clave, "")
	return plantilla.format(datos)


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout


# --- Turno del enemigo --------------------------------------------------------

func _terminar_turno() -> void:
	if _ocupado or terminada:
		return
	_soltar()
	_actualizar_listas(false)
	paso_tutorial.emit("terminar_turno")
	_ocupado = true
	_boton_terminar.disabled = true
	_avisar("turno_enemigo", {}, COLOR_AVISO_MALO)
	await _esperar(0.6)
	await _jugar_enemigo()
	_ocupado = false
	if terminada:
		return
	if _unidades_de(jugador).is_empty():
		_terminar(false)
		return
	turno += 1
	if turnos_maximos > 0 and turno > turnos_maximos:
		_terminar(false)
		return
	for u in unidades:
		u.movida = false
		u.ataco = false
	_actualizar_turno()
	_avisar_turno()
	_ocupado = true
	await _llegadas()
	_ocupado = false
	_boton_terminar.disabled = false
	_actualizar_listas()
	paso_tutorial.emit("turno_nuevo")


## «Turno 3», y si queda poco tiempo, un aviso más grande.
func _avisar_turno() -> void:
	var quedan := turnos_maximos - turno + 1
	if turnos_maximos > 0 and quedan == 1:
		_avisar("ultimo_turno", {}, COLOR_AVISO_MALO, true)
	elif turnos_maximos > 0 and quedan <= 3:
		_avisar_dia()
		_avisar("quedan_turnos", {"n": quedan}, COLOR_AVISO_MALO)
	else:
		_avisar_dia()
	_anotar_notas_del_turno()


## «Turno 3», o la fecha si la batalla la tiene.
func _avisar_dia() -> void:
	if fecha_del_turno().is_empty():
		_avisar("turno", {"n": turno})
	else:
		_avisar("turno_fecha", {"fecha": titulo_del_turno()})


## Las notas que la batalla trae para este turno (lo que pasó de verdad en esos días).
func _anotar_notas_del_turno() -> void:
	for nota: Dictionary in _datos.get("notas", []):
		if int(nota.get("turno", 0)) == turno:
			_anotar(nota.get("texto", ""))


## Cada unidad enemiga, una por una: se acerca (si no está defendiendo) y ataca si puede.
func _jugar_enemigo() -> void:
	for unidad: Unidad in unidades.duplicate():
		if not is_instance_valid(unidad) or unidad.muerta() or unidad.bando == jugador:
			continue
		var tuyas := _unidades_de(jugador)
		if tuyas.is_empty():
			return
		var casillas_tuyas: Array = []
		for u in tuyas:
			casillas_tuyas.append(u.casilla)
		if not unidad.defiende:
			var alcance := calcular_alcance(unidad)
			var destino := Enemigo.mejor_destino(unidad.casilla, alcance.keys(), casillas_tuyas,
				unidad.valor("alcance"), _defensas())
			if destino != unidad.casilla:
				camara.seguir(mapa.centro_de(destino))
				await unidad.mover_por(Movimiento.ruta(alcance, destino), MapaHex.RADIO)
		var candidatos: Array = []
		for u in tuyas:
			candidatos.append({"casilla": u.casilla, "vida": u.vida})
		var elegido := Enemigo.elegir_objetivo(unidad.casilla, unidad.valor("alcance"), candidatos)
		if elegido >= 0:
			camara.seguir(tuyas[elegido].position)
			await _atacar(unidad, tuyas[elegido])
			_ocupado = true  # _atacar lo apaga, pero el turno del enemigo sigue
		await _esperar(0.25)


func _unidades_de(bando: String) -> Array[Unidad]:
	var lista: Array[Unidad] = []
	for u in unidades:
		if u.bando == bando:
			lista.append(u)
	return lista


func _defensas() -> Dictionary:
	var resultado: Dictionary = {}
	for y in mapa.alto:
		for x in mapa.ancho:
			var c := Vector2i(x, y)
			resultado[c] = int(mapa.terreno(c).get("defensa", 0))
	return resultado


# --- Fin de la batalla ------------------------------------------------------

## Ganas si una unidad tuya está en el objetivo o no quedan enemigos. Devuelve true si ganaste.
func _revisar_victoria() -> bool:
	if terminada:
		return true
	var en_objetivo := unidad_en(mapa.objetivo)
	var quedan_enemigos := unidades.any(func(u: Unidad) -> bool: return u.bando != jugador) \
		or _por_llegar.any(func(u: Dictionary) -> bool: return u.get("bando", "") != jugador)
	if (en_objetivo != null and en_objetivo.bando == jugador) or not quedan_enemigos:
		_terminar(true)
		return true
	return false


func _terminar(victoria: bool) -> void:
	terminada = true
	ganada = victoria
	_soltar()
	_actualizar_listas(false)
	if _tutorial != null:
		_tutorial.terminar()
	_boton_terminar.disabled = true
	var textos: Dictionary = _textos
	_anotar(textos.get("victoria" if victoria else "derrota", ""), _textos_generales.get("diario", {}).get("final", ""))
	if victoria:
		_dar_recompensa()

	var velo := ColorRect.new()
	velo.color = Color(0, 0, 0, 0.0)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud.add_child(velo)
	velo.create_tween().tween_property(velo, "color:a", 0.55, 0.4)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud.add_child(centro)
	var tarjeta := PanelContainer.new()
	tarjeta.theme = Tema.crear(Tema.NEUTRO)
	tarjeta.custom_minimum_size = Vector2(600, 0)
	centro.add_child(tarjeta)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 24)
	tarjeta.add_child(columna)

	var palabras: Dictionary = _textos_generales.get("final", {})
	var titulo := Label.new()
	titulo.theme_type_variation = "Titulo"
	titulo.text = palabras.get("victoria" if victoria else "derrota", "")
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(titulo)
	var texto := Label.new()
	texto.text = textos.get("victoria" if victoria else "derrota", "")
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(texto)
	for linea in _lineas_de_recompensa():
		columna.add_child(linea)

	# Si ganas, lo principal es seguir la campaña (en el mapa se abre la batalla siguiente).
	if victoria:
		var seguir := Button.new()
		seguir.text = palabras.get("volver" if Juego.de_prueba else "seguir", "")
		seguir.custom_minimum_size = Vector2(0, 96)
		seguir.pressed.connect(func() -> void: get_tree().change_scene_to_file(INICIO))
		columna.add_child(seguir)
	# Si pierdes, la única forma de seguir es reintentar.
	var reintentar := Button.new()
	reintentar.text = palabras.get("jugar_de_nuevo" if victoria else "reintentar", "")
	if victoria:
		reintentar.theme_type_variation = "BotonSecundario"
	reintentar.custom_minimum_size = Vector2(0, 96)
	reintentar.pressed.connect(func() -> void: get_tree().reload_current_scene())
	columna.add_child(reintentar)

	tarjeta.scale = Vector2(0.8, 0.8)
	tarjeta.pivot_offset = Vector2(300, 150)
	tarjeta.modulate.a = 0.0
	var tween := tarjeta.create_tween().set_parallel()
	tween.tween_property(tarjeta, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(tarjeta, "modulate:a", 1.0, 0.25)
	# El diario queda encima, para poder releer la batalla antes de seguir.
	_hud.move_child(_panel_diario, -1)


# --- Recompensas ----------------------------------------------------------------

## Solo las batallas reales dan recompensa (el mapa de prueba no). Se guarda en la partida.
func _dar_recompensa() -> void:
	if not _datos.get("historica", false):
		return
	# Desde «Pruebas»: se avisa en la tarjeta final, pero no se guarda nada.
	_hubo_victoria_historica = true
	if Juego.de_prueba:
		return
	var vivas: Dictionary = {}
	for u in _unidades_de(jugador):
		var tipo: String = u.tipo.get("id", "")
		vivas[tipo] = int(vivas.get(tipo, 0)) + 1
	var resultado := Recompensas.calcular(turnos_maximos - turno, _perdidas, _destruidas_por_tipo, vivas)
	Juego.cargar()
	recompensa = Juego.registrar_victoria(id_batalla, jugador, resultado)
	var usado := Juego.ejercito(jugador)
	usado["refuerzos"] = {}
	Juego.poner_ejercito(jugador, usado)
	_hubo_victoria_historica = true
	Juego.guardar()


## Las líneas de «lo que ganaste» para la tarjeta final (vacío si no hubo recompensa).
func _lineas_de_recompensa() -> Array[Label]:
	var lineas: Array[Label] = []
	if not _hubo_victoria_historica:
		return lineas
	var textos: Dictionary = _textos_generales.get("recompensas", {})
	if Juego.de_prueba or Recompensas.esta_vacia(recompensa):
		var nada := Label.new()
		nada.text = textos.get("de_prueba" if Juego.de_prueba else "nada_nuevo", "")
		nada.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nada.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nada.add_theme_font_size_override("font_size", 26)
		nada.add_theme_color_override("font_color", Color(Tema.NEUTRO["suave"]))
		lineas.append(nada)
		return lineas
	var tipos := Contenido.tipos_de_unidad()
	var renglones: Array[String] = []
	if int(recompensa["mando"]) > 0:
		renglones.append(String(textos.get("mando", "")).format({"n": recompensa["mando"]}))
	if int(recompensa["botin"]) > 0:
		renglones.append(String(textos.get("botin", "")).format({"n": recompensa["botin"]}))
	var experiencia: Dictionary = recompensa["experiencia"]
	for tipo: String in experiencia:
		renglones.append(String(textos.get("experiencia", "")).format({
			"tipo": tipos.get(tipo, {}).get("nombre", tipo), "n": experiencia[tipo]}))
	for i in renglones.size():
		var etiqueta := Label.new()
		etiqueta.text = renglones[i]
		etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		etiqueta.add_theme_font_size_override("font_size", 28)
		etiqueta.add_theme_color_override("font_color", COLOR_AVISO_BUENO if i == 0 else Color.WHITE)
		lineas.append(etiqueta)
	return lineas
