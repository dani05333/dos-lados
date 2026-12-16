"""Las fronteras del frente Atlántico: game/data/fronteras_atlantico.json.

Europa sale de game/data/fronteras.json (De Groot) y África de las colonias de
tools/fronteras/frente_mediterraneo.py, con las mismas fechas. América, Groenlandia, Islandia y las
islas del Atlántico salen de los países de Natural Earth (admin 0, 1:50m, dominio público): casi
todas las fronteras de América de 1939 son las de hoy. Terranova (con el Labrador) era un dominio
británico aparte de Canadá: va recortado de Canadá con polígonos convexos, aproximado.

Uso:  python tools/fronteras/frente_atlantico.py <ne_50m_admin_0_countries.geojson>
Necesita solo Python.
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import frente_mediterraneo as med  # noqa: E402

DATOS = med.DATOS
# Dentro de la grilla del mapa (tools/mapa/frentes_mapa.py, frente «atlantico»).
med.CAJA = [(-100.45, -62.95), (31.45, -62.95), (31.45, 79.0), (-100.45, 79.0)]  # al norte de 79° ya no se ve
# Las tierras que empiezan al este de esto quedan fuera del dibujo y se botan enteras: recortarlas
# en la caja deja puentes sobre el corte que el juego no sabe rellenar.
ESTE_VISIBLE = 19.5
med.PASO_MINIMO = 0.15  # el mapa es más grande: un grado se ve más chico que en Europa
med.AREA_MINIMA = 0.03  # islitas del Ártico: no se alcanzan a ver
PASO_NORTE = (58.0, 0.35)  # al norte de esta latitud, los puntos más separados (fiordos de Canadá y Groenlandia)


def _simplificar(anillo, escala):
    resultado = []
    for p in anillo:
        paso = (PASO_NORTE[1] if p[1] > PASO_NORTE[0] else med.PASO_MINIMO) * escala
        if not resultado or ((p[0] - resultado[-1][0]) ** 2 + (p[1] - resultado[-1][1]) ** 2) ** 0.5 >= paso:
            resultado.append(p)
    return resultado


def se_cruza(anillo):
    """Si dos lados no vecinos del anillo se cortan (el juego no puede rellenar un anillo así)."""
    lados = list(zip(anillo, anillo[1:] + anillo[:1]))
    n = len(lados)
    # Los lados por casillas de un grado, para no comparar todos con todos.
    casillas = {}
    for i, (a, b) in enumerate(lados):
        for x in range(int(min(a[0], b[0]) // 1), int(max(a[0], b[0]) // 1) + 1):
            for y in range(int(min(a[1], b[1]) // 1), int(max(a[1], b[1]) // 1) + 1):
                casillas.setdefault((x, y), []).append(i)

    def lado(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])

    for indices in casillas.values():
        for k, i in enumerate(indices):
            for j in indices[k + 1:]:
                if abs(i - j) <= 1 or abs(i - j) == n - 1:
                    continue
                (a, b), (c, d) = lados[i], lados[j]
                if lado(a, b, c) * lado(a, b, d) < 0 and lado(c, d, a) * lado(c, d, b) < 0:
                    return True
    return False


def simplificar(anillo):
    """Como el del Mediterráneo, con puntos más separados al norte; si así se cruza, más juntos."""
    for escala in (1.0, 0.5, 0.25):
        resultado = _simplificar(anillo, escala)
        if not se_cruza(resultado):
            return resultado
    return anillo


med.simplificar = simplificar
_planos = med.planos


def planos(anillos, simple_ya=False):
    return _planos([a for a in anillos if a and min(p[0] for p in a) < ESTE_VISIBLE], simple_ya)


med.planos = planos
ISLANDIA_OCUPADA = "1940-05-10"  # los británicos desembarcan en Reikiavik

# id, nombre, color, rótulo [lat, lon] (None: al medio de la tierra más grande), países de Natural Earth.
ESTADOS = [
    ("us", "Estados Unidos", "#a9b98e", [38.0, -80.0], ["USA"]),
    ("ca", "Canadá", "#d6c39a", [52.0, -76.0], ["CAN"]),
    ("mx", "México", "#dccb9a", None, ["MEX"]),
    ("gt", "Guatemala", "#d8cfa8", None, ["GTM"]),
    ("hn", "Honduras", "#e0d4ac", None, ["HND"]),
    ("sv", "El Salvador", "#d4c69c", None, ["SLV"]),
    ("ni", "Nicaragua", "#d9cda2", None, ["NIC"]),
    ("cr", "Costa Rica", "#e2d7b0", None, ["CRI"]),
    ("pa", "Panamá", "#d5c8a0", None, ["PAN"]),
    ("cu", "Cuba", "#d9cca3", None, ["CUB"]),
    ("ht", "Haití", "#d4c79e", None, ["HTI"]),
    ("do", "República Dominicana", "#e0d5ae", None, ["DOM"]),
    ("co", "Colombia", "#d7c69a", None, ["COL"]),
    ("ve", "Venezuela", "#e1d3a8", None, ["VEN"]),
    ("ec", "Ecuador", "#d3c8a2", None, ["ECU"]),
    ("pe", "Perú", "#dccd9f", None, ["PER"]),
    ("bo", "Bolivia", "#e3d8b4", None, ["BOL"]),
    ("br", "Brasil", "#b9c49a", [-10.0, -50.0], ["BRA"]),
    ("py", "Paraguay", "#d8cba0", None, ["PRY"]),
    ("uy", "Uruguay", "#e2d6ae", None, ["URY"]),
    ("ar", "Argentina", "#c9cfb4", [-36.0, -65.0], ["ARG"]),
    ("cl", "Chile", "#d6bd98", [-30.0, -70.6], ["CHL"]),
]
ISLANDIA = ("is", "Islandia", "#cfd3c2", None, ["ISL"])
# Colonias de América y del Atlántico, del color de su metrópoli aclarado.
COLONIAS = [
    ("groenlandia", "Groenlandia", "dk", [72.0, -40.0], ["GRL"]),
    ("belice", "Honduras británica", "gb", None, ["BLZ"]),
    ("guayana_gb", "Guayana británica", "gb", None, ["GUY"]),
    ("jamaica", "Jamaica", "gb", None, ["JAM", "CYM"]),
    ("bahamas", "Bahamas", "gb", None, ["BHS", "TCA"]),
    ("trinidad", "Trinidad", "gb", None, ["TTO"]),
    ("antillas_gb", "Antillas británicas", "gb", None, ["BRB", "ATG", "DMA", "LCA", "VCT", "GRD", "KNA", "MSR", "AIA", "VGB"]),
    ("bermudas", "Bermudas", "gb", None, ["BMU"]),
    ("malvinas", "Malvinas", "gb", None, ["FLK"]),
    ("georgias", "Georgias del Sur", "gb", None, ["SGS"]),
    ("santa_elena", "Santa Elena", "gb", None, ["SHN"]),
    ("surinam", "Surinam", "nl", None, ["SUR"]),
    ("curazao", "Curazao", "nl", None, ["CUW", "ABW", "SXM"]),
    ("puerto_rico", "Puerto Rico", "us", None, ["PRI", "VIR"]),
    ("cabo_verde", "Cabo Verde", "pt", None, ["CPV"]),
    ("san_pedro", "San Pedro y Miquelón", "fr", None, ["SPM"]),
]
# Pedazos de un país de hoy: (id, nombre, manda, país, prueba de cada isla o tierra).
PEDAZOS = [
    ("guayana_fr", "Guayana francesa", "fr", "FRA", lambda lon, lat: lon < -40 and lat < 8),
    ("antillas_fr", "Antillas francesas", "fr", "FRA", lambda lon, lat: lon < -40 and 12 < lat < 20),
    ("azores", "Azores", "pt", "PRT", lambda lon, lat: lon < -20),
]
# Terranova y el Labrador, sacados de Canadá con polígonos convexos (aproximados).
TERRANOVA = [
    [(-59.6, 47.0), (-52.4, 46.4), (-52.4, 50.5), (-55.4, 51.9), (-57.2, 51.9), (-59.6, 48.7)],
    [(-57.1, 51.4), (-55.0, 52.0), (-55.0, 58.0), (-64.5, 60.6), (-67.4, 55.0), (-67.3, 53.2), (-63.8, 52.0)],
]


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    paises = {f["properties"]["ADM0_A3"]: f["geometry"] for f in json.loads(Path(sys.argv[1]).read_text())["features"]}
    europa = json.loads((DATOS / "fronteras.json").read_text())
    colores = {}
    for foto in europa["estados"]:
        for r in foto["regiones"]:
            if r["id"] == r["manda"] and not r.get("ocupado"):
                colores.setdefault(r["id"], r["color"])
    colores.update({id_: color for id_, _, color, _, _ in med.ESTADOS + ESTADOS})

    def region(id_, nombre, manda, rotulo, poligonos, color, ocupado):
        return {"id": id_, "nombre": nombre, "manda": manda, "ocupado": ocupado, "color": color,
                "rotulo": rotulo or med.centro(poligonos), "poligonos": poligonos}

    def de_paises(codigos):
        return med.planos(med.disolver([a for c in codigos for a in med.anillos_de(paises, c)]))

    def de_pedazo(codigo, prueba):
        anillos = [a for a in med.anillos_de(paises, codigo)
                   if prueba(sum(p[0] for p in a) / len(a), sum(p[1] for p in a) / len(a))]
        return med.planos(anillos)

    # Lo que no cambia de foto en foto.
    fijas = [region(id_, nombre, id_, rotulo, de_paises(codigos), color, False)
             for id_, nombre, color, rotulo, codigos in med.ESTADOS + ESTADOS]
    fijas = [r for r in fijas if r["poligonos"]]
    for id_, nombre, manda, codigo, lat_max in med.ISLAS:
        islas = med.planos(a for a in med.anillos_de(paises, codigo) if max(p[1] for p in a) < lat_max)
        fijas.append(region(id_, nombre, manda, None, islas, colores[manda], False))
    canada = med.anillos_de(paises, "CAN")
    terranova = med.planos(med.recortar_convexo(a, c) for c in TERRANOVA for a in canada)
    islandia = de_paises(ISLANDIA[4])

    estados = []
    for foto in europa["estados"]:
        regiones = []
        for r in foto["regiones"]:
            r = dict(r)
            # Lo que queda fuera de la grilla del mapa se aplastaría contra su borde: se recorta.
            r["poligonos"] = med.planos((list(zip(p[0::2], p[1::2])) for p in r["poligonos"]), simple_ya=True)
            if r["poligonos"]:
                regiones.append(r)
        # Tras el armisticio de junio de 1940, las colonias francesas obedecen a Vichy.
        vichy = any(r["id"] == "vi" for r in foto["regiones"])

        def dueno(manda):
            return "vi" if manda == "fr" and vichy else manda

        for id_, nombre, manda, rotulo, codigos in med.COLONIAS + COLONIAS:
            poligonos = de_paises(codigos)
            if poligonos:
                regiones.append(region(id_, nombre, dueno(manda), rotulo, poligonos, med.aclarar(colores[dueno(manda)]), True))
        for id_, nombre, manda, codigo, prueba in PEDAZOS:
            regiones.append(region(id_, nombre, dueno(manda), None, de_pedazo(codigo, prueba),
                                   med.aclarar(colores[dueno(manda)]), True))
        regiones += fijas
        for id_, nombre, manda, rotulo, codigo, convexo in med.RECORTES:
            poligonos = med.planos(med.recortar_convexo(a, convexo) for a in med.anillos_de(paises, codigo))
            if poligonos:
                regiones.append(region(id_, nombre, manda, rotulo, poligonos, med.aclarar(colores[manda]), True))
        # Va después de Canadá para quedar encima.
        regiones.append(region("terranova", "Terranova", "gb", [48.8, -56.0], terranova, med.aclarar(colores["gb"]), True))
        if foto["fecha"] >= ISLANDIA_OCUPADA:
            regiones.append(region("is", "Islandia (ocupada)", "gb", None, islandia, med.aclarar(colores["gb"]), True))
        else:
            regiones.append(region(ISLANDIA[0], ISLANDIA[1], "is", None, islandia, ISLANDIA[2], False))
        estados.append({"fecha": foto["fecha"], "nombre": foto["nombre"], "regiones": regiones})

    salida = {
        "fuente": europa["fuente"] + " África, América y las islas: Natural Earth admin 0 (dominio público), agrupado en las colonias y estados de 1939.",
        "nota": "Generado con tools/fronteras/frente_atlantico.py: no editar a mano. Europa es la de fronteras.json, con las mismas fechas, "
                "y África la de fronteras_mediterraneo.json. Terranova (con el Labrador) se recorta de Canadá con rectas, aproximado. "
                "Islandia pasa a manos británicas desde mayo de 1940. «rotulo» es [latitud, longitud].",
        "estados": estados,
    }
    (DATOS / "fronteras_atlantico.json").write_text(json.dumps(salida, ensure_ascii=False, separators=(",", ":")))
    print(f"Listo: {len(estados)} fotos, {len(estados[-1]['regiones'])} regiones en la última")


if __name__ == "__main__":
    main()
