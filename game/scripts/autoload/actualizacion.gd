extends Node
## Cuando el juego se abre desde la web (o como app en la pantalla de inicio del celular),
## el navegador guarda una copia para abrir rápido. Al subir una versión nueva, esa copia
## vieja seguía mandando hasta cerrar del todo la app, así que en el iPhone se veía el juego
## de antes. Aquí, apenas el navegador avisa que bajó la versión nueva, se cambia a ella.
## Para no cortar una batalla a la mitad, solo se cambia en la pantalla de inicio.

const INICIO := "res://scenes/inicio.tscn"
## Unos segundos de espera antes de recargar, para que termine de guardarse la partida.
const ESPERA := 1.5

var _hay_nueva := false
var _recargando := false


func _ready() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.pwa_update_available.connect(_avisar_nueva)
	get_tree().scene_changed.connect(_probar)
	# Puede que el aviso haya llegado antes de que este nodo existiera.
	if JavaScriptBridge.pwa_needs_update():
		_avisar_nueva()


func _avisar_nueva() -> void:
	_hay_nueva = true
	_probar()


func _probar() -> void:
	if not _hay_nueva or _recargando:
		return
	var escena := get_tree().current_scene
	if escena == null or escena.scene_file_path != INICIO:
		return
	_recargando = true
	await get_tree().create_timer(ESPERA).timeout
	escena = get_tree().current_scene
	if escena == null or escena.scene_file_path != INICIO or JavaScriptBridge.pwa_update() != OK:
		_recargando = false
