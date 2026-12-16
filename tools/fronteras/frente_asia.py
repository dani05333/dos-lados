"""Las fronteras del frente de China y Asia: game/data/fronteras_asia.json.

Salen de los países de Natural Earth (admin 0, 1:50m, dominio público), agrupados en los estados,
colonias y protectorados de la época, como en tools/fronteras/frente_pacifico.py (de ahí salen
Manchukuo, Karafuto y las Kuriles). Lo que no coincide con un país de hoy va recortado con polígonos
convexos, aproximado: la China ocupada por Japón (que era más bien una red de ciudades y vías de
tren) y Tuvá, que fue una república aparte, satélite de la Unión Soviética, hasta 1944. El Tíbet,
que en la práctica se gobernaba solo, queda dentro de China, como en los mapas de entonces.

La primera foto es la del 7 de julio de 1937, el día del puente de Marco Polo, cuando empieza la
guerra entre China y Japón: Japón ya tiene Manchukuo y nada más de China. Las otras tienen las
fechas de las de Europa (fronteras.json), para que el mapa cambie igual al pasar de un frente a
otro; para entonces Japón ya ocupa el norte, el Yangtsé hasta Wuhan, Cantón y Hainan.

Uso:  python tools/fronteras/frente_asia.py <ne_50m_admin_0_countries.geojson>
Necesita solo Python.
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import frente_mediterraneo as med  # noqa: E402
import frente_pacifico as pac  # noqa: E402
from frente_atlantico import se_cruza  # noqa: E402

DATOS = med.DATOS
# Dentro de la grilla del mapa (tools/mapa/frentes_mapa.py, frente «asia»): la envoltura de los
# nudos que caen en el dibujo o a menos de 50 pixeles de él. Más afuera la deformación se estira y
# los anillos se pueden cruzar en el dibujo.
CAJA = [(34.6, 76.5), (61.5, -13.4), (117.0, -14.9), (132.0, -14.9), (190.5, 67.5),
        (121.5, 81.0), (111.0, 82.4), (73.5, 82.4), (34.6, 78.0)]
PASO_MINIMO = 0.12
AREA_MINIMA = 0.004
MARGEN_DIBUJO = 20  # pixeles: una tierra que cae entera fuera del dibujo (más este margen) se bota
INICIO = ("1937-07-07", "7 de julio de 1937")

# id, nombre, color, rótulo [lat, lon] (None: al medio de la tierra más grande), países de Natural Earth.
# Los colores de los que también están en el Pacífico o en Europa son los mismos.
ESTADOS = [
    ("jp", "Japón", "#d29380", [36.6, 138.6], ["JPN"]),
    ("cn", "China", "#dbb862", [33.0, 104.0], ["CHN"]),
    ("su", "Unión Soviética", "#c08f6e", [60.0, 95.0], ["RUS", "KAZ", "UZB", "TKM", "KGZ", "TJK"]),
    ("mn", "Mongolia", "#d3c592", [46.8, 103.0], ["MNG"]),
    ("th", "Tailandia", "#d6c7a0", None, ["THA"]),
    ("af", "Afganistán", "#d9cba0", None, ["AFG"]),
    ("np", "Nepal", "#d8c99c", None, ["NPL"]),
    ("bt", "Bután", "#dccea4", None, ["BTN"]),
    ("ir", "Irán", "#d2c59c", [32.5, 54.0], ["IRN"]),
    ("au", "Australia", "#aab0c8", [-21.0, 135.5], ["AUS"]),
]
# (id, nombre, manda, rótulo, países): del color de su metrópoli aclarado.
COLONIAS = [
    ("india", "India británica", "gb", [23.0, 79.0], ["IND", "PAK", "BGD"]),
    ("birmania", "Birmania", "gb", [21.5, 96.0], ["MMR"]),
    ("ceilan", "Ceilán", "gb", None, ["LKA"]),
    ("corea", "Corea", "jp", [38.6, 127.4], ["KOR", "PRK"]),
    ("formosa", "Formosa", "jp", None, ["TWN"]),
    ("filipinas", "Filipinas", "us", None, ["PHL"]),
    ("indias_nl", "Indias Orientales Neerlandesas", "nl", [-2.0, 121.0], ["IDN"]),
    ("timor_pt", "Timor portugués", "pt", None, ["TLS"]),
    ("macao", "Macao", "pt", None, ["MAC"]),
    ("hong_kong", "Hong Kong", "gb", None, ["HKG"]),
    ("indochina", "Indochina francesa", "fr", None, ["VNM", "LAO", "KHM"]),
    ("papua", "Papúa y Nueva Guinea", "au", None, ["PNG"]),
    ("mandato_jp", "Mandato del Pacífico Sur", "jp", [9.0, 147.0], ["PLW", "FSM", "MHL", "MNP"]),
    ("guam", "Guam", "us", None, ["GUM"]),
]
COLORES_METROPOLIS = pac.COLORES_METROPOLIS
ACLARE_COLONIA = pac.ACLARE_COLONIA

# Lo que Japón ocupaba de China desde fines de 1938: lo del Pacífico (el norte y el Yangtsé hasta
# Wuhan) más Cantón (octubre de 1938) y Hainan (febrero de 1939).
CHINA_OCUPADA = pac.CHINA_OCUPADA + [
    [(112.6, 22.3), (114.4, 22.3), (114.6, 23.6), (113.6, 24.0), (112.6, 23.4)],  # Cantón y el delta del río de las Perlas
    [(108.4, 18.0), (111.2, 18.0), (111.2, 20.3), (108.4, 20.3)],  # Hainan
]
TUVA = [(88.8, 50.6), (91.5, 49.8), (98.3, 50.0), (99.3, 51.6), (97.5, 53.5), (94.0, 53.9),
        (90.0, 52.6), (88.8, 51.4)]


class Dibujo(pac.Dibujo):
    """Como el del Pacífico, con la grilla de mapa_fondo_asia.json."""

    def __init__(self):
        datos = json.loads((DATOS / "mapa_fondo_asia.json").read_text())
        g = datos["grilla"]
        self.oeste, self.sur, self.paso = g["oeste"], g["sur"], g["paso"]
        self.columnas, self.filas = g["columnas"], g["filas"]
        self.nudos = datos["nudos"]
        x0, y0, x1, y1 = datos["marco"]
        self.marco = (x0 - MARGEN_DIBUJO, y0 - MARGEN_DIBUJO, x1 + MARGEN_DIBUJO, y1 + MARGEN_DIBUJO)

    def se_ve(self, anillo):
        """Si la caja del anillo en el dibujo toca el marco (la Unión Soviética lo cruza entero)."""
        pixeles = [self.pixel(lon, lat) for lon, lat in anillo]
        x0, y0, x1, y1 = self.marco
        return (min(p[0] for p in pixeles) <= x1 and max(p[0] for p in pixeles) >= x0
                and min(p[1] for p in pixeles) <= y1 and max(p[1] for p in pixeles) >= y0)

    def se_cruza_dibujado(self, anillo):
        return se_cruza([self.pixel(lon, lat) for lon, lat in anillo])


DIBUJO = None


def simplificar(anillo):
    resultado = []
    for p in anillo:
        if not resultado or ((p[0] - resultado[-1][0]) ** 2 + (p[1] - resultado[-1][1]) ** 2) ** 0.5 >= PASO_MINIMO:
            resultado.append(p)
    return resultado


def densificar(anillo, paso=1.0):
    """Parte los lados largos (los de los recortes): el juego dibuja rectos los lados en pixeles, y
    un lado largo derecho en grados se curva en el dibujo y puede cruzar la costa vecina."""
    salida = []
    for a, b in zip(anillo, anillo[1:] + anillo[:1]):
        salida.append(a)
        n = int(max(abs(b[0] - a[0]), abs(b[1] - a[1])) / paso)
        for k in range(1, n + 1):
            salida.append((a[0] + (b[0] - a[0]) * k / (n + 1), a[1] + (b[1] - a[1]) * k / (n + 1)))
    return salida


def redondear(anillo):
    """Con dos decimales, sin puntos repetidos seguidos (el juego no sabe rellenar eso)."""
    salida = []
    for p in anillo:
        q = (round(p[0], 2), round(p[1], 2))
        if not salida or q != salida[-1]:
            salida.append(q)
    while len(salida) > 1 and salida[0] == salida[-1]:
        salida.pop()
    return salida


PROBLEMAS = []


def disolver_recortes(anillos, convexos):
    """Lo de «anillos» dentro de cada convexo, con los recortes vecinos unidos. Se redondea antes de
    unir: el mismo cruce con la costa, calculado desde los dos lados de la recta, difiere en el
    último decimal."""
    partes = [[(round(p[0], 6), round(p[1], 6)) for p in r] for c in convexos for a in anillos for r in pac.recortar(a, c)]
    return med.disolver([redondear_6(r) for r in partes])


def redondear_6(anillo):
    salida = []
    for p in anillo:
        if not salida or p != salida[-1]:
            salida.append(p)
    while len(salida) > 1 and salida[0] == salida[-1]:
        salida.pop()
    return salida


def planos(anillos, nombre=""):
    """A la forma de fronteras.json, recortado en anillos simples dentro de la caja y sin lo que cae
    fuera del dibujo."""
    salida = []
    for anillo in (parte for a in anillos for parte in pac.partir_pellizcos(list(a))):
        for recortado in pac.recortar(anillo, CAJA):
            if len(recortado) < 3 or not DIBUJO.se_ve(recortado):
                continue
            simple = simplificar(recortado)
            if len(simple) >= 3 and se_cruza(simple):
                simple = recortado
            listo = redondear(densificar(simple))
            if se_cruza(listo) or DIBUJO.se_cruza_dibujado(listo):
                listo = redondear(simple)
            for parte in pac.partir_pellizcos(listo):
                if len(parte) >= 3 and abs(med.area(parte)) >= AREA_MINIMA and DIBUJO.se_ve(parte):
                    if DIBUJO.se_cruza_dibujado(parte):
                        PROBLEMAS.append(nombre)
                    salida.append([v for p in parte for v in p])
    return salida


def main():
    global DIBUJO
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    DIBUJO = Dibujo()
    paises = {f["properties"]["ADM0_A3"]: f["geometry"] for f in json.loads(Path(sys.argv[1]).read_text())["features"]}

    def anillos(codigo):
        return pac.coser_meridiano([pac.a_360(a) for a in med.anillos_de(paises, codigo)])

    def medio(anillo):
        return sum(p[0] for p in anillo) / len(anillo), sum(p[1] for p in anillo) / len(anillo)

    colores = dict(COLORES_METROPOLIS)
    colores.update({id_: color for id_, _, color, _, _ in ESTADOS})

    def region(id_, nombre, manda, rotulo, poligonos, color, ocupado):
        return {"id": id_, "nombre": nombre, "manda": manda, "ocupado": ocupado, "color": color,
                "rotulo": rotulo or med.centro(poligonos), "poligonos": poligonos}

    rusia = anillos("RUS")
    kuriles = [a for a in rusia if pac.es_kuril(*medio(a)) and abs(med.area(a)) < 3.0]
    rusia = [a for a in rusia if not (pac.es_kuril(*medio(a)) and abs(med.area(a)) < 3.0)]

    fijas = []
    for id_, nombre, color, rotulo, codigos in ESTADOS:
        if id_ == "su":
            otros = [a for c in codigos[1:] for a in anillos(c)]
            poligonos = planos(med.disolver(rusia + otros), nombre)
        elif id_ == "jp":
            poligonos = planos(med.disolver(anillos("JPN")) + kuriles, nombre)
        else:
            poligonos = planos(med.disolver([a for c in codigos for a in anillos(c)]), nombre)
        if poligonos:
            fijas.append(region(id_, nombre, id_, rotulo, poligonos, color, False))
    for id_, nombre, manda, rotulo, codigos in COLONIAS:
        poligonos = planos(med.disolver([a for c in codigos for a in anillos(c)]), nombre)
        if poligonos:
            fijas.append(region(id_, nombre, manda, rotulo, poligonos, med.aclarar(colores[manda], ACLARE_COLONIA), True))
    pedazos = {}
    for id_, nombre, manda, rotulo, codigo, prueba in pac.PEDAZOS:
        if id_ in ("alaska", "hawai"):
            continue
        elegidos = [a for a in anillos(codigo) if prueba(*medio(a))]
        if id_ in pedazos:
            pedazos[id_]["anillos"] += elegidos
        else:
            pedazos[id_] = {"nombre": nombre, "manda": manda, "rotulo": rotulo, "anillos": elegidos}
    for id_, p in pedazos.items():
        poligonos = planos(p["anillos"], p["nombre"])
        if poligonos:
            fijas.append(region(id_, p["nombre"], p["manda"], p["rotulo"], poligonos, med.aclarar(colores[p["manda"]], ACLARE_COLONIA), True))
    # Los recortes van al final para quedar encima de China y de la Unión Soviética.
    china = anillos("CHN")
    # Los recortes de un mismo pedazo se disuelven: si no, se ve la recta que los separa.
    manchukuo = planos(disolver_recortes(china, pac.MANCHUKUO), "Manchukuo")
    karafuto = planos((r for a in rusia for r in pac.recortar(a, pac.KARAFUTO)), "Karafuto")
    tuva = planos((r for a in rusia for r in pac.recortar(a, TUVA)), "Tuvá")
    ocupada = planos(disolver_recortes(china, CHINA_OCUPADA), "China ocupada")
    encima = [
        region("tuva", "Tuvá", "su", [51.7, 94.5], tuva, med.aclarar(colores["su"], 0.3), True),
        region("manchukuo", "Manchukuo", "jp", [45.5, 126.0], manchukuo, med.aclarar(colores["jp"], 0.4), True),
        region("karafuto", "Karafuto", "jp", None, karafuto, med.aclarar(colores["jp"], ACLARE_COLONIA), True),
    ]
    china_ocupada = region("china_ocupada", "China ocupada", "jp", [35.5, 116.8], ocupada, med.aclarar(colores["jp"], 0.15), True)

    europa = json.loads((DATOS / "fronteras.json").read_text())
    estados = [{"fecha": INICIO[0], "nombre": INICIO[1], "regiones": fijas + encima}]
    estados += [{"fecha": foto["fecha"], "nombre": foto["nombre"], "regiones": fijas + [china_ocupada] + encima}
                for foto in europa["estados"]]
    salida = {
        "fuente": "Natural Earth admin 0, 1:50m (dominio público), agrupado en los estados, colonias y protectorados de 1937 a 1940.",
        "nota": "Generado con tools/fronteras/frente_asia.py: no editar a mano. Las longitudes pasan de 180 donde hace falta "
                "(Chukotka). Manchukuo, la China ocupada, Karafuto y Tuvá se recortan con rectas, aproximado. La primera foto es "
                "la del puente de Marco Polo; las otras tienen las fechas de fronteras.json. «rotulo» es [latitud, longitud].",
        "estados": estados,
    }
    (DATOS / "fronteras_asia.json").write_text(json.dumps(salida, ensure_ascii=False, separators=(",", ":")))
    if PROBLEMAS:
        print("Anillos que se cruzan en el dibujo:", sorted(set(PROBLEMAS)))
    print(f"Listo: {len(estados)} fotos, {len(estados[-1]['regiones'])} regiones en la última, "
          f"{(DATOS / 'fronteras_asia.json').stat().st_size // 1024} KB")


if __name__ == "__main__":
    main()
