"""Recorta y simplifica las costas de Natural Earth (dominio público) para el mapa de un frente.

Uso:  python tools/mapa/costas.py <frente> <ne_50m_land.geojson>
Escribe game/data/<costas> (ver tools/mapa/frentes_mapa.py) con el mismo formato que
game/data/mapa_europa.json: {"fuente", "limites", "tierras": [[lon, lat, lon, lat, ...], ...]}.
Hace lo mismo que game/herramientas/convertir_costas.gd, que armó el de Europa.
"""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from frentes_mapa import FRENTES  # noqa: E402

DATOS = Path(__file__).resolve().parents[2] / "game" / "data"
PASO_MINIMO = 0.08   # se saltan los puntos a menos de esto (grados) del anterior
AREA_MINIMA = 0.02   # islas más chicas que esto (grados cuadrados) no se dibujan


def recortar(anillo, oeste, sur, este, norte):
    """Sutherland-Hodgman contra la caja: sirve porque la caja es convexa."""
    bordes = [
        (lambda p: p[0] >= oeste, lambda a, b: _cruce_x(a, b, oeste)),
        (lambda p: p[0] <= este, lambda a, b: _cruce_x(a, b, este)),
        (lambda p: p[1] >= sur, lambda a, b: _cruce_y(a, b, sur)),
        (lambda p: p[1] <= norte, lambda a, b: _cruce_y(a, b, norte)),
    ]
    puntos = anillo
    for adentro, cruce in bordes:
        if not puntos:
            break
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


def _cruce_x(a, b, x):
    t = (x - a[0]) / (b[0] - a[0])
    return (x, a[1] + (b[1] - a[1]) * t)


def _cruce_y(a, b, y):
    t = (y - a[1]) / (b[1] - a[1])
    return (a[0] + (b[0] - a[0]) * t, y)


def simplificar(puntos):
    resultado = []
    for p in puntos:
        if not resultado or ((p[0] - resultado[-1][0]) ** 2 + (p[1] - resultado[-1][1]) ** 2) ** 0.5 >= PASO_MINIMO:
            resultado.append(p)
    return resultado


def area(puntos):
    return sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(puntos, puntos[1:] + puntos[:1])) / 2.0


def main():
    if len(sys.argv) < 3 or sys.argv[1] not in FRENTES:
        sys.exit(__doc__)
    frente = FRENTES[sys.argv[1]]
    oeste, sur, este, norte = frente["limites"]
    datos = json.loads(Path(sys.argv[2]).read_text())
    tierras = []
    for rasgo in datos["features"]:
        geometria = rasgo["geometry"]
        poligonos = [geometria["coordinates"]] if geometria["type"] == "Polygon" else geometria["coordinates"]
        anillos = [poligono[0] for poligono in poligonos]  # solo el borde de afuera
        if frente.get("huecos"):
            # Los huecos (el Caspio) van como anillos aparte: así sus costas sirven para calzar el mapa.
            anillos += [hueco for poligono in poligonos for hueco in poligono[1:]]
        for anillo in anillos:
            anillo = [tuple(p[:2]) for p in anillo]
            if anillo and anillo[0] == anillo[-1]:
                anillo = anillo[:-1]
            if este > 180 and anillo and max(p[0] for p in anillo) <= 0:
                # Frente que cruza la línea de cambio de fecha (Pacífico): lo que está al oeste de
                # Greenwich pasa a longitudes de 180 a 360. Natural Earth ya corta las tierras en 180.
                anillo = [(p[0] + 360, p[1]) for p in anillo]
            simple = simplificar(recortar(anillo, oeste, sur, este, norte))
            if len(simple) < 3 or abs(area(simple)) < AREA_MINIMA:
                continue
            tierras.append([round(v, 2) for p in simple for v in p])
    salida = {
        "fuente": "Natural Earth 1:50m, dominio público (naturalearthdata.com)",
        "limites": [oeste, sur, este, norte],
        "tierras": tierras,
    }
    (DATOS / frente["costas"]).write_text(json.dumps(salida, separators=(",", ":")))
    print(f"Listo: {len(tierras)} tierras, {sum(len(t) // 2 for t in tierras)} puntos")


if __name__ == "__main__":
    main()
