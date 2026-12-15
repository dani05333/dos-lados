extends Node
## Música de fondo y efectos de sonido. Siempre está cargado (autoload «Sonido»).
##
## Uso:  Sonido.efecto("canon")        un efecto de assets/sonido/efectos/
##       Sonido.musica("batalla")      la música de assets/sonido/musica/ (la anterior se calla antes)
##       Sonido.musica("batalla_fi", "batalla")   la de Finlandia, o la general si no hay
##       Sonido.fanfarria("victoria")  una pieza corta que suena una vez
##       Sonido.poner_volumen_musica(0.5) / Sonido.poner_volumen_efectos(0.0)
##
## Los volúmenes (de 0 a 1) se guardan en user://ajustes.cfg. Cada botón del juego hace «clic»
## solo (salvo los que tengan la meta «sin_clic»). En el iPhone el navegador no deja sonar nada
## hasta el primer toque: Godot espera ese toque y recién ahí empieza la música.

signal volumen_cambio

const EFECTOS := "res://assets/sonido/efectos/%s.wav"
const MUSICA := "res://assets/sonido/musica/%s.ogg"
const RUTA_AJUSTES := "user://ajustes.cfg"
const BUS_MUSICA := "Musica"
const BUS_EFECTOS := "Efectos"
## Cuántos efectos pueden sonar a la vez.
const VOCES := 12
## Segundos que tarda en callarse la música que sonaba y en subir la nueva.
const SALIDA := 0.4
const ENTRADA := 0.8
## Volumen de la música a fondo: más baja que los efectos.
const TECHO_MUSICA_DB := -8.0

var volumen_musica: float = 0.7
var volumen_efectos: float = 0.9

var _voces: Array[AudioStreamPlayer] = []
var _siguiente: int = 0
var _musica: AudioStreamPlayer
var _musica_saliente: AudioStreamPlayer
var _fanfarria: AudioStreamPlayer
var _pieza: String = ""
var _guardados: Dictionary = {}
var _fundidos: Array[Tween] = []
## Para que un mismo efecto no suene diez veces en el mismo instante (p. ej. seis fusiles).
var _ultima_vez: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_crear_bus(BUS_MUSICA)
	_crear_bus(BUS_EFECTOS)
	for i in VOCES:
		var voz := AudioStreamPlayer.new()
		voz.bus = BUS_EFECTOS
		add_child(voz)
		_voces.append(voz)
	_musica = _nuevo_reproductor_musica()
	_musica_saliente = _nuevo_reproductor_musica()
	_fanfarria = _nuevo_reproductor_musica()
	_cargar_ajustes()
	_aplicar_volumenes()
	get_tree().node_added.connect(_al_agregar_nodo)


# --- Efectos --------------------------------------------------------------------------

## Hace sonar el efecto «nombre». «volumen_db» lo sube o baja; «variacion» cambia un poco el
## tono cada vez, para que el mismo sonido repetido no parezca una grabación.
func efecto(nombre: String, volumen_db: float = 0.0, variacion: float = 0.06) -> void:
	if volumen_efectos <= 0.0:
		return
	var ahora := Time.get_ticks_msec()
	if ahora - int(_ultima_vez.get(nombre, -1000)) < 25:
		return
	_ultima_vez[nombre] = ahora
	var sonido := _cargar(EFECTOS % nombre)
	if sonido == null:
		return
	var voz := _voz_libre()
	voz.stream = sonido
	voz.volume_db = volumen_db
	voz.pitch_scale = 1.0 + randf_range(-variacion, variacion)
	voz.play()


func _voz_libre() -> AudioStreamPlayer:
	for i in VOCES:
		var voz := _voces[(_siguiente + i) % VOCES]
		if not voz.playing:
			_siguiente = (_siguiente + i + 1) % VOCES
			return voz
	# Todas ocupadas: se corta la más vieja.
	var voz := _voces[_siguiente]
	_siguiente = (_siguiente + 1) % VOCES
	return voz


# --- Música ---------------------------------------------------------------------------

## Cambia la música de fondo a «nombre». Nunca suenan dos piezas juntas: la que sonaba se
## apaga rápido y recién después empieza la nueva. Si ya suena, no hace nada. Si no hay archivo
## para ese nombre, prueba con «de_reserva» (p. ej. "batalla_fi" y si no "batalla"); si tampoco
## hay, la música que suena se apaga.
func musica(nombre: String, de_reserva: String = "") -> void:
	if not nombre.is_empty() and not ResourceLoader.exists(MUSICA % nombre):
		nombre = de_reserva
	if nombre == _pieza:
		return
	_pieza = nombre
	_fanfarria.stop()
	# Un cambio anterior a medio hacer se corta: así no quedan dos piezas sonando.
	for fundido: Tween in _fundidos:
		if fundido.is_valid():
			fundido.kill()
	_fundidos.clear()
	_musica_saliente.stop()
	var pieza := _cargar(MUSICA % nombre) if not nombre.is_empty() else null
	# El que sonaba pasa a «saliente» y se apaga; el nuevo empieza cuando el otro ya calló.
	var saliente := _musica
	_musica = _musica_saliente
	_musica_saliente = saliente
	var espera := 0.0
	if saliente.playing:
		espera = SALIDA
		var bajar := create_tween()
		bajar.tween_property(saliente, "volume_db", -40.0, SALIDA)
		bajar.tween_callback(saliente.stop)
		_fundidos.append(bajar)
	if pieza == null:
		return
	if pieza is AudioStreamOggVorbis:
		(pieza as AudioStreamOggVorbis).loop = true
	_musica.stream = pieza
	_musica.volume_db = -30.0
	var subir := create_tween()
	if espera > 0.0:
		subir.tween_interval(espera)
	subir.tween_callback(_empezar.bind(_musica))
	subir.tween_property(_musica, "volume_db", 0.0, ENTRADA)
	_fundidos.append(subir)


func _empezar(reproductor: AudioStreamPlayer) -> void:
	# Por las dudas: antes de empezar, cualquier otra música se calla del todo.
	for otro: AudioStreamPlayer in [_musica, _musica_saliente, _fanfarria]:
		if otro != reproductor:
			otro.stop()
	reproductor.play()


## Una pieza corta (victoria o derrota): apaga la música de fondo y suena una vez.
## La música siguiente empieza cuando otra pantalla llame a musica().
func fanfarria(nombre: String) -> void:
	musica("")
	var pieza := _cargar(MUSICA % nombre)
	if pieza == null:
		return
	if pieza is AudioStreamOggVorbis:
		(pieza as AudioStreamOggVorbis).loop = false
	_fanfarria.stream = pieza
	_fanfarria.play()


func pieza_actual() -> String:
	return _pieza


func _nuevo_reproductor_musica() -> AudioStreamPlayer:
	var r := AudioStreamPlayer.new()
	r.bus = BUS_MUSICA
	add_child(r)
	return r


# --- Volumen --------------------------------------------------------------------------

func poner_volumen_musica(valor: float) -> void:
	volumen_musica = clampf(valor, 0.0, 1.0)
	_aplicar_volumenes()
	_guardar_ajustes()


func poner_volumen_efectos(valor: float) -> void:
	volumen_efectos = clampf(valor, 0.0, 1.0)
	_aplicar_volumenes()
	_guardar_ajustes()


## true si no suena nada (música y efectos en cero).
func en_silencio() -> bool:
	return volumen_musica <= 0.0 and volumen_efectos <= 0.0


func _aplicar_volumenes() -> void:
	_volumen_bus(BUS_MUSICA, volumen_musica, TECHO_MUSICA_DB)
	_volumen_bus(BUS_EFECTOS, volumen_efectos, 0.0)
	volumen_cambio.emit()


func _volumen_bus(nombre: String, valor: float, techo_db: float) -> void:
	var indice := AudioServer.get_bus_index(nombre)
	AudioServer.set_bus_mute(indice, valor <= 0.0)
	AudioServer.set_bus_volume_db(indice, techo_db + linear_to_db(maxf(valor, 0.001)))


func _crear_bus(nombre: String) -> void:
	if AudioServer.get_bus_index(nombre) >= 0:
		return
	AudioServer.add_bus()
	var indice := AudioServer.bus_count - 1
	AudioServer.set_bus_name(indice, nombre)
	AudioServer.set_bus_send(indice, "Master")


func _cargar_ajustes() -> void:
	var ajustes := ConfigFile.new()
	if ajustes.load(RUTA_AJUSTES) != OK:
		return
	volumen_musica = clampf(float(ajustes.get_value("sonido", "musica", volumen_musica)), 0.0, 1.0)
	volumen_efectos = clampf(float(ajustes.get_value("sonido", "efectos", volumen_efectos)), 0.0, 1.0)


func _guardar_ajustes() -> void:
	var ajustes := ConfigFile.new()
	ajustes.load(RUTA_AJUSTES)
	ajustes.set_value("sonido", "musica", volumen_musica)
	ajustes.set_value("sonido", "efectos", volumen_efectos)
	ajustes.save(RUTA_AJUSTES)


# --- Ayudas ---------------------------------------------------------------------------

func _cargar(ruta: String) -> AudioStream:
	if _guardados.has(ruta):
		return _guardados[ruta]
	var sonido: AudioStream = load(ruta) if ResourceLoader.exists(ruta) else null
	_guardados[ruta] = sonido
	return sonido


## Cada botón que aparece en el juego hace «clic» al apretarlo.
func _al_agregar_nodo(nodo: Node) -> void:
	if nodo is BaseButton and not nodo.has_meta("sin_clic"):
		(nodo as BaseButton).pressed.connect(_clic_de.bind(nodo))


func _clic_de(boton: BaseButton) -> void:
	if is_instance_valid(boton) and not boton.has_meta("sin_clic"):
		efecto("clic", -6.0, 0.03)
