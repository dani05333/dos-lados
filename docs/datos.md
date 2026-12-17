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
Todos los pasos llevan `lugar`, `titulo` y `parrafos` (en las misiones, la introducción). `fin` cierra el prólogo.

### Misión «repartir»
```json
{"tipo": "repartir", "puntos": 6, "unidad": "fondos", "gastar_todo": false,
 "mapa": {"fecha": "1939-08-23", "vista": [14, 51.5, 18]},       // opcional: reparto sobre el mapa
 "opciones": [{"texto": "...", "detalle": "...", "costo": 2, "maximo": 1,
               "efectos": {"Ejército": 2, "Ciencia": 1},          // indicadores del prólogo
               "posicion": [16.4, 51]}]}                          // [longitud, latitud], solo con mapa
```

### Misión «batalla»
```json
{"tipo": "batalla", "rondas": [
   {"fecha": "8 de septiembre", "mapa": {"fecha": "1939-09-01", "vista": [19.8, 51.9, 12]},
    "flechas": [{"desde": [18.5, 51], "hasta": [20.5, 52.05], "bando": "eje"}],   // eje | aliados
    "lugares": [{"nombre": "Varsovia", "posicion": [21, 52.23]}],
    "texto": "...", "opciones": [{"texto": "...", "resultado": "...", "puntos": 1}], "real": "..."}],
 "finales": [{"minimo": 3, "texto": "..."}, {"minimo": 0, "texto": "..."}]}       // el primero cuyo mínimo alcances
```
`vista` es [longitud, latitud, ancho en grados].

### Misión «tanque»
Por ahora solo introducción y `real`. Las piezas y los textos de resultado se definen al hacer su pantalla.
Pendiente: los textos de resultado de «repartir» y «tanque» dependen de lo elegido y en el prototipo web estaban en el código; se pasan a datos al hacer cada pantalla.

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

## Batallas en hexágonos (desde 2026-12-12)
- `data/terrenos.json`: `terrenos` con `id`, `letra` (la que se usa en el mapa), `nombre`, `color`, `movimiento` (costo para entrar; 0 = no se puede) y `defensa`.
- `data/unidades.json`: `unidades` con `id`, `nombre`, `ataque`, `defensa`, `vida`, `movimiento` (puntos por turno) y `alcance` (casillas a las que puede atacar).
- `data/batallas/<id>.json`: `id`, `nombre`, `ancho`, `alto`, `filas` (un texto por fila, una letra de terreno por casilla), `jugador` (id del bando que maneja el jugador), `bandos` (`id`, `nombre`, `color`) y `unidades` (`tipo`, `bando`, `casilla: [columna, fila]`).
- Opcionales: `lugares` (`nombre`, `casilla`: se escriben sobre el mapa), `notas` (`turno` desde 2, `texto`: se anotan en el diario al empezar ese turno), `fecha`, `nota` (cómo se hizo el mapa). Una batalla real lleva `historica: true`, `verificado` y `fuentes` (ids de docs/historia/fuentes.md).
- La caballería (`caballeria`) se dibuja con una sola diagonal.
- Fechas: `fecha_inicio` ("AAAA-MM-DD") y `dias_por_turno` (1 si falta). Con fecha, el diario y el aviso de cada turno muestran el día («10 de septiembre») en vez de «Turno 2». Las notas ya no repiten la fecha en su texto. Los nombres de los meses están en `textos_batalla.json`.
- Además, en la batalla: `objetivo` (`casilla` que hay que tomar y `turnos` para lograrlo), `defiende: true` en una unidad que no se mueve (solo ataca) y `textos` (`victoria`, `derrota` y, opcional en batallas históricas verificadas, `despues`: 2 o 3 frases de «Lo que vino después», que salen al tocar «Seguir la campaña»).
- Recompensas: textos en `textos_batalla.json` → `recompensas`. Lo ganado se guarda en `user://partida.json`, en `ejercitos` → país → `mando`, `botin`, `experiencia` (tipo → puntos) y `mejoras` (id → nivel).
- Laboratorio: `data/mejoras.json` (`mejoras`: `id`, `tipo`, `campo`, `suma`, `niveles`, `costo`, `nombre`, `descripcion`; `refuerzos`: `tipo`, `costo`; `refuerzos_maximos`) y `data/textos_laboratorio.json`. Los refuerzos pedidos se guardan en `ejercitos` → país → `refuerzos`. Cada mejora histórica lleva además `pais` (solo la ve ese país), `fuentes`, `verificado` (debe ser true) y, si no existía al empezar la guerra, `desde` ("AAAA-MM-DD"): antes de esa fecha sale bloqueada en el Laboratorio y no cuenta en batalla. La fecha de cada país es la de su última batalla ganada (o la de su primera batalla, si aún no ganó ninguna). En `campana.json`, cada batalla puede llevar `rotulo_a_la_izquierda: true` para dibujar su nombre a la izquierda del marcador. El orden de `campana.json` es el orden de juego: cada batalla se abre al ganar la anterior (`reglas/campana.gd`). Una batalla puede traer `turnos_por_dia` (2 = mañana y tarde) y unidades con `llega: n`, que entran al empezar el turno n (si su casilla está ocupada, en la libre más cercana). Una batalla puede traer `apoyo_aereo` (`usos`, `desde_turno`, `hasta_turno` opcional, `nombre`, `diario`, `fuentes`) solo si de verdad hubo aviones del lado del jugador atacando en tierra: sale un botón con un avión abajo a la izquierda, que se usa una vez por turno como máximo y ataca la casilla tocada y las seis de alrededor (solo al enemigo; ver `reglas/apoyo_aereo.gd`). Sus fuentes deben estar también en las `fuentes` de la batalla.
- `tests/validar_datos.gd` revisa todo esto.

## Introducción histórica (desde 2026-12-12)
- `data/introduccion.json`: textos de botones (`saltar`, `siguiente`, `atras`, `empezar`) y `tarjetas` (`id`, `fecha`, `titulo`, `texto`, `lugar: [latitud, longitud]` al que se acerca el mapa, `fuentes`, `verificado`; opcional `pendiente`). Se ve sola una vez, después de la bienvenida; queda marcado en `user://partida.json` → `vio_introduccion`. Se vuelve a ver desde Información (`textos_inicio.json` → `info.introduccion`).

## Fronteras (desde 2026-12-12)
- `data/fronteras.json` (generado con `tools/fronteras/`, no editar a mano): `fuente`, `nota` y `estados`: una «foto» de Europa por fecha, en orden (`fecha` "AAAA-MM-DD", `nombre` que se muestra en el mapa, `regiones`). Cada región: `id`, `nombre`, `manda` (quién la controla), `ocupado`, `color` (ya calculado: las ocupadas van del color del ocupante, aclarado), `rotulo` ([latitud, longitud] del nombre) y `poligonos` (listas planas lon, lat, lon, lat…).
- El mapa de inicio muestra la foto de la fecha de la próxima batalla sin ganar (`reglas/fronteras.gd`). En la partida se guarda `fecha_mapa`: la última foto vista; si cambió, el mapa pasa de la vieja a la nueva con un fundido.
- `validar_datos.gd` revisa fechas en orden, colores, rótulos y que cada polígono se pueda dibujar.

## Ejércitos en el mapa (desde 2026-12-12)
- `data/ejercitos.json` (lo escribe el historiador; puede no existir: entonces el mapa no muestra ejércitos): `nota` y `fotos`, un objeto cuyas claves son fechas de `fronteras.json` ("AAAA-MM-DD") y cuyo valor es la lista de ejércitos de esa foto.
- Cada ejército: `id` (sin repetir dentro de su foto; el mismo ejército puede repetir id en otra fecha), `pais` (un id de región de `fronteras.json`: de, pl, su, fr, gb, fi, it…), `tipo` (un id de `unidades.json`: tanque, infanteria, caballeria, artilleria), `nombre`, `lugar` ([latitud, longitud], dentro de `limites` de `mapa_europa.json`), `texto` (lo que dice la ficha), `fuentes` (lista) y `verificado`.
- Se dibuja como una fichita con la silueta del tipo sobre el color del país (el de `fronteras.json`, oscurecido; `reglas/ejercitos.gd`). Si se pisan entre sí o con un marcador, su rótulo, la fecha o los botones redondos, se corren solas (`Ejercitos.separar`, en el tamaño normal del mapa) y una línea fina las une con su lugar real. Los marcadores de batalla quedan encima. Al tocarla se abre una ficha con país, nombre y texto. Cambian con la foto (fundido) y se ocultan durante la introducción.
- `validar_datos.gd` lo revisa si existe. Ejemplo solo para pruebas: `game/tests/datos/ejercitos_ejemplo.json` (lo usa `tests/captura_fronteras.gd` si no hay datos reales).
