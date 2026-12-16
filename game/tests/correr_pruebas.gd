extends SceneTree
## Pruebas de reglas. Correr con:
## godot --headless --path game --script res://tests/correr_pruebas.gd

const Recursos = preload("res://scripts/reglas/recursos.gd")
const JuegoScript = preload("res://scripts/autoload/juego.gd")
const ContenidoScript = preload("res://scripts/autoload/contenido.gd")
const Tema = preload("res://scripts/tema.gd")
const Red = preload("res://scripts/reglas/red.gd")
const Hex = preload("res://scripts/reglas/hex.gd")
const Movimiento = preload("res://scripts/reglas/movimiento.gd")
const Combate = preload("res://scripts/reglas/combate.gd")
const Enemigo = preload("res://scripts/reglas/enemigo.gd")
const Diario = preload("res://scripts/reglas/diario.gd")
const Fechas = preload("res://scripts/reglas/fechas.gd")
const Recompensas = preload("res://scripts/reglas/recompensas.gd")
const Laboratorio = preload("res://scripts/reglas/laboratorio.gd")
const Campana = preload("res://scripts/reglas/campana.gd")
const Fronteras = preload("res://scripts/reglas/fronteras.gd")
const Hechos = preload("res://scripts/reglas/hechos.gd")
const Libro = preload("res://scripts/reglas/libro.gd")
const Ejercitos = preload("res://scripts/reglas/ejercitos.gd")
const MapaEuropa = preload("res://scripts/inicio/mapa_europa.gd")
const ApoyoAereo = preload("res://scripts/reglas/apoyo_aereo.gd")

var _fallos: int = 0


func _init() -> void:
	# Primero, que cada script compile: si uno tiene errores, algunas pruebas podrían correr igual.
	for script: Script in [Recursos, JuegoScript, ContenidoScript, Tema, Red, Hex, Movimiento, Combate, Enemigo, Diario, Fechas, Recompensas, Laboratorio, Campana, Fronteras, Ejercitos, MapaEuropa, ApoyoAereo]:
		_igual(script.can_instantiate(), true, "compila %s" % script.resource_path.get_file())
	var r: Dictionary = Recursos.aplicar({"peligro": 9, "dinero": 1}, {"peligro": 5, "dinero": -4})
	_igual(r["peligro"], 10, "el peligro no pasa de 10")
	_igual(r["dinero"], 0, "el dinero no baja de 0")
	r = Recursos.aplicar({"red": 2}, {"red": 3})
	_igual(r["red"], 5, "la red no tiene tope")

	_probar_juego()
	_probar_sonido()
	_probar_contenido()
	_probar_tema()
	_probar_red()
	_probar_hex()
	_probar_movimiento()
	_probar_combate()
	_probar_apoyo_aereo()
	_probar_enemigo()
	_probar_diario()
	_probar_fechas()
	_probar_recompensas()
	_probar_laboratorio()
	_probar_campana()
	_probar_fronteras()
	_probar_ejercitos()
	_probar_separar()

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
	juego.sumar_recompensa("de", {"mando": 5, "botin": 2, "experiencia": {"tanque": 3}})
	juego.sumar_recompensa("de", {"mando": 1, "botin": 0, "experiencia": {"tanque": 2, "infanteria": 1}})
	_igual(juego.recursos["peligro"], 10, "Juego respeta el límite de peligro")
	_igual(juego.nombre_para_mostrar("Comandante"), "Comandante", "sin nombre se usa el de reserva")
	juego.poner_nombre("   Ana   ")
	_igual(juego.nombre, "Ana", "el nombre se guarda sin espacios de más")
	juego.vio_bienvenida = true
	juego.vio_tutorial = true
	juego.vio_introduccion = true
	_igual(juego.guardar(), true, "Juego guarda la partida")

	var otro: Node = JuegoScript.new()
	otro.ruta_guardado = juego.ruta_guardado
	_igual(otro.cargar(), true, "Juego carga la partida")
	_igual(otro.pais, "de", "se recuerda el país")
	_igual(otro.paso, 2, "se recuerda el paso del prólogo")
	_igual(otro.marca("rosen"), 1, "se recuerdan las marcas")
	_igual(otro.recursos["dinero"], 4, "se recuerdan los recursos")
	_igual(otro.ejercito("de")["mando"], 6, "se recuerdan los puntos de mando del país")
	_igual(otro.ejercito("de")["experiencia"], {"tanque": 5, "infanteria": 1}, "se suma y se recuerda la experiencia")
	_igual(otro.ejercito("pl")["mando"], 0, "otro país empieza sin nada")
	_igual(otro.nombre_para_mostrar("Comandante"), "Ana", "se recuerda el nombre")
	_igual(otro.vio_bienvenida, true, "se recuerda que ya vio la bienvenida")
	_igual(otro.vio_tutorial, true, "se recuerda que ya hizo el tutorial")
	_igual(otro.vio_introduccion, true, "se recuerda que ya vio la introducción")
	otro.poner_nombre("Un nombre larguísimo que no entra")
	_igual(otro.nombre.length() <= JuegoScript.LARGO_NOMBRE, true, "el nombre no pasa del largo máximo")

	juego.borrar_guardado()
	var vacio: Node = JuegoScript.new()
	vacio.ruta_guardado = juego.ruta_guardado
	_igual(vacio.cargar(), false, "sin guardado no hay partida")
	_igual(vacio.hay_partida(), false, "una partida vacía no tiene país")
	_igual(vacio.vio_bienvenida, false, "quien entra por primera vez no vio la bienvenida")
	_igual(vacio.vio_introduccion, false, "quien entra por primera vez no vio la introducción")
	juego.free()
	otro.free()
	vacio.free()


func _probar_contenido() -> void:
	var contenido: Node = ContenidoScript.new()
	_igual(contenido.pais("pl").get("nombre", ""), "Polonia", "Contenido encuentra un país")
	_igual(contenido.pais("xx"), {}, "un país que no existe da vacío")
	_igual(contenido.paso("de", 0).get("id", ""), "de-tren-1918", "Contenido da el primer paso")
	_igual(contenido.paso("de", 9999), {}, "pasado el final no hay paso")
	_igual((contenido.textos_bienvenida().get("paginas", []) as Array).size() >= 2, true, "la bienvenida tiene páginas")
	_igual((contenido.introduccion().get("tarjetas", []) as Array).size() >= 2, true, "la introducción tiene tarjetas")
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


func _probar_red() -> void:
	var imprenta := {"costo": 3, "produce": {"red": 2}, "riesgo": 3}
	_igual(Red.produccion(imprenta, 2), {"red": 4}, "una pieza de nivel 2 produce el doble")
	_igual(Red.riesgo(imprenta, 3), 5, "cada nivel extra suma 1 de riesgo")
	_igual(Red.riesgo({"riesgo": 0}, 3), 0, "una pieza sin riesgo sigue sin riesgo")
	_igual(Red.costo_mejora(imprenta, 1), 6, "mejorar a nivel 2 cuesta el doble")
	_igual(Red.probabilidad_registro(0, 9), 0.0, "un barrio sin riesgo nunca tiene registro")
	_igual(Red.probabilidad_registro(40, 10) <= 0.9, true, "un registro nunca es seguro")
	var cierre := Red.cierre_de_mes({"comida": 1}, 9, {"dinero": 1, "comida": -1})
	_igual(cierre.get("peligro"), 1, "una red con mucho riesgo sube el peligro")
	_igual(cierre.get("salud"), -1, "sin comida baja la salud")


func _probar_hex() -> void:
	var bien := true
	for x in 10:
		for y in 14:
			var c := Vector2i(x, y)
			if Hex.desde_punto(Hex.centro(c, 56.0), 56.0) != c:
				bien = false
			if Hex.desde_punto(Hex.centro(c, 56.0) + Vector2(30, 20), 56.0) != c:
				bien = false
	_igual(bien, true, "tocar cerca del centro de una casilla da esa casilla")
	_igual(Hex.vecinos(Vector2i(3, 4)).size(), 6, "cada casilla tiene 6 vecinas")
	var a_un_paso := true
	for v in Hex.vecinos(Vector2i(3, 4)) + Hex.vecinos(Vector2i(4, 4)):
		if Hex.distancia(v, Vector2i(3, 4)) != 1 and Hex.distancia(v, Vector2i(4, 4)) != 1:
			a_un_paso = false
	_igual(a_un_paso, true, "las vecinas están a 1 paso")
	_igual(Hex.distancia(Vector2i(0, 0), Vector2i(3, 0)), 3, "tres columnas son tres pasos")
	_igual(Hex.distancia(Vector2i(0, 0), Vector2i(0, 5)), 5, "cinco filas son cinco pasos")


func _probar_movimiento() -> void:
	# Un mapa de 5×5 de llano (costo 1), con un bosque (costo 2) y un lago (0) en (2, 1).
	var costos: Dictionary = {}
	for x in 5:
		for y in 5:
			costos[Vector2i(x, y)] = 1
	costos[Vector2i(1, 0)] = 2
	costos[Vector2i(2, 1)] = 0
	var nada: Dictionary = {}
	var alcance := Movimiento.alcanzables(Vector2i(0, 0), 1, costos, nada, nada)
	_igual(alcance.has(Vector2i(0, 1)), true, "con 1 punto llega al llano vecino")
	_igual(alcance.has(Vector2i(1, 0)), false, "con 1 punto no entra al bosque")
	alcance = Movimiento.alcanzables(Vector2i(2, 0), 3, costos, nada, nada)
	_igual(alcance.has(Vector2i(2, 1)), false, "nunca entra al lago")
	var ruta := Movimiento.ruta(alcance, Vector2i(2, 2))
	_igual(ruta.size(), 3, "rodea el lago por un camino de 3 casillas")
	_igual(ruta[-1], Vector2i(2, 2), "la ruta termina en el destino")
	# Pasar por una casilla con una unidad propia: se borra del alcance, pero el camino guardado sigue sirviendo.
	var llano := {}
	for x in 4:
		llano[Vector2i(x, 0)] = 1
	var por_fila := Movimiento.alcanzables(Vector2i(0, 0), 3, llano, {}, {})
	for d: Vector2i in por_fila:
		por_fila[d]["camino"] = Movimiento.ruta(por_fila, d)
	por_fila.erase(Vector2i(1, 0))
	_igual(Movimiento.ruta(por_fila, Vector2i(2, 0)), [Vector2i(1, 0), Vector2i(2, 0)] as Array[Vector2i],
		"se puede pasar por una casilla propia aunque no se pueda terminar ahí")
	var enemigo: Dictionary = {Vector2i(0, 2): true}
	alcance = Movimiento.alcanzables(Vector2i(0, 0), 5, costos, enemigo, nada)
	_igual(alcance.has(Vector2i(0, 2)), false, "no entra donde hay un enemigo")
	var zona := Movimiento.alrededor([Vector2i(0, 3)] as Array[Vector2i])
	alcance = Movimiento.alcanzables(Vector2i(0, 0), 5, costos, nada, zona)
	_igual(alcance.has(Vector2i(0, 2)), true, "puede llegar junto al enemigo")
	_igual(alcance.has(Vector2i(0, 4)), false, "pero ahí se detiene y no pasa de largo")
	var agua := Movimiento.para_barcos(costos)
	_igual([agua[Vector2i(2, 1)], agua[Vector2i(0, 0)]], [1, 0], "un barco navega por el agua y no pisa tierra")
	var propias: Array[Vector2i] = [Vector2i(2, 2)]
	var libres := Movimiento.casillas_libres_cerca(propias, 2, costos, {Vector2i(2, 3): true}, {})
	_igual(libres.size(), 2, "encuentra lugar para 2 refuerzos")
	_igual(libres.all(func(c: Vector2i) -> bool: return Hex.distancia(c, Vector2i(2, 2)) == 1), true,
		"los refuerzos aparecen al lado de tus unidades")
	_igual(Vector2i(2, 3) in libres or Vector2i(2, 1) in libres, false, "no en casillas ocupadas ni en el lago")
	var zona_enemiga := Movimiento.alrededor([Vector2i(4, 2)] as Array[Vector2i])
	var lejos := Movimiento.casillas_libres_cerca(propias, 6, costos, {}, zona_enemiga)
	_igual(lejos.any(func(c: Vector2i) -> bool: return zona_enemiga.has(c)), false, "nunca junto a un enemigo")


func _probar_combate() -> void:
	var sano := Combate.dano(4, 10, 10, 4, 0, 0)
	_igual(sano, 4, "infantería contra infantería en llano quita 4")
	_igual(Combate.dano(4, 10, 10, 4, 2, 0) < sano, true, "el bosque protege")
	_igual(Combate.dano(4, 5, 10, 4, 0, 0) < sano, true, "una unidad herida pega más suave")
	_igual(Combate.dano(1, 1, 10, 9, 3, -1), 1, "un ataque siempre quita al menos 1")
	_igual(Combate.contraataque(4, 10, 10, 4, 0, 0), 2, "el contraataque pega la mitad")
	_igual(Combate.a_su_alcance(Vector2i(0, 0), Vector2i(2, 0), 2), true, "la artillería alcanza a 2 casillas")
	_igual(Combate.a_su_alcance(Vector2i(0, 0), Vector2i(2, 0), 1), false, "la infantería solo alcanza a 1")


func _probar_apoyo_aereo() -> void:
	var apoyo := {"usos": 2, "desde_turno": 3, "hasta_turno": 5}
	_igual(ApoyoAereo.de_batalla({}), {}, "una batalla sin aviones no tiene apoyo")
	_igual(ApoyoAereo.se_puede_usar(apoyo, 2, 0, false), false, "antes de su turno no hay aviones")
	_igual(ApoyoAereo.se_puede_usar(apoyo, 3, 0, false), true, "en su turno se pueden llamar")
	_igual(ApoyoAereo.se_puede_usar(apoyo, 3, 0, true), false, "una sola vez por turno")
	_igual(ApoyoAereo.se_puede_usar(apoyo, 4, 2, false), false, "sin usos no hay más aviones")
	_igual(ApoyoAereo.se_puede_usar(apoyo, 6, 0, false), false, "después de «hasta_turno» ya no vuelven")
	_igual(ApoyoAereo.se_puede_usar({"usos": 1, "desde_turno": 2}, 9, 0, false), true, "sin «hasta_turno» sirven hasta el final")
	_igual(ApoyoAereo.casillas(Vector2i(3, 3), 10, 10).size(), 7, "atacan la casilla y las seis de alrededor")
	_igual(ApoyoAereo.casillas(Vector2i(0, 0), 10, 10).size() < 7, true, "en el borde, solo las que están en el mapa")
	_igual(ApoyoAereo.dano(true, 0) > ApoyoAereo.dano(false, 0), true, "el centro recibe más daño")
	_igual(ApoyoAereo.dano(true, 3) < ApoyoAereo.dano(true, 0), true, "una ciudad protege de las bombas")
	_igual(ApoyoAereo.dano(false, 9), 1, "las bombas siempre quitan al menos 1")


func _probar_enemigo() -> void:
	var candidatos := [
		{"casilla": Vector2i(1, 0), "vida": 8},
		{"casilla": Vector2i(0, 1), "vida": 3},
		{"casilla": Vector2i(5, 5), "vida": 1},
	]
	_igual(Enemigo.elegir_objetivo(Vector2i(0, 0), 1, candidatos), 1, "ataca al más débil que esté a su alcance")
	_igual(Enemigo.elegir_objetivo(Vector2i(9, 0), 1, candidatos), -1, "si nadie está a su alcance, no ataca")
	var lejos: Array = [Vector2i(0, 13)]
	_igual(Enemigo.mejor_destino(Vector2i(0, 0), [Vector2i(0, 1)], lejos, 1, {}), Vector2i(0, 0),
		"si todos están lejos, se queda quieto")
	var cerca: Array = [Vector2i(0, 4)]
	var opciones: Array = [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3)]
	_igual(Enemigo.mejor_destino(Vector2i(0, 0), opciones, cerca, 1, {}), Vector2i(0, 3),
		"se acerca hasta quedar a distancia de ataque")
	var con_bosque: Array = [Vector2i(0, 2), Vector2i(1, 2)]
	_igual(Enemigo.mejor_destino(Vector2i(0, 0), con_bosque, [Vector2i(0, 5)], 3, {Vector2i(1, 2): 2}),
		Vector2i(1, 2), "a igual distancia, prefiere el bosque")
	# Al resistir, el enemigo va a tomar la casilla que defiendes, aunque esté lejos.
	var meta := Vector2i(0, 9)
	_igual(Enemigo.destino_para_tomar(Vector2i(0, 0), [Vector2i(0, 1), Vector2i(0, 2)], meta, [Vector2i(5, 5)], 1, {}),
		Vector2i(0, 2), "al resistir, el enemigo se acerca a la casilla que defiendes aunque esté lejos")
	_igual(Enemigo.destino_para_tomar(Vector2i(0, 7), [Vector2i(0, 8), meta], meta, [Vector2i(1, 8)], 1, {}),
		meta, "si puede entrar a la casilla que defiendes, entra")


## Cada sonido que pide el código tiene su archivo.
func _probar_sonido() -> void:
	var efectos := ["clic", "canon", "explosion", "obus", "silbido", "explosion_grande", "fusil", "galope",
		"sable", "impacto", "destruida", "pasos", "orugas", "aviones"]
	for nombre: String in efectos:
		_igual(ResourceLoader.exists("res://assets/sonido/efectos/%s.wav" % nombre), true, "existe el efecto %s" % nombre)
	for nombre: String in ["inicio", "batalla", "laboratorio", "victoria", "derrota", "batalla_de", "batalla_fi", "batalla_pl"]:
		_igual(ResourceLoader.exists("res://assets/sonido/musica/%s.ogg" % nombre), true, "existe la música %s" % nombre)


func _probar_diario() -> void:
	var diario := Diario.new()
	diario.anotar("9 de septiembre", "Empieza la batalla.")
	diario.anotar("9 de septiembre", "")
	diario.anotar("10 de septiembre", "Cae una unidad.")
	diario.anotar("10 de septiembre", "Cae otra.")
	_igual(diario.entradas.size(), 3, "el diario no anota textos vacíos")
	_igual(diario.sin_leer, 3, "cuenta lo que no se ha leído")
	diario.marcar_leido()
	_igual(diario.sin_leer, 0, "al abrirlo queda todo leído")
	_igual(diario.agrupadas(), [["9 de septiembre", ["Empieza la batalla."]], ["10 de septiembre", ["Cae una unidad.", "Cae otra."]]],
		"agrupa las anotaciones por día")
	diario.anotar("10 de septiembre", "Perdiste una unidad: Tanques", Diario.PERDIDA)
	var grupos := diario.grupos()
	_igual(grupos.size(), 2, "lo del mismo día sigue en el mismo grupo")
	_igual(grupos[1][1][0]["tipo"], Diario.RELATO, "sin tipo, una anotación es relato")
	_igual(grupos[1][1][2]["tipo"], Diario.PERDIDA, "guarda el tipo de cada anotación")


func _probar_fechas() -> void:
	_igual(Fechas.sumar_dias("1939-09-09", 7), "1939-09-16", "9 de septiembre más 7 días es el 16")
	_igual(Fechas.sumar_dias("1939-09-28", 5), "1939-10-03", "cambia de mes")
	_igual(Fechas.sumar_dias("1939-12-30", 3), "1940-01-02", "cambia de año")
	_igual(Fechas.sumar_dias("1940-02-28", 1), "1940-02-29", "1940 es bisiesto")
	_igual(Fechas.sumar_dias("1941-03-01", -1), "1941-02-28", "también resta días")
	_igual(Fechas.sumar_dias("1939-13-01", 0), "", "una fecha mal escrita da vacío")
	_igual(Fechas.del_turno("1940-05-13", 1, 1, 2), "1940-05-13", "turno 1: mañana del primer día")
	_igual(Fechas.del_turno("1940-05-13", 2, 1, 2), "1940-05-13", "turno 2: tarde del mismo día")
	_igual(Fechas.del_turno("1940-05-13", 3, 1, 2), "1940-05-14", "turno 3: el día siguiente")
	_igual(Fechas.del_turno("1939-12-11", 3, 3, 1), "1939-12-17", "tres días por turno")
	_igual([Fechas.parte_del_dia(1, 2), Fechas.parte_del_dia(2, 2), Fechas.parte_del_dia(3, 2)], [0, 1, 0], "mañana, tarde, mañana")
	_igual(Fechas.parte_del_dia(5, 1), -1, "con un turno por día no hay mañana ni tarde")
	_igual([Fechas.parte_del_dia(3, 4), Fechas.del_turno("1940-04-09", 4, 1, 4), Fechas.del_turno("1940-04-09", 5, 1, 4)],
		[2, "1940-04-09", "1940-04-10"], "con cuatro turnos por día, el quinto es al día siguiente")
	var meses := ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio",
		"agosto", "septiembre", "octubre", "noviembre", "diciembre"]
	_igual(Fechas.en_palabras("1939-09-09", "{dia} de {mes}", meses), "9 de septiembre", "la fecha en palabras")


func _probar_recompensas() -> void:
	var r := Recompensas.calcular(3, 0, {"tanque": 2, "infanteria": 1}, {"tanque": 1, "artilleria": 1})
	_igual(r["mando"], 8, "ganar con 3 turnos de sobra y sin pérdidas da 3 + 3 + 2 puntos de mando")
	_igual(r["botin"], 3, "cada enemigo destruido da 1 de botín")
	_igual(r["experiencia"], {"tanque": 3, "infanteria": 1, "artilleria": 1}, "experiencia por destruir y por sobrevivir")
	_igual(Recompensas.calcular(0, 2, {}, {})["mando"], 3, "ganar justo y con pérdidas da 3")
	var antes := {"mando": 1, "botin": 1, "experiencia": {"tanque": 4}, "mejoras": {"x": 1}}
	var despues := Recompensas.sumar(antes, r)
	_igual(despues["experiencia"]["tanque"], 7, "sumar junta la experiencia")
	_igual(antes["experiencia"]["tanque"], 4, "sumar no cambia el original")
	_igual(despues["mejoras"], {"x": 1}, "sumar no toca las mejoras")
	_igual(Recompensas.nivel_de_experiencia(4), 0, "con 4 de experiencia todavía es nivel 0")
	_igual(Recompensas.nivel_de_experiencia(10), 2, "con 10 es nivel 2")
	_igual(Recompensas.nivel_de_experiencia(99), 3, "el nivel máximo es 3")
	var mejor := {"mando": 8, "botin": 2, "experiencia": {"tanque": 3}}
	var peor := {"mando": 5, "botin": 1, "experiencia": {"tanque": 2}}
	_igual(Recompensas.esta_vacia(Recompensas.lo_que_mejora(mejor, peor)), true, "repetir peor no da nada")
	var mejor_aun := {"mando": 10, "botin": 2, "experiencia": {"tanque": 3, "infanteria": 2}}
	_igual(Recompensas.lo_que_mejora(mejor, mejor_aun), {"mando": 2, "botin": 0, "experiencia": {"infanteria": 2}},
		"repetir mejor da solo la diferencia")
	_igual(Recompensas.el_mejor(mejor, peor)["mando"], 8, "el mejor resultado no baja")
	var juego: Node = JuegoScript.new()
	juego.registrar_victoria("bzura", "de", mejor)
	var otra_vez: Dictionary = juego.registrar_victoria("bzura", "de", mejor)
	_igual(Recompensas.esta_vacia(otra_vez), true, "ganar igual por segunda vez no suma")
	_igual(juego.ejercito("de")["mando"], 8, "el país se queda con lo de la primera vez")
	juego.free()


func _probar_laboratorio() -> void:
	var tiro := {"id": "tiro", "tipo": "infanteria", "campo": "ataque", "suma": 1, "niveles": 2, "costo": 4}
	var ejercito := {"mando": 10, "botin": 5, "mejoras": {}, "refuerzos": {}}
	_igual(Laboratorio.costo_mejora(tiro, 0), 4, "el nivel 1 cuesta el costo base")
	_igual(Laboratorio.costo_mejora(tiro, 1), 8, "el nivel 2 cuesta el doble")
	var mejorado := Laboratorio.mejorar(ejercito, tiro)
	_igual(mejorado["mando"], 6, "mejorar gasta puntos de mando")
	_igual(Laboratorio.nivel(mejorado, tiro), 1, "la mejora sube a nivel 1")
	_igual(ejercito["mando"], 10, "mejorar no cambia el ejército original")
	_igual(Laboratorio.mejorar(mejorado, tiro), {}, "sin puntos suficientes no se puede mejorar")
	var lleno := {"mando": 99, "mejoras": {"tiro": 2}}
	_igual(Laboratorio.puede_mejorar(lleno, tiro), false, "no se pasa del nivel máximo")
	var tanque := {"tipo": "tanque", "costo": 4}
	var con_refuerzo := Laboratorio.pedir(ejercito, tanque, 3)
	_igual(con_refuerzo["botin"], 1, "pedir un refuerzo gasta botín")
	_igual(con_refuerzo["refuerzos"], {"tanque": 1}, "el refuerzo queda pedido")
	_igual(Laboratorio.pedir(con_refuerzo, tanque, 3), {}, "sin botín no hay refuerzo")
	_igual(Laboratorio.puede_pedir({"botin": 99, "refuerzos": {"tanque": 3}}, tanque, 3), false,
		"hay un máximo de refuerzos por batalla")
	var infanteria := {"id": "infanteria", "ataque": 4, "defensa": 4, "vida": 10}
	var mejor := Laboratorio.tipo_mejorado(infanteria, mejorado, [tiro], 2)
	_igual([mejor["ataque"], mejor["defensa"], mejor["vida"]], [5, 4, 12], "mejoras y experiencia se suman al tipo")
	var todas := [{"id": "a", "pais": "de"}, {"id": "b", "pais": "pl"}, {"id": "c"}]
	_igual(Laboratorio.mejoras_de(todas, "de").map(func(m: Dictionary) -> String: return m["id"]), ["a", "c"],
		"cada país ve sus mejoras y las generales")
	_igual(Laboratorio.disponible({"desde": "1940-05-10"}, "1939-09-09"), false, "una mejora de 1940 no existe en 1939")
	_igual(Laboratorio.disponible({"desde": "1939-09-01"}, "1939-09-09"), true, "una mejora de antes sí")
	var batallas := [
		{"id": "bzura", "jugador": "de", "fecha_inicio": "1939-09-09"},
		{"id": "francia", "jugador": "de", "fecha_inicio": "1940-05-10"},
	]
	_igual(Laboratorio.fecha_del_pais("de", batallas, {}), "1939-09-09", "sin victorias, la fecha es la de su primera batalla")
	_igual(Laboratorio.fecha_del_pais("de", batallas, {"bzura": {}}), "1940-05-10", "al ganar una, la fecha pasa a la próxima batalla")
	_igual(Laboratorio.fecha_del_pais("de", batallas, {"bzura": {}, "francia": {}}), "1940-05-10", "si ganó todas, la de la última")
	_igual(Laboratorio.fecha_del_pais("pl", batallas, {}), "", "un país sin batallas no tiene fecha")
	# Árbol: una mejora que requiere otra, y mejoras con varios efectos (también restando).
	var panzer_iii := {"id": "p3", "tipo": "tanque", "campo": "defensa", "suma": 1, "niveles": 1, "costo": 3}
	var canon_50 := {"id": "p3_50", "tipo": "tanque", "requiere": "p3", "niveles": 1, "costo": 3, "desde": "1940-08-01",
		"efectos": [{"campo": "ataque", "suma": 2}, {"campo": "movimiento", "suma": -1}]}
	var rico := {"mando": 99, "mejoras": {}}
	_igual(Laboratorio.requisitos_que_faltan(rico, canon_50), ["p3"], "sin el Panzer III falta el requisito")
	_igual(Laboratorio.puede_mejorar(rico, canon_50), false, "no se compra sin su requisito")
	var con_p3 := Laboratorio.mejorar(rico, panzer_iii)
	_igual(Laboratorio.puede_mejorar(con_p3, canon_50, "1940-06-01"), false, "ni antes de que exista")
	_igual(Laboratorio.puede_mejorar(con_p3, canon_50, "1940-09-01"), true, "con el requisito y la fecha, sí")
	var con_50 := Laboratorio.mejorar(con_p3, canon_50, "1940-09-01")
	var tanque_base := {"id": "tanque", "ataque": 7, "defensa": 5, "vida": 10, "movimiento": 5}
	var tanque_mejor := Laboratorio.tipo_mejorado(tanque_base, con_50, [panzer_iii, canon_50], 0)
	_igual([tanque_mejor["ataque"], tanque_mejor["defensa"], tanque_mejor["movimiento"]], [9, 6, 4],
		"los efectos suman y restan")
	var lento := Laboratorio.tipo_mejorado({"id": "tanque", "movimiento": 1, "vida": 1}, con_50, [canon_50], 0)
	_igual(lento["movimiento"], 1, "restar nunca deja un valor en cero")
	var avance := Laboratorio.progreso(con_p3, [panzer_iii, canon_50, tiro], "1940-06-01")
	_igual([avance["comprados"], avance["posibles"], avance["existen"], avance["por_llegar"], avance["proxima"].get("id")],
		[1, 3, 2, 1, "p3_50"], "el progreso cuenta lo comprado y la próxima que llega")


func _igual(obtenido: Variant, esperado: Variant, que: String) -> void:
	if obtenido == esperado:
		print("  ok  ", que)
	else:
		_fallos += 1
		print("  MAL ", que, ": esperaba ", esperado, " y salió ", obtenido)


func _probar_fronteras() -> void:
	print("Fronteras")
	var batallas := [{"id": "corredor", "fecha_inicio": "1939-09-01"}, {"id": "suomussalmi", "fecha_inicio": "1939-12-08"}]
	_igual(Fronteras.fecha_de_la_guerra(batallas, {}), "1939-09-01", "al empezar, el mapa está en la primera batalla")
	_igual(Fronteras.fecha_de_la_guerra(batallas, {"corredor": {}}), "1939-12-08", "al ganar, avanza a la siguiente")
	_igual(Fronteras.fecha_de_la_guerra(batallas, {"corredor": {}, "suomussalmi": {}}), Fronteras.FIN, "si ganaste todas y la última no dice cuándo terminó, al final")
	batallas[1]["fecha_fin"] = "1940-01-07"
	_igual(Fronteras.fecha_de_la_guerra(batallas, {"corredor": {}, "suomussalmi": {}}), "1940-01-07",
			"si ganaste todas, el día en que terminó la última (no más allá)")
	_igual(Fronteras.fecha_de_la_guerra(batallas, {"corredor": {}, "suomussalmi": {}}, "1945-09-02"), "1945-09-02",
			"si ganaste todas y la guerra terminó después, el día en que terminó la guerra")
	_igual(Fronteras.fecha_de_la_guerra(batallas, {"corredor": {}}, "1945-09-02"), "1939-12-08",
			"el fin de la guerra no adelanta nada mientras falten batallas")
	var fotos := ["1939-09-01", "1939-10-31", "1940-04-30"]
	_igual(Fronteras.foto_para(fotos, "1939-09-09"), 0, "el Bzura usa la foto de septiembre")
	_igual(Fronteras.foto_para(fotos, "1939-12-08"), 1, "Suomussalmi usa la de octubre")
	_igual(Fronteras.foto_para(fotos, Fronteras.FIN), 2, "al final, la última foto")
	_igual(Fronteras.foto_para(fotos, "1939-01-01"), 0, "antes de todas, la primera")
	print("Hechos")
	var hechos := [
		{"id": "c", "fecha": "1940-04-09"},
		{"id": "a", "fecha": "1939-09-03"},
		{"id": "b", "fecha": "1939-09-27"},
	]
	var ids := func(lista: Array) -> Array: return lista.map(func(h: Dictionary) -> String: return h["id"])
	_igual(ids.call(Hechos.nuevos(hechos, "", "1939-09-01")), [], "al empezar la campaña no se cuenta nada")
	_igual(ids.call(Hechos.nuevos(hechos, "", "1939-09-09")), ["a"], "antes del Bzura, solo lo que ya pasó")
	_igual(ids.call(Hechos.nuevos(hechos, "1939-09-09", "1940-05-17")), ["b", "c"], "lo nuevo desde la última vez, en orden")
	_igual(ids.call(Hechos.nuevos(hechos, "1940-05-17", "1940-05-17")), [], "lo ya contado no se repite")
	_igual(ids.call(Hechos.nuevos(hechos, "", "1939-09-03")), ["a"], "el día mismo del hecho ya se cuenta")
	print("Libro")
	var orden := ["corredor", "bzura", "suomussalmi"]
	var entradas := [
		{"id": "x", "batalla": "bzura"},
		{"id": "y", "batalla": "corredor"},
		{"id": "z", "batalla": "suomussalmi"},
		{"id": "w", "batalla": "corredor"},
	]
	_igual(ids.call(Libro.desbloqueadas(entradas, orden, {})), [], "sin batallas ganadas, el libro está vacío")
	_igual(ids.call(Libro.desbloqueadas(entradas, orden, {"corredor": {}})), ["y", "w"], "con el corredor, solo lo del corredor")
	_igual(ids.call(Libro.desbloqueadas(entradas, orden, {"bzura": {}, "corredor": {}})), ["y", "w", "x"], "en el orden de la campaña")
	_igual(Libro.faltan(entradas, orden, {"corredor": {}}), 2, "cuenta lo que falta sin mostrarlo")


func _probar_campana() -> void:
	print("Campaña")
	var ids := ["bzura", "suomussalmi", "sedan"]
	_igual(Campana.estados(ids, {}), {"bzura": "actual", "suomussalmi": "bloqueada", "sedan": "bloqueada"},
		"al empezar solo se puede jugar la primera")
	_igual(Campana.estados(ids, {"bzura": {}}), {"bzura": "ganada", "suomussalmi": "actual", "sedan": "bloqueada"},
		"ganar una abre la siguiente")
	_igual(Campana.la_que_toca(ids, {"bzura": {}}), "suomussalmi", "toca la primera sin ganar")
	_igual(Campana.la_que_toca(ids, {"bzura": {}, "suomussalmi": {}, "sedan": {}}), "sedan", "si ganaste todas, la última")
	_igual(Campana.anterior(ids, "suomussalmi"), "bzura", "para abrir una hay que ganar la anterior")
	_igual(Campana.anterior(ids, "bzura"), "", "la primera no necesita nada")


func _probar_ejercitos() -> void:
	print("Ejércitos en el mapa")
	var fronteras := {"estados": [
		{"fecha": "1939-09-01", "regiones": [{"id": "fr", "nombre": "Francia", "color": "#93ad84"}, {"id": "de", "nombre": "Alemania", "color": "#8c99a6"}]},
		{"fecha": "1940-07-01", "regiones": [{"id": "fr", "nombre": "Francia ocupada", "color": "#b6b9b5", "ocupado": true}]},
	]}
	var paises := Ejercitos.paises(fronteras)
	_igual(paises.get("fr", {}).get("nombre", ""), "Francia", "el país se llama como cuando no estaba ocupado")
	_igual(paises.get("de", {}).get("color", Color.BLACK), Color("#8c99a6"), "el país tiene el color de su frontera")
	_igual(Ejercitos.color_de_ficha(Color("#8c99a6")).get_luminance() < Color("#8c99a6").get_luminance(), true, "la fichita es más oscura que el país")
	var datos := {"fotos": {"1939-09-01": [{"id": "a"}]}}
	_igual(Ejercitos.de_la_fecha(datos, "1939-09-01").size(), 1, "da los ejércitos de la foto")
	_igual(Ejercitos.de_la_fecha(datos, "1940-07-01"), [], "una foto sin ejércitos da vacío")
	_igual(Ejercitos.de_la_fecha({}, "1939-09-01"), [], "sin data/ejercitos.json no hay ejércitos")

	var tipos := ["tanque", "infanteria", "caballeria", "artilleria"]
	var limites := [-12.0, 34.0, 42.0, 71.0]
	var bueno := {"id": "x", "pais": "de", "tipo": "tanque", "nombre": "N", "lugar": [50.0, 10.0], "texto": "T", "fuentes": [], "verificado": false}
	_igual(Ejercitos.problemas({"fotos": {"1939-09-01": [bueno]}}, ["1939-09-01"], paises, tipos, limites).size(), 0, "un ejército bien escrito no tiene problemas")
	var malo := bueno.duplicate()
	malo["id"] = "y"
	malo["pais"] = "zz"
	malo["tipo"] = "dragon"
	malo["lugar"] = [10.0, 10.0]
	malo.erase("verificado")
	_igual(Ejercitos.problemas({"fotos": {"1939-09-01": [bueno, bueno, malo]}}, ["1939-09-01"], paises, tipos, limites).size(), 5,
		"encuentra id repetido, país, tipo, lugar fuera del mapa y falta de «verificado»")
	_igual(Ejercitos.problemas({"fotos": {"1950-01-01": []}}, ["1939-09-01"], paises, tipos, limites).size(), 1, "una fecha sin foto es un problema")

	# El ejemplo de tests/datos sigue el formato con las fotos y países reales de data/.
	var ejemplo: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/datos/ejercitos_ejemplo.json"))
	var reales: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/fronteras.json"))
	var fechas: Array = (reales.get("estados", []) as Array).map(func(f: Dictionary) -> String: return f.get("fecha", ""))
	_igual(Ejercitos.problemas(ejemplo, fechas, Ejercitos.paises(reales), tipos, limites), [] as Array[String], "el ejemplo de prueba está bien escrito")


func _probar_separar() -> void:
	print("Separar fichitas")
	var tamano := Vector2(44, 32)
	var limites := Rect2(0, 0, 720, 720)
	var nada: Array[Rect2] = []
	var juntas := Ejercitos.separar(PackedVector2Array([Vector2(300, 300), Vector2(300, 300)]), tamano, nada, limites, 20)
	var a := Rect2(juntas[0] - tamano / 2.0, tamano)
	var b := Rect2(juntas[1] - tamano / 2.0, tamano)
	_igual(a.intersects(b), false, "dos fichitas en el mismo punto terminan sin pisarse")
	_igual(Ejercitos.separar(PackedVector2Array([Vector2(300, 300), Vector2(300, 300)]), tamano, nada, limites, 20), juntas,
		"separar da siempre lo mismo")
	var afuera := Ejercitos.separar(PackedVector2Array([Vector2(-50, 900)]), tamano, nada, limites, 5)
	_igual(limites.encloses(Rect2(afuera[0] - tamano / 2.0, tamano)), true, "una fichita fuera del mapa queda adentro")
	var sueltas := PackedVector2Array([Vector2(100, 100), Vector2(300, 300), Vector2(500, 120)])
	_igual(Ejercitos.separar(sueltas, tamano, nada, limites, 20), sueltas, "si nadie se pisa, nada se mueve")
	var marcador: Array[Rect2] = [Rect2(280, 280, 40, 40)]
	var corrida := Ejercitos.separar(PackedVector2Array([Vector2(300, 300)]), tamano, marcador, limites, 20)
	_igual(Rect2(corrida[0] - tamano / 2.0, tamano).intersects(marcador[0]), false, "una fichita se corre de encima de un marcador")
	# Ocho fichitas en el mismo lugar (como Polonia en 1939): ninguna pisa a otra.
	var ocho := PackedVector2Array()
	for i in 8:
		ocho.append(Vector2(400 + i % 2, 300 + i % 3))
	var abiertas := Ejercitos.separar(ocho, tamano, marcador, limites, 60)
	var pisadas := 0
	for i in abiertas.size():
		for j in range(i + 1, abiertas.size()):
			if Rect2(abiertas[i] - tamano / 2.0, tamano).intersects(Rect2(abiertas[j] - tamano / 2.0, tamano)):
				pisadas += 1
	_igual(pisadas, 0, "ocho fichitas amontonadas terminan separadas")
