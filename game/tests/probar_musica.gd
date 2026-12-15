extends SceneTree
## Revisa que nunca suenen dos músicas a la vez al pasar de una pantalla a otra.
## Correr con:  godot --headless --path game --script res://tests/probar_musica.gd

var _fallos: int = 0


func _init() -> void:
	_probar.call_deferred()


func _probar() -> void:
	var sonido: Node = root.get_node("Sonido")
	sonido.call("poner_volumen_musica", 0.7)
	sonido.call("musica", "inicio")
	await _segundos(1.5)
	_revisar(sonido, "inicio", "con el inicio")
	# Al empezar la batalla: un momento sin música y después solo la de la batalla.
	sonido.call("musica", "batalla_de", "batalla")
	for i in 12:
		await _segundos(0.1)
		_revisar_a_lo_sumo_una(sonido, "cambiando al segundo %.1f" % ((i + 1) * 0.1))
	await _segundos(1.0)
	_revisar(sonido, "batalla_de", "en la batalla")
	# Cambios seguidos y rápidos (apretar volver y jugar muy rápido).
	sonido.call("musica", "inicio")
	await _segundos(0.15)
	sonido.call("musica", "laboratorio")
	await _segundos(0.1)
	sonido.call("musica", "batalla_fi", "batalla")
	for i in 15:
		await _segundos(0.1)
		_revisar_a_lo_sumo_una(sonido, "cambios rápidos, segundo %.1f" % ((i + 1) * 0.1))
	_revisar(sonido, "batalla_fi", "después de cambios rápidos")
	# Fanfarria: apaga la música de fondo.
	sonido.call("fanfarria", "victoria")
	await _segundos(0.6)
	_revisar_a_lo_sumo_una(sonido, "con la fanfarria")
	print("Música: %s" % ("todo bien" if _fallos == 0 else "%d fallaron" % _fallos))
	quit(0 if _fallos == 0 else 1)


func _sonando(sonido: Node) -> Array:
	var lista := []
	for hijo in sonido.get_children():
		var r := hijo as AudioStreamPlayer
		if r != null and r.bus == "Musica" and r.playing:
			lista.append(r.stream.resource_path.get_file())
	return lista


func _revisar_a_lo_sumo_una(sonido: Node, cuando: String) -> void:
	var lista := _sonando(sonido)
	if lista.size() > 1:
		_fallos += 1
		print("  FALLA  %s suenan %s" % [cuando, lista])


func _revisar(sonido: Node, nombre: String, cuando: String) -> void:
	var lista := _sonando(sonido)
	if lista == ["%s.ogg" % nombre]:
		print("  ok  %s suena solo %s" % [cuando, nombre])
	else:
		_fallos += 1
		print("  FALLA  %s suenan %s (se esperaba solo %s)" % [cuando, lista, nombre])


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
