"""Las fronteras del frente del Este: game/data/fronteras_este.json.

Europa sale de game/data/fronteras.json (De Groot), con las mismas fechas. De Groot no pasa del
meridiano 42, así que la Unión Soviética se completa al este con los países de Natural Earth
(admin 0, 1:50m, dominio público) que eran soviéticos en 1939, Turquía se cambia por la de Natural
Earth y se suman Irán, Irak y Siria (mandato francés), que asoman abajo a la derecha del mapa.
Es lo mismo que hace tools/fronteras/frente_mediterraneo.py, recortado al mapa del Este.

Uso:  python tools/fronteras/frente_este.py <ne_50m_admin_0_countries.geojson>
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
# Dentro de la grilla del mapa (tools/mapa/frentes_mapa.py, frente «este»).
# Inclinada como los bordes del dibujo, con unos 40 pixeles de margen: más afuera los fiordos de
# Noruega, deformados por la grilla, se cruzan y el juego no los sabe rellenar.
CAJA = [(18.9, 33.05), (52.5, 33.05), (70.45, 74.95), (12.5, 74.95)]
PASO_MINIMO = 0.1
AREA_MINIMA = 0.01
ESTADOS = ["ir", "iq"]  # de los estados de frente_mediterraneo.py
MARGEN_DIBUJO = 20  # pixeles: una tierra que cae entera fuera del dibujo (más este margen) se bota
SIRIA = ("siria", "Siria y Líbano", "fr", [35.0, 38.3], ["SYR", "LBN"])


def simplificar(anillo):
    resultado = []
    for p in anillo:
        if not resultado or ((p[0] - resultado[-1][0]) ** 2 + (p[1] - resultado[-1][1]) ** 2) ** 0.5 >= PASO_MINIMO:
            resultado.append(p)
    return resultado


class Dibujo(pac.Dibujo):
    """Como el del Pacífico, con la grilla de mapa_fondo_este.json."""

    def __init__(self):
        datos = json.loads((DATOS / "mapa_fondo_este.json").read_text())
        g = datos["grilla"]
        self.oeste, self.sur, self.paso = g["oeste"], g["sur"], g["paso"]
        self.columnas, self.filas = g["columnas"], g["filas"]
        self.nudos = datos["nudos"]
        x0, y0, x1, y1 = datos["marco"]
        self.marco = (x0 - MARGEN_DIBUJO, y0 - MARGEN_DIBUJO, x1 + MARGEN_DIBUJO, y1 + MARGEN_DIBUJO)

    def se_ve(self, anillo):
        """Si la caja del anillo en el dibujo toca el marco (la Unión Soviética lo cubre entero)."""
        pixeles = [self.pixel(lon, lat) for lon, lat in anillo]
        x0, y0, x1, y1 = self.marco
        return (min(p[0] for p in pixeles) <= x1 and max(p[0] for p in pixeles) >= x0
                and min(p[1] for p in pixeles) <= y1 and max(p[1] for p in pixeles) >= y0)


DIBUJO = None


def densificar(anillo, paso=1.0):
    """Parte los lados largos (los del recorte): el juego dibuja rectos los lados en pixeles, y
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


def planos(anillos, simple_ya=False):
    """A la forma de fronteras.json, recortado en anillos simples dentro de la grilla y sin lo que
    cae fuera del dibujo. «simple_ya»: los de De Groot ya vienen simplificados (simplificarlos otra
    vez los puede cruzar)."""
    salida = []
    for anillo in (parte for a in anillos for parte in pac.partir_pellizcos(list(a))):
        for recortado in pac.recortar(anillo, CAJA):
            simple = recortado if simple_ya else simplificar(recortado)
            if len(simple) >= 3 and se_cruza(simple):
                simple = recortado
            listo = redondear(densificar(simple))
            if se_cruza(listo):  # un punto agregado, al redondearlo, cruzó un lado vecino
                listo = redondear(simple)
            for parte in pac.partir_pellizcos(listo):
                if len(parte) >= 3 and abs(med.area(parte)) >= AREA_MINIMA and DIBUJO.se_ve(parte):
                    salida.append([v for p in parte for v in p])
    return salida


def main():
    global DIBUJO
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    DIBUJO = Dibujo()
    paises = {f["properties"]["ADM0_A3"]: f["geometry"] for f in json.loads(Path(sys.argv[1]).read_text())["features"]}
    europa = json.loads((DATOS / "fronteras.json").read_text())
    colores = {}
    for foto in europa["estados"]:
        for r in foto["regiones"]:
            if r["id"] == r["manda"] and not r.get("ocupado"):
                colores.setdefault(r["id"], r["color"])

    def anillos(codigos):
        return med.disolver([a for c in codigos for a in med.anillos_de(paises, c)])

    def region(id_, nombre, manda, rotulo, poligonos, color, ocupado):
        return {"id": id_, "nombre": nombre, "manda": manda, "ocupado": ocupado, "color": color,
                "rotulo": rotulo or med.centro(poligonos), "poligonos": poligonos}

    turquia = planos(anillos(["TUR"]))
    media_caja = [(med.CORTE_DE_GROOT, -90.0), (90.0, -90.0), (90.0, 90.0), (med.CORTE_DE_GROOT, 90.0)]
    sovietico_este = planos(parte for a in anillos(med.SOVIETICOS) for parte in pac.recortar(a, media_caja))
    fijas = [region(id_, nombre, id_, rotulo, planos(anillos(codigos)), color, False)
             for id_, nombre, color, rotulo, codigos in med.ESTADOS if id_ in ESTADOS]
    siria = planos(anillos(SIRIA[4]))

    estados = []
    for foto in europa["estados"]:
        regiones = []
        for r in foto["regiones"]:
            r = dict(r)
            if r["id"] == "tr":
                r["poligonos"] = turquia
            else:
                r["poligonos"] = planos((list(zip(p[0::2], p[1::2])) for p in r["poligonos"]), simple_ya=True)
            if r["id"] == "su":
                r["poligonos"] = r["poligonos"] + sovietico_este
                r["bordes"] = [b for p in r["poligonos"] for b in med.bordes_sin_corte(p)]
            if r["poligonos"]:
                regiones.append(r)
        # Tras el armisticio de junio de 1940, el mandato francés obedece a Vichy.
        manda = "vi" if any(r["id"] == "vi" for r in foto["regiones"]) else SIRIA[2]
        regiones.append(region(SIRIA[0], SIRIA[1], manda, SIRIA[3], siria, med.aclarar(colores[manda]), True))
        regiones += fijas
        estados.append({"fecha": foto["fecha"], "nombre": foto["nombre"], "regiones": regiones})

    salida = {
        "fuente": europa["fuente"] + " Al este del meridiano 42, Turquía, Irán, Irak y Siria: Natural Earth admin 0 (dominio público).",
        "nota": "Generado con tools/fronteras/frente_este.py: no editar a mano. Europa es la de fronteras.json, con las mismas fechas, "
                "y la Unión Soviética se completa al este del meridiano 42 con Natural Earth. «bordes», si está, son las líneas de "
                "frontera de la región (sin el corte del meridiano 42). «rotulo» es [latitud, longitud].",
        "estados": estados,
    }
    (DATOS / "fronteras_este.json").write_text(json.dumps(salida, ensure_ascii=False, separators=(",", ":")))
    print(f"Listo: {len(estados)} fotos, {len(estados[-1]['regiones'])} regiones en la última, "
          f"{len(json.dumps(salida, separators=(',', ':'))) // 1024} KB")


if __name__ == "__main__":
    main()
