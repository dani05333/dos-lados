extends SceneTree
## Dibuja una muestra del tema de cada país y la guarda como imagen PNG.
## Necesita ventana (no usar --headless). Correr con:
## godot --path game --script res://tests/muestra_tema.gd -- <carpeta de salida>

const Tema = preload("res://scripts/tema.gd")


func _init() -> void:
	_muestras.call_deferred()


func _muestras() -> void:
	var argumentos := OS.get_cmdline_user_args()
	var carpeta: String = argumentos[0] if argumentos.size() > 0 else OS.get_user_data_dir()
	var datos: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/paises.json"))
	root.size = Vector2i(720, 1280)
	for pais: Dictionary in datos.get("paises", []):
		var pantalla := _pantalla(pais)
		root.add_child(pantalla)
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var ruta := "%s/tema_%s.png" % [carpeta, pais.get("id", "")]
		root.get_texture().get_image().save_png(ruta)
		print("Guardé ", ruta)
		pantalla.queue_free()
		await process_frame
	quit()


func _pantalla(pais: Dictionary) -> Control:
	var raiz := Control.new()
	raiz.theme = Tema.crear(pais.get("colores", {}))
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fondo := Panel.new()
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(fondo)
	var margen := MarginContainer.new()
	margen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lado in ["left", "right", "top", "bottom"]:
		margen.add_theme_constant_override("margin_" + lado, 40)
	raiz.add_child(margen)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 24)
	margen.add_child(columna)

	columna.add_child(_etiqueta("Lugar", "Lugar y fecha de la escena"))
	columna.add_child(_etiqueta("Titulo", "Título de cartel, %s" % pais.get("nombre", "")))
	columna.add_child(_etiqueta("", "Texto normal de la historia, en letra con serifa. Debe leerse cómodo en un celular, con párrafos de varias líneas."))
	columna.add_child(_etiqueta("TextoSuave", "Texto suave, para notas y explicaciones."))
	columna.add_child(_etiqueta("Maquina", "TELEGRAMA: ANX LLEGA MAÑANA"))
	var tarjeta := PanelContainer.new()
	tarjeta.add_child(_etiqueta("", "Una tarjeta sobre el fondo 2."))
	columna.add_child(tarjeta)
	var boton := Button.new()
	boton.text = "Continuar"
	columna.add_child(boton)
	var secundario := Button.new()
	secundario.text = "Botón secundario"
	secundario.theme_type_variation = "BotonSecundario"
	columna.add_child(secundario)
	var apagado := Button.new()
	apagado.text = "Botón apagado"
	apagado.disabled = true
	columna.add_child(apagado)
	return raiz


func _etiqueta(variacion: String, texto: String) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.theme_type_variation = variacion
	etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return etiqueta
