extends RefCounted
## Reglas del apoyo aéreo: un poder que el jugador usa pocas veces, y solo en las batallas
## donde de verdad hubo aviones de su lado atacando al enemigo.
##
## La batalla lo trae en su JSON, en «apoyo_aereo»:
##   "apoyo_aereo": { "usos": 2, "desde_turno": 1, "hasta_turno": 2, "nombre": "Stukas",
##                    "diario": "Lo que pasó de verdad...", "fuentes": ["F027"] }
## - «avion» (opcional): el dibujo de assets/batalla/avion_<avion>.png. Solo si es el avión
##   que de verdad atacó; si no se dice, se ve la silueta.
## - «usos»: cuántas veces en toda la batalla. Una vez por turno como máximo.
## - «desde_turno» y «hasta_turno»: los turnos en que hubo aviones (si no se dice, todos).
## - El jugador toca el botón del avión y después una casilla: los aviones atacan esa casilla
##   y las seis de alrededor. Solo dañan al enemigo.
## - La casilla del centro recibe más daño. Bosques, pueblos y ciudades protegen un poco.

const Hex = preload("res://scripts/reglas/hex.gd")

## Daño en la casilla tocada y en las de alrededor, antes de restar el terreno.
const DANO_CENTRO := 5
const DANO_ALREDEDOR := 3


## El apoyo aéreo de una batalla, o vacío si no tiene.
static func de_batalla(batalla: Dictionary) -> Dictionary:
	var apoyo: Variant = batalla.get("apoyo_aereo", {})
	return apoyo if apoyo is Dictionary else {}


static func usos(apoyo: Dictionary) -> int:
	return maxi(0, int(apoyo.get("usos", 0)))


## true si en este turno hubo aviones (según «desde_turno» y «hasta_turno»).
static func en_su_turno(apoyo: Dictionary, turno: int) -> bool:
	if apoyo.is_empty():
		return false
	var desde := int(apoyo.get("desde_turno", 1))
	var hasta := int(apoyo.get("hasta_turno", 0))
	return turno >= desde and (hasta <= 0 or turno <= hasta)


## true si se puede llamar a los aviones ahora: quedan usos, hay aviones este turno
## y todavía no se usaron en este turno.
static func se_puede_usar(apoyo: Dictionary, turno: int, usados: int, usado_este_turno: bool) -> bool:
	return en_su_turno(apoyo, turno) and usados < usos(apoyo) and not usado_este_turno


## Las casillas que atacan los aviones: la tocada y las de alrededor que están en el mapa.
static func casillas(centro: Vector2i, ancho: int, alto: int) -> Array[Vector2i]:
	var lista: Array[Vector2i] = [centro]
	for v in Hex.vecinos(centro):
		if v.x >= 0 and v.y >= 0 and v.x < ancho and v.y < alto:
			lista.append(v)
	return lista


## Cuánta vida le quitan los aviones a una unidad. Siempre al menos 1.
## El terreno resta la mitad de su defensa (un bosque +2 resta 1; una ciudad +3, 1).
static func dano(en_el_centro: bool, defensa_terreno: int) -> int:
	var base := DANO_CENTRO if en_el_centro else DANO_ALREDEDOR
	return maxi(1, base - defensa_terreno / 2)


## El primer turno en que hay aviones, para avisar antes («Los aviones llegan el turno 5»).
static func primer_turno(apoyo: Dictionary) -> int:
	return maxi(1, int(apoyo.get("desde_turno", 1)))
