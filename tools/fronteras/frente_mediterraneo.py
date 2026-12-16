"""Las fronteras del frente Mediterráneo y África: game/data/fronteras_mediterraneo.json.

Europa sale tal cual de game/data/fronteras.json (De Groot, ver tools/fronteras/fronteras.js), con
las mismas fechas. África y Medio Oriente salen de los países de Natural Earth (admin 0, 1:50m,
dominio público), agrupados a mano en las colonias y estados de 1939: casi todas las fronteras
coloniales de África siguen siendo las de hoy. Turquía se cambia por la de Natural Earth (la de
De Groot se corta en el meridiano 42) y la Unión Soviética se completa al este de ese meridiano.

Uso:  python tools/fronteras/frente_mediterraneo.py <ne_50m_admin_0_countries.geojson>
Necesita solo Python.
"""
import json
import sys
from collections import defaultdict
from pathlib import Path

DATOS = Path(__file__).resolve().parents[2] / "game" / "data"
PASO_MINIMO = 0.1     # grados entre puntos seguidos de una frontera (a zoom máximo, unos 13 px)
AREA_MINIMA = 0.01    # grados cuadrados: islas más chicas no se dibujan
CORTE_DE_GROOT = 42.0  # De Groot no pasa de este meridiano
CAJA = [(-20.95, -37.95), (58.95, -37.95), (58.95, 60.95), (-20.95, 60.95)]  # dentro de la grilla del mapa (frentes_mapa.py)
PAPEL = (0xEF, 0xE6, 0xCC)

# id, nombre, manda, rótulo [lat, lon] (None: al medio de la tierra más grande), países de Natural Earth.
# «manda» es quién gobierna: las colonias van del color de su metrópoli, aclarado.
COLONIAS = [
    ("marruecos_fr", "Marruecos francés", "fr", [32.2, -6.6], ["MAR"]),
    ("sahara_es", "Sáhara español", "es", [24.6, -13.4], ["SAH"]),
    ("argelia", "Argelia", "fr", [29.5, 2.6], ["DZA"]),
    ("tunez", "Túnez", "fr", [34.0, 9.4], ["TUN"]),
    ("libia", "Libia", "it", [27.3, 17.5], ["LBY"]),
    ("sudan", "Sudán angloegipcio", "gb", [14.5, 30.0], ["SDN", "SDS"]),
    ("aoi", "África Oriental Italiana", "it", [8.0, 41.5], ["ETH", "ERI", "SOM"]),
    ("somalia_gb", "Somalia británica", "gb", None, ["SOL"]),
    ("somalia_fr", "Somalia francesa", "fr", None, ["DJI"]),
    ("aof", "África Occidental Francesa", "fr", [17.5, -3.5], ["SEN", "MRT", "MLI", "GIN", "CIV", "BFA", "NER", "BEN"]),
    ("aef", "África Ecuatorial Francesa", "fr", [8.5, 19.5], ["TCD", "CAF", "COG", "GAB"]),
    ("camerun", "Camerún", "fr", None, ["CMR"]),
    ("togo", "Togo", "fr", None, ["TGO"]),
    ("gambia", "Gambia", "gb", None, ["GMB"]),
    ("sierra_leona", "Sierra Leona", "gb", None, ["SLE"]),
    ("costa_de_oro", "Costa de Oro", "gb", None, ["GHA"]),
    ("nigeria", "Nigeria", "gb", None, ["NGA"]),
    ("guinea_pt", "Guinea portuguesa", "pt", None, ["GNB"]),
    ("guinea_es", "Guinea española", "es", None, ["GNQ"]),
    ("santo_tome", "Santo Tomé", "pt", None, ["STP"]),
    ("congo_be", "Congo belga", "be", [-3.0, 23.5], ["COD", "RWA", "BDI"]),
    ("angola", "Angola", "pt", None, ["AGO"]),
    ("mozambique", "Mozambique", "pt", None, ["MOZ"]),
    ("kenia", "Kenia", "gb", None, ["KEN"]),
    ("uganda", "Uganda", "gb", None, ["UGA"]),
    ("tanganica", "Tanganica", "gb", None, ["TZA"]),
    ("nyasalandia", "Nyasalandia", "gb", None, ["MWI"]),
    ("rodesia_n", "Rodesia del Norte", "gb", None, ["ZMB"]),
    ("rodesia_s", "Rodesia del Sur", "gb", None, ["ZWE"]),
    ("bechuanalandia", "Bechuanalandia", "gb", None, ["BWA"]),
    ("basutolandia", "Basutolandia", "gb", None, ["LSO"]),
    ("suazilandia", "Suazilandia", "gb", None, ["SWZ"]),
    ("sudoeste", "África del Sudoeste", "za", None, ["NAM"]),
    ("madagascar", "Madagascar", "fr", None, ["MDG", "COM"]),
    ("palestina", "Palestina", "gb", None, ["ISR", "PSX"]),
    ("transjordania", "Transjordania", "gb", None, ["JOR"]),
    ("siria", "Siria y Líbano", "fr", [35.0, 38.3], ["SYR", "LBN"]),
    ("oman", "Mascate y Omán", "gb", None, ["OMN"]),
    ("tregua", "Estados de la Tregua", "gb", None, ["ARE"]),
    ("catar", "Catar", "gb", None, ["QAT"]),
    ("barein", "Baréin", "gb", None, ["BHR"]),
    ("kuwait", "Kuwait", "gb", None, ["KWT"]),
]
# Estados con su propio color.
ESTADOS = [
    ("eg", "Egipto", "#d8c48e", [26.5, 29.5], ["EGY"]),
    ("iq", "Irak", "#d6cba4", [33.0, 43.5], ["IRQ"]),
    ("sa", "Arabia Saudí", "#e3d6ad", [24.0, 45.0], ["SAU"]),
    ("ye", "Yemen", "#ddd0a8", [15.6, 44.2], ["YEM"]),
    ("ir", "Irán", "#d2c59c", [32.5, 54.0], ["IRN"]),
    ("lr", "Liberia", "#dccfa6", None, ["LBR"]),
    ("za", "Unión Sudafricana", "#c9b896", [-30.0, 24.0], ["ZAF"]),
]
# Partes que no son un país de hoy: se recortan con un polígono convexo y van encima.
RECORTES = [
    # La zona española del norte de Marruecos (aproximada con rectas).
    ("marruecos_es", "Marruecos español", "es", None, "MAR",
     [(-7.0, 34.9), (-4.5, 34.75), (-2.3, 35.05), (-2.3, 36.5), (-7.0, 36.5)]),
    # El protectorado de Adén, al sur y al este del reino de Yemen (aproximado).
    ("aden", "Protectorado de Adén", "gb", [15.3, 48.5], "YEM",
     [(43.4, 12.6), (47.5, 17.0), (53.5, 17.0), (53.5, 12.0), (43.4, 12.0)]),
]
# Islas de países que De Groot corta por el sur.
ISLAS = [
    ("canarias", "Canarias", "es", "ESP", 30.0),
    ("madeira", "Madeira", "pt", "PRT", 34.0),
]
SOVIETICOS = ["RUS", "GEO", "ARM", "AZE", "KAZ", "TKM", "UZB"]


def area(anillo):
    return sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(anillo, anillo[1:] + anillo[:1])) / 2.0


def anillos_de(paises, codigo):
    """Los bordes de afuera de un país, en sentido antihorario, sin repetir el primer punto."""
    resultado = []
    geometria = paises[codigo]
    poligonos = [geometria["coordinates"]] if geometria["type"] == "Polygon" else geometria["coordinates"]
    for poligono in poligonos:
        anillo = [(round(p[0], 6), round(p[1], 6)) for p in poligono[0]]
        if anillo[0] == anillo[-1]:
            anillo = anillo[:-1]
        if area(anillo) < 0:
            anillo.reverse()
        resultado.append(anillo)
    return resultado


def disolver(anillos):
    """Une países vecinos: los lados que comparten (en sentido contrario) se borran."""
    lados = {}
    for anillo in anillos:
        for a, b in zip(anillo, anillo[1:] + anillo[:1]):
            if (b, a) in lados:
                del lados[(b, a)]
            else:
                lados[(a, b)] = True
    siguientes = defaultdict(list)
    for a, b in lados:
        siguientes[a].append(b)
    resultado = []
    while siguientes:
        inicio = next(iter(siguientes))
        anillo = [inicio]
        actual = inicio
        while True:
            proximo = siguientes[actual].pop()
            if not siguientes[actual]:
                del siguientes[actual]
            if proximo == inicio:
                break
            anillo.append(proximo)
            actual = proximo
            if actual not in siguientes:
                break
        if len(anillo) >= 3:
            resultado.append(anillo)
    return resultado


def recortar_convexo(anillo, convexo):
    """Sutherland-Hodgman: lo de «anillo» que queda dentro del polígono convexo (antihorario)."""
    if area(convexo) < 0:
        convexo = list(reversed(convexo))
    puntos = anillo
    for c1, c2 in zip(convexo, convexo[1:] + convexo[:1]):
        if not puntos:
            break

        def adentro(p):
            return (c2[0] - c1[0]) * (p[1] - c1[1]) - (c2[1] - c1[1]) * (p[0] - c1[0]) >= 0

        def cruce(a, b):
            d1 = (c2[0] - c1[0]) * (a[1] - c1[1]) - (c2[1] - c1[1]) * (a[0] - c1[0])
            d2 = (c2[0] - c1[0]) * (b[1] - c1[1]) - (c2[1] - c1[1]) * (b[0] - c1[0])
            t = d1 / (d1 - d2)
            return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)

        salida = []
        previo = puntos[-1]
        for p in puntos:
            if adentro(p):
                if not adentro(previo):
                    salida.append(cruce(previo, p))
                salida.append(p)
            elif adentro(previo):
                salida.append(cruce(previo, p))
            previo = p
        puntos = salida
    return puntos


def al_este_de(anillo, lon):
    caja = [(lon, -90.0), (90.0, -90.0), (90.0, 90.0), (lon, 90.0)]
    return recortar_convexo(anillo, caja)


def simplificar(anillo):
    resultado = []
    for p in anillo:
        if not resultado or ((p[0] - resultado[-1][0]) ** 2 + (p[1] - resultado[-1][1]) ** 2) ** 0.5 >= PASO_MINIMO:
            resultado.append(p)
    return resultado


def planos(anillos, simple_ya=False):
    """A la forma de fronteras.json: [lon, lat, lon, lat, ...] con dos decimales.
    «simple_ya»: los de De Groot ya vienen simplificados (simplificarlos otra vez los puede cruzar)."""
    salida = []
    for anillo in anillos:
        simple = recortar_convexo(anillo, CAJA)
        if not simple_ya:
            simple = simplificar(simple)
        if len(simple) >= 3 and abs(area(simple)) >= AREA_MINIMA:
            salida.append([round(v, 2) for p in simple for v in p])
    return salida


def centro(planos_):
    """[lat, lon] del medio de la tierra más grande."""
    mayor = max(planos_, key=lambda p: abs(area(list(zip(p[0::2], p[1::2])))))
    puntos = list(zip(mayor[0::2], mayor[1::2]))
    a = area(puntos)
    cx = sum((p[0] + q[0]) * (p[0] * q[1] - q[0] * p[1]) for p, q in zip(puntos, puntos[1:] + puntos[:1])) / (6 * a)
    cy = sum((p[1] + q[1]) * (p[0] * q[1] - q[0] * p[1]) for p, q in zip(puntos, puntos[1:] + puntos[:1])) / (6 * a)
    return [round(cy, 2), round(cx, 2)]


def aclarar(color, cuanto=0.45):
    c = [int(color[i:i + 2], 16) for i in (1, 3, 5)]
    return "#" + "".join(f"{round(v + (p - v) * cuanto):02x}" for v, p in zip(c, PAPEL))


def bordes_sin_corte(plano):
    """Las líneas de frontera de un polígono, sin los lados que caen en el corte del meridiano 42."""
    puntos = list(zip(plano[0::2], plano[1::2]))
    lineas, actual = [], []
    for a, b in zip(puntos, puntos[1:] + puntos[:1]):
        en_corte = a[0] >= CORTE_DE_GROOT - 0.005 and b[0] >= CORTE_DE_GROOT - 0.005 and abs(a[0] - b[0]) < 0.01
        if en_corte:
            if len(actual) >= 2:
                lineas.append(actual)
            actual = []
            continue
        if not actual:
            actual = [a]
        actual.append(b)
    if len(actual) >= 2:
        lineas.append(actual)
    # Si la primera y la última se tocan, son una sola.
    if len(lineas) >= 2 and lineas[0][0] == lineas[-1][-1]:
        lineas[0] = lineas.pop() + lineas[0][1:]
    return [[v for p in linea for v in p] for linea in lineas]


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
    colores.update({id_: color for id_, _, color, _, _ in ESTADOS})

    def region(id_, nombre, manda, rotulo, poligonos, color, ocupado):
        return {"id": id_, "nombre": nombre, "manda": manda, "ocupado": ocupado, "color": color,
                "rotulo": rotulo or centro(poligonos), "poligonos": poligonos}

    turquia = planos(disolver(anillos_de(paises, "TUR")))
    sovietico_este = planos(al_este_de(a, CORTE_DE_GROOT) for a in disolver(
        [a for c in SOVIETICOS for a in anillos_de(paises, c)]))
    fijas = [region(id_, nombre, id_, rotulo, planos(disolver([a for c in codigos for a in anillos_de(paises, c)])), color, False)
             for id_, nombre, color, rotulo, codigos in ESTADOS]
    for id_, nombre, manda, codigo, lat_max in ISLAS:
        islas = planos(a for a in anillos_de(paises, codigo) if max(p[1] for p in a) < lat_max)
        fijas.append(region(id_, nombre, manda, None, islas, colores[manda], False))

    estados = []
    for foto in europa["estados"]:
        regiones = []
        for r in foto["regiones"]:
            r = dict(r)
            if r["id"] == "tr":
                r["poligonos"] = turquia
            else:
                # Lo que queda fuera de la grilla del mapa se aplastaría contra su borde: se recorta.
                r["poligonos"] = planos((list(zip(p[0::2], p[1::2])) for p in r["poligonos"]), simple_ya=True)
            if r["id"] == "su":
                r["poligonos"] = r["poligonos"] + sovietico_este
                r["bordes"] = [b for p in r["poligonos"] for b in bordes_sin_corte(p)]
            if r["poligonos"]:
                regiones.append(r)
        # Tras el armisticio de junio de 1940, las colonias francesas obedecen a Vichy.
        vichy = any(r["id"] == "vi" for r in foto["regiones"])
        for id_, nombre, manda, rotulo, codigos in COLONIAS:
            if manda == "fr" and vichy:
                manda = "vi"
            poligonos = planos(disolver([a for c in codigos for a in anillos_de(paises, c)]))
            regiones.append(region(id_, nombre, manda, rotulo, poligonos, aclarar(colores[manda]), True))
        regiones += fijas
        for id_, nombre, manda, rotulo, codigo, convexo in RECORTES:
            poligonos = planos(recortar_convexo(a, convexo) for a in anillos_de(paises, codigo))
            regiones.append(region(id_, nombre, manda, rotulo, poligonos, aclarar(colores[manda]), True))
        estados.append({"fecha": foto["fecha"], "nombre": foto["nombre"], "regiones": regiones})

    salida = {
        "fuente": europa["fuente"] + " África y Medio Oriente: Natural Earth admin 0 (dominio público), agrupado en las colonias y estados de 1939.",
        "nota": "Generado con tools/fronteras/frente_mediterraneo.py: no editar a mano. Europa es la de fronteras.json, con las mismas fechas. "
                "En África las fronteras de 1939 se arman con los países de hoy: el Camerún y el Togo británicos quedan dentro de los franceses, "
                "y la zona española de Marruecos y el protectorado de Adén van aproximados con rectas. «bordes», si está, son las líneas de "
                "frontera de la región (sin el corte del meridiano 42). «rotulo» es [latitud, longitud].",
        "estados": estados,
    }
    (DATOS / "fronteras_mediterraneo.json").write_text(json.dumps(salida, ensure_ascii=False, separators=(",", ":")))
    print(f"Listo: {len(estados)} fotos, {len(estados[-1]['regiones'])} regiones en la última")


if __name__ == "__main__":
    main()
