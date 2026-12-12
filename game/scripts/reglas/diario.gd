extends RefCounted
## El diario de la batalla: una lista de lo importante que fue pasando.
## Cada anotación va bajo un título: la fecha ("9 de septiembre") o el turno ("Turno 1").
## Sabe cuántas anotaciones no se han leído (para el puntito rojo del botón).

## Cada entrada: {"titulo": String, "texto": String}. La más vieja primero.
var entradas: Array[Dictionary] = []
var sin_leer: int = 0


func anotar(titulo: String, texto: String) -> void:
	if texto.is_empty():
		return
	entradas.append({"titulo": titulo, "texto": texto})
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
