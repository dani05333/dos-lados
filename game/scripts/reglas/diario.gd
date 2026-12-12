extends RefCounted
## El diario de la batalla: una lista de lo importante que fue pasando.
## Sabe cuántas anotaciones no se han leído (para el puntito rojo del botón).

## Cada entrada: {"turno": int, "texto": String}. La más vieja primero.
var entradas: Array[Dictionary] = []
var sin_leer: int = 0


func anotar(turno: int, texto: String) -> void:
	if texto.is_empty():
		return
	entradas.append({"turno": turno, "texto": texto})
	sin_leer += 1


func marcar_leido() -> void:
	sin_leer = 0


## Agrupa las entradas por turno, para mostrarlas con un título por turno.
## Devuelve [[turno, [textos...]], ...] en orden.
func por_turno() -> Array:
	var grupos: Array = []
	for e in entradas:
		if grupos.is_empty() or grupos[-1][0] != e["turno"]:
			grupos.append([e["turno"], []])
		grupos[-1][1].append(e["texto"])
	return grupos
