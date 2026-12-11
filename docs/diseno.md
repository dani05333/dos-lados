# Diseño del juego

## La idea en una frase
La Segunda Guerra Mundial contada desde dentro de un país: eliges dónde «te tocó nacer» y vives su camino a la guerra y la guerra misma, haciendo el trabajo que hacía la gente de ese país.

## Lo que el usuario pidió (no negociable)
- La historia está en el centro y se cuenta desde el primer momento (1918).
- Eliges tu país. Cada país tiene su contexto y **misiones propias** de ese país (Alemania: armar ejércitos en secreto, diseñar armas, repartir acero; Polonia: descifrar Enigma, armar un país pobre, decidir qué salvar).
- Las noticias llegan como llegaban: radio, diarios, cartas, rumores.
- **Nada de preguntas de examen.** Nada de «app de colegio» (un mapa con preguntas). Se aprende jugando.
- Mucho texto está bien, pero siempre se avanza en la historia.
- Pensado para celular, en vertical.

## Estructura
### Acto 1: prólogo (1918 a 1939)
Escenas ilustradas que alternan con misiones. Termina con la caída de Polonia (octubre de 1939).
Tipos de misión que ya existen en el prototipo:
- **Repartir** (`gasta`): tienes N puntos y los repartes entre opciones con costo. A veces se reparte sobre un mapa (despliegue).
- **Diseñar el tanque**: blindaje, arma, tripulación y radio con límite de peso. El dibujo cambia.
- **Enigma**: girar tres rotores hasta que el texto empiece por «ANX».
- **Batalla**: 3 decisiones sobre el mapa; cada opción cuenta lo que pasa y después lo que pasó en realidad.
Indicadores del prólogo: Alemania = Ejército, Ciencia, Industria. Polonia = Ejército, Ciencia, Alianzas.

### Acto 2: mes a mes (octubre de 1939 a diciembre de 1940)
Cada turno es un mes. Cuatro pestañas:
- **Mes**: mapa del frente, «En el mundo» (lo que pasó) y «Tú» (lo que te pasa).
- **Noticias**: 4 o 5 tarjetas por mes (diario, radio, carta, rumor, informe). Algunas son verdad y otras propaganda o rumor falso; marcas «Lo creo / Lo dudo». Al cerrar el mes se revela la verdad. Con una radio escondida en tu red ves una pista.
- **Red**: plano esquemático de la ciudad (Berlín o Varsovia) con barrios; pones hasta 2 contactos por mes (cuestan dinero). Cada pieza da algo y suma riesgo; puede haber registros.
- **Vida**: una decisión personal por mes. Las decisiones ponen marcas (`flags`) que cambian cartas y destinos de personajes más adelante.
Recursos: Salud, Comida, Dinero, Peligro (0 a 10), más Red/Oposición, Personas ayudadas y Criterio (aciertos con las noticias).
Pierdes si Peligro llega a 10 (te detienen) o Salud a 0 (caes enfermo).

## Principios
1. El resultado de la guerra no cambia. Tus decisiones cambian **cómo la vives**, a quién salvas y qué te cuesta.
2. Cada misión y decisión importante termina con «En la historia real».
3. Los crímenes se cuentan con honestidad y nunca son una misión ni algo que el jugador ejecuta.
4. Los personajes inventados se declaran inventados al final del acto.
5. Ver los mismos hechos desde dos lados es el corazón del juego.

## Problemas conocidos del prototipo web (para no repetirlos)
- Alemania era demasiado fácil en el acto 2 (sueldo +2 al mes, la comida casi no baja).
- En el plano de Berlín algunos nombres no cabían en su barrio.
- «Quitar» un contacto no devolvía el dinero ni el turno, y no se explicaba.
- El botón de abajo decía «Abrir noticias» aun estando ya en Noticias.
- Los indicadores del prólogo no influían en las batallas.
