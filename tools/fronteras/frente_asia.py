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
# Lo que Francia (Vichy) le cede a Tailandia en el tratado de Tokio del 9 de mayo de 1941, aproximado:
# Battambang, Siem Reap y Koh Kong en Camboya, y en Laos Sayaboury y la parte de Champasak al oeste del Mekong.
CESION_TAILANDIA = [
    [(102.3, 10.9), (103.4, 11.3), (103.4, 12.3), (102.3, 12.3)],  # Koh Kong
    [(102.3, 12.3), (103.4, 12.3), (104.6, 13.2), (104.6, 14.45), (102.3, 14.45)],  # Battambang y Siem Reap
    [(104.9, 13.9), (105.82, 13.9), (105.82, 15.1), (105.5, 15.6), (104.9, 15.6)],  # Champasak al oeste del Mekong
    [(100.4, 17.0), (101.35, 17.5), (101.45, 18.3), (100.4, 18.3)],  # Sayaboury, hasta Paklay
    [(100.4, 18.3), (101.45, 18.3), (101.95, 19.3), (102.08, 19.95), (100.4, 19.95)],  # Sayaboury, al oeste del Mekong
]
# La operación Ichi-Go (abril a noviembre de 1944): Japón toma el ferrocarril de Pekín a Hankou en Henan,
# baja por el Xiang (Changsha, Hengyang) y llega a Guilin y Liuzhou. Como el resto de la China ocupada,
# en verdad eran las ciudades y las vías de tren, no el campo.
ICHI_GO = [
    # Cada pedazo comparte un lado entero con el de al lado (o con los de pac.CHINA_OCUPADA), así se disuelven.
    [(110.3, 34.6), (112.6, 32.2), (114.0, 31.5), (116.5, 33.8)],  # Henan
    [(112.3, 26.6), (113.2, 26.6), (114.0, 29.8), (114.0, 31.5), (112.0, 30.6), (112.0, 28.0)],  # Hunan y el oeste de Hubei
    [(109.0, 24.0), (109.9, 24.0), (113.2, 26.6), (112.3, 26.6), (109.0, 24.8)],  # Guangxi: Guilin y Liuzhou
]
# Corea al norte del paralelo 38, la que ocupa el ejército soviético en agosto de 1945.
COREA_NORTE = [(124.0, 38.0), (131.0, 38.0), (131.0, 43.5), (124.0, 43.5)]
COREA_SUR = [(124.0, 33.0), (131.0, 33.0), (131.0, 38.0), (124.0, 38.0)]
# Las fotos de después de julio de 1940: (fecha, nombre, qué cambia). Cada cambio vale hasta que otro lo
# deshace. Fuentes en docs/historia/fuentes.md (F345 en adelante).
CAMBIOS = [
    ("1941-05-09", "9 de mayo de 1941", "cesion_tailandia"),  # tratado de Tokio
    ("1941-12-25", "25 de diciembre de 1941", ["hong_kong", "guam"]),  # Hong Kong cae el 25; Guam el 10
    ("1942-03-09", "9 de marzo de 1942", ["malaya", "borneo_gb", "indias_nl", "timor_pt"]),  # Java se rinde
    ("1942-05-28", "28 de mayo de 1942", ["filipinas", "birmania"]),  # Corregidor (6 de mayo), Birmania
    ("1944-10-11", "11 de octubre de 1944", "tuva"),  # Tuvá entra en la Unión Soviética
    ("1944-11-11", "11 de noviembre de 1944", "ichi_go"),  # Guilin y Liuzhou
    ("1945-03-09", "9 de marzo de 1945", ["indochina"]),  # el golpe japonés en Indochina
    ("1945-05-02", "2 de mayo de 1945", "-birmania"),  # Rangún, otra vez británica
    ("1945-07-05", "5 de julio de 1945", "-filipinas"),  # MacArthur da por liberadas las Filipinas
    ("1945-09-02", "2 de septiembre de 1945", "rendicion"),  # Japón firma la rendición
]
ACLARE_OCUPADO = 0.15  # lo que Japón conquista en la guerra, como la China ocupada
ACLARE_SOVIETICO = 0.3  # lo que ocupa la Unión Soviética, como Tuvá


def es_convexo(poligono):
    if med.area(poligono) < 0:
        poligono = list(reversed(poligono))
    n = len(poligono)
    for i in range(n):
        a, b, c = poligono[i], poligono[(i + 1) % n], poligono[(i + 2) % n]
        if (b[0] - a[0]) * (c[1] - b[1]) - (b[1] - a[1]) * (c[0] - b[0]) <= 0:
            return False
    return True


def con_cruces(anillo, convexo):
    """«anillo» con un punto más donde cada lado cruza un lado del convexo, calculado como en
    pac.recortar_semiplano: así los recortes comparten esos puntos con el anillo."""
    lados = []
    for c1, c2 in zip(convexo, convexo[1:] + convexo[:1]):
        normal = (-(c2[1] - c1[1]), c2[0] - c1[0])
        lados.append((c1, c2, normal, c1[0] * normal[0] + c1[1] * normal[1]))
    salida = []
    for a, b in zip(anillo, anillo[1:] + anillo[:1]):
        salida.append(a)
        cruces = []
        for c1, c2, n, k in lados:
            da, db = a[0] * n[0] + a[1] * n[1] - k, b[0] * n[0] + b[1] * n[1] - k
            if (da < 0) == (db < 0) or da == db:
                continue
            t = da / (da - db)
            x = (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
            # Solo si cae sobre el lado del convexo (con un poco de holgura).
            u = ((x[0] - c1[0]) * (c2[0] - c1[0]) + (x[1] - c1[1]) * (c2[1] - c1[1])) / ((c2[0] - c1[0]) ** 2 + (c2[1] - c1[1]) ** 2)
            if -1e-9 <= u <= 1 + 1e-9:
                cruces.append((t, x))
        salida += [x for _, x in sorted(cruces)]
    return salida


def sumar(anillos, otros, convexos):
    """«anillos» más lo de «otros» que cae dentro de los convexos, disueltos (con los puntos de
    cruce agregados a «anillos», para que los lados compartidos se borren)."""
    convexos = [c if med.area(c) > 0 else list(reversed(c)) for c in convexos]
    piezas = []
    for anillo in anillos:
        for c in convexos:
            anillo = con_cruces(anillo, c)
        piezas.append(anillo)
    piezas += [r for a in otros for c in convexos for r in pac.recortar(a, c)]
    return med.disolver([redondear_6([(round(p[0], 6), round(p[1], 6)) for p in r]) for r in piezas])


def quitar_todos(anillos, convexos):
    """Lo de «anillos» que queda fuera de los convexos: el anillo (con los puntos de cruce) más los
    recortes dados vuelta, disueltos; los lados que comparten se borran."""
    convexos = [c if med.area(c) > 0 else list(reversed(c)) for c in convexos]
    piezas = []
    for anillo in anillos:
        if med.area(anillo) < 0:
            anillo = list(reversed(anillo))
        aumentado = anillo
        for c in convexos:
            aumentado = con_cruces(aumentado, c)
        piezas.append(aumentado)
        for c in convexos:
            piezas += [list(reversed(r)) for r in pac.recortar(anillo, c)]
    return med.disolver([redondear_6([(round(p[0], 6), round(p[1], 6)) for p in r]) for r in piezas])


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

    # Después de julio de 1940: cada foto parte de la anterior.
    for poligono in CESION_TAILANDIA + ICHI_GO:
        assert es_convexo(poligono), poligono
    base = {r["id"]: r for r in estados[-1]["regiones"]}
    actual = dict(base)

    def ocupada(id_, manda, aclare, nombre=None, poligonos=None, rotulo=None):
        r = dict(base.get(id_, {}))
        r.update({"id": id_, "manda": manda, "ocupado": True, "color": med.aclarar(colores[manda], aclare)})
        if nombre:
            r["nombre"] = nombre
        if poligonos is not None:
            r["poligonos"] = poligonos
            r["rotulo"] = rotulo or med.centro(poligonos)
        return r

    indochina = med.disolver([a for c in ("VNM", "LAO", "KHM") for a in anillos(c)])
    for fecha, nombre, cambio in CAMBIOS:
        if cambio == "cesion_tailandia":
            tailandia = sumar(anillos("THA"), indochina, CESION_TAILANDIA)
            actual["th"] = region("th", "Tailandia", "th", None, planos(tailandia, "Tailandia"), colores["th"], False)
            resto = planos(quitar_todos(indochina, CESION_TAILANDIA), "Indochina francesa")
            actual["indochina"] = dict(base["indochina"], poligonos=resto, rotulo=med.centro(resto))
            base["indochina"] = actual["indochina"]
        elif cambio == "tuva":
            actual.pop("tuva")
        elif cambio == "ichi_go":
            mas = planos(disolver_recortes(china, CHINA_OCUPADA + ICHI_GO), "China ocupada")
            actual["china_ocupada"] = dict(china_ocupada, poligonos=mas)
        elif cambio == "rendicion":
            # Japón firma la rendición: lo que ocupaba vuelve a quien lo gobernaba (la entrega tardó
            # semanas) y queda lo que tomó la Unión Soviética en agosto.
            for clave in list(actual):
                if actual[clave].get("manda") == "jp" and clave in base and base[clave]["manda"] != "jp":
                    actual[clave] = base[clave]
            actual.pop("china_ocupada")
            corea = [a for c in ("KOR", "PRK") for a in anillos(c)]
            norte = planos(disolver_recortes(corea, [COREA_NORTE]), "Corea ocupada")
            sur = planos(disolver_recortes(corea, [COREA_SUR]), "Corea")
            actual["corea"] = dict(base["corea"], poligonos=sur, rotulo=[36.4, 127.9])
            actual["jp"] = dict(base["jp"], poligonos=planos(med.disolver(anillos("JPN")), "Japón"))
            for clave in ("manchukuo", "karafuto"):
                actual.pop(clave)
            actual["corea_norte"] = ocupada("corea_norte", "su", ACLARE_SOVIETICO, "Corea ocupada", norte, [40.2, 127.2])
            actual["manchuria"] = ocupada("manchuria", "su", ACLARE_SOVIETICO, "Manchuria",
                                          base["manchukuo"]["poligonos"], base["manchukuo"]["rotulo"])
            actual["karafuto"] = ocupada("karafuto", "su", ACLARE_SOVIETICO)
            actual["kuriles"] = ocupada("kuriles", "su", ACLARE_SOVIETICO, "Kuriles", planos(kuriles, "Kuriles"), [46.5, 151.0])
        elif isinstance(cambio, str) and cambio.startswith("-"):
            actual[cambio[1:]] = base[cambio[1:]]
        else:
            for clave in cambio:
                if clave in base:  # Guam, por ejemplo, cae fuera de este mapa
                    actual[clave] = ocupada(clave, "jp", ACLARE_OCUPADO)
        # China ocupada, Tuvá y Manchukuo encima de lo demás, como en las fotos de antes.
        regiones = [r for k, r in actual.items() if k not in ("china_ocupada", "tuva", "manchukuo", "karafuto")]
        regiones += [actual[k] for k in ("china_ocupada", "tuva", "manchukuo", "karafuto") if k in actual]
        estados.append({"fecha": fecha, "nombre": nombre, "regiones": regiones})

    # Las regiones que no cambian se repiten en muchas fotos: sus polígonos van una sola vez en «formas».
    formas, claves = {}, {}
    for foto in estados:
        for r in foto["regiones"]:
            firma = json.dumps(r["poligonos"])
            if firma not in claves:
                nombre = r["id"]
                n = 2
                while nombre in formas:
                    nombre, n = f"{r['id']}_{n}", n + 1
                claves[firma] = nombre
                formas[nombre] = r["poligonos"]
        foto["regiones"] = [{k: v for k, v in r.items() if k != "poligonos"} | {"forma": claves[json.dumps(r["poligonos"])]}
                            for r in foto["regiones"]]
    salida = {
        "fuente": "Natural Earth admin 0, 1:50m (dominio público), agrupado en los estados, colonias y protectorados de 1937 a 1945.",
        "nota": "Generado con tools/fronteras/frente_asia.py: no editar a mano. Las longitudes pasan de 180 donde hace falta "
                "(Chukotka). Manchukuo, la China ocupada, Karafuto, Tuvá, lo que Tailandia gana en 1941 y Corea al norte del "
                "paralelo 38 se recortan con rectas, aproximado. La primera foto es la del puente de Marco Polo; las de 1939 y "
                "1940 tienen las fechas de fronteras.json; las de después, las de lo que cambió en Asia. En la última, la del "
                "día de la rendición de Japón, lo que Japón ocupaba vuelve a quien lo gobernaba antes, aunque la entrega tardó "
                "semanas. No se dibujan los estados malayos y shan que Japón le pasó a Tailandia en 1943. «rotulo» es [latitud, "
                "longitud]. Cada región trae «forma», la clave de sus polígonos en «formas».",
        "formas": formas,
        "estados": estados,
    }
    (DATOS / "fronteras_asia.json").write_text(json.dumps(salida, ensure_ascii=False, separators=(",", ":")))
    if PROBLEMAS:
        print("Anillos que se cruzan en el dibujo:", sorted(set(PROBLEMAS)))
    print(f"Listo: {len(estados)} fotos, {len(estados[-1]['regiones'])} regiones en la última, "
          f"{(DATOS / 'fronteras_asia.json').stat().st_size // 1024} KB")


if __name__ == "__main__":
    main()
