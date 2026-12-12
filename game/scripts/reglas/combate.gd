extends RefCounted
## Reglas del combate entre unidades.
## - Una unidad herida pega más suave (con media vida, pega un 75 %).
## - El terreno del defensor suma a su defensa (bosque +2, ciudad +3...).
## - «azar» es -1, 0 o +1: un poco de suerte, sin que todo dependa de ella.
## - Si el defensor sobrevive y tiene al atacante a su alcance, contraataca con la mitad de fuerza.
##   Por eso la artillería (alcance 2) puede atacar de lejos sin recibir respuesta.

const Hex = preload("res://scripts/reglas/hex.gd")


static func fuerza(ataque: int, vida: int, vida_maxima: int) -> float:
	return ataque * (0.5 + 0.5 * float(vida) / maxf(1.0, vida_maxima))


## Cuánta vida le quita un ataque al defensor. Siempre al menos 1.
static func dano(ataque: int, vida: int, vida_maxima: int,
		defensa: int, defensa_terreno: int, azar: int) -> int:
	var bruto := fuerza(ataque, vida, vida_maxima) * 1.5 - (defensa + defensa_terreno) * 0.5
	return maxi(1, roundi(bruto) + azar)


## El contraataque pega la mitad (al menos 1).
static func contraataque(ataque: int, vida: int, vida_maxima: int,
		defensa: int, defensa_terreno: int, azar: int) -> int:
	return maxi(1, roundi(dano(ataque, vida, vida_maxima, defensa, defensa_terreno, azar) * 0.5))


static func a_su_alcance(desde: Vector2i, hasta: Vector2i, alcance: int) -> bool:
	var d := Hex.distancia(desde, hasta)
	return d > 0 and d <= alcance
