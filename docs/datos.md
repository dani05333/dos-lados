# Formato de los datos (JSON)

Todo el contenido narrativo vive en `game/data/`. Un archivo por país y acto, para que cada tarea lea solo lo que necesita.

```
game/data/
  paises.json             lista de países, colores, indicadores
  mapa.json               polígonos y cambios de control por fecha
  de/prologo.json         pasos del acto 1 de Alemania
  pl/prologo.json
  meses.json              «En el mundo», fecha y mapa de cada mes (compartido)
  de/meses.json           «Tú», noticias y decisiones de Alemania por mes
  pl/meses.json
  de/red.json             barrios de Berlín y piezas de la red
  pl/red.json
```

## Paso del prólogo
```json
{
  "id": "de-tren-1918",
  "tipo": "escena",              // escena | repartir | tanque | enigma | batalla | fin
  "lugar": "Berlín, diciembre de 1918",
  "titulo": "El tren de vuelta",
  "ilustracion": "tren",         // nombre de la imagen en assets/ilustraciones/
  "parrafos": ["...", "..."],
  "noticia": {"titulo": "...", "texto": "..."},   // opcional
  "real": "...",                 // «En la historia real», en misiones
  "verificado": false,
  "fuentes": []
}
```
Los `id` son estables: nunca cambies un id existente (las partidas guardadas los usan).

## Mes
```json
{
  "id": "1939-10",
  "titulo": "Octubre de 1939",
  "tu": "Vuelves a tu despacho en Berlín...",
  "noticias": [
    {"id": "1939-10-de-1", "fuente": "diario", "titulo": "...", "texto": "...",
     "es_cierta": false, "revelacion": "...", "pista_radio": "...", "si": "rosen=1",
     "verificado": false}
  ],
  "decisiones": [
    {"si": null, "texto": "...", "opciones": [
      {"texto": "...", "resultado": "...", "efectos": {"dinero": -3, "peligro": 2}, "marcas": {"rosen": 1}}
    ]}
  ]
}
```
- `fuente`: diario | radio | carta | rumor | informe.
- `es_cierta`: `true`, `false` o `null` (no se puede opinar, por ejemplo una carta).
- `si`: condición sobre una marca (`"rosen=1"`, `"oster!=1"`) o `null`.
- `efectos`: salud, comida, dinero, peligro, red, ayudados, criterio.
