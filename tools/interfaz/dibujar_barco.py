"""Dibuja la ficha del barco de guerra (assets/batalla/figura_de_barco.png y su máscara
figura_de_barco_base.png) con el mismo estilo plano de la artillería: gris de campaña,
contorno oscuro y una sombra ovalada debajo, que es la parte que se tiñe con el color del bando.
Mira a la derecha. Uso: python3 tools/interfaz/dibujar_barco.py"""
from pathlib import Path
from PIL import Image, ImageDraw

CARPETA = Path(__file__).resolve().parents[2] / "game" / "assets" / "batalla"
ANCHO, ALTO = 238, 259
E = 4  # se dibuja 4 veces más grande y se achica, para bordes suaves

CONTORNO = (43, 38, 32, 255)
CASCO = (98, 111, 121, 255)
CASCO_OSCURO = (66, 76, 84, 255)
CUBIERTA = (140, 151, 160, 255)
SUPER = (120, 132, 141, 255)
SOMBRA = (70, 78, 86, 255)
VENTANA = (35, 40, 44, 255)


def p(lista):
    return [(x * E, y * E) for x, y in lista]


def poligono(d, puntos, relleno, grosor=2.2):
    d.polygon(p(puntos), fill=relleno)
    d.line(p(puntos + [puntos[0]]), fill=CONTORNO, width=int(grosor * E), joint="curve")


def caja(d, x0, y0, x1, y1, relleno, grosor=2.0):
    poligono(d, [(x0, y0), (x1, y0), (x1, y1), (x0, y1)], relleno, grosor)


def linea(d, a, b, grosor, color=CONTORNO):
    d.line(p([a, b]), fill=color, width=int(grosor * E))


figura = Image.new("RGBA", (ANCHO * E, ALTO * E), (0, 0, 0, 0))
mascara = Image.new("L", (ANCHO * E, ALTO * E), 0)
d = ImageDraw.Draw(figura)
m = ImageDraw.Draw(mascara)

# Sombra ovalada en el agua (la parte que se tiñe).
ovalo = [24 * E, 178 * E, 214 * E, 206 * E]
d.ellipse(ovalo, fill=SOMBRA)
m.ellipse(ovalo, fill=255)

# Mástil y antenas (detrás de todo).
linea(d, (128, 112), (128, 70), 2.6)
linea(d, (116, 82), (140, 82), 2.0)
linea(d, (128, 70), (64, 140), 1.0, (60, 60, 60, 255))
linea(d, (128, 70), (196, 136), 1.0, (60, 60, 60, 255))

# Casco: costado y cubierta.
poligono(d, [(30, 160), (210, 151), (224, 155), (204, 188), (50, 192)], CASCO, 2.6)
poligono(d, [(30, 160), (210, 151), (203, 144), (42, 151)], CUBIERTA, 2.2)
linea(d, (46, 180), (208, 172), 1.6, CASCO_OSCURO)  # línea de flotación
for x in range(60, 200, 22):  # portillos
    y = 166 - (x - 60) * 0.045
    d.ellipse([(x - 1.6) * E, (y - 1.6) * E, (x + 1.6) * E, (y + 1.6) * E], fill=VENTANA)

# Superestructura, puente y chimenea.
caja(d, 90, 128, 156, 149, SUPER)
caja(d, 112, 108, 140, 130, CUBIERTA)
caja(d, 116, 113, 136, 119, VENTANA, 1.2)
poligono(d, [(94, 106), (108, 106), (106, 130), (93, 130)], CASCO_OSCURO, 2.0)
caja(d, 92, 101, 110, 107, CONTORNO, 1.0)

# Torretas con cañones: dos a proa y una a popa.
for x0, x1, hacia in [(160, 182, 1), (140, 158, 1), (56, 80, -1)]:
    y0 = 136 if x0 != 140 else 128
    boca = (x1 + 24, y0 + 3) if hacia > 0 else (x0 - 24, y0 + 3)
    base = (x1, y0 + 4) if hacia > 0 else (x0, y0 + 4)
    linea(d, base, boca, 3.4)
    linea(d, (base[0], base[1] + 3), (boca[0], boca[1] + 3), 3.4)
    poligono(d, [(x0, y0 + 10), (x0 + 2, y0), (x1 - 2, y0), (x1, y0 + 10)], SUPER, 2.0)

figura = figura.resize((ANCHO, ALTO), Image.LANCZOS)
mascara = mascara.resize((ANCHO, ALTO), Image.LANCZOS)
figura.save(CARPETA / "figura_de_barco.png")
mascara.save(CARPETA / "figura_de_barco_base.png")
print("figura_de_barco.png", figura.size)
