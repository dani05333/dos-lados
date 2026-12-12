extends Node
## Estado de la partida: país, paso del prólogo, mes, recursos, marcas y red.
## Se guarda en user://partida.json. Siempre está cargado (autoload «Juego»).

signal recursos_cambiaron(recursos: Dictionary)
@warning_ignore("unused_signal")  # se usará al cerrar meses en el acto 2
signal mes_cerrado(mes: String)

const Recursos = preload("res://scripts/reglas/recursos.gd")
const RUTA_GUARDADO := "user://partida.json"
const VERSION := 1

var pais: String = ""
var paso: int = 0          ## número del paso del prólogo (empieza en 0)
var mes: String = ""       ## id del mes del acto 2, por ejemplo "1939-10"; vacío en el prólogo
var indicadores: Dictionary = {}   ## del prólogo: {"Ejército": 2, ...}
var recursos: Dictionary = {}      ## del acto 2: salud, comida, dinero, peligro...
var marcas: Dictionary = {}        ## decisiones que se recuerdan: {"rosen": 1}
var red: Array = []                ## contactos puestos en la red
## La batalla que se va a jugar (id de data/batallas/). Vacío = la de prueba. No se guarda (todavía).
var batalla: String = ""

## Dónde se guarda. Las pruebas lo cambian para no tocar tu partida real.
var ruta_guardado: String = RUTA_GUARDADO


## Empieza una partida desde cero con el país elegido.
func nueva_partida(id_pais: String) -> void:
	pais = id_pais
	paso = 0
	mes = ""
	indicadores = {}
	recursos = {}
	marcas = {}
	red = []


func hay_partida() -> bool:
	return not pais.is_empty()


func avanzar_paso() -> void:
	paso += 1


## Suma efectos a los recursos ({"dinero": -3}) respetando los límites.
func aplicar_efectos(efectos: Dictionary) -> void:
	recursos = Recursos.aplicar(recursos, efectos)
	recursos_cambiaron.emit(recursos)


func poner_marca(nombre: String, valor: int) -> void:
	marcas[nombre] = valor


func marca(nombre: String) -> int:
	return int(marcas.get(nombre, 0))


# --- Guardar y cargar ---

func a_diccionario() -> Dictionary:
	return {
		"version": VERSION,
		"pais": pais,
		"paso": paso,
		"mes": mes,
		"indicadores": indicadores,
		"recursos": recursos,
		"marcas": marcas,
		"red": red,
	}


func desde_diccionario(datos: Dictionary) -> void:
	pais = str(datos.get("pais", ""))
	paso = int(datos.get("paso", 0))
	mes = str(datos.get("mes", ""))
	indicadores = _numeros_enteros(datos.get("indicadores", {}))
	recursos = _numeros_enteros(datos.get("recursos", {}))
	marcas = _numeros_enteros(datos.get("marcas", {}))
	red = datos.get("red", [])


func guardar() -> bool:
	var archivo := FileAccess.open(ruta_guardado, FileAccess.WRITE)
	if archivo == null:
		push_error("No se pudo guardar la partida en %s" % ruta_guardado)
		return false
	archivo.store_string(JSON.stringify(a_diccionario(), "\t"))
	return true


## Carga la partida guardada. Devuelve false si no hay o está dañada.
func cargar() -> bool:
	if not FileAccess.file_exists(ruta_guardado):
		return false
	var datos: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta_guardado))
	if not datos is Dictionary:
		push_error("La partida guardada está dañada: %s" % ruta_guardado)
		return false
	desde_diccionario(datos)
	return true


func borrar_guardado() -> void:
	if FileAccess.file_exists(ruta_guardado):
		DirAccess.remove_absolute(ruta_guardado)


## JSON lee todos los números como decimales (2.0). Los volvemos enteros.
func _numeros_enteros(origen: Variant) -> Dictionary:
	var resultado: Dictionary = {}
	if origen is Dictionary:
		for clave: String in origen:
			resultado[clave] = int(origen[clave])
	return resultado
