"""Las fronteras del frente del Pacífico: game/data/fronteras_pacifico.json.

Salen de los países de Natural Earth (admin 0, 1:50m, dominio público), agrupados en los estados,
colonias y mandatos de 1939. Lo que no coincide con un país de hoy va recortado con polígonos
convexos, aproximado: Manchukuo y la China ocupada por Japón (que en 1939 era más bien una red de
ciudades y vías de tren), y el sur de Sajalín (Karafuto). Las Kuriles eran de Japón.

El dibujo cruza la línea de cambio de fecha, así que las longitudes van de 0 a 360 (Hawái en 204):
lo que en Natural Earth está al oeste de Greenwich se corre una vuelta. Las fotos tienen las mismas
fechas que las de Europa (fronteras.json), para que el mapa cambie igual al pasar de un frente a
otro; en el Pacífico casi nada cambia entre septiembre de 1939 y julio de 1940.

Uso:  python tools/fronteras/frente_pacifico.py <ne_50m_admin_0_countries.geojson>
Necesita solo Python.
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import frente_mediterraneo as med  # noqa: E402
from frente_atlantico import se_cruza  # noqa: E402

DATOS = med.DATOS
# Dentro de la grilla del mapa (tools/mapa/frentes_mapa.py, frente «pacifico»).
CAJA = [(94.55, -32.95), (220.45, -32.95), (220.45, 73.45), (94.55, 73.45)]
PASO_MINIMO = 0.15
AREA_MINIMA = 0.004  # las islas del Pacífico son chicas, pero varias importan (Guam, Wake, Tarawa)
MARGEN_DIBUJO = 20   # pixeles: una tierra que cae entera fuera del dibujo (más este margen) se bota

# id, nombre, color, rótulo [lat, lon] (None: al medio de la tierra más grande), países de Natural Earth.
ESTADOS = [
    ("jp", "Japón", "#d29380", [36.6, 138.6], ["JPN"]),
    ("cn", "China", "#dbb862", [28.5, 117.2], ["CHN"]),
    ("su", "Unión Soviética", "#c08f6e", [58.0, 128.0], ["RUS"]),
    ("mn", "Mongolia", "#d3c592", [47.5, 116.0], ["MNG"]),
    ("au", "Australia", "#aab0c8", [-21.0, 135.5], ["AUS"]),
    ("th", "Tailandia", "#d6c7a0", None, ["THA"]),
    ("nz", "Nueva Zelanda", "#b3b7cf", None, ["NZL"]),
]
# (id, nombre, manda, rótulo, países): del color de su metrópoli aclarado.
COLONIAS = [
    ("corea", "Corea", "jp", [38.6, 127.4], ["KOR", "PRK"]),
    ("formosa", "Formosa", "jp", None, ["TWN"]),
    ("mandato_jp", "Mandato del Pacífico Sur", "jp", [9.0, 147.0], ["PLW", "FSM", "MHL", "MNP"]),
    ("filipinas", "Filipinas", "us", None, ["PHL"]),
    ("guam", "Guam", "us", None, ["GUM"]),
    ("samoa_us", "Samoa estadounidense", "us", None, ["ASM"]),
    ("indias_nl", "Indias Orientales Neerlandesas", "nl", [-2.0, 121.0], ["IDN"]),
    ("timor_pt", "Timor portugués", "pt", None, ["TLS"]),
    ("macao", "Macao", "pt", None, ["MAC"]),
    ("hong_kong", "Hong Kong", "gb", None, ["HKG"]),
    ("salomon", "Islas Salomón", "gb", None, ["SLB"]),
    ("hebridas", "Nuevas Hébridas", "gb", None, ["VUT"]),
    ("fiyi", "Fiyi", "gb", None, ["FJI"]),
    ("tonga", "Tonga", "gb", None, ["TON"]),
    ("gilbert", "Islas Gilbert y Ellice", "gb", None, ["KIR", "TUV"]),
    ("papua", "Papúa y Nueva Guinea", "au", None, ["PNG"]),
    ("nauru", "Nauru", "au", None, ["NRU"]),
    ("samoa_nz", "Samoa Occidental", "nz", None, ["WSM"]),
    ("cook", "Islas Cook", "nz", None, ["COK", "NIU"]),
    ("caledonia", "Nueva Caledonia", "fr", None, ["NCL"]),
    ("polinesia", "Polinesia francesa", "fr", None, ["PYF", "WLF"]),
    ("indochina", "Indochina francesa", "fr", None, ["VNM", "LAO", "KHM"]),
]
# Pedazos de un país de hoy: (id, nombre, manda, rótulo, país, prueba de cada isla o tierra con su centro).
PEDAZOS = [
    ("alaska", "Alaska", "us", None, "USA", lambda lon, lat: lat > 50),
    ("hawai", "Hawái", "us", [20.6, 202.8], "USA", lambda lon, lat: lat < 30 and lon > 180),
    ("borneo_gb", "Borneo británico", "gb", None, "MYS", lambda lon, lat: lon > 108),
    ("borneo_gb", "Borneo británico", "gb", None, "BRN", lambda lon, lat: True),
    ("malaya", "Malaya británica", "gb", None, "MYS", lambda lon, lat: lon <= 108),
]
# Las Kuriles (islas de la Unión Soviética de hoy entre Hokkaido y Kamchatka) eran de Japón.
def es_kuril(lon, lat):
    return 145.4 < lon < 157.0 and 43.0 < lat < 51.0


# Recortes convexos (antihorarios) dibujados encima del país del que salen.
MANCHUKUO = [
    # Al este, el recorte pasa por Corea y la Unión Soviética (que no se tocan): así llega hasta el
    # Yalu, el Tumen y el Ussuri, y no deja tiras de China entre Manchukuo y sus vecinos.
    [(119.8, 40.0), (121.0, 38.3), (125.5, 38.5), (131.5, 41.5), (136.5, 47.0), (135.5, 49.5),
     (127.5, 54.0), (119.8, 54.0)],
    [(115.3, 44.0), (115.6, 42.2), (117.2, 40.4), (119.8, 40.0), (119.8, 54.0), (115.3, 48.0)],
]
CHINA_OCUPADA = [
    # El norte (Pekín, Tianjin, Shandong, Shanxi) y Mengjiang; lo que pasa de la Gran Muralla queda bajo Manchukuo.
    [(110.3, 34.6), (116.5, 33.8), (120.3, 34.3), (123.0, 37.5), (119.8, 40.0), (115.6, 42.2), (111.0, 41.5)],
    # El Yangtsé: Shanghái, Nankín, Hangzhou y Wuhan.
    [(114.0, 29.8), (118.5, 29.6), (120.8, 29.6), (122.3, 30.6), (121.9, 32.0), (120.3, 34.3), (116.5, 33.8), (114.0, 31.5)],
]
# Manchukuo va en un malva propio: con el rosado de Japón aclarado no se distinguía de Corea ni de
# la Unión Soviética, que lo rodean.
COLOR_MANCHUKUO = "#b9a0c8"
KARAFUTO = [(140.5, 45.6), (146.0, 45.6), (146.0, 50.0), (140.5, 50.0)]  # Sajalín al sur del paralelo 50

# Las de Europa, salvo Holanda: su beige casi no se ve sobre el papel, y aquí sus Indias son medio mapa.
COLORES_METROPOLIS = {"us": "#a9b98e", "gb": "#b8a3c4", "nl": "#dba66a", "fr": "#93ad84", "pt": "#d6c9a4"}
# Cuánto se aclaran las colonias: menos que en África, porque aquí son casi todo lo que se ve.
ACLARE_COLONIA = 0.25


def a_360(anillo):
    """Lo que está al oeste de Greenwich pasa a longitudes de 180 a 360 (Natural Earth ya corta en 180)."""
    if anillo and max(p[0] for p in anillo) <= 0:
        return [(p[0] + 360.0, p[1]) for p in anillo]
    return anillo


def coser_meridiano(anillos, lon=180.0):
    """Natural Earth corta las tierras en el meridiano 180, y los dos lados no tienen los mismos
    puntos sobre el corte. Se agregan a cada lado los puntos del otro, para que disolver() pueda
    borrar el corte entero (si no, quedan lados encimados que el juego no sabe rellenar)."""
    sobre = sorted({p[1] for a in anillos for p in a if p[0] == lon})
    if not sobre:
        return anillos
    cosidos = []
    for anillo in anillos:
        nuevo = []
        for a, b in zip(anillo, anillo[1:] + anillo[:1]):
            nuevo.append(a)
            if a[0] == lon and b[0] == lon:
                medio = [y for y in sobre if min(a[1], b[1]) < y < max(a[1], b[1])]
                nuevo += [(lon, y) for y in sorted(medio, reverse=b[1] < a[1])]
        cosidos.append(nuevo)
    return cosidos


def partir_pellizcos(anillo):
    """Un anillo que pasa dos veces por el mismo punto (lo deja disolver() en las costuras del
    meridiano 180) se parte ahí en dos anillos."""
    vistos = {}
    for i, p in enumerate(anillo):
        if p in vistos:
            j = vistos[p]
            return partir_pellizcos(anillo[j:i]) + partir_pellizcos(anillo[:j] + anillo[i:])
        vistos[p] = i
    return [anillo] if len(anillo) >= 3 else []


def simplificar(anillo):
    """Saltea puntos a menos de PASO_MINIMO del anterior; si así el anillo se cruza, más juntos."""
    for escala in (1.0, 0.5, 0.25):
        paso = PASO_MINIMO * escala
        resultado = []
        for p in anillo:
            if not resultado or ((p[0] - resultado[-1][0]) ** 2 + (p[1] - resultado[-1][1]) ** 2) ** 0.5 >= paso:
                resultado.append(p)
        if not se_cruza(resultado):
            return resultado
    return anillo


class Dibujo:
    """Lleva (lon, lat) al pixel del mapa pintado con la grilla de mapa_fondo_pacifico.json, como el juego."""

    def __init__(self):
        datos = json.loads((DATOS / "mapa_fondo_pacifico.json").read_text())
        g = datos["grilla"]
        self.oeste, self.sur, self.paso = g["oeste"], g["sur"], g["paso"]
        self.columnas, self.filas = g["columnas"], g["filas"]
        self.nudos = datos["nudos"]
        x0, y0, x1, y1 = datos["marco"]
        self.marco = (x0 - MARGEN_DIBUJO, y0 - MARGEN_DIBUJO, x1 + MARGEN_DIBUJO, y1 + MARGEN_DIBUJO)

    def nudo(self, i, j):
        k = (j * self.columnas + i) * 2
        return self.nudos[k], self.nudos[k + 1]

    def pixel(self, lon, lat):
        fx = min(max((lon - self.oeste) / self.paso, 0.0), self.columnas - 1.001)
        fy = min(max((lat - self.sur) / self.paso, 0.0), self.filas - 1.001)
        i, j = int(fx), int(fy)
        tx, ty = fx - i, fy - j
        a, b = self.nudo(i, j), self.nudo(i + 1, j)
        c, d = self.nudo(i, j + 1), self.nudo(i + 1, j + 1)
        ab = (a[0] + (b[0] - a[0]) * tx, a[1] + (b[1] - a[1]) * tx)
        cd = (c[0] + (d[0] - c[0]) * tx, c[1] + (d[1] - c[1]) * tx)
        return ab[0] + (cd[0] - ab[0]) * ty, ab[1] + (cd[1] - ab[1]) * ty

    def se_ve(self, anillo):
        x0, y0, x1, y1 = self.marco
        for lon, lat in anillo:
            x, y = self.pixel(lon, lat)
            if x0 <= x <= x1 and y0 <= y <= y1:
                return True
        return False


DIBUJO = None


def recortar_semiplano(anillo, n, k):
    """Lo de «anillo» (antihorario) con n·p >= k, en tantos anillos como haga falta.

    El recorte de Sutherland-Hodgman deja un solo anillo con «puentes» sobre la recta de corte
    cuando la tierra sale y vuelve a entrar, y el juego no sabe rellenar eso. Aquí cada tramo de
    adentro se une con el siguiente que empieza más adelante sobre la recta, así salen anillos
    separados y simples."""
    d = [p[0] * n[0] + p[1] * n[1] - k for p in anillo]
    if all(v >= 0 for v in d):
        return [anillo]
    if all(v < 0 for v in d):
        return []
    u = (n[1], -n[0])  # se recorre la recta con lo que queda a la izquierda, como el anillo

    def cruce(a, b, da, db):
        t = da / (da - db)
        return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)

    inicio = next(i for i, v in enumerate(d) if v < 0)
    n_puntos = len(anillo)
    tramos = []
    actual = None
    for paso in range(n_puntos):
        i = (inicio + paso) % n_puntos
        j = (i + 1) % n_puntos
        a, b, da, db = anillo[i], anillo[j], d[i], d[j]
        if da < 0 <= db:
            actual = [cruce(a, b, da, db) if da != db else b]
            if b != actual[0]:
                actual.append(b)
        elif da >= 0 and db >= 0:
            actual.append(b)
        elif da >= 0 > db:
            actual.append(cruce(a, b, da, db))
            tramos.append(actual)
            actual = None

    def t(p):
        return p[0] * u[0] + p[1] * u[1]

    salida = []
    libres = list(range(len(tramos)))
    while libres:
        primero = libres.pop(0)
        anillo_nuevo = list(tramos[primero])
        while True:
            fin = t(anillo_nuevo[-1])
            candidatos = [c for c in libres + [primero] if t(tramos[c][0]) >= fin - 1e-9]
            if not candidatos:
                break
            siguiente = min(candidatos, key=lambda c: t(tramos[c][0]))
            if siguiente == primero:
                break
            libres.remove(siguiente)
            anillo_nuevo += tramos[siguiente]
        if len(anillo_nuevo) >= 3:
            salida.append(anillo_nuevo)
    return salida


def recortar(anillo, convexo):
    """Lo de «anillo» dentro del polígono convexo, en anillos simples (ver recortar_semiplano)."""
    if med.area(anillo) < 0:
        anillo = list(reversed(anillo))
    if med.area(convexo) < 0:
        convexo = list(reversed(convexo))
    anillos = [anillo]
    for c1, c2 in zip(convexo, convexo[1:] + convexo[:1]):
        normal = (-(c2[1] - c1[1]), c2[0] - c1[0])
        k = c1[0] * normal[0] + c1[1] * normal[1]
        anillos = [r for a in anillos for r in recortar_semiplano(a, normal, k)]
    return anillos


def planos(anillos):
    """A la forma de fronteras.json, recortado en la grilla y sin lo que cae fuera del dibujo."""
    salida = []
    for anillo in (parte for a in anillos for parte in partir_pellizcos(a)):
        for recortado in recortar(anillo, CAJA):
            if len(recortado) < 3 or not DIBUJO.se_ve(recortado):
                continue
            simple = simplificar(recortado)
            if len(simple) >= 3 and abs(med.area(simple)) >= AREA_MINIMA:
                salida.append([round(v, 2) for p in simple for v in p])
    return salida


# --- De 1941 a 1945 -------------------------------------------------------------------------------
# Pedazos que cambian de manos en la guerra, sacados de un país de hoy con una prueba sobre el centro
# de cada isla: (id, nombre, país, prueba). Mientras no cambian, son del mismo dueño y color que el
# resto (con el nombre de la colonia, que no se ve porque no cabe en islas tan chicas).
PIEZAS = [
    ("nueva_bretana", "Nueva Bretaña y Nueva Irlanda", "PNG", lambda lon, lat: 149.4 < lon < 154.0 and -6.8 < lat < -1.0),
    ("bougainville", "Bougainville", "PNG", lambda lon, lat: lon >= 154.0 and lat > -7.0),
    ("almirantazgo", "Islas del Almirantazgo", "PNG", lambda lon, lat: 146.5 < lon < 148.5 and lat > -2.7),
    ("guadalcanal", "Guadalcanal y Tulagi", "SLB", lambda lon, lat: 158.9 < lon < 160.7 and -10.0 < lat < -8.9),
    ("gilbert_norte", "Makin y Abaiang", "KIR", lambda lon, lat: 172.0 < lon < 174.0 and lat > 1.6),
    ("gilbert_centro", "Tarawa", "KIR", lambda lon, lat: 172.0 < lon < 174.3 and 0.0 < lat <= 1.6),
    ("attu", "Attu", "USA", lambda lon, lat: lat > 50 and 172.0 < lon < 174.5),
    ("kiska", "Kiska", "USA", lambda lon, lat: lat > 50 and 177.2 < lon < 177.9),
    ("saipan_tinian", "Saipán y Tinián", "MNP", lambda lon, lat: 14.8 < lat < 15.4),
    ("majuro", "Majuro", "MHL", lambda lon, lat: 171.0 < lon < 171.45),
    ("okinawa", "Okinawa", "JPN", lambda lon, lat: 127.5 < lon < 128.5 and 26.0 < lat < 27.0),
]
# El golfo de Huon (Lae, Salamaua y Finschhafen), recortado de Nueva Guinea con un convexo, aproximado:
# Japón tenía los puertos de la costa, no el interior.
HUON = [(146.6, -7.4), (147.6, -7.4), (148.4, -6.6), (148.4, -5.8), (147.2, -5.8), (146.6, -6.3)]
# Lo que se arma con los países de Natural Earth que la tabla de arriba deja.
RESTOS = {"mandato_jp": ["PLW", "FSM"], "marianas": ["MNP"], "marshall": ["MHL"]}
# Las fotos de después de julio de 1940: (fecha, nombre, cambios). ("jp", id): lo toma Japón;
# ("us", id): lo toma Estados Unidos; ("vuelve", id): vuelve a quien lo tenía en 1940. Las que
# comparten fecha con fronteras_asia.json repiten su cambio. Fuentes en docs/historia/fuentes.md.
CAMBIOS = [
    ("1941-05-09", "9 de mayo de 1941", ["cesion_tailandia"]),
    ("1941-12-10", "10 de diciembre de 1941", [("jp", "guam"), ("jp", "gilbert_norte")]),
    ("1941-12-25", "25 de diciembre de 1941", [("jp", "hong_kong")]),
    ("1942-01-23", "23 de enero de 1942", [("jp", "nueva_bretana")]),  # Rabaul y Kavieng
    ("1942-03-09", "9 de marzo de 1942", [("jp", "malaya"), ("jp", "borneo_gb"), ("jp", "indias_nl"),
                                          ("jp", "timor_pt"), ("jp", "huon")]),  # Java; Lae y Salamaua el 8
    ("1942-05-28", "28 de mayo de 1942", [("jp", "filipinas"), ("jp", "bougainville"), ("jp", "almirantazgo"),
                                          ("jp", "guadalcanal")]),  # Corregidor; Buka y Bougainville; Manus; Tulagi
    ("1942-06-07", "7 de junio de 1942", [("jp", "attu"), ("jp", "kiska")]),
    ("1942-09-15", "15 de septiembre de 1942", [("jp", "nauru"), ("jp", "gilbert_centro")]),
    ("1943-02-09", "9 de febrero de 1943", [("vuelve", "guadalcanal")]),
    ("1943-05-29", "29 de mayo de 1943", [("vuelve", "attu")]),
    ("1943-08-15", "15 de agosto de 1943", [("vuelve", "kiska")]),
    ("1943-09-16", "16 de septiembre de 1943", [("vuelve", "huon")]),  # Lae
    ("1943-11-23", "23 de noviembre de 1943", [("vuelve", "gilbert_norte"), ("vuelve", "gilbert_centro")]),
    ("1944-02-23", "23 de febrero de 1944", [("us", "majuro")]),  # Majuro, Kwajalein, Eniwetok
    ("1944-03-18", "18 de marzo de 1944", [("vuelve", "almirantazgo")]),  # Lorengau
    ("1944-08-10", "10 de agosto de 1944", [("us", "saipan_tinian"), ("vuelve", "guam")]),
    ("1944-11-11", "11 de noviembre de 1944", ["ichi_go"]),
    ("1945-03-09", "9 de marzo de 1945", [("jp", "indochina")]),
    ("1945-06-22", "22 de junio de 1945", [("us", "okinawa")]),
    ("1945-07-05", "5 de julio de 1945", [("vuelve", "filipinas")]),
    ("1945-09-02", "2 de septiembre de 1945", ["rendicion"]),
]
AREA_MINIMA_PIEZAS = 0.001
ISLAS_CHICAS = {"nauru", "guam", "gilbert"}  # colonias que son islas chicas y que la guerra toca
ACLARE_OCUPADO = 0.15   # lo que Japón conquista en la guerra, como la China ocupada (como en Asia)
ACLARE_TOMADO = 0.3     # lo que toman Estados Unidos o la Unión Soviética


def _se_cruza_dibujado(self, anillo):
    return se_cruza([self.pixel(lon, lat) for lon, lat in anillo])


Dibujo.se_cruza_dibujado = _se_cruza_dibujado
PROBLEMAS = []


def planos_firmes(anillos, nombre="", area_minima=AREA_MINIMA):
    """Como planos(), con los cuidados de frente_asia.py: los lados largos de los recortes se parten
    (si no, se curvan en el dibujo y cruzan la costa) y se avisa si un anillo se cruza en el dibujo."""
    import frente_asia as asia
    salida = []
    for anillo in (parte for a in anillos for parte in partir_pellizcos(list(a))):
        for recortado in recortar(anillo, CAJA):
            if len(recortado) < 3 or not DIBUJO.se_ve(recortado):
                continue
            # Los atolones se dejan como vienen: simplificados se quedan sin puntos.
            simple = recortado if abs(med.area(recortado)) < 0.05 else simplificar(recortado)
            listo = asia.redondear(asia.densificar(simple))
            if se_cruza(listo) or DIBUJO.se_cruza_dibujado(listo):
                listo = asia.redondear(simple)
            for parte in partir_pellizcos(listo):
                if len(parte) >= 3 and abs(med.area(parte)) >= area_minima and DIBUJO.se_ve(parte):
                    if DIBUJO.se_cruza_dibujado(parte):
                        PROBLEMAS.append(nombre)
                    salida.append([v for p in parte for v in p])
    return salida


def main():
    global DIBUJO
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    import frente_asia as asia  # aquí y no arriba: frente_asia importa este archivo
    DIBUJO = Dibujo()
    paises = {f["properties"]["ADM0_A3"]: f["geometry"] for f in json.loads(Path(sys.argv[1]).read_text())["features"]}

    def anillos(codigo):
        return coser_meridiano([a_360(a) for a in med.anillos_de(paises, codigo)])

    def medio(anillo):
        return sum(p[0] for p in anillo) / len(anillo), sum(p[1] for p in anillo) / len(anillo)

    colores = dict(COLORES_METROPOLIS)
    colores.update({id_: color for id_, _, color, _, _ in ESTADOS})

    def region(id_, nombre, manda, rotulo, poligonos, color, ocupado):
        return {"id": id_, "nombre": nombre, "manda": manda, "ocupado": ocupado, "color": color,
                "rotulo": rotulo or med.centro(poligonos), "poligonos": poligonos}

    # Las islas de las piezas salen de su país; el resto del país queda como antes.
    piezas = {}
    for id_, nombre, codigo, prueba in PIEZAS:
        elegidos = [a for a in anillos(codigo) if prueba(*medio(a))]
        piezas[id_] = (nombre, codigo, elegidos)
    cache = {}

    def sin_piezas(codigo):
        if codigo not in cache:
            cache[codigo] = anillos(codigo)
        quitar = set()
        for id_, (nombre, c, elegidos) in piezas.items():
            if c == codigo:
                quitar |= {json.dumps(a) for a in elegidos}
        return [a for a in cache[codigo] if json.dumps(a) not in quitar]

    rusia = anillos("RUS")
    kuriles = [a for a in rusia if es_kuril(*medio(a)) and abs(med.area(a)) < 3.0]
    rusia = [a for a in rusia if not (es_kuril(*medio(a)) and abs(med.area(a)) < 3.0)]
    papua = sin_piezas("PNG")
    grande = max(papua, key=lambda a: abs(med.area(a)))  # Nueva Guinea, de donde sale el golfo de Huon
    papua_sin_huon = [a for a in papua if a is not grande] + asia.quitar_todos([grande], [HUON])
    huon = asia.disolver_recortes([grande], [HUON])

    base = {}
    for id_, nombre, color, rotulo, codigos in ESTADOS:
        if id_ == "su":
            poligonos = planos_firmes(med.disolver(rusia), nombre)
        elif id_ == "jp":
            poligonos = planos_firmes(med.disolver(sin_piezas("JPN")) + kuriles, nombre)
        else:
            poligonos = planos_firmes(med.disolver([a for c in codigos for a in sin_piezas(c)]), nombre)
        if poligonos:
            base[id_] = region(id_, nombre, id_, rotulo, poligonos, color, False)
    for id_, nombre, manda, rotulo, codigos in COLONIAS:
        if id_ == "mandato_jp":
            for clave, codigos_resto in RESTOS.items():
                nombre_resto = {"mandato_jp": nombre, "marianas": "Islas Marianas", "marshall": "Islas Marshall"}[clave]
                poligonos = planos_firmes(med.disolver([a for c in codigos_resto for a in sin_piezas(c)]), nombre_resto)
                if poligonos:
                    base[clave] = region(clave, nombre_resto, manda, rotulo if clave == "mandato_jp" else None, poligonos,
                                         med.aclarar(colores[manda], ACLARE_COLONIA), True)
            continue
        if id_ == "papua":
            anillos_colonia = papua_sin_huon
        else:
            anillos_colonia = [a for c in codigos for a in sin_piezas(c)]
        minima = AREA_MINIMA_PIEZAS if id_ in ISLAS_CHICAS else AREA_MINIMA
        poligonos = planos_firmes(med.disolver(anillos_colonia), nombre, minima)
        if poligonos:
            base[id_] = region(id_, nombre, manda, rotulo, poligonos, med.aclarar(colores[manda], ACLARE_COLONIA), True)
    pedazos = {}
    for id_, nombre, manda, rotulo, codigo, prueba in PEDAZOS:
        elegidos = [a for a in sin_piezas(codigo) if prueba(*medio(a))]
        if id_ in pedazos:
            pedazos[id_]["anillos"] += elegidos
        else:
            pedazos[id_] = {"nombre": nombre, "manda": manda, "rotulo": rotulo, "anillos": elegidos}
    for id_, p in pedazos.items():
        poligonos = planos_firmes(p["anillos"], p["nombre"])
        if poligonos:
            base[id_] = region(id_, p["nombre"], p["manda"], p["rotulo"], poligonos, med.aclarar(colores[p["manda"]], ACLARE_COLONIA), True)
    # Las piezas, del dueño y color de lo que eran en 1940.
    # Las piezas que son atolones (Tarawa, Makin, Majuro) quedan bajo AREA_MINIMA: para ellas se baja.
    duenos = {"PNG": "au", "SLB": "gb", "KIR": "gb", "USA": "us", "MNP": "jp", "MHL": "jp", "JPN": "jp"}
    for id_, (nombre, codigo, elegidos) in piezas.items():
        poligonos = planos_firmes(med.disolver(elegidos), nombre, AREA_MINIMA_PIEZAS)
        if not poligonos:
            print("Pieza sin tierra en el dibujo:", id_)
            continue
        manda = duenos[codigo]
        color = colores[manda] if codigo == "JPN" else med.aclarar(colores[manda], ACLARE_COLONIA)
        base[id_] = region(id_, nombre, manda, None, poligonos, color, codigo != "JPN")
    poligonos = planos_firmes(huon, "Golfo de Huon")
    base["huon"] = region("huon", "Golfo de Huon", "au", [-6.6, 147.4], poligonos, base["papua"]["color"], True)
    # Los recortes van al final para quedar encima de China y de la Unión Soviética. La China ocupada es
    # la de frente_asia.py (con Cantón y Hainan, que Japón tiene desde 1938 y 1939).
    china = anillos("CHN")
    encima = {
        "china_ocupada": region("china_ocupada", "China ocupada", "jp", [35.5, 116.8],
                                planos_firmes(asia.disolver_recortes(china, asia.CHINA_OCUPADA), "China ocupada"),
                                med.aclarar(colores["jp"], 0.15), True),
        "manchukuo": region("manchukuo", "Manchukuo", "jp", [45.5, 126.0],
                            planos_firmes(asia.disolver_recortes(china, MANCHUKUO), "Manchukuo"),
                            COLOR_MANCHUKUO, True),
        "karafuto": region("karafuto", "Karafuto", "jp", None,
                           planos_firmes((r for a in rusia for r in recortar(a, KARAFUTO)), "Karafuto"),
                           med.aclarar(colores["jp"], ACLARE_COLONIA), True),
    }
    base.update(encima)
    ARRIBA = ("china_ocupada", "manchukuo", "karafuto")

    def foto(fecha, nombre, actual):
        regiones = [r for k, r in actual.items() if k not in ARRIBA] + [actual[k] for k in ARRIBA if k in actual]
        return {"fecha": fecha, "nombre": nombre, "regiones": regiones}

    europa = json.loads((DATOS / "fronteras.json").read_text())
    estados = [foto(f["fecha"], f["nombre"], base) for f in europa["estados"]]

    actual = dict(base)

    def tomada(clave, manda, aclare):
        return dict(base[clave], manda=manda, ocupado=True, color=med.aclarar(colores[manda], aclare))

    for poligono in asia.CESION_TAILANDIA + asia.ICHI_GO:
        assert asia.es_convexo(poligono), poligono
    indochina = med.disolver([a for c in ("VNM", "LAO", "KHM") for a in anillos(c)])
    for fecha, nombre, cambios in CAMBIOS:
        for cambio in cambios:
            if cambio == "cesion_tailandia" and "th" not in base:
                continue  # Tailandia e Indochina quedan fuera de este dibujo
            if cambio == "cesion_tailandia":
                tailandia = planos_firmes(asia.sumar(anillos("THA"), indochina, asia.CESION_TAILANDIA), "Tailandia")
                actual["th"] = dict(base["th"], poligonos=tailandia, rotulo=med.centro(tailandia))
                resto = planos_firmes(asia.quitar_todos(indochina, asia.CESION_TAILANDIA), "Indochina francesa")
                base["indochina"] = dict(base["indochina"], poligonos=resto, rotulo=med.centro(resto))
                actual["indochina"] = base["indochina"]
                base["th"] = actual["th"]
            elif cambio == "ichi_go":
                mas = planos_firmes(asia.disolver_recortes(china, asia.CHINA_OCUPADA + asia.ICHI_GO), "China ocupada")
                actual["china_ocupada"] = dict(actual["china_ocupada"], poligonos=mas)
            elif cambio == "rendicion":
                # Japón firma la rendición: lo que ocupaba vuelve a quien lo gobernaba (la entrega tardó
                # semanas); el mandato del Pacífico Sur queda en manos de Estados Unidos, que lo capturó
                # en la guerra; lo que tomó la Unión Soviética en agosto, como en frente_asia.py.
                for clave in list(actual):
                    if actual[clave].get("manda") == "jp" and clave in base and base[clave]["manda"] != "jp":
                        actual[clave] = base[clave]
                for clave in ("mandato_jp", "marianas", "marshall"):
                    if clave in base:
                        actual[clave] = tomada(clave, "us", ACLARE_TOMADO)
                actual.pop("china_ocupada")
                corea = [a for c in ("KOR", "PRK") for a in anillos(c)]
                actual["corea"] = dict(base["corea"], poligonos=planos_firmes(asia.disolver_recortes(corea, [asia.COREA_SUR]), "Corea"),
                                       rotulo=[36.4, 127.9])
                norte = planos_firmes(asia.disolver_recortes(corea, [asia.COREA_NORTE]), "Corea ocupada")
                actual["corea_norte"] = region("corea_norte", "Corea ocupada", "su", [40.2, 127.2], norte,
                                               med.aclarar(colores["su"], ACLARE_TOMADO), True)
                actual["jp"] = dict(base["jp"], poligonos=planos_firmes(med.disolver(sin_piezas("JPN")), "Japón"))
                actual["kuriles"] = region("kuriles", "Kuriles", "su", [46.5, 151.0], planos_firmes(kuriles, "Kuriles"),
                                           med.aclarar(colores["su"], ACLARE_TOMADO), True)
                actual["manchuria"] = dict(base["manchukuo"], id="manchuria", nombre="Manchuria", manda="su", ocupado=True,
                                           color=med.aclarar(colores["su"], ACLARE_TOMADO))
                actual.pop("manchukuo")
                actual["karafuto"] = tomada("karafuto", "su", ACLARE_TOMADO)
            else:
                que, clave = cambio
                if clave not in base:
                    print("Fuera del dibujo:", clave)
                    continue
                if que == "vuelve":
                    actual[clave] = base[clave]
                elif que == "jp":
                    actual[clave] = tomada(clave, "jp", ACLARE_OCUPADO)
                else:
                    actual[clave] = tomada(clave, que, ACLARE_TOMADO)
        estados.append(foto(fecha, nombre, actual))

    # Las regiones que no cambian se repiten en muchas fotos: sus polígonos van una sola vez en «formas».
    formas, claves = {}, {}
    for f in estados:
        for r in f["regiones"]:
            firma = json.dumps(r["poligonos"])
            if firma not in claves:
                nombre = r["id"]
                n = 2
                while nombre in formas:
                    nombre, n = f"{r['id']}_{n}", n + 1
                claves[firma] = nombre
                formas[nombre] = r["poligonos"]
        f["regiones"] = [{k: v for k, v in r.items() if k != "poligonos"} | {"forma": claves[json.dumps(r["poligonos"])]}
                         for r in f["regiones"]]
    salida = {
        "fuente": "Natural Earth admin 0, 1:50m (dominio público), agrupado en los estados, colonias y mandatos de 1939 a 1945.",
        "nota": "Generado con tools/fronteras/frente_pacifico.py: no editar a mano. Las longitudes van de 0 a 360 (el mapa cruza la "
                "línea de cambio de fecha). Manchukuo, la China ocupada, Karafuto, el golfo de Huon y Corea al norte del paralelo 38 "
                "se recortan con rectas, aproximado. Las fotos de 1939 y 1940 tienen las fechas de fronteras.json; las de después, "
                "las de lo que cambió en el Pacífico. Aproximado: Guadalcanal sigue del color de Japón hasta que Japón la deja "
                "(febrero de 1943) aunque se peleó desde agosto de 1942; no se dibujan el centro de las Salomón, la costa de Madang "
                "a Wewak, las islas que Estados Unidos dejó atrás en las Marshall ni Wake, Iwo Jima y Kwajalein (Natural Earth "
                "1:50m no las trae). En la última foto, la del día de la rendición de Japón, lo que Japón ocupaba vuelve a quien lo "
                "gobernaba antes y el mandato del Pacífico Sur queda en manos de Estados Unidos. «rotulo» es [latitud, longitud]. "
                "Cada región trae «forma», la clave de sus polígonos en «formas».",
        "formas": formas,
        "estados": estados,
    }
    (DATOS / "fronteras_pacifico.json").write_text(json.dumps(salida, ensure_ascii=False, separators=(",", ":")))
    if PROBLEMAS:
        print("Anillos que se cruzan en el dibujo:", sorted(set(PROBLEMAS)))
    print(f"Listo: {len(estados)} fotos, {len(estados[-1]['regiones'])} regiones en la última, "
          f"{(DATOS / 'fronteras_pacifico.json').stat().st_size // 1024} KB")


if __name__ == "__main__":
    main()
