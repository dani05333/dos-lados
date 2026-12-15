extends Node
## Estado de la partida: país, paso del prólogo, mes, recursos, marcas y red.
## Cada perfil tiene su archivo (lo elige el autoload «Cuenta»: user://perfiles/<id>.json).
## Siempre está cargado (autoload «Juego»).

signal recursos_cambiaron(recursos: Dictionary)
@warning_ignore("unused_signal")  # se usará al cerrar meses en el acto 2
signal mes_cerrado(mes: String)
## Avisa después de guardar bien (la Cuenta la sube a la nube si el perfil está en tu cuenta).
signal guardada

const Recursos = preload("res://scripts/reglas/recursos.gd")
const Recompensas = preload("res://scripts/reglas/recompensas.gd")
## Dónde se guardaba antes de los perfiles. La Cuenta la copia al primer perfil.
const RUTA_GUARDADO := "user://partida.json"
const VERSION := 1
## Cuántas letras puede tener el nombre de quien juega.
const LARGO_NOMBRE := 20

var pais: String = ""
var paso: int = 0          ## número del paso del prólogo (empieza en 0)
var mes: String = ""       ## id del mes del acto 2, por ejemplo "1939-10"; vacío en el prólogo
var indicadores: Dictionary = {}   ## del prólogo: {"Ejército": 2, ...}
var recursos: Dictionary = {}      ## del acto 2: salud, comida, dinero, peligro...
var marcas: Dictionary = {}        ## decisiones que se recuerdan: {"rosen": 1}
var red: Array = []                ## contactos puestos en la red
## La batalla que se va a jugar (id de data/batallas/). Vacío = la de prueba. No se guarda (todavía).
var batalla: String = ""
## true si la batalla se abrió desde «Pruebas»: no da recompensas ni cuenta para la campaña.
var de_prueba: bool = false
## Lo que cada país fue ganando en las batallas: país -> {"mando", "botin", "experiencia": {tipo: n}, "mejoras": {id: nivel}}.
var ejercitos: Dictionary = {}
## El mejor resultado de cada batalla ganada: id -> {"mando", "botin", "experiencia"}.
var mejores: Dictionary = {}
## El nombre que pone quien juega en la bienvenida. Vacío = no puso ninguno.
var nombre: String = ""
## true cuando ya vio la bienvenida (se muestra sola solo la primera vez).
var vio_bienvenida: bool = false
## true cuando ya vio (o saltó) la introducción histórica (se muestra sola solo la primera vez).
var vio_introduccion: bool = false
## La fecha de la foto de Europa que se vio la última vez en el mapa de inicio. Si la campaña
## avanzó, el mapa la muestra y después pasa a la nueva con una animación.
var fecha_mapa: String = ""
## Hasta qué fecha ya se le contaron al jugador los hechos de la guerra (data/hechos.json).
var fecha_noticias: String = ""
## true cuando ya hizo (o saltó) el tutorial de la primera batalla.
var vio_tutorial: bool = false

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
		"ejercitos": ejercitos,
		"mejores": mejores,
		"nombre": nombre,
		"vio_bienvenida": vio_bienvenida,
		"vio_introduccion": vio_introduccion,
		"fecha_mapa": fecha_mapa,
		"fecha_noticias": fecha_noticias,
		"vio_tutorial": vio_tutorial,
	}


func desde_diccionario(datos: Dictionary) -> void:
	pais = str(datos.get("pais", ""))
	paso = int(datos.get("paso", 0))
	mes = str(datos.get("mes", ""))
	indicadores = _numeros_enteros(datos.get("indicadores", {}))
	recursos = _numeros_enteros(datos.get("recursos", {}))
	marcas = _numeros_enteros(datos.get("marcas", {}))
	red = datos.get("red", [])
	mejores = datos.get("mejores", {})
	nombre = str(datos.get("nombre", ""))
	vio_bienvenida = bool(datos.get("vio_bienvenida", false))
	vio_introduccion = bool(datos.get("vio_introduccion", false))
	fecha_mapa = str(datos.get("fecha_mapa", ""))
	fecha_noticias = str(datos.get("fecha_noticias", ""))
	vio_tutorial = bool(datos.get("vio_tutorial", false))
	ejercitos = {}
	var guardados: Dictionary = datos.get("ejercitos", {})
	for id: String in guardados:
		var e: Dictionary = guardados[id]
		ejercitos[id] = {
			"mando": int(e.get("mando", 0)),
			"botin": int(e.get("botin", 0)),
			"experiencia": _numeros_enteros(e.get("experiencia", {})),
			"mejoras": _numeros_enteros(e.get("mejoras", {})),
			"refuerzos": _numeros_enteros(e.get("refuerzos", {})),
		}


func guardar() -> bool:
	var archivo := FileAccess.open(ruta_guardado, FileAccess.WRITE)
	if archivo == null:
		push_error("No se pudo guardar la partida en %s" % ruta_guardado)
		return false
	archivo.store_string(JSON.stringify(a_diccionario(), "\t"))
	archivo.close()
	guardada.emit()
	return true


## Deja todo como una partida que recién empieza (al cambiar de perfil).
func reiniciar() -> void:
	desde_diccionario({})
	batalla = ""
	de_prueba = false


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


## El nombre para saludar: el que puso, o el de reserva («Comandante») si no puso ninguno.
func nombre_para_mostrar(de_reserva: String) -> String:
	return nombre if not nombre.is_empty() else de_reserva


## Guarda el nombre sin espacios de más y sin pasar de LARGO_NOMBRE letras.
func poner_nombre(nuevo: String) -> void:
	nombre = nuevo.strip_edges().left(LARGO_NOMBRE).strip_edges()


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


## El ejército guardado de un país (vacío si todavía no ganó nada).
func ejercito(id_pais: String) -> Dictionary:
	return ejercitos.get(id_pais, {"mando": 0, "botin": 0, "experiencia": {}, "mejoras": {}, "refuerzos": {}})


func sumar_recompensa(id_pais: String, ganado: Dictionary) -> void:
	ejercitos[id_pais] = Recompensas.sumar(ejercito(id_pais), ganado)


## Registra una victoria: el país gana solo lo que mejora el mejor resultado de esa batalla.
## Devuelve lo que se ganó de verdad (puede venir vacío si ya habías ganado así o mejor).
func registrar_victoria(id_batalla: String, id_pais: String, resultado: Dictionary) -> Dictionary:
	var mejor: Dictionary = mejores.get(id_batalla, {})
	var ganado := Recompensas.lo_que_mejora(mejor, resultado)
	mejores[id_batalla] = Recompensas.el_mejor(mejor, resultado)
	sumar_recompensa(id_pais, ganado)
	return ganado


## Reemplaza el ejército de un país (después de comprar en el Laboratorio).
func poner_ejercito(id_pais: String, nuevo: Dictionary) -> void:
	ejercitos[id_pais] = nuevo
