---
name: nuevo-mes
description: Agrega un mes nuevo al acto «mes a mes» (por ejemplo, enero de 1941) para Alemania y Polonia, con historia verificada. Úsala cuando el usuario pida «otro mes», «seguir a 1941» o algo parecido.
---

# Agregar un mes

Argumento: el mes y año (por ejemplo «enero de 1941»). Si falta, toma el siguiente al último de `game/data/meses.json`.

1. Lee `docs/historia/cronologia.md` para saber dónde quedó la historia.
2. Pide al agente `historiador` una lista de 5 a 8 hechos clave de ese mes, con fuentes, relevantes para Alemania, Polonia y el mundo. Que los agregue a `docs/historia/fuentes.md`.
3. Pide al agente `guionista` que escriba con esos hechos:
   - En `game/data/meses.json`: título, fecha, «En el mundo» y la vista del mapa.
   - En `game/data/de/meses.json` y `game/data/pl/meses.json`: «Tú», 4 o 5 noticias y una decisión, siguiendo las marcas de `docs/historia/personajes.md`.
4. Agrega los hechos a `docs/historia/cronologia.md`.
5. Pide al agente `probador` que valide los datos.
6. Cuenta al usuario en 4 o 5 líneas qué pasa ese mes en cada país y qué decisión hay.
