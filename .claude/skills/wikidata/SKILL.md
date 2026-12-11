---
name: wikidata
description: Saca hechos de la Segunda Guerra Mundial de Wikidata (fechas, lugares, batallas, personas) en una tabla compacta, con tools/wikidata.ps1. Úsala antes de escribir o verificar contenido histórico, en vez de buscar en la web o escribir de memoria.
---

# Wikidata

Wikidata es una base de datos libre (licencia CC0). Cada cosa tiene un id (`Q151340` = batalla de Francia). Es buena para **fechas, lugares y relaciones**; no para contar la historia: para eso, fuentes de texto (USHMM, enciclopedias, historiadores).

## Comandos (desde la carpeta del proyecto)
```powershell
# Eventos de la guerra entre dos fechas (batallas, operaciones, invasiones)
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\wikidata.ps1 -Desde 1941-01-01 -Hasta 1941-01-31

# Buscar el id de algo
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\wikidata.ps1 -Buscar "gueto de Varsovia"

# Consulta SPARQL propia (devuelve columnas separadas por tabulación)
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\wikidata.ps1 -Consulta "SELECT ?x ?xLabel WHERE { ... } LIMIT 20"
```

## Propiedades útiles
`P585` fecha · `P580` inicio · `P582` fin · `P276` lugar · `P625` coordenadas · `P361` parte de · `P710` participantes · `P1120` muertos · `P1339` heridos · `P569`/`P570` nacimiento/muerte.
Segunda Guerra Mundial = `Q362`.

## Cómo usarla bien
- Usa `-Limite` bajo (20 a 60): menos filas, menos tokens.
- Wikidata a veces tiene fechas aproximadas o cifras discutidas. Para cifras de víctimas, confírmalas además en una fuente de texto.
- Anota en `docs/historia/fuentes.md` el id de Wikidata (por ejemplo `Wikidata Q151340`) como fuente de la fecha.
- Las coordenadas (`P625`) sirven para poner ciudades y batallas en el mapa del juego.
