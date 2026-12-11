extends Node
## Carga el contenido del juego desde res://data/ (JSON) y lo guarda en memoria.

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
