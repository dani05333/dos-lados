<#
Consulta Wikidata (datos libres, licencia CC0) con SPARQL y devuelve una tabla compacta.
Pensado para que los agentes gasten pocos tokens.

Uso:
  .\tools\wikidata.ps1 -Desde 1940-05-01 -Hasta 1940-05-31          # eventos de la 2.ª Guerra Mundial en esas fechas
  .\tools\wikidata.ps1 -Consulta "SELECT ... "                       # consulta SPARQL propia
  .\tools\wikidata.ps1 -Buscar "batalla de Narvik"                   # busca el id (Q...) de algo
#>
param(
  [string]$Desde,
  [string]$Hasta,
  [string]$Consulta,
  [string]$Buscar,
  [int]$Limite = 60
)
$ErrorActionPreference = 'Stop'
$ua = @{ 'User-Agent' = 'dos-lados-juego/0.1 (juego educativo)'; 'Accept' = 'application/sparql-results+json' }

if ($Buscar) {
  $u = 'https://www.wikidata.org/w/api.php?action=wbsearchentities&format=json&language=es&uselang=es&limit=8&search=' + [uri]::EscapeDataString($Buscar)
  (Invoke-RestMethod -Uri $u -Headers $ua).search | ForEach-Object { "{0}`t{1}`t{2}" -f $_.id, $_.label, $_.description }
  return
}

if (-not $Consulta) {
  if (-not ($Desde -and $Hasta)) { throw 'Usa -Desde y -Hasta (AAAA-MM-DD), -Consulta o -Buscar.' }
  # Eventos que son parte (directa o indirecta) de la Segunda Guerra Mundial (Q362), con fecha en el rango.
  $Consulta = @"
SELECT ?e ?eLabel ?fecha ?lugarLabel WHERE {
  ?e wdt:P361+ wd:Q362 .
  { ?e wdt:P585 ?fecha } UNION { ?e wdt:P580 ?fecha }
  FILTER(?fecha >= "$($Desde)T00:00:00Z"^^xsd:dateTime && ?fecha <= "$($Hasta)T23:59:59Z"^^xsd:dateTime)
  OPTIONAL { ?e wdt:P276 ?lugar }
  SERVICE wikibase:label { bd:serviceParam wikibase:language "es,en". }
} ORDER BY ?fecha LIMIT $Limite
"@
}

$u = 'https://query.wikidata.org/sparql?query=' + [uri]::EscapeDataString($Consulta)
$r = Invoke-RestMethod -Uri $u -Headers $ua
$vars = $r.head.vars
($vars -join "`t")
foreach ($fila in $r.results.bindings) {
  ($vars | ForEach-Object {
    $v = $fila.$_.value
    if ($v -match '^http://www\.wikidata\.org/entity/') { $v = $v -replace '^.*/', '' }
    if ($v -match '^\d{4}-\d\d-\d\dT00:00:00Z$') { $v = $v.Substring(0, 10) }
    $v
  }) -join "`t"
}
