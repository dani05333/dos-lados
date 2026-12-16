extends SceneTree
## Capturas del mapa de cada frente listo: el selector cambia el mapa, sus fronteras y sus
## batallas, y se puede acercar y mover como el de Europa.
## godot --path game --script res://tests/captura_frentes.gd -- <carpeta>   (necesita ventana)
## Dice «Frentes: todo bien» si todo cuadra.

const Campana = preload("res://scripts/reglas/campana.gd")

var _carpeta: String = ""
var _fallas: Array[String] = []


func _init() -> void:
	_jugar.call_deferred()


func _jugar() -> void:
	var argumentos := OS.get_cmdline_user_args()
	_carpeta = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	root.size = Vector2i(720, 1280)
	var juego: Node = root.get_node("Juego")
	juego.call("cargar")
	for visto in ["vio_bienvenida", "vio_introduccion", "vio_tutorial"]:
		juego.set(visto, true)
	juego.call("guardar")
	change_scene_to_file("res://scenes/inicio.tscn")
	await _segundos(1.2)
	var inicio: Node = current_scene
	var contenido: Node = root.get_node("Contenido")
	var en_europa := 0
	var en_mediterraneo := 0
	var en_atlantico := 0
	var en_pacifico := 0
	var en_este := 0
	var en_asia := 0
	for b: Dictionary in contenido.call("campana"):
		en_europa += 1 if contenido.call("batalla_en_frente", b, "europa") else 0
		en_mediterraneo += 1 if contenido.call("batalla_en_frente", b, "mediterraneo") else 0
		en_atlantico += 1 if contenido.call("batalla_en_frente", b, "atlantico") else 0
		en_pacifico += 1 if contenido.call("batalla_en_frente", b, "pacifico") else 0
		en_este += 1 if contenido.call("batalla_en_frente", b, "este") else 0
		en_asia += 1 if contenido.call("batalla_en_frente", b, "asia") else 0
	# El inicio abre en el frente de la batalla que toca (la campaña empieza en China, en 1937).
	var toca: String = contenido.call("frente_de_batalla", Campana.la_que_toca(
		(contenido.call("campana") as Array).map(func(b: Dictionary) -> String: return b["id"]), juego.get("mejores")))
	if inicio.get("_frente") != toca:
		_fallas.append("el inicio abrió en «%s» y la batalla que toca es de «%s»" % [inicio.get("_frente"), toca])
	inicio.call("_cambiar_frente", "europa")
	await _segundos(0.8)
	_revisar_marcadores(inicio, en_europa, "Europa")

	var antes := Time.get_ticks_msec()
	inicio.call("_cambiar_frente", "mediterraneo")
	print("cambiar de frente tardó %d ms" % (Time.get_ticks_msec() - antes))
	await _segundos(0.8)
	_revisar_marcadores(inicio, en_mediterraneo, "Mediterráneo")
	var mapa: Control = inicio.get("_mapa")
	if mapa.get("_textura_fondo") == null:
		_fallas.append("el Mediterráneo no cargó su mapa pintado")
	_foto("a_mediterraneo")

	# Acercado sobre el norte de África y moviéndose al sur.
	mapa.call("acercar_en", mapa.call("proyectar", 18.0, 31.0), 2.5)
	await _segundos(0.4)
	_foto("b_norte_de_africa")
	mapa.call("mover", Vector2(0, -900))
	await _segundos(0.4)
	_foto("c_mas_al_sur")
	mapa.call("alejar_todo")
	mapa.call("mover", Vector2(0, -3000))
	await _segundos(0.4)
	_foto("d_sur_de_africa")

	inicio.call("_abrir_frentes")
	await _segundos(0.8)
	_foto("e_hoja")
	inicio.call("_cerrar_hojas")

	# El Atlántico: de Groenlandia al cabo de Hornos.
	antes = Time.get_ticks_msec()
	inicio.call("_cambiar_frente", "atlantico")
	print("cambiar al Atlántico tardó %d ms" % (Time.get_ticks_msec() - antes))
	await _segundos(0.8)
	_revisar_marcadores(inicio, en_atlantico, "Atlántico")
	mapa = inicio.get("_mapa")
	if mapa.get("_textura_fondo") == null:
		_fallas.append("el Atlántico no cargó su mapa pintado")
	_foto("g_atlantico")
	mapa.call("acercar_en", mapa.call("proyectar", -72.0, 19.0), 2.5)
	await _segundos(0.4)
	_foto("h_caribe")
	mapa.call("alejar_todo")
	mapa.call("mover", Vector2(0, -3000))
	await _segundos(0.4)
	_foto("i_sudamerica")
	mapa.call("alejar_todo")
	mapa.call("acercar_en", mapa.call("proyectar", -5.0, 55.0), 2.5)
	await _segundos(0.4)
	_foto("j_islas_britanicas")

	# El Pacífico: de Kamchatka a Nueva Caledonia, cruzando la línea de cambio de fecha.
	antes = Time.get_ticks_msec()
	inicio.call("_cambiar_frente", "pacifico")
	print("cambiar al Pacífico tardó %d ms" % (Time.get_ticks_msec() - antes))
	await _segundos(0.8)
	_revisar_marcadores(inicio, en_pacifico, "Pacífico")
	mapa = inicio.get("_mapa")
	if mapa.get("_textura_fondo") == null:
		_fallas.append("el Pacífico no cargó su mapa pintado")
	# Pearl Harbor dado con longitud oeste (-158) cae donde mismo que dado de 0 a 360 (202).
	var oeste: Vector2 = mapa.call("proyectar", -157.95, 21.35)
	var vuelta: Vector2 = mapa.call("proyectar", 202.05, 21.35)
	if oeste.distance_to(vuelta) > 1.0:
		_fallas.append("Pearl Harbor cae en dos lugares: %s y %s" % [oeste, vuelta])
	_foto("k_pacifico")
	mapa.call("acercar_en", mapa.call("proyectar", 135.0, 36.0), 2.5)
	await _segundos(0.4)
	_foto("l_japon")
	mapa.call("alejar_todo")
	await _segundos(0.2)
	mapa.call("acercar_en", mapa.call("proyectar", -157.95, 21.35), 2.5)
	await _segundos(0.4)
	_foto("m_hawai")
	mapa.call("alejar_todo")
	mapa.call("mover", Vector2(0, -3000))
	await _segundos(0.4)
	_foto("n_salomon_y_australia")

	# El frente del Este: del mar de Barents al Cáucaso.
	antes = Time.get_ticks_msec()
	inicio.call("_cambiar_frente", "este")
	print("cambiar al Este tardó %d ms" % (Time.get_ticks_msec() - antes))
	await _segundos(0.8)
	_revisar_marcadores(inicio, en_este, "Este")
	mapa = inicio.get("_mapa")
	if mapa.get("_textura_fondo") == null:
		_fallas.append("el Este no cargó su mapa pintado")
	var suomussalmi: Vector2 = mapa.call("en_el_dibujo", 28.89, 64.89)
	if not Rect2(0, 0, 1512, 2688).has_point(suomussalmi):
		_fallas.append("Suomussalmi quedó fuera del mapa del Este: %s" % suomussalmi)
	_foto("o_este")
	mapa.call("acercar_en", mapa.call("proyectar", 30.0, 61.0), 2.5)
	await _segundos(0.4)
	_foto("p_finlandia")
	mapa.call("alejar_todo")
	await _segundos(0.2)
	mapa.call("acercar_en", mapa.call("proyectar", 22.0, 52.5), 2.5)
	await _segundos(0.4)
	_foto("q_polonia")
	mapa.call("alejar_todo")
	mapa.call("mover", Vector2(0, -3000))
	await _segundos(0.4)
	_foto("r_mar_negro_y_caucaso")

	# China y Asia: de Siberia a Java, con la India y el Japón.
	antes = Time.get_ticks_msec()
	inicio.call("_cambiar_frente", "asia")
	print("cambiar a Asia tardó %d ms" % (Time.get_ticks_msec() - antes))
	await _segundos(0.8)
	_revisar_marcadores(inicio, en_asia, "Asia")
	mapa = inicio.get("_mapa")
	if mapa.get("_textura_fondo") == null:
		_fallas.append("Asia no cargó su mapa pintado")
	for lugar: Array in [["Nankín", 118.78, 32.06], ["Singapur", 103.82, 1.35], ["Tokio", 139.7, 35.7], ["Calcuta", 88.36, 22.57]]:
		var punto: Vector2 = mapa.call("en_el_dibujo", lugar[1], lugar[2])
		if not Rect2(0, 0, 1512, 2688).has_point(punto):
			_fallas.append("%s quedó fuera del mapa de Asia: %s" % [lugar[0], punto])
	var fechas: Array = mapa.call("fechas_de_fotos")
	if fechas.is_empty() or fechas[0] != "1937-07-07":
		_fallas.append("Asia no empieza en el puente de Marco Polo: %s" % [fechas])
	_foto("s_asia")
	mapa.call("acercar_en", mapa.call("proyectar", 116.0, 34.0), 2.5)
	await _segundos(0.4)
	_foto("t_china")
	mapa.call("mostrar_foto", 0)
	await _segundos(0.6)
	_foto("u_china_en_1937")
	mapa.call("alejar_todo")
	mapa.call("mover", Vector2(0, -3000))
	await _segundos(0.4)
	_foto("v_sudeste_asiatico")

	inicio.call("_cambiar_frente", "europa")
	await _segundos(0.8)
	_revisar_marcadores(inicio, en_europa, "Europa otra vez")
	_foto("f_europa_otra_vez")

	print("Frentes: todo bien" if _fallas.is_empty() else "Frentes: fallas " + str(_fallas))
	quit()


func _revisar_marcadores(inicio: Node, esperados: int, frente: String) -> void:
	var mapa: Control = inicio.get("_mapa")
	var cuantos: int = (mapa.get("_marcadores") as Array).size()
	if cuantos != esperados:
		_fallas.append("%s: %d marcadores y deberían ser %d" % [frente, cuantos, esperados])


func _segundos(cuanto: float) -> void:
	await create_timer(cuanto).timeout
	await RenderingServer.frame_post_draw


func _foto(nombre: String) -> void:
	root.get_texture().get_image().save_png("%s/frentes_%s.png" % [_carpeta, nombre])
