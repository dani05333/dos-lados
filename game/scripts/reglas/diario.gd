extends RefCounted
## El diario de la batalla: una lista de lo importante que fue pasando.
## Cada anotación va bajo un título: la fecha ("9 de septiembre") o el turno ("Turno 1").
## Sabe cuántas anotaciones no se han leído (para el puntito rojo del botón).

## Qué es cada anotación: algo que pasó, una unidad enemiga destruida, una propia perdida
## o la conclusión del final. El panel las dibuja distinto.
const RELATO := ""
const DESTRUIDA := "destruida"
const PERDIDA := "perdida"
const FINAL := "final"

## Cada entrada: {"titulo": String, "texto": String, "tipo": String}. La más vieja primero.
var entradas: Array[Dictionary] = []
var sin_leer: int = 0


func anotar(titulo: String, texto: String, tipo: String = RELATO) -> void:
	if texto.is_empty():
		return
	entradas.append({"titulo": titulo, "texto": texto, "tipo": tipo})
	sin_leer += 1


func marcar_leido() -> void:
	sin_leer = 0


## Junta las anotaciones seguidas que tienen el mismo título.
## Devuelve [[titulo, [textos...]], ...] en orden.
func agrupadas() -> Array:
	var grupos: Array = []
	for e in entradas:
		if grupos.is_empty() or grupos[-1][0] != e["titulo"]:
			grupos.append([e["titulo"], []])
		grupos[-1][1].append(e["texto"])
	return grupos


## Como agrupadas(), pero con las entradas enteras (para saber el tipo de cada una).
## Devuelve [[titulo, [{"titulo", "texto", "tipo"}...]], ...] en orden.
func grupos() -> Array:
	var lista: Array = []
	for e in entradas:
		if lista.is_empty() or lista[-1][0] != e["titulo"]:
			lista.append([e["titulo"], []])
		lista[-1][1].append(e)
	return lista
