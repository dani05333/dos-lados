extends SceneTree
## Pruebas de reglas. Correr con:
## godot --headless --path game --script res://tests/correr_pruebas.gd

const Recursos = preload("res://scripts/reglas/recursos.gd")
const JuegoScript = preload("res://scripts/autoload/juego.gd")
const ContenidoScript = preload("res://scripts/autoload/contenido.gd")
const Tema = preload("res://scripts/tema.gd")

var _fallos: int = 0


func _init() -> void:
	var r: Dictionary = Recursos.aplicar({"peligro": 9, "dinero": 1}, {"peligro": 5, "dinero": -4})
	_igual(r["peligro"], 10, "el peligro no pasa de 10")
	_igual(r["dinero"], 0, "el dinero no baja de 0")
	r = Recursos.aplicar({"red": 2}, {"red": 3})
	_igual(r["red"], 5, "la red no tiene tope")

	_probar_juego()
	_probar_contenido()
	_probar_tema()

	print("Pruebas: %s" % ("todo bien" if _fallos == 0 else "%d fallaron" % _fallos))
	quit(0 if _fallos == 0 else 1)


func _probar_juego() -> void:
	var juego: Node = JuegoScript.new()
	juego.ruta_guardado = "user://prueba_partida.json"
	juego.nueva_partida("de")
	juego.avanzar_paso()
	juego.avanzar_paso()
	juego.poner_marca("rosen", 1)
	juego.aplicar_efectos({"dinero": 4, "peligro": 12})
	_igual(juego.recursos["peligro"], 10, "Juego respeta el límite de peligro")
	_igual(juego.guardar(), true, "Juego guarda la partida")

	var otro: Node = JuegoScript.new()
	otro.ruta_guardado = juego.ruta_guardado
	_igual(otro.cargar(), true, "Juego carga la partida")
	_igual(otro.pais, "de", "se recuerda el país")
	_igual(otro.paso, 2, "se recuerda el paso del prólogo")
	_igual(otro.marca("rosen"), 1, "se recuerdan las marcas")
	_igual(otro.recursos["dinero"], 4, "se recuerdan los recursos")

	juego.borrar_guardado()
	var vacio: Node = JuegoScript.new()
	vacio.ruta_guardado = juego.ruta_guardado
	_igual(vacio.cargar(), false, "sin guardado no hay partida")
	_igual(vacio.hay_partida(), false, "una partida vacía no tiene país")
	juego.free()
	otro.free()
	vacio.free()


func _probar_contenido() -> void:
	var contenido: Node = ContenidoScript.new()
	_igual(contenido.pais("pl").get("nombre", ""), "Polonia", "Contenido encuentra un país")
	_igual(contenido.pais("xx"), {}, "un país que no existe da vacío")
	_igual(contenido.paso("de", 0).get("id", ""), "de-tren-1918", "Contenido da el primer paso")
	_igual(contenido.paso("de", 9999), {}, "pasado el final no hay paso")
	contenido.free()


func _probar_tema() -> void:
	var tema: Theme = Tema.crear({"acento": "#f2c230"})
	_igual(tema.get_color("font_color", "Lugar"), Color("#f2c230"), "el tema usa el acento del país")
	_igual(tema.get_color("font_color", "TextoSuave"), Color(Tema.NEUTRO["suave"]), "si falta un color usa el neutro")
	var fuente: Font = tema.get_font("font", "Titulo")
	_igual(fuente != null and (fuente as FontVariation).base_font != null, true, "la fuente de títulos se carga")
	var caja: StyleBox = tema.get_stylebox("normal", "Button")
	var letra_boton: Font = tema.get_font("font", "Button")
	var alto: float = caja.get_minimum_size().y + letra_boton.get_height(Tema.TAMANO_BOTON)
	_igual(alto >= 88, true, "los botones miden al menos 88 px de alto")


func _igual(obtenido: Variant, esperado: Variant, que: String) -> void:
	if obtenido == esperado:
		print("  ok  ", que)
	else:
		_fallos += 1
		print("  MAL ", que, ": esperaba ", esperado, " y salió ", obtenido)
