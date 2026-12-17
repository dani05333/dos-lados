extends SceneTree
## Revisa que los JSON de res://data/ sigan el formato de docs/datos.md. Correr con:
## godot --headless --path game --script res://tests/validar_datos.gd

const Fechas = preload("res://scripts/reglas/fechas.gd")
const Ejercitos = preload("res://scripts/reglas/ejercitos.gd")
const Hechos = preload("res://scripts/reglas/hechos.gd")
const Libro = preload("res://scripts/reglas/libro.gd")
const Laboratorio = preload("res://scripts/reglas/laboratorio.gd")
const MapaHex = preload("res://scripts/batalla/mapa_hex.gd")
const TIPOS: Array[String] = ["escena", "repartir", "tanque", "enigma", "batalla", "fin"]

var errores: Array[String] = []


func _init() -> void:
	var paises: Variant = _leer("res://data/paises.json")
	if paises is Dictionary:
		for pais: Dictionary in paises.get("paises", []):
			for campo in ["id", "nombre", "lema", "colores"]:
				if not pais.has(campo):
					errores.append("paises.json: falta «%s» en %s" % [campo, pais])
			var ruta := "res://data/%s/prologo.json" % pais.get("id", "")
			if FileAccess.file_exists(ruta):
				_validar_prologo(ruta)

	_validar_batallas()
	_validar_unidades()
	_validar_textos_batalla()
	_validar_bienvenida()
	_validar_introduccion()
	_validar_fronteras()
	_validar_ejercitos()
	_validar_hechos()
	_validar_libro()
	_validar_tutorial()
	_validar_lugares_y_notas()
	_validar_campana()
	_validar_mapa_fondo()
	_validar_frentes()
	_validar_mejoras()

	if errores.is_empty():
		print("Datos: todo bien")
	else:
		for e in errores:
			print("  ", e)
		print("Datos: %d problemas" % errores.size())
	quit(0 if errores.is_empty() else 1)


func _leer(ruta: String) -> Variant:
	var texto := FileAccess.get_file_as_string(ruta)
	if texto.is_empty():
		errores.append("No se pudo leer %s" % ruta)
		return null
	var datos: Variant = JSON.parse_string(texto)
	if datos == null:
		errores.append("JSON inválido en %s" % ruta)
	return datos


func _validar_prologo(ruta: String) -> void:
	var datos: Variant = _leer(ruta)
	if not datos is Dictionary:
		return
	var vistos: Dictionary = {}
	for paso: Dictionary in datos.get("pasos", []):
		var id: String = paso.get("id", "")
		if id.is_empty():
			errores.append("%s: un paso no tiene id" % ruta)
		elif vistos.has(id):
			errores.append("%s: id repetido «%s»" % [ruta, id])
		vistos[id] = true
		if not paso.get("tipo", "") in TIPOS:
			errores.append("%s: tipo desconocido en «%s»" % [ruta, id])
		if paso.get("tipo", "") == "escena":
			for campo in ["lugar", "titulo", "parrafos"]:
				if not paso.has(campo):
					errores.append("%s: falta «%s» en «%s»" % [ruta, campo, id])
		if paso.get("tipo", "") == "repartir":
			if not paso.get("puntos") is float:
				errores.append("%s: falta «puntos» en «%s»" % [ruta, id])
			var opciones: Array = paso.get("opciones", [])
			if opciones.is_empty():
				errores.append("%s: «%s» no tiene opciones" % [ruta, id])
			for opcion: Dictionary in opciones:
				for campo in ["texto", "costo", "maximo"]:
					if not opcion.has(campo):
						errores.append("%s: falta «%s» en una opción de «%s»" % [ruta, campo, id])
		if paso.get("tipo", "") == "batalla":
			var rondas: Array = paso.get("rondas", [])
			if rondas.is_empty():
				errores.append("%s: «%s» no tiene rondas" % [ruta, id])
			for ronda: Dictionary in rondas:
				if not ronda.has("texto") or ronda.get("opciones", []).size() < 2:
					errores.append("%s: una ronda de «%s» necesita texto y al menos 2 opciones" % [ruta, id])
		if not paso.has("verificado"):
			errores.append("%s: falta «verificado» en «%s»" % [ruta, id])


## Cada mapa de batalla: tantas filas como «alto», cada una con «ancho» letras de terrenos.json.
func _validar_batallas() -> void:
	var letras: Dictionary = {}
	var terrenos: Variant = _leer("res://data/terrenos.json")
	if terrenos is Dictionary:
		for t: Dictionary in terrenos.get("terrenos", []):
			for campo in ["id", "letra", "nombre", "color", "movimiento", "defensa"]:
				if not t.has(campo):
					errores.append("terrenos.json: falta «%s» en %s" % [campo, t.get("id", "?")])
			letras[t.get("letra", "")] = true
	for archivo in DirAccess.get_files_at("res://data/batallas"):
		if not archivo.ends_with(".json"):
			continue
		var ruta := "res://data/batallas/" + archivo
		var batalla: Variant = _leer(ruta)
		if not batalla is Dictionary:
			continue
		var ancho := int(batalla.get("ancho", 0))
		var filas: Array = batalla.get("filas", [])
		if filas.size() != int(batalla.get("alto", 0)):
			errores.append("%s: hay %d filas y «alto» dice %d" % [ruta, filas.size(), int(batalla.get("alto", 0))])
		for i in filas.size():
			var fila: String = filas[i]
			if fila.length() != ancho:
				errores.append("%s: la fila %d tiene %d casillas y no %d" % [ruta, i, fila.length(), ancho])
			for letra in fila:
				if not letras.has(letra):
					errores.append("%s: letra de terreno desconocida «%s» en la fila %d" % [ruta, letra, i])


## Unidades: tipos completos, y en cada batalla, unidades de tipos y bandos que existan, dentro del mapa.
func _validar_unidades() -> void:
	var tipos: Dictionary = {}
	var datos: Variant = _leer("res://data/unidades.json")
	if datos is Dictionary:
		for u: Dictionary in datos.get("unidades", []):
			for campo in ["id", "nombre", "ataque", "defensa", "vida", "movimiento", "alcance"]:
				if not u.has(campo):
					errores.append("unidades.json: falta «%s» en %s" % [campo, u.get("id", "?")])
			tipos[u.get("id", "")] = u
	var agua: Dictionary = {}
	var terrenos: Variant = _leer("res://data/terrenos.json")
	if terrenos is Dictionary:
		for t: Dictionary in terrenos.get("terrenos", []):
			if int(t.get("movimiento", 0)) <= 0:
				agua[t.get("letra", "")] = true
	for archivo in DirAccess.get_files_at("res://data/batallas"):
		if not archivo.ends_with(".json"):
			continue
		var ruta := "res://data/batallas/" + archivo
		var batalla: Variant = _leer(ruta)
		if not batalla is Dictionary:
			continue
		var bandos: Dictionary = {}
		for b: Dictionary in batalla.get("bandos", []):
			bandos[b.get("id", "")] = true
		if not bandos.has(batalla.get("jugador", "")):
			errores.append("%s: «jugador» no es ninguno de los bandos" % ruta)
		var vistas: Dictionary = {}
		for u: Dictionary in batalla.get("unidades", []):
			if not tipos.has(u.get("tipo", "")):
				errores.append("%s: tipo de unidad desconocido «%s»" % [ruta, u.get("tipo", "")])
			if not bandos.has(u.get("bando", "")):
				errores.append("%s: bando desconocido «%s»" % [ruta, u.get("bando", "")])
			var c: Array = u.get("casilla", [])
			if c.size() != 2 or c[0] < 0 or c[1] < 0 or c[0] >= batalla.get("ancho", 0) or c[1] >= batalla.get("alto", 0):
				errores.append("%s: una unidad está fuera del mapa: %s" % [ruta, c])
			elif vistas.has(str(c) + str(u.get("llega", 1))):
				errores.append("%s: dos unidades en la misma casilla %s" % [ruta, c])
			vistas[str(c) + str(u.get("llega", 1))] = true
			# Un barco tiene que estar en el agua (no puede pisar tierra ni llegar de refuerzo).
			if tipos.get(u.get("tipo", ""), {}).get("navega", false) and c.size() == 2:
				var filas: Array = batalla.get("filas", [])
				var fila: String = filas[c[1]] if c[1] < filas.size() else ""
				if c[0] >= fila.length() or not agua.has(fila[c[0]]):
					errores.append("%s: un barco está en tierra: %s" % [ruta, c])
				if int(u.get("llega", 1)) > 1:
					errores.append("%s: los barcos no pueden llegar de refuerzo: %s" % [ruta, c])
			# «figura» pide una variante del dibujo (por ejemplo «destructor»): tiene que existir.
			if u.has("figura") and not FileAccess.file_exists("res://assets/batalla/figura_%s_%s.png" % [u.get("bando", ""), u["figura"]]):
				errores.append("%s: no hay dibujo «%s» para el bando «%s»" % [ruta, u["figura"], u.get("bando", "")])
			var llega := int(u.get("llega", 1))
			if llega < 1 or (batalla.has("objetivo") and llega > int(batalla["objetivo"].get("turnos", 0))):
				errores.append("%s: una unidad llega en un turno que no existe: %s" % [ruta, llega])
		if int(batalla.get("turnos_por_dia", 1)) < 1:
			errores.append("%s: «turnos_por_dia» tiene que ser 1 o más" % ruta)
		if batalla.has("partes_del_dia") and (batalla["partes_del_dia"] as Array).size() != int(batalla.get("turnos_por_dia", 1)):
			errores.append("%s: «partes_del_dia» tiene que tener un nombre por cada turno del día" % ruta)
		var objetivo: Dictionary = batalla.get("objetivo", {})
		if not objetivo.is_empty():
			var o: Array = objetivo.get("casilla", [])
			if o.size() != 2 or o[0] < 0 or o[1] < 0 or o[0] >= batalla.get("ancho", 0) or o[1] >= batalla.get("alto", 0):
				errores.append("%s: el objetivo está fuera del mapa" % ruta)
			if int(objetivo.get("turnos", 0)) <= 0:
				errores.append("%s: el objetivo necesita «turnos» mayor que 0" % ruta)


## Los textos generales de las batallas que el código usa.
func _validar_textos_batalla() -> void:
	var datos: Variant = _leer("res://data/textos_batalla.json")
	if not datos is Dictionary:
		return
	for clave in ["turno", "turno_enemigo", "quedan_turnos", "ultimo_turno", "enemiga_destruida", "propia_destruida", "refuerzo", "refuerzo_enemigo"]:
		if not datos.get("avisos", {}).has(clave):
			errores.append("textos_batalla.json: falta el aviso «%s»" % clave)
	for clave in ["titulo", "vacio", "turno"]:
		if not datos.get("diario", {}).has(clave):
			errores.append("textos_batalla.json: falta «diario.%s»" % clave)
	for clave in ["titulo", "valores", "movimiento", "alcance_1", "alcance_n"]:
		if not datos.get("ficha", {}).has(clave):
			errores.append("textos_batalla.json: falta «ficha.%s»" % clave)
	for clave in ["victoria", "derrota", "reintentar", "jugar_de_nuevo", "seguir", "volver", "despues"]:
		if not datos.get("final", {}).has(clave):
			errores.append("textos_batalla.json: falta «final.%s»" % clave)


## El tutorial: cada paso con texto y un «espera» y un «senala» que el código conoce.
func _validar_tutorial() -> void:
	var datos: Variant = _leer("res://data/tutorial.json")
	if not datos is Dictionary:
		errores.append("tutorial.json: falta o está dañado")
		return
	for clave in ["saltar", "entendido"]:
		if str(datos.get(clave, "")) == "":
			errores.append("tutorial.json: falta «%s»" % clave)
	var esperas := ["boton", "elegir", "mover", "atacar", "terminar_turno", "turno_nuevo"]
	var senales := ["nada", "tuyas", "tanque", "blanco", "objetivo", "terminar_turno", "diario"]
	var pasos: Array = datos.get("pasos", [])
	for i in pasos.size():
		var paso: Dictionary = pasos[i]
		if str(paso.get("texto", "")) == "":
			errores.append("tutorial.json: el paso %d no tiene texto" % (i + 1))
		if not paso.get("espera", "") in esperas:
			errores.append("tutorial.json: el paso %d tiene «espera» desconocido: %s" % [i + 1, paso.get("espera", "")])
		if not paso.get("senala", "nada") in senales:
			errores.append("tutorial.json: el paso %d tiene «senala» desconocido: %s" % [i + 1, paso.get("senala", "")])
		if not str(paso.get("solo_si", "")) in ["", "hay_blanco", "no_hay_blanco"]:
			errores.append("tutorial.json: el paso %d tiene «solo_si» desconocido" % (i + 1))


## La bienvenida: textos generales y páginas con título y al menos un párrafo.
func _validar_bienvenida() -> void:
	var datos: Variant = _leer("res://data/textos_bienvenida.json")
	if not datos is Dictionary:
		errores.append("textos_bienvenida.json: falta o está dañado")
		return
	for clave in ["nombre_de_reserva", "pregunta_nombre", "pista_nombre", "siguiente", "atras", "empezar", "saludo_inicio"]:
		if str(datos.get(clave, "")) == "":
			errores.append("textos_bienvenida.json: falta «%s»" % clave)
	var paginas: Array = datos.get("paginas", [])
	if paginas.size() < 2:
		errores.append("textos_bienvenida.json: necesita al menos 2 páginas")
	for i in paginas.size():
		var pagina: Dictionary = paginas[i]
		if str(pagina.get("titulo", "")) == "" or (pagina.get("parrafos", []) as Array).is_empty():
			errores.append("textos_bienvenida.json: la página %d necesita «titulo» y «parrafos»" % (i + 1))


## La introducción: textos de los botones y tarjetas con fecha, titular, texto,
## «lugar» [latitud, longitud] dentro del mapa de Europa, «fuentes» y «verificado».
func _validar_introduccion() -> void:
	var datos: Variant = _leer("res://data/introduccion.json")
	if not datos is Dictionary:
		errores.append("introduccion.json: falta o está dañado")
		return
	for clave in ["saltar", "siguiente", "atras", "empezar"]:
		if str(datos.get(clave, "")) == "":
			errores.append("introduccion.json: falta «%s»" % clave)
	var tarjetas: Array = datos.get("tarjetas", [])
	if tarjetas.is_empty():
		errores.append("introduccion.json: no tiene tarjetas")
	for i in tarjetas.size():
		var tarjeta: Dictionary = tarjetas[i]
		var nombre := "la tarjeta %d (%s)" % [i + 1, tarjeta.get("id", "sin id")]
		for campo in ["id", "fecha", "titulo", "texto"]:
			if str(tarjeta.get(campo, "")) == "":
				errores.append("introduccion.json: a %s le falta «%s»" % [nombre, campo])
		if not tarjeta.get("fuentes") is Array or not tarjeta.has("verificado"):
			errores.append("introduccion.json: a %s le falta «fuentes» o «verificado»" % nombre)
		var lugar: Variant = tarjeta.get("lugar")
		var limites := _limites_del_frente(str(tarjeta.get("frente", "europa")))
		if limites.is_empty():
			errores.append("introduccion.json: el frente de %s no existe en frentes.json" % nombre)
		elif not lugar is Array or (lugar as Array).size() != 2 or not lugar[0] is float or not lugar[1] is float:
			errores.append("introduccion.json: «lugar» de %s debe ser [latitud, longitud]" % nombre)
		elif lugar[1] < limites[0] or lugar[0] < limites[1] or lugar[1] > limites[2] or lugar[0] > limites[3]:
			errores.append("introduccion.json: «lugar» de %s está fuera del mapa" % nombre)


## Lugares con nombre dentro del mapa; notas con turno válido y texto.
## Una batalla con historia real necesita «verificado» y «fuentes».
func _validar_lugares_y_notas() -> void:
	for archivo in DirAccess.get_files_at("res://data/batallas"):
		if not archivo.ends_with(".json"):
			continue
		var ruta := "res://data/batallas/" + archivo
		var batalla: Variant = _leer(ruta)
		if not batalla is Dictionary:
			continue
		for lugar: Dictionary in batalla.get("lugares", []):
			var c: Array = lugar.get("casilla", [])
			if lugar.get("nombre", "") == "" or c.size() != 2 or c[0] < 0 or c[1] < 0 \
					or c[0] >= batalla.get("ancho", 0) or c[1] >= batalla.get("alto", 0):
				errores.append("%s: lugar mal puesto: %s" % [ruta, lugar])
		var turnos := int(batalla.get("objetivo", {}).get("turnos", 0))
		for nota: Dictionary in batalla.get("notas", []):
			var t := int(nota.get("turno", 0))
			if t < 2 or (turnos > 0 and t > turnos) or nota.get("texto", "") == "":
				errores.append("%s: nota con turno fuera de rango o sin texto: %s" % [ruta, nota])
		if batalla.get("historica", false):
			if not batalla.has("verificado"):
				errores.append("%s: falta «verificado»" % ruta)
			if batalla.get("fuentes", []).is_empty():
				errores.append("%s: una batalla histórica necesita «fuentes»" % ruta)
		var fecha: String = batalla.get("fecha_inicio", "")
		if not fecha.is_empty() and Fechas.sumar_dias(fecha, 0) != fecha:
			errores.append("%s: «fecha_inicio» debe ser una fecha AAAA-MM-DD válida" % ruta)
		var fecha_fin: String = batalla.get("fecha_fin", "")
		if not fecha_fin.is_empty() and (Fechas.sumar_dias(fecha_fin, 0) != fecha_fin or fecha_fin < fecha):
			errores.append("%s: «fecha_fin» debe ser una fecha AAAA-MM-DD válida, no antes de «fecha_inicio»" % ruta)
		if batalla.get("historica", false) and fecha_fin.is_empty():
			errores.append("%s: una batalla histórica necesita «fecha_fin» (hasta ahí avanza el mapa)" % ruta)
		_validar_apoyo_aereo(ruta, batalla, turnos)
		_validar_vista(ruta, batalla)
		# «Lo que vino después» (opcional): texto no vacío y solo en batallas históricas verificadas.
		var textos_batalla: Dictionary = batalla.get("textos", {})
		if textos_batalla.has("despues"):
			if str(textos_batalla["despues"]).strip_edges().is_empty():
				errores.append("%s: «textos.despues» está vacío" % ruta)
			if not batalla.get("historica", false) or not batalla.get("verificado", false):
				errores.append("%s: «textos.despues» solo va en batallas históricas verificadas" % ruta)


## El apoyo aéreo (si la batalla lo trae): usos, turnos dentro de la batalla, nombre, texto
## del diario y fuentes que estén en la batalla y en docs/historia/fuentes.md.
func _validar_apoyo_aereo(ruta: String, batalla: Dictionary, turnos: int) -> void:
	if not batalla.has("apoyo_aereo"):
		return
	var apoyo: Variant = batalla["apoyo_aereo"]
	if not apoyo is Dictionary:
		errores.append("%s: «apoyo_aereo» debe ser un objeto" % ruta)
		return
	var desde := int(apoyo.get("desde_turno", 1))
	var hasta := int(apoyo.get("hasta_turno", 0))
	if int(apoyo.get("usos", 0)) < 1:
		errores.append("%s: «apoyo_aereo» necesita «usos» de 1 o más" % ruta)
	if desde < 1 or (turnos > 0 and desde > turnos) or (hasta > 0 and (hasta < desde or (turnos > 0 and hasta > turnos))):
		errores.append("%s: «apoyo_aereo» con turnos fuera de la batalla" % ruta)
	for campo in ["nombre", "diario"]:
		if str(apoyo.get(campo, "")).is_empty():
			errores.append("%s: a «apoyo_aereo» le falta «%s»" % [ruta, campo])
	var modelo := str(apoyo.get("avion", ""))
	if not modelo.is_empty() and not ResourceLoader.exists("res://assets/batalla/avion_%s.png" % modelo):
		errores.append("%s: no hay dibujo para el avión «%s» del apoyo aéreo" % [ruta, modelo])
	var de_la_batalla: Array = batalla.get("fuentes", [])
	var todas := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../docs/historia/fuentes.md"))
	if apoyo.get("fuentes", []).is_empty():
		errores.append("%s: «apoyo_aereo» necesita «fuentes»" % ruta)
	for codigo: Variant in apoyo.get("fuentes", []):
		if not de_la_batalla.has(codigo):
			errores.append("%s: la fuente %s del apoyo aéreo no está en las «fuentes» de la batalla" % [ruta, codigo])
		if not todas.contains("- %s " % codigo):
			errores.append("%s: la fuente %s del apoyo aéreo no está en docs/historia/fuentes.md" % [ruta, codigo])


## La «vista» de una batalla (solo cómo se ve): suelo y ciudad conocidos, objetos que existen
## y en casillas de llano, bosque o ciudad dentro del mapa.
func _validar_vista(ruta: String, batalla: Dictionary) -> void:
	if not batalla.has("vista"):
		return
	var vista: Variant = batalla["vista"]
	if not vista is Dictionary:
		errores.append("%s: «vista» debe ser un objeto" % ruta)
		return
	if not str(vista.get("suelo", "")) in ["", "desierto", "arido"]:
		errores.append("%s: «vista.suelo» debe ser «desierto» o «arido»" % ruta)
	if not str(vista.get("ciudad", "")) in ["", "ruinas"]:
		errores.append("%s: «vista.ciudad» solo puede ser «ruinas»" % ruta)
	var filas: Array = batalla.get("filas", [])
	for o: Variant in vista.get("objetos", []):
		var c: Array = o.get("casilla", []) if o is Dictionary else []
		var nombre := str(o.get("objeto", "")) if o is Dictionary else ""
		if not MapaHex.OBJETOS.has(nombre):
			errores.append("%s: «vista» nombra un objeto que no existe: «%s»" % [ruta, nombre])
		if c.size() != 2 or int(c[1]) < 0 or int(c[1]) >= filas.size() or int(c[0]) < 0 or int(c[0]) >= str(filas[int(c[1])]).length():
			errores.append("%s: un objeto de «vista» está fuera del mapa: %s" % [ruta, c])
		elif not str(filas[int(c[1])])[int(c[0])] in [".", "B", "C"]:
			errores.append("%s: un objeto de «vista» está sobre agua, pantano o hielo: %s" % [ruta, c])


## Cada batalla de la campaña existe y su marcador está dentro del mapa de cada frente en que sale.
func _validar_campana() -> void:
	var campana: Variant = _leer("res://data/campana.json")
	if not campana is Dictionary:
		return
	if _limites_del_frente("europa").is_empty():
		errores.append("mapa_europa.json: faltan «limites» o «tierras»")
		return
	for b: Dictionary in campana.get("batallas", []):
		var id: String = b.get("id", "")
		if not FileAccess.file_exists("res://data/batallas/%s.json" % id):
			errores.append("campana.json: no existe la batalla «%s»" % id)
		var lugar: Array = b.get("lugar", [])
		for frente: Variant in b.get("frentes", ["europa"]):
			var limites := _limites_del_frente(str(frente))
			if limites.is_empty():
				errores.append("campana.json: «%s» sale en un frente sin mapa: %s" % [id, frente])
			elif lugar.size() != 2 or lugar[1] < limites[0] or lugar[0] < limites[1] or lugar[1] > limites[2] or lugar[0] > limites[3]:
				errores.append("campana.json: el marcador de «%s» está fuera del mapa de «%s»" % [id, frente])
		var dificultad := int(b.get("dificultad", 0))
		if dificultad < 1 or dificultad > 3:
			errores.append("campana.json: la dificultad de «%s» tiene que ser de 1 a 3" % id)
		var batalla: Variant = _leer("res://data/batallas/%s.json" % id)
		if batalla is Dictionary:
			var casilla: Array = batalla.get("objetivo", {}).get("casilla", [])
			if not batalla.get("lugares", []).any(func(l: Dictionary) -> bool: return l.get("casilla", []) == casilla):
				errores.append("%s.json: la casilla objetivo no tiene nombre en «lugares» (la tarjeta del inicio lo muestra)" % id)


## [oeste, sur, este, norte] del mapa de costas de un frente de frentes.json, o [] si no hay.
func _limites_del_frente(id: String) -> Array:
	var frentes: Variant = _leer("res://data/frentes.json")
	if not frentes is Dictionary:
		return []
	for f: Dictionary in frentes.get("frentes", []):
		if f.get("id", "") == id:
			var mapa: Variant = _leer("res://data/%s" % f.get("costas", ""))
			if mapa is Dictionary and (mapa.get("limites", []) as Array).size() == 4 and not mapa.get("tierras", []).is_empty():
				return mapa["limites"]
	return []


## El mapa pintado del inicio: las imágenes existen y la grilla de puntos está completa.
## Se genera con tools/mapa/alinear_mapa.py.
func _validar_mapa_fondo(archivo: String = "mapa_fondo.json") -> void:
	var datos: Variant = _leer("res://data/" + archivo)
	if not datos is Dictionary:
		return
	for clave in ["imagen", "tierra", "tierra_adentro"]:
		if not ResourceLoader.exists(str(datos.get(clave, ""))):
			errores.append("%s: no existe la imagen de «%s»" % [archivo, clave])
	var grilla: Dictionary = datos.get("grilla", {})
	var esperados := int(grilla.get("columnas", 0)) * int(grilla.get("filas", 0)) * 2
	if esperados == 0 or datos.get("nudos", []).size() != esperados:
		errores.append("%s: la grilla tiene %d números y debería tener %d" % [archivo, datos.get("nudos", []).size(), esperados])


## Frentes: ids sin repetir, con nombre, y Europa (el mapa que ya existe) lista.
func _validar_frentes() -> void:
	var datos: Variant = _leer("res://data/frentes.json")
	if not datos is Dictionary:
		return
	var vistos := {}
	for f: Dictionary in datos.get("frentes", []):
		var id := str(f.get("id", ""))
		if id.is_empty() or str(f.get("nombre", "")).is_empty():
			errores.append("frentes.json: a %s le falta id o nombre" % f)
		if vistos.has(id):
			errores.append("frentes.json: «%s» está repetido" % id)
		vistos[id] = bool(f.get("listo", false))
		# Un frente listo trae sus tres archivos y se pueden leer.
		if bool(f.get("listo", false)):
			for clave: String in ["costas", "fondo", "fronteras"]:
				if not FileAccess.file_exists("res://data/" + str(f.get(clave, ""))):
					errores.append("frentes.json: a «%s» le falta su archivo de «%s»" % [id, clave])
			if id != "europa":
				_validar_mapa_fondo(str(f.get("fondo", "")))
				_validar_fronteras(str(f.get("fronteras", "")))
				var costas: Variant = _leer("res://data/" + str(f.get("costas", "")))
				if not costas is Dictionary or costas.get("tierras", []).is_empty() or costas.get("limites", []).size() != 4:
					errores.append("frentes.json: las costas de «%s» no tienen «tierras» o «limites»" % id)
	if not vistos.get("europa", false):
		errores.append("frentes.json: Europa tiene que estar lista (es el mapa que se abre)")
	# Las batallas de la campaña salen en frentes que existen y están listos.
	var campana: Variant = _leer("res://data/campana.json")
	if campana is Dictionary:
		for b: Dictionary in campana.get("batallas", []):
			for frente: Variant in b.get("frentes", ["europa"]):
				if not vistos.get(str(frente), false):
					errores.append("campana.json: «%s» sale en el frente «%s», que no existe o no está listo" % [b.get("id", ""), frente])


## Mejoras y refuerzos: campos completos y tipos de unidad que existan.
func _validar_mejoras() -> void:
	var datos: Variant = _leer("res://data/mejoras.json")
	var unidades: Variant = _leer("res://data/unidades.json")
	if not datos is Dictionary or not unidades is Dictionary:
		return
	var tipos: Dictionary = {}
	for u: Dictionary in unidades.get("unidades", []):
		tipos[u.get("id", "")] = u
	var vistas: Dictionary = {}
	var paises := {}
	var lista_paises: Variant = _leer("res://data/paises.json")
	if lista_paises is Dictionary:
		for p: Dictionary in lista_paises.get("paises", []):
			paises[p.get("id", "")] = true
	for m: Dictionary in datos.get("mejoras", []):
		for campo in ["id", "tipo", "niveles", "costo", "nombre", "descripcion"]:
			if not m.has(campo):
				errores.append("mejoras.json: falta «%s» en %s" % [campo, m.get("id", "?")])
		if vistas.has(m.get("id", "")):
			errores.append("mejoras.json: id repetido «%s»" % m.get("id", ""))
		var efectos := Laboratorio.efectos(m)
		if efectos.is_empty():
			errores.append("mejoras.json: «%s» no dice qué mejora («campo» y «suma», o «efectos»)" % m.get("id", ""))
		if not tipos.has(m.get("tipo", "")):
			errores.append("mejoras.json: tipo desconocido en «%s»" % m.get("id", ""))
		else:
			for e: Dictionary in efectos:
				if not tipos[m.get("tipo", "")].has(e.get("campo", "")) or int(e.get("suma", 0)) == 0:
					errores.append("mejoras.json: «%s» mejora un campo que no existe o suma 0" % m.get("id", ""))
		# Un requisito tiene que estar antes en la lista (así no hay círculos), ser del mismo país
		# y existir antes o a la vez.
		for r: String in Laboratorio.requisitos(m):
			if not vistas.has(r):
				errores.append("mejoras.json: «%s» requiere «%s», que no está antes en la lista" % [m.get("id", ""), r])
			elif vistas[r].get("pais", "") != m.get("pais", ""):
				errores.append("mejoras.json: «%s» requiere una mejora de otro país" % m.get("id", ""))
			elif str(vistas[r].get("desde", "")) > str(m.get("desde", "")):
				errores.append("mejoras.json: «%s» llega antes que su requisito «%s»" % [m.get("id", ""), r])
		vistas[m.get("id", "")] = m
		if m.has("pais") and not paises.has(m.get("pais", "")):
			errores.append("mejoras.json: país desconocido en «%s»" % m.get("id", ""))
		if m.has("desde") and Fechas.sumar_dias(str(m.get("desde", "")), 0).is_empty():
			errores.append("mejoras.json: fecha «desde» mal escrita en «%s» (va AAAA-MM-DD)" % m.get("id", ""))
		if m.has("pais") and (not m.get("verificado", false) or m.get("fuentes", []).is_empty()):
			errores.append("mejoras.json: «%s» es histórica y le falta «verificado» o «fuentes»" % m.get("id", ""))
	for r: Dictionary in datos.get("refuerzos", []):
		if not tipos.has(r.get("tipo", "")) or int(r.get("costo", 0)) <= 0:
			errores.append("mejoras.json: refuerzo mal escrito: %s" % r)


## Cada foto de fronteras.json tiene fecha (en orden), nombre y regiones con color, rótulo y
## polígonos que se pueden dibujar.
func _validar_fronteras(archivo: String = "fronteras.json") -> void:
	var datos: Variant = _leer("res://data/" + archivo)
	if not datos is Dictionary:
		return
	var fotos: Array = datos.get("estados", [])
	if fotos.is_empty():
		errores.append("%s: no hay «estados»" % archivo)
		return
	var anterior := ""
	for foto: Dictionary in fotos:
		var fecha: String = foto.get("fecha", "")
		if fecha.length() != 10 or fecha <= anterior:
			errores.append("%s: la fecha «%s» falta o no va en orden" % [archivo, fecha])
		anterior = fecha
		if str(foto.get("nombre", "")).is_empty() or foto.get("regiones", []).is_empty():
			errores.append("%s: a la foto «%s» le falta «nombre» o «regiones»" % [archivo, fecha])
		for r: Dictionary in foto.get("regiones", []):
			var id: String = r.get("id", "")
			if not Color.html_is_valid(str(r.get("color", ""))) or r.get("rotulo", []).size() != 2:
				errores.append("%s (%s): a «%s» le falta «color» o «rotulo»" % [archivo, fecha, id])
			var forma := str(r.get("forma", ""))
			if not r.has("poligonos") and not datos.get("formas", {}).has(forma):
				errores.append("%s (%s): «%s» no trae «poligonos» ni una «forma» que exista" % [archivo, fecha, id])
			for plano: Array in r.get("poligonos", datos.get("formas", {}).get(forma, [])):
				var puntos := PackedVector2Array()
				for k in range(0, plano.size() - 1, 2):
					puntos.append(Vector2(plano[k], plano[k + 1]))
				if Geometry2D.triangulate_polygon(puntos).is_empty():
					errores.append("%s (%s): un polígono de «%s» no se puede dibujar" % [archivo, fecha, id])


## Los ejércitos del mapa de inicio (data/ejercitos.json), si ya existe: cada fecha es una foto
## de fronteras.json; cada ejército con id (sin repetir en su foto), país de fronteras.json, tipo
## de unidades.json, nombre, texto, «lugar» dentro del mapa, «fuentes» y «verificado».
func _validar_ejercitos() -> void:
	if not FileAccess.file_exists("res://data/ejercitos.json"):
		return
	var datos: Variant = _leer("res://data/ejercitos.json")
	if not datos is Dictionary:
		return
	errores.append_array(Ejercitos.problemas(datos, _fechas_fronteras(), _paises_fronteras(), _tipos_unidad(), _limites_mapa()))


## Los hechos que se cuentan en el mapa (data/hechos.json): id, fecha en orden, país de
## fronteras.json, tipo, texto, «verificado» y fuentes que estén en docs/historia/fuentes.md.
func _validar_hechos() -> void:
	var datos: Variant = _leer("res://data/hechos.json")
	if not datos is Dictionary:
		return
	var fecha_valida := func(f: String) -> bool: return f.length() == 10 and Fechas.sumar_dias(f, 0) == f
	errores.append_array(Hechos.problemas(datos, _paises_fronteras(), fecha_valida))
	var ruta := ProjectSettings.globalize_path("res://").path_join("../docs/historia/fuentes.md")
	if not FileAccess.file_exists(ruta):
		return
	var fuentes := FileAccess.get_file_as_string(ruta)
	for h: Variant in datos.get("hechos", []):
		if not h is Dictionary:
			continue
		for codigo: Variant in (h as Dictionary).get("fuentes", []):
			if not fuentes.contains("- %s " % codigo):
				errores.append("hechos.json: la fuente %s de «%s» no está en docs/historia/fuentes.md" % [codigo, h.get("id", "")])


## El libro de la guerra (data/libro.json): campos, batallas de la campaña, países y fuentes
## que estén en docs/historia/fuentes.md.
func _validar_libro() -> void:
	var datos: Variant = _leer("res://data/libro.json")
	if not datos is Dictionary:
		return
	var campana: Variant = _leer("res://data/campana.json")
	var batallas: Array = []
	if campana is Dictionary:
		batallas = (campana.get("batallas", []) as Array).map(func(b: Dictionary) -> String: return str(b.get("id", "")))
	errores.append_array(Libro.problemas(datos, batallas, _paises_fronteras()))
	var ruta := ProjectSettings.globalize_path("res://").path_join("../docs/historia/fuentes.md")
	if not FileAccess.file_exists(ruta):
		return
	var fuentes := FileAccess.get_file_as_string(ruta)
	for seccion: String in ["ciudades", "personas"]:
		for e: Variant in datos.get(seccion, []):
			if not e is Dictionary:
				continue
			for codigo: Variant in (e as Dictionary).get("fuentes", []):
				if not fuentes.contains("- %s " % codigo):
					errores.append("libro.json: la fuente %s de «%s» no está en docs/historia/fuentes.md" % [codigo, e.get("id", "")])


func _fechas_fronteras() -> Array:
	var fronteras: Variant = _leer("res://data/fronteras.json")
	if not fronteras is Dictionary:
		return []
	return (fronteras.get("estados", []) as Array).map(func(f: Dictionary) -> String: return str(f.get("fecha", "")))


## Los países de los mapas de todos los frentes (las noticias y el libro hablan de cualquiera).
func _paises_fronteras() -> Dictionary:
	var todos: Dictionary = {}
	var frentes: Variant = _leer("res://data/frentes.json")
	var archivos: Array = ["fronteras.json"]
	if frentes is Dictionary:
		for f: Variant in frentes.get("frentes", []):
			if f is Dictionary and not str(f.get("fronteras", "")).is_empty():
				archivos.append(str(f.get("fronteras", "")))
	for archivo: String in archivos:
		var fronteras: Variant = _leer("res://data/" + archivo)
		if not fronteras is Dictionary:
			continue
		var de_este: Dictionary = Ejercitos.paises(fronteras)
		for id: String in de_este:
			if not todos.has(id):
				todos[id] = de_este[id]
	return todos


func _tipos_unidad() -> Array:
	var unidades: Variant = _leer("res://data/unidades.json")
	if not unidades is Dictionary:
		return []
	return (unidades.get("unidades", []) as Array).map(func(u: Dictionary) -> String: return str(u.get("id", "")))


func _limites_mapa() -> Array:
	var mapa: Variant = _leer("res://data/mapa_europa.json")
	if mapa is Dictionary and (mapa.get("limites", []) as Array).size() == 4:
		return mapa.get("limites", [])
	return [-180.0, -90.0, 180.0, 90.0]
