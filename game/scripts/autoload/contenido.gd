extends Node
## Carga el contenido del juego desde res://data/ (JSON) y lo guarda en memoria.

const Ejercitos = preload("res://scripts/reglas/ejercitos.gd")

var _cache: Dictionary = {}


func leer(ruta: String) -> Variant:
	if _cache.has(ruta):
		return _cache[ruta]
	var texto: String = FileAccess.get_file_as_string("res://data/" + ruta)
	if texto.is_empty():
		push_error("No se pudo leer data/%s" % ruta)
		return null
	var datos: Variant = JSON.parse_string(texto)
	if datos == null:
		push_error("JSON inválido en data/%s" % ruta)
	_cache[ruta] = datos
	return datos


func paises() -> Array:
	var datos: Variant = leer("paises.json")
	if datos is Dictionary:
		return datos.get("paises", [])
	return []


## Datos de un país ("de", "pl"). Devuelve {} si no existe.
func pais(id: String) -> Dictionary:
	for p: Dictionary in paises():
		if p.get("id", "") == id:
			return p
	return {}


func prologo(id_pais: String) -> Array:
	var datos: Variant = leer(id_pais + "/prologo.json")
	if datos is Dictionary:
		return datos.get("pasos", [])
	return []


## Un paso del prólogo por su número (empieza en 0). Devuelve {} si no hay más pasos.
func paso(id_pais: String, numero: int) -> Dictionary:
	var pasos: Array = prologo(id_pais)
	if numero < 0 or numero >= pasos.size():
		return {}
	return pasos[numero]


## Los tipos de terreno, indexados por su letra en el mapa ("." llano, "B" bosque...).
func terrenos() -> Dictionary:
	var por_letra: Dictionary = {}
	var datos: Variant = leer("terrenos.json")
	if datos is Dictionary:
		for t: Dictionary in datos.get("terrenos", []):
			por_letra[t.get("letra", "")] = t
	return por_letra


## Una batalla de data/batallas/. Devuelve {} si no existe.
func batalla(id: String) -> Dictionary:
	var datos: Variant = leer("batallas/%s.json" % id)
	if datos is Dictionary:
		return datos
	return {}


## Los tipos de unidad (infantería, tanques...), indexados por su id.
func tipos_de_unidad() -> Dictionary:
	var por_id: Dictionary = {}
	var datos: Variant = leer("unidades.json")
	if datos is Dictionary:
		for u: Dictionary in datos.get("unidades", []):
			por_id[u.get("id", "")] = u
	return por_id


## Textos generales de las batallas (avisos y diario), de data/textos_batalla.json.
func textos_batalla() -> Dictionary:
	var datos: Variant = leer("textos_batalla.json")
	return datos if datos is Dictionary else {}


func campana() -> Array:
	var datos: Variant = leer("campana.json")
	return datos.get("batallas", []) if datos is Dictionary else []


## El día en que terminó la guerra («fin_de_la_guerra» en campana.json): la crónica llega
## hasta ahí cuando el jugador ganó todas las batallas.
func fin_de_la_guerra() -> String:
	var datos: Variant = leer("campana.json")
	return str(datos.get("fin_de_la_guerra", "")) if datos is Dictionary else ""


func textos_inicio() -> Dictionary:
	var datos: Variant = leer("textos_inicio.json")
	return datos if datos is Dictionary else {}


## La introducción histórica estilo noticiero (data/introduccion.json).
func introduccion() -> Dictionary:
	var datos: Variant = leer("introduccion.json")
	return datos if datos is Dictionary else {}


## La bienvenida para quien entra por primera vez (data/textos_bienvenida.json).
func textos_bienvenida() -> Dictionary:
	var datos: Variant = leer("textos_bienvenida.json")
	return datos if datos is Dictionary else {}


## El tutorial de la primera batalla (data/tutorial.json).
func tutorial() -> Dictionary:
	var datos: Variant = leer("tutorial.json")
	return datos if datos is Dictionary else {}


## Las costas de Europa (data/mapa_europa.json, hecho con herramientas/convertir_costas.gd).
func mapa_europa() -> Dictionary:
	var datos: Variant = leer("mapa_europa.json")
	return datos if datos is Dictionary else {}


## El mapa pintado del fondo y cómo calzan en él la longitud y la latitud
## (data/mapa_fondo.json, hecho con tools/mapa/alinear_mapa.py).
func mapa_fondo() -> Dictionary:
	var datos: Variant = leer("mapa_fondo.json")
	return datos if datos is Dictionary else {}


## Cómo estaba Europa en cada momento de la campaña (data/fronteras.json, hecho con
## tools/fronteras/fronteras.js): una foto por fecha.
## Los frentes de la guerra, cada uno con su mapa (data/frentes.json). Solo los «listo» se pueden ver.
func frentes() -> Array:
	var datos: Variant = leer("frentes.json")
	return datos.get("frentes", []) if datos is Dictionary else []


## Un frente de data/frentes.json ({} si no existe).
func frente(id: String) -> Dictionary:
	for f: Dictionary in frentes():
		if f.get("id", "") == id:
			return f
	return {}


## Lo que necesita el mapa de un frente: {"costas", "fondo", "fronteras"}, ya leídos.
func mapa_del_frente(id: String) -> Dictionary:
	var f := frente(id)
	var resultado := {}
	for clave: String in ["costas", "fondo", "fronteras"]:
		var archivo := str(f.get(clave, ""))
		var datos: Variant = leer(archivo) if not archivo.is_empty() else null
		resultado[clave] = datos if datos is Dictionary else {}
	return resultado


## Si una batalla de campana.json sale en el mapa de un frente (sin «frentes», sale en Europa).
func batalla_en_frente(batalla: Dictionary, frente_id: String) -> bool:
	return frente_id in batalla.get("frentes", ["europa"])


func fronteras() -> Dictionary:
	var datos: Variant = leer("fronteras.json")
	return datos if datos is Dictionary else {}


## Nombre y color de cada país que sale en el mapa de algún frente (Europa primero: si un
## país está en varios, vale el de Europa). Lo usan las noticias y el libro, que hablan de
## países de cualquier frente (Japón y China no están en el mapa de Europa).
func paises_de_la_guerra() -> Dictionary:
	var todos: Dictionary = {}
	for f: Dictionary in frentes():
		var archivo := str(f.get("fronteras", ""))
		var datos: Variant = leer(archivo) if not archivo.is_empty() else null
		if not datos is Dictionary:
			continue
		var de_este: Dictionary = Ejercitos.paises(datos)
		for id: String in de_este:
			if not todos.has(id):
				todos[id] = de_este[id]
	return todos


## El frente donde se ve primero una batalla de la campaña (el primero de sus «frentes»).
func frente_de_batalla(id: String) -> String:
	for b: Dictionary in campana():
		if b.get("id", "") == id:
			var lista: Array = b.get("frentes", ["europa"])
			return str(lista[0]) if not lista.is_empty() else "europa"
	return "europa"


## Dónde estaba cada ejército en la fecha de cada foto del mapa (data/ejercitos.json).
## Si el archivo todavía no existe, devuelve {} sin avisar: el mapa no muestra ejércitos.
func ejercitos() -> Dictionary:
	if not FileAccess.file_exists("res://data/ejercitos.json"):
		return {}
	var datos: Variant = leer("ejercitos.json")
	return datos if datos is Dictionary else {}


## Los hechos de la guerra que se cuentan cuando la campaña llega a su fecha (data/hechos.json).
func hechos() -> Array:
	var datos: Variant = leer("hechos.json")
	return datos.get("hechos", []) if datos is Dictionary else []


## El libro de la guerra: ciudades y personas de cada batalla (data/libro.json).
func libro() -> Dictionary:
	var datos: Variant = leer("libro.json")
	return datos if datos is Dictionary else {}


func mejoras() -> Dictionary:
	var datos: Variant = leer("mejoras.json")
	return datos if datos is Dictionary else {}


func textos_laboratorio() -> Dictionary:
	var datos: Variant = leer("textos_laboratorio.json")
	return datos if datos is Dictionary else {}


## Las batallas de la campaña en orden, con lo que hace falta para saber
## en qué fecha está cada país: {"id", "jugador", "fecha_inicio"}.
func batallas_con_fecha() -> Array:
	var lista: Array = []
	for b: Dictionary in campana():
		var datos := batalla(b.get("id", ""))
		lista.append({"id": b.get("id", ""), "jugador": datos.get("jugador", ""), "fecha_inicio": datos.get("fecha_inicio", "")})
	return lista


## Los países que juegas en la campaña (los que ganaron alguna batalla), en orden de aparición.
func paises_jugables() -> Array:
	var lista: Array = []
	var vistos := {}
	for b: Dictionary in batallas_con_fecha():
		var id: String = b.get("jugador", "")
		if not vistos.has(id) and not pais(id).is_empty():
			vistos[id] = true
			lista.append(pais(id))
	return lista
