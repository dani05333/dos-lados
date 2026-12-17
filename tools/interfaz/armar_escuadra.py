"""Arma una escuadra de cuatro soldados a partir de la figura de un solo soldado.

Las hojas de Gemini de China, Japón, Estados Unidos y la Unión Soviética trajeron un soldado
suelto por país, y en el mapa la ficha de infantería se veía como un hombre solo. Este script
copia al soldado cuatro veces (tres atrás, uno adelante, como las escuadras de Gran Bretaña o
Italia) y guarda la figura en el mismo tamaño de lienzo, con los pies del de adelante donde
estaban los del soldado suelto, así la ficha no se mueve de su base.

Uso (desde tools/interfaz):  python3 armar_escuadra.py cn jp us su
Lee soldados_sueltos/<país>_infanteria.png y escribe game/assets/batalla/figura_<país>_infanteria.png.
"""
import sys
from pathlib import Path

from PIL import Image

AQUI = Path(__file__).resolve().parent
BATALLA = AQUI.parent.parent / "game" / "assets" / "batalla"

# (centro x de los pies, y de los pies, escala), de atrás hacia adelante.
PUESTOS = [
    (121, 184, 0.66),
    (76, 202, 0.70),
    (166, 202, 0.70),
    (119, 222, 0.74),
]


def armar(pais: str) -> None:
    suelto = Image.open(AQUI / "soldados_sueltos" / f"{pais}_infanteria.png").convert("RGBA")
    caja = suelto.getbbox()
    soldado = suelto.crop(caja)
    # Los pies: el centro de la caja en x (el arma sobresale a la derecha, así que se usa
    # el centro del cuerpo, medido en la fila de los pies) y el borde de abajo en y.
    pies = soldado.crop((0, soldado.height - 6, soldado.width, soldado.height)).getbbox()
    pie_x = (pies[0] + pies[2]) / 2 if pies else soldado.width / 2
    lienzo = Image.new("RGBA", suelto.size, (0, 0, 0, 0))
    for x, y, escala in PUESTOS:
        chico = soldado.resize((round(soldado.width * escala), round(soldado.height * escala)), Image.LANCZOS)
        lienzo.alpha_composite(chico, (round(x - pie_x * escala), round(y - chico.height)))
    lienzo.save(BATALLA / f"figura_{pais}_infanteria.png")
    print(pais, lienzo.getbbox())


if __name__ == "__main__":
    for p in sys.argv[1:] or ["cn", "jp", "us", "su"]:
        armar(p)
