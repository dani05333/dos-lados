extends Node
## Pantalla de batalla: el mapa, las unidades y los turnos.
## - Tu turno: cada unidad puede moverse y después atacar (atacar termina su turno).
## - Turno del enemigo: lo decide reglas/enemigo.gd.
## - Ganas si una unidad tuya entra a la casilla objetivo (o no quedan enemigos).
##   Pierdes si se acaban los turnos o tus unidades. Si pierdes, reintentas.
## - En las batallas de «resistir» (objetivo con "tipo": "resistir") es al revés: el enemigo
##   ataca la casilla objetivo. Ganas si llegas al final del último turno sin que la tome (o si no
##   quedan enemigos). Pierdes si una unidad enemiga entra a ella o si te quedas sin unidades.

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
const TarjetaObjetivo = preload("res://scripts/batalla/tarjeta_objetivo.gd")
const PlacaBandos = preload("res://scripts/batalla/placa_bandos.gd")
const PanelDiario = preload("res://scripts/batalla/panel_diario.gd")
const Tutorial = preload("res://scripts/batalla/tutorial.gd")
const FichaUnidad = preload("res://scripts/batalla/ficha_unidad.gd")
const ContadorTurno = preload("res://scripts/batalla/contador_turno.gd")
const TarjetaFinal = preload("res://scripts/batalla/tarjeta_final.gd")
const AjustesSonido = preload("res://scripts/ajustes_sonido.gd")
const Marcos = preload("res://scripts/marcos.gd")
const Iconos = preload("res://scripts/iconos.gd")
const ApoyoAereo = preload("res://scripts/reglas/apoyo_aereo.gd")
const Aviones2D = preload("res://scripts/batalla/aviones_2d.gd")

## Para el tutorial: «elegir», «mover», «atacar», «terminar_turno» o «turno_nuevo».
signal paso_tutorial(evento: String)

const COLOR_AVISO_BUENO := Color("#ffd34d")
const COLOR_AVISO_MALO := Color("#ff6b5a")

const SIN_CASILLA := Vector2i(-1, -1)
const COLOR_FONDO := Color("#2b2f26")
const INICIO := "res://scenes/inicio.tscn"

@export var id_batalla: String = "prueba"

## El mapa y la cámara dependen de la vista (2D aquí; 3D en batalla_3d.gd). Sin tipo fijo
## a propósito: los dos tienen las mismas funciones (centro_de, costos, terreno, seguir...).
var mapa
var camara
## Las unidades también son 2D o 3D: sin tipo fijo, con las mismas propiedades y funciones
## (bando, casilla, vida, mover_por, embestir...). Ver unidad.gd y batalla3d/unidad_3d.gd.
var unidades: Array = []
## El bando que maneja el jugador (los demás los maneja el juego).
var jugador: String = ""
var turno: int = 1
var turnos_maximos: int = 0
## true si hay que defender la casilla objetivo (ver arriba).
var resistir: bool = false
## true cuando la batalla ya terminó (ganada o perdida).
var terminada: bool = false
var ganada: bool = false
var diario := Diario.new()

var _datos: Dictionary = {}
## Textos de esta batalla (de su JSON) y textos generales (de textos_batalla.json).
var _textos: Dictionary = {}
var _textos_generales: Dictionary = {}
var _avisos: Avisos
var _objetivo: TarjetaObjetivo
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
var _contador
## La tarjetita de abajo con los datos de la unidad tocada (tuya o enemiga).
var _tutorial: Tutorial
var _ficha
## Lo que tapa el botón «Terminar turno» al fondo de la pantalla.
const BORDE_ABAJO := 132.0
## Cuánto mapa dejar a la vista entre la unidad elegida y la ficha (una casilla, más o menos).
const AIRE_SOBRE_FICHA := 140.0
var _elegida = null
## Casillas adonde puede ir la unidad elegida (ver reglas/movimiento.gd).
var _alcance: Dictionary = {}
## Enemigos que la unidad elegida puede atacar: casilla -> Unidad.
var _blancos: Dictionary = {}
## true mientras algo se anima (una unidad camina, pelea, o juega el enemigo).
var _ocupado: bool = false
## El apoyo aéreo de la batalla (vacío si no tiene; ver reglas/apoyo_aereo.gd).
var _apoyo: Dictionary = {}
var usos_aereos: int = 0
var _aereo_este_turno: bool = false
## true después de tocar el botón del avión: el próximo toque en el mapa elige dónde atacan.
var apuntando_aviones: bool = false
var _boton_aviones: Button


func _ready() -> void:
	RenderingServer.set_default_clear_color(COLOR_FONDO)

	if not Juego.batalla.is_empty():
		id_batalla = Juego.batalla
	_datos = Contenido.batalla(id_batalla)
	Unidad.fecha_batalla = str(_datos.get("fecha_inicio", ""))
	_textos = _datos.get("textos", {})
	# Cada país puede tener su música (assets/sonido/musica/batalla_de.ogg...); si no, la general.
	Sonido.musica("batalla_" + str(_datos.get("jugador", "")), "batalla")
	_textos_generales = Contenido.textos_batalla()
	var objetivo: Dictionary = _datos.get("objetivo", {})
	var lugar: Array = objetivo.get("casilla", [-1, -1])
	turnos_maximos = int(objetivo.get("turnos", 0))
	resistir = objetivo.get("tipo", "") == "resistir"
	_apoyo = ApoyoAereo.de_batalla(_datos)
	_armar_vista()
	mapa.objetivo = Vector2i(int(lugar[0]), int(lugar[1]))
	mapa.defender = resistir
	_poner_objetos()
	_crear_unidades()
	_orientar_unidades()
	camara.tocado.connect(_tocar)
	_armar_hud()
	_empezar.call_deferred()


# --- Vista ----------------------------------------------------------------------
# Lo único que cambia entre la batalla 2D y la 3D (batalla3d/batalla_3d.gd, que hereda de
# esta y reemplaza estas funciones). Todo lo demás (turnos, enemigo, diario, final) es común.

## Arma el mapa y la cámara.
func _armar_vista() -> void:
	mapa = MapaHex.new()
	mapa.cargar(_datos, Contenido.terrenos())
	add_child(mapa)
	# Unidades y objetos del mapa (árboles, casas) juntos, de atrás hacia adelante.
	_capa_unidades = Node2D.new()
	_capa_unidades.y_sort_enabled = true
	add_child(_capa_unidades)
	camara = CamaraMapa.new()
	add_child(camara)
	camara.zoom_cambiado.connect(func(valor: float) -> void: mapa.zoom_camara = valor)
	camara.encuadrar(mapa.tamano())


## Crea el dibujo de una unidad y lo pone en el mapa. «base» es el tipo sin mejoras; «tipo», con ellas.
func _crear_modelo(base: Dictionary, tipo: Dictionary, bando: String, casilla: Vector2i) -> Variant:
	var unidad := Unidad.new()
	unidad.base = base
	unidad.preparar(tipo, bando, _colores.get(bando, Color.GRAY), casilla, MapaHex.RADIO)
	_capa_unidades.add_child(unidad)
	return unidad


## Árboles, casas y la bandera del objetivo, en la misma capa que las unidades.
func _poner_objetos() -> void:
	if mapa.has_method("poner_objetos"):
		mapa.poner_objetos(_capa_unidades)


## Al empezar, cada ficha mira hacia el otro bando (las tuyas, hacia el objetivo).
func _orientar_unidades() -> void:
	if unidades.is_empty() or not unidades[0].has_method("mirar_hacia"):
		return
	var meta: Vector2 = mapa.centro_de(mapa.objetivo)
	var tuyas := Vector2.ZERO
	var cuantas := 0
	for u in unidades:
		if u.bando == jugador:
			tuyas += u.position
			cuantas += 1
	for u in unidades:
		if not u.has_method("mirar_hacia"):
			continue
		if u.bando == jugador:
			u.mirar_hacia(meta)
		elif cuantas > 0:
			u.mirar_hacia(tuyas / cuantas)


## Qué casilla tocó el jugador. «punto» es lo que manda la cámara (en la 2D, un punto del mapa).
func _casilla_tocada(punto: Vector2) -> Vector2i:
	return mapa.casilla_en(punto)


## Pinta adónde puede ir la unidad elegida y a quién puede atacar.
## «tocada» es una casilla suelta marcada al tocar el mapa (SIN_CASILLA si ninguna).
func _marcar(alcance: Dictionary, blancos: Dictionary, tocada: Vector2i = SIN_CASILLA) -> void:
	mapa.elegida = tocada
	mapa.alcance = alcance
	mapa.blancos = blancos


## Pone una señal del tutorial (aro y flecha) sobre el mapa.
func poner_senal_en_mapa(senal: Node2D) -> void:
	senal.z_index = 10
	add_child(senal)


## Al comenzar: el aviso grande con lo que hay que hacer, y la primera página del diario.
func _empezar() -> void:
	await _esperar(0.4)
	# Con tutorial, el objetivo lo explica el tutorial: la tarjeta aparece achicada al terminarlo.
	if not str(_textos.get("inicio", "")).is_empty() and not toca_tutorial():
		_objetivo.abrir()
	_anotar(_textos.get("diario_inicio", ""))
	await _esperar(1.2)
	_ocupado = true
	await _traer_refuerzos()
	_ocupado = false
	_actualizar_listas()
	_avisar_aviones_listos()
	if toca_tutorial():
		_tutorial = Tutorial.new()
		add_child(_tutorial)
		_tutorial.cerrado.connect(_objetivo.mostrar_achicada)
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
		var tuya: bool = u.bando == jugador and es_tu_turno and not terminada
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
## Los nombres y números del aviso van en color: dorado si es bueno o neutro, rojo si es malo.
func _avisar(clave: String, datos: Dictionary = {}, color: Color = Color.WHITE, grande: bool = false) -> void:
	var tinta := (Avisos.ORO if color == Color.WHITE else color).to_html(false)
	var marcados := {}
	for k in datos:
		marcados[k] = "[color=#%s]%s[/color]" % [tinta, str(datos[k]).replace("[", "[lb]")]
	var plantilla: String = _textos_generales.get("avisos", {}).get(clave, "")
	_avisos.mostrar(plantilla.replace("[", "[lb]").format(marcados), color if datos.is_empty() else Color.WHITE, grande)


## Cuántos turnos le quedan al jugador contando el actual (0 si la batalla no tiene límite).
func _turnos_que_quedan() -> int:
	return maxi(0, turnos_maximos - turno + 1) if turnos_maximos > 0 else 0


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
		# Una batalla puede traer sus propias partes del día (por ejemplo, de madrugada).
		var partes: Array = _datos.get("partes_del_dia", textos_diario.get("partes_del_dia", []))
		if parte >= 0 and parte < partes.size():
			var con_parte: String = textos_diario.get("fecha_y_parte", "{fecha}, {parte}")
			return con_parte.format({"fecha": dia, "parte": partes[parte]})
		return dia
	var plantilla: String = textos_diario.get("turno", "Turno {n}")
	return plantilla.format({"n": turno})


## Anota en el diario bajo la fecha (o el turno) de hoy, o bajo «titulo» si se da uno.
func _anotar(texto: String, titulo: String = "", tipo: String = Diario.RELATO) -> void:
	diario.anotar(titulo if not titulo.is_empty() else titulo_del_turno(), texto, tipo)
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
		var unidad: Variant = _nueva_unidad(u.get("tipo", ""), u.get("bando", ""), Vector2i(int(lugar[0]), int(lugar[1])))
		unidad.defiende = u.get("defiende", false)
		unidad.fija = u.get("fija", false)
		unidad.usar_figura(str(u.get("figura", "")))


## Crea una unidad en el mapa. Si es del jugador, con las mejoras y la experiencia de su país.
func _nueva_unidad(id_tipo: String, bando: String, casilla: Vector2i) -> Variant:
	var base: Dictionary = Contenido.tipos_de_unidad().get(id_tipo, {})
	var tipo := base
	if bando == jugador and not _ejercito.is_empty():
		var nivel := Recompensas.nivel_de_experiencia(int(_ejercito.get("experiencia", {}).get(id_tipo, 0)))
		var fecha: String = _datos.get("fecha_inicio", "")
		var mejoras := Laboratorio.mejoras_de(Contenido.mejoras().get("mejoras", []), jugador).filter(
			func(m: Dictionary) -> bool: return Laboratorio.disponible(m, fecha))
		tipo = Laboratorio.tipo_mejorado(tipo, _ejercito, mejoras, nivel)
	var unidad: Variant = _crear_modelo(base, tipo, bando, casilla)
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
		var unidad: Variant = _nueva_unidad(lista[i], jugador, lugares[i])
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
		var unidad: Variant = _nueva_unidad(u.get("tipo", ""), bando, casilla)
		unidad.defiende = u.get("defiende", false)
		unidad.fija = u.get("fija", false)
		unidad.usar_figura(str(u.get("figura", "")))
		camara.seguir(mapa.centro_de(casilla))
		unidad.aparecer()
		var nombre: String = tipos.get(u.get("tipo", ""), {}).get("nombre", "")
		if bando == jugador:
			_avisar("refuerzo", {"nombre": nombre}, COLOR_AVISO_BUENO)
		else:
			_avisar("refuerzo_enemigo", {"nombre": nombre}, COLOR_AVISO_MALO)
		await _esperar(0.5)

func unidad_en(casilla: Vector2i) -> Variant:
	for u in unidades:
		if u.casilla == casilla:
			return u
	return null


# --- Pantalla (botones y textos encima del mapa) --------------------------

func _armar_hud() -> void:
	_hud = CanvasLayer.new()
	add_child(_hud)

	var volver := Button.new()
	Marcos.boton_metal(volver)
	volver.custom_minimum_size = Vector2(88, 88)
	volver.position = Vector2(20, 20)
	volver.draw.connect(func() -> void:
		Iconos.volver(volver, volver.size / 2.0 + Vector2(0, 2.0 if volver.is_pressed() else 0.0), Marcos.TEXTO_CLARO, 0.95))
	volver.pressed.connect(func() -> void: get_tree().change_scene_to_file(INICIO))
	_hud.add_child(volver)

	_contador = ContadorTurno.new()
	_hud.add_child(_contador)
	_contador.armar()

	_boton_terminar = Button.new()
	Marcos.boton_dorado(_boton_terminar)
	_boton_terminar.text = str(_textos_generales.get("hud", {}).get("terminar_turno", "Terminar turno")).to_upper()
	_boton_terminar.icon = Marcos.textura("icono_visto")
	_boton_terminar.add_theme_constant_override("icon_max_width", 42)
	_boton_terminar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_boton_terminar.offset_left = -380
	_boton_terminar.offset_top = -116
	_boton_terminar.offset_right = -20
	_boton_terminar.offset_bottom = -20
	_boton_terminar.pressed.connect(_terminar_turno)
	_hud.add_child(_boton_terminar)
	_actualizar_turno()

	# En qué batalla estás y con quién juegas contra quién, al lado del sonido. Va antes que
	# el objetivo, que empieza debajo de ella y se dibuja encima cuando se abre.
	var placa := PlacaBandos.new()
	_hud.add_child(placa)
	placa.armar(_datos.get("bandos", []), jugador, _textos_generales.get("hud", {}), str(_datos.get("nombre", "")))
	placa.ajustar(get_viewport().get_visible_rect().size.x)

	# La tarjeta del objetivo (arriba, se achica sola) y debajo de ella los avisos.
	_objetivo = TarjetaObjetivo.new()
	_objetivo.arriba = maxf(TarjetaObjetivo.ARRIBA, placa.position.y + placa.get_combined_minimum_size().y + 14.0)
	_hud.add_child(_objetivo)
	var lugares: Array = []
	for l: Dictionary in _datos.get("lugares", []):
		lugares.append(l.get("nombre", ""))
	_objetivo.armar(_textos_generales.get("objetivo", {}), _textos.get("inicio", ""), lugares, _turnos_que_quedan())
	_avisos = Avisos.new()
	_hud.add_child(_avisos)
	_avisos.borde_de_arriba = _objetivo.borde_abajo
	_objetivo.cambio_tamano.connect(_avisos.reacomodar)

	# El sonido, al lado del diario: abre la ventanita de volumen. (Debajo está el objetivo.)
	var sonido := Button.new()
	Marcos.boton_metal(sonido)
	sonido.custom_minimum_size = Vector2(88, 88)
	sonido.position = Vector2(128, 128)
	var con_sonido := Marcos.textura("icono_sonido")
	var sin_sonido := Marcos.textura("icono_sin_sonido")
	sonido.draw.connect(func() -> void:
		var dibujo := sin_sonido if Sonido.en_silencio() else con_sonido
		var hundido := 2.0 if sonido.is_pressed() else 0.0
		sonido.draw_texture_rect(dibujo, Rect2(Vector2(16, 16 + hundido), Vector2(56, 56)), false))
	Sonido.volumen_cambio.connect(sonido.queue_redraw)
	sonido.pressed.connect(func() -> void: add_child(AjustesSonido.new()))
	_hud.add_child(sonido)

	_armar_boton_aviones()

	# El diario, debajo del botón de volver.
	_panel_diario = PanelDiario.new()
	_hud.add_child(_panel_diario)
	_panel_diario.armar(diario, _textos_generales.get("diario", {}), Vector2(20, 128), _datos.get("nombre", ""))

	# La ficha de la unidad tocada, encima del botón «Terminar turno». Empieza escondida.
	_ficha = FichaUnidad.new()
	_hud.add_child(_ficha)
	_ficha.armar(_textos_generales.get("ficha", {}))
	_ficha.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_ficha.offset_left = 20
	_ficha.offset_right = -20
	_ficha.offset_bottom = -132
	_ficha.grow_vertical = Control.GROW_DIRECTION_BEGIN
	# El botón de abajo tapa el borde del mapa: se puede subir el mapa por encima de él.
	if "margen_abajo" in camara:
		camara.margen_abajo = BORDE_ABAJO


## Muestra en la ficha qué es la unidad: «Tanques · Alemania», sus valores y cuánto se mueve.
func _mostrar_ficha(unidad) -> void:
	var textos: Dictionary = _textos_generales.get("ficha", {})
	var nombre_bando: String = unidad.bando
	for b: Dictionary in _datos.get("bandos", []):
		if b.get("id", "") == unidad.bando:
			nombre_bando = b.get("nombre", unidad.bando)
	_ficha.mostrar(unidad, nombre_bando, unidad.bando == jugador)
	_despejar(unidad)


## Si la unidad quedó debajo de la ficha, sube el mapa para verla (y lo que la rodea).
## Desde ahora el mapa se puede subir lo que tapa la ficha, para llegar a las últimas filas.
func _despejar(unidad) -> void:
	if not "margen_abajo" in camara:
		return
	await get_tree().process_frame
	if _ficha == null or not _ficha.visible or not is_instance_valid(unidad):
		return
	var tope: float = _ficha.get_global_rect().position.y
	camara.margen_abajo = maxf(camara.margen_abajo, get_viewport().get_visible_rect().size.y - tope)
	camara.subir_por_encima(unidad.position, tope - AIRE_SOBRE_FICHA)


func _ocultar_ficha() -> void:
	if _ficha != null:
		_ficha.ocultar()


## El contador de la esquina: la fecha del turno y «Turno 3 de 8». En rojo si quedan 3 o menos.
func _actualizar_turno() -> void:
	if _objetivo != null:
		_objetivo.poner_turnos(_turnos_que_quedan())
	var textos: Dictionary = _textos_generales.get("hud", {})
	var fecha := titulo_del_turno() if not fecha_del_turno().is_empty() else ""
	var texto: String
	if turnos_maximos > 0:
		texto = str(textos.get("contador", "Turno {n} de {total}")).format({"n": turno, "total": turnos_maximos})
	else:
		texto = str(textos.get("contador_sin_limite", "Turno {n}")).format({"n": turno})
	_contador.poner(fecha, texto, turnos_maximos > 0 and turnos_maximos - turno + 1 <= 3)


# --- Tu turno ---------------------------------------------------------------

## Qué hace un toque en el mapa:
## - en un enemigo marcado en rojo: la unidad elegida lo ataca;
## - en una casilla iluminada: la unidad elegida camina hasta ahí;
## - en una unidad tuya que todavía puede hacer algo: la elige;
## - en cualquier otro lado: suelta la unidad y solo marca la casilla.
func _tocar(punto_en_mapa: Vector2) -> void:
	if _ocupado or terminada:
		return
	var casilla := _casilla_tocada(punto_en_mapa)
	if apuntando_aviones:
		if mapa.dentro(casilla):
			await llamar_aviones(casilla)
		return
	if _elegida != null and _blancos.has(casilla):
		var atacante = _elegida
		var defensor = _blancos[casilla]
		_soltar()
		await _atacar(atacante, defensor)
		_revisar_victoria()
		_actualizar_listas()
		paso_tutorial.emit("atacar")
		return
	if _elegida != null and _alcance.has(casilla) and unidad_en(casilla) == null:
		_mover_elegida(casilla)
		return
	var unidad = unidad_en(casilla)
	if unidad != null and unidad != _elegida and puede_actuar(unidad):
		_elegir(unidad)
		return
	_soltar()
	_marcar({}, {}, casilla if mapa.dentro(casilla) else SIN_CASILLA)
	# Tocar una unidad que no se puede elegir (enemiga, o tuya que ya actuó) igual muestra qué es.
	if unidad != null:
		_mostrar_ficha(unidad)


## Una unidad tuya puede actuar si no atacó, y si todavía puede moverse o tiene a quién atacar.
func puede_actuar(unidad) -> bool:
	if unidad.bando != jugador or unidad.ataco:
		return false
	return not unidad.movida or not blancos_de(unidad).is_empty()


func _elegir(unidad) -> void:
	_soltar()
	_elegida = unidad
	unidad.elegida = true
	_alcance = {} if unidad.movida else calcular_alcance(unidad)
	_blancos = blancos_de(unidad)
	_marcar(_alcance, _blancos)
	_mostrar_ficha(unidad)
	if unidad.bando == jugador:
		paso_tutorial.emit("elegir")


func _soltar() -> void:
	if _elegida != null and is_instance_valid(_elegida):
		_elegida.elegida = false
	_elegida = null
	_alcance = {}
	_blancos = {}
	_marcar({}, {})
	_ocultar_ficha()


## Casillas adonde puede ir una unidad: no puede terminar sobre otra unidad,
## no pasa por enemigos y se detiene al llegar junto a uno.
func calcular_alcance(unidad) -> Dictionary:
	var enemigas: Array[Vector2i] = []
	var bloqueadas: Dictionary = {}
	for u in unidades:
		if u.bando != unidad.bando:
			enemigas.append(u.casilla)
			bloqueadas[u.casilla] = true
	var costos: Dictionary = mapa.costos()
	if unidad.tipo.get("navega", false):
		costos = Movimiento.para_barcos(costos)
	var alcance := Movimiento.alcanzables(unidad.casilla, unidad.puntos_de_movimiento(),
		costos, bloqueadas, Movimiento.alrededor(enemigas))
	# Se puede pasar por casillas con unidades propias, pero no terminar ahí.
	# Por eso cada destino guarda su camino completo antes de borrar esas casillas.
	for destino: Vector2i in alcance:
		alcance[destino]["camino"] = Movimiento.ruta(alcance, destino)
	for u in unidades:
		if u != unidad:
			alcance.erase(u.casilla)
	return alcance


## Enemigos a los que una unidad puede atacar desde donde está: casilla -> Unidad.
func blancos_de(unidad) -> Dictionary:
	var resultado: Dictionary = {}
	for u in unidades:
		if u.bando != unidad.bando and Combate.a_su_alcance(unidad.casilla, u.casilla, unidad.valor("alcance")):
			resultado[u.casilla] = u
	return resultado


func _mover_elegida(destino: Vector2i) -> void:
	var unidad = _elegida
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


# --- Apoyo aéreo --------------------------------------------------------------
# Solo en batallas con «apoyo_aereo» (ver reglas/apoyo_aereo.gd). Botón abajo a la izquierda:
# un toque lo prepara (el próximo toque en el mapa elige dónde atacan), otro toque lo cancela.

## El botón del avión, con los usos que quedan en una medallita. No aparece si la batalla no tiene.
func _armar_boton_aviones() -> void:
	if _apoyo.is_empty():
		return
	_boton_aviones = Button.new()
	Marcos.boton_metal(_boton_aviones)
	_boton_aviones.custom_minimum_size = Vector2(96, 96)
	_boton_aviones.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_boton_aviones.offset_left = 20
	_boton_aviones.offset_right = 116
	_boton_aviones.offset_top = -116
	_boton_aviones.offset_bottom = -20
	_boton_aviones.draw.connect(_dibujar_boton_aviones)
	_boton_aviones.pressed.connect(_tocar_boton_aviones)
	_hud.add_child(_boton_aviones)


func _dibujar_boton_aviones() -> void:
	var b := _boton_aviones
	var hundido := 2.0 if b.is_pressed() else 0.0
	var listo := puede_llamar_aviones()
	var centro := b.size / 2.0 + Vector2(-4, 2 + hundido)
	if apuntando_aviones:
		b.draw_rect(Rect2(Vector2(6, 6), b.size - Vector2(12, 12)), Color(COLOR_AVISO_BUENO, 0.28))
		b.draw_rect(Rect2(Vector2(6, 6), b.size - Vector2(12, 12)), COLOR_AVISO_BUENO, false, 4.0)
	var tinta := Marcos.TEXTO_CLARO if listo or apuntando_aviones else Color(0.55, 0.55, 0.55)
	Iconos.avion(b, centro, tinta, 1.25)
	# La medallita con los usos que quedan.
	var quedan := ApoyoAereo.usos(_apoyo) - usos_aereos
	var lugar := Vector2(b.size.x - 22, 22)
	b.draw_circle(lugar, 17.0, Color("#16130e"))
	b.draw_circle(lugar, 14.0, Avisos.ORO if quedan > 0 else Color(0.45, 0.45, 0.45))
	var fuente := b.get_theme_default_font()
	var texto := str(quedan)
	var ancho := fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_CENTER, -1, 22).x
	b.draw_string(fuente, lugar + Vector2(-ancho / 2.0, 8), texto, HORIZONTAL_ALIGNMENT_CENTER, -1, 22, Color("#16130e"))


## true si ahora se puede llamar a los aviones (tu turno, quedan usos, hay aviones este turno).
func puede_llamar_aviones() -> bool:
	return not terminada and ApoyoAereo.se_puede_usar(_apoyo, turno, usos_aereos, _aereo_este_turno)


func _tocar_boton_aviones() -> void:
	if _ocupado or terminada:
		return
	if apuntando_aviones:
		_dejar_de_apuntar()
		return
	if not puede_llamar_aviones():
		_avisar_por_que_no_hay_aviones()
		return
	_soltar()
	apuntando_aviones = true
	# Se marcan en rojo los enemigos, para que se vea dónde conviene atacar.
	var enemigos: Dictionary = {}
	for u in unidades:
		if u.bando != jugador:
			enemigos[u.casilla] = u
	_marcar({}, enemigos)
	_avisar("aviones_apuntar", {"nombre": _apoyo.get("nombre", "")}, COLOR_AVISO_BUENO)
	_boton_aviones.queue_redraw()


func _dejar_de_apuntar() -> void:
	if not apuntando_aviones:
		return
	apuntando_aviones = false
	_marcar({}, {})
	if _boton_aviones != null:
		_boton_aviones.queue_redraw()


func _avisar_por_que_no_hay_aviones() -> void:
	var quedan := ApoyoAereo.usos(_apoyo) - usos_aereos
	var hasta := int(_apoyo.get("hasta_turno", 0))
	if quedan <= 0:
		_avisar("aviones_no_quedan")
	elif turno < ApoyoAereo.primer_turno(_apoyo):
		_avisar("aviones_despues", {"n": ApoyoAereo.primer_turno(_apoyo)})
	elif hasta > 0 and turno > hasta:
		_avisar("aviones_se_fueron")
	else:
		_avisar("aviones_ya")


## Al empezar un turno en que hay aviones por primera vez, un aviso para que se note el botón.
func _avisar_aviones_listos() -> void:
	if puede_llamar_aviones() and usos_aereos == 0 and turno == ApoyoAereo.primer_turno(_apoyo):
		_avisar("aviones_listos", {"nombre": _apoyo.get("nombre", ""), "n": ApoyoAereo.usos(_apoyo)}, COLOR_AVISO_BUENO)
	if _boton_aviones != null:
		_boton_aviones.queue_redraw()


## Los aviones atacan «centro» y las casillas de alrededor. Solo dañan al enemigo.
func llamar_aviones(centro: Vector2i) -> void:
	_dejar_de_apuntar()
	_soltar()
	_ocupado = true
	usos_aereos += 1
	_aereo_este_turno = true
	_boton_aviones.queue_redraw()
	var casillas := ApoyoAereo.casillas(centro, mapa.ancho, mapa.alto)
	var heridas: Array = []
	for u in unidades:
		if u.bando != jugador and casillas.has(u.casilla):
			heridas.append(u)
	if usos_aereos == 1 and not str(_apoyo.get("diario", "")).is_empty():
		_anotar(_apoyo.get("diario", ""))
	camara.seguir(mapa.centro_de(centro))
	await _animar_aviones(centro, casillas, heridas)
	var muertas: Array = []
	for u in heridas:
		if not is_instance_valid(u):
			continue
		u.recibir(ApoyoAereo.dano(u.casilla == centro, _defensa_terreno(u)))
		if u.muerta():
			muertas.append(u)
	var clave := "aviones_atacan" if heridas.size() > 1 else ("aviones_atacan_una" if heridas.size() == 1 else "aviones_sin_blanco")
	var datos := {"nombre": _apoyo.get("nombre", ""), "n": heridas.size()}
	_avisar(clave, datos, COLOR_AVISO_BUENO)
	_anotar(_texto_aviso(clave, datos))
	await _esperar(0.5)
	for u in muertas:
		await _quitar(u, null)
	_ocupado = false
	_revisar_victoria()
	_actualizar_listas()


## La animación de los aviones (en la 2D, la escuadrilla y las bombas). La 3D puede cambiarla.
func _animar_aviones(_centro: Vector2i, casillas: Array[Vector2i], heridas: Array) -> void:
	if _capa_unidades == null:
		await _esperar(0.6)
		return
	# Bombas sobre cada enemigo, y alguna más en el centro aunque esté vacío.
	var blancos: Array[Vector2] = []
	for u in heridas:
		blancos.append(u.position + Vector2(0, -8))
	if heridas.is_empty() or not heridas.any(func(u) -> bool: return u.casilla == casillas[0]):
		blancos.append(mapa.centro_de(casillas[0]))
	await Aviones2D.atacar(_capa_unidades, mapa.centro_de(casillas[0]), blancos, str(_apoyo.get("avion", "")))


# --- Combate ----------------------------------------------------------------

## Un ataque completo: embestida, daño, y contraataque si el defensor sobrevive y alcanza.
func _atacar(atacante, defensor) -> void:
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


func _defensa_terreno(unidad) -> int:
	return int(mapa.terreno(unidad.casilla).get("defensa", 0))


## Saca una unidad destruida. «por» es quien la destruyó (para la experiencia).
func _quitar(unidad, por) -> void:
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
	if unidad.bando == jugador:
		_anotar(_texto_aviso("propia_destruida", datos), "", Diario.PERDIDA)
	else:
		_anotar(_texto_aviso("enemiga_destruida", datos), "", Diario.DESTRUIDA)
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
	_dejar_de_apuntar()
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
	# Resististe hasta el final del último turno.
	if resistir and turnos_maximos > 0 and turno >= turnos_maximos:
		_terminar(true)
		return
	turno += 1
	if turnos_maximos > 0 and turno > turnos_maximos:
		_terminar(false)
		return
	for u in unidades:
		u.movida = false
		u.ataco = false
	_aereo_este_turno = false
	_actualizar_turno()
	_avisar_turno()
	_ocupado = true
	await _llegadas()
	_ocupado = false
	_boton_terminar.disabled = false
	_actualizar_listas()
	_avisar_aviones_listos()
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
	for unidad in unidades.duplicate():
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
			var destino: Vector2i
			if resistir:
				destino = Enemigo.destino_para_tomar(unidad.casilla, alcance.keys(), mapa.objetivo,
					casillas_tuyas, unidad.valor("alcance"), _defensas())
			else:
				destino = Enemigo.mejor_destino(unidad.casilla, alcance.keys(), casillas_tuyas,
					unidad.valor("alcance"), _defensas())
			if destino != unidad.casilla:
				camara.seguir(mapa.centro_de(destino))
				await unidad.mover_por(Movimiento.ruta(alcance, destino), MapaHex.RADIO)
			# Tomó la casilla que defendías: perdiste.
			if resistir and unidad.casilla == mapa.objetivo:
				_terminar(false)
				return
		var candidatos: Array = []
		for u in tuyas:
			candidatos.append({"casilla": u.casilla, "vida": u.vida})
		var elegido := Enemigo.elegir_objetivo(unidad.casilla, unidad.valor("alcance"), candidatos)
		if elegido >= 0:
			camara.seguir(tuyas[elegido].position)
			await _atacar(unidad, tuyas[elegido])
			_ocupado = true  # _atacar lo apaga, pero el turno del enemigo sigue
		await _esperar(0.25)


func _unidades_de(bando: String) -> Array:
	var lista: Array = []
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
## (Al resistir, estar en el objetivo no alcanza: se gana aguantando hasta el final del último turno.)
func _revisar_victoria() -> bool:
	if terminada:
		return true
	var en_objetivo = unidad_en(mapa.objetivo)
	var quedan_enemigos := unidades.any(func(u) -> bool: return u.bando != jugador) \
		or _por_llegar.any(func(u: Dictionary) -> bool: return u.get("bando", "") != jugador)
	var tomaste: bool = not resistir and en_objetivo != null and en_objetivo.bando == jugador
	if tomaste or not quedan_enemigos:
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
	# El objetivo ya no sirve, y su plaquita (que va por encima) se vería sobre la tarjeta final.
	if _objetivo != null:
		_objetivo.visible = false
	_boton_terminar.disabled = true
	_dejar_de_apuntar()
	if _boton_aviones != null:
		_boton_aviones.visible = false
	var textos: Dictionary = _textos
	_anotar(textos.get("victoria" if victoria else "derrota", ""), _textos_generales.get("diario", {}).get("final", ""), Diario.FINAL)
	if victoria:
		_dar_recompensa()
	Sonido.fanfarria("victoria" if victoria else "derrota")

	var palabras: Dictionary = _textos_generales.get("final", {})
	var destruidas := 0
	for tipo: String in _destruidas_por_tipo:
		destruidas += int(_destruidas_por_tipo[tipo])
	var cifras: Array[Dictionary] = [
		{"nombre": palabras.get("turnos", ""), "icono": "reloj", "valor": str(palabras.get("turnos_valor", "{n}/{total}")).format({"n": turno, "total": turnos_maximos}) if turnos_maximos > 0 else str(turno)},
		{"nombre": palabras.get("bajas", ""), "icono": "corazon", "valor": str(_perdidas)},
		{"nombre": palabras.get("destruidas", ""), "icono": "espadas", "valor": str(destruidas)},
	]

	# Si ganas, lo principal es seguir la campaña (en el mapa se abre la batalla siguiente).
	# Si pierdes, la única forma de seguir es reintentar.
	var botones: Array[Button] = []
	# La tarjeta se crea más abajo; el botón «Seguir» la necesita para cambiarla por la de después.
	var tarjeta_ref: Array = []
	if victoria:
		var seguir := Button.new()
		seguir.text = palabras.get("volver" if Juego.de_prueba else "seguir", "")
		seguir.pressed.connect(_seguir_despues_de_ganar.bind(tarjeta_ref))
		botones.append(seguir)
	var reintentar := Button.new()
	reintentar.text = palabras.get("jugar_de_nuevo" if victoria else "reintentar", "")
	if victoria:
		reintentar.theme_type_variation = "BotonSecundario"
	reintentar.pressed.connect(func() -> void: get_tree().reload_current_scene())
	if victoria:
		reintentar.set_meta("icono", "otra_vez")
	botones.append(reintentar)
	# El diario se abre desde la tarjeta, para releer la batalla antes de seguir.
	var leer := Button.new()
	leer.text = palabras.get("diario", _textos_generales.get("diario", {}).get("titulo", ""))
	leer.set_meta("icono", "libro")
	leer.theme_type_variation = "BotonSecundario"
	leer.pressed.connect(_panel_diario.abrir)
	botones.append(leer)

	# Sin fecha arriba: el texto final ya empieza con la fecha real («19 de septiembre…»).
	var tarjeta := TarjetaFinal.new()
	tarjeta_ref.append(tarjeta)
	_hud.add_child(tarjeta)
	tarjeta.armar(victoria, palabras.get("victoria" if victoria else "derrota", ""),
		palabras.get("parte_victoria" if victoria else "parte_derrota", ""),
		textos.get("victoria" if victoria else "derrota", ""), cifras, _premio_para_tarjeta(), botones)
	# La hoja del diario queda encima de la tarjeta; su botoncito se esconde (está en la tarjeta).
	_hud.move_child(_panel_diario, -1)
	_panel_diario.esconder_boton()


## Al seguir después de ganar: si la batalla cuenta «Lo que vino después» (textos → despues),
## esa tarjeta reemplaza a la de victoria; su botón lleva al mapa. Si no, va directo al mapa.
func _seguir_despues_de_ganar(tarjeta_ref: Array) -> void:
	var texto: String = str(_textos.get("despues", ""))
	if texto.is_empty() or Juego.de_prueba:
		get_tree().change_scene_to_file(INICIO)
		return
	for t: Node in tarjeta_ref:
		t.queue_free()
	_panel_diario.cerrar_hoja()
	var palabras: Dictionary = _textos_generales.get("final", {})
	var seguir := Button.new()
	seguir.text = palabras.get("seguir", "")
	seguir.pressed.connect(func() -> void: get_tree().change_scene_to_file(INICIO))
	var despues := TarjetaFinal.new()
	_hud.add_child(despues)
	despues.armar_despues(palabras.get("despues", ""), str(_datos.get("nombre", "")), texto, seguir)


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
	# Los barcos no se mejoran en el Laboratorio: su experiencia no se guarda (el botín sí cuenta).
	var tipos := Contenido.tipos_de_unidad()
	for tipo: String in (resultado["experiencia"] as Dictionary).keys():
		if tipos.get(tipo, {}).get("navega", false):
			(resultado["experiencia"] as Dictionary).erase(tipo)
	Juego.cargar()
	recompensa = Juego.registrar_victoria(id_batalla, jugador, resultado)
	var usado := Juego.ejercito(jugador)
	usado["refuerzos"] = {}
	Juego.poner_ejercito(jugador, usado)
	_hubo_victoria_historica = true
	Juego.guardar()


## Lo que ganaste, para la tarjeta final: puntos, botín y experiencia por tipo de unidad,
## o una nota (batalla de prueba, o ya ganada antes así o mejor). Vacío si no hubo recompensa.
func _premio_para_tarjeta() -> Dictionary:
	if not _hubo_victoria_historica:
		return {}
	var textos: Dictionary = _textos_generales.get("recompensas", {})
	if Juego.de_prueba or Recompensas.esta_vacia(recompensa):
		return {"nota": textos.get("de_prueba" if Juego.de_prueba else "nada_nuevo", "")}
	var tipos := Contenido.tipos_de_unidad()
	var experiencia: Array[Dictionary] = []
	var ganada: Dictionary = recompensa["experiencia"]
	for tipo: String in ganada:
		if int(ganada[tipo]) <= 0:
			continue
		experiencia.append({
			"tipo": tipo, "pais": jugador,
			"nombre": String(textos.get("experiencia_tipo", "{tipo}:")).format({"tipo": tipos.get(tipo, {}).get("nombre", tipo)}),
			"xp": String(textos.get("experiencia_xp", "+{n} XP")).format({"n": ganada[tipo]}),
		})
	return {
		"titulo": textos.get("titulo", ""),
		"mando": int(recompensa["mando"]),
		"mando_texto": String(textos.get("mando", "")).format({"n": recompensa["mando"]}),
		"botin": int(recompensa["botin"]),
		"botin_texto": String(textos.get("botin", "")).format({"n": recompensa["botin"]}),
		"botin_detalle": textos.get("botin_detalle", ""),
		"experiencia_titulo": textos.get("experiencia_titulo", ""),
		"experiencia": experiencia,
	}
