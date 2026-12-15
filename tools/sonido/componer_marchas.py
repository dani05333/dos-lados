"""Compone una marcha de batalla para cada país: batalla_de, batalla_fi y batalla_pl.

Cada una toma el tempo, el compás y el carácter de una marcha militar de su país.
Las melodías están escritas aquí, salvo la primera frase de Polonia, que sigue la
de «My, Pierwsza Brygada» (melodía de comienzos del siglo XX, de dominio público).
Los sonidos son sintetizados, así que el resultado se puede usar libremente (CC0).
Los detalles de dónde sale cada cosa están en game/assets/sonido/LEEME.md.

Usa los instrumentos de componer_musica.py y agrega tres para que suenen menos a
sintetizador: glockenspiel (Alemania), flautín (Alemania y Polonia) y cornos con
más aire al empezar cada nota.

Correr:  python3 tools/sonido/componer_marchas.py   (tarda un par de minutos)
"""

import numpy as np

from componer_musica import (AZAR, SR, Banda, acorde, filtrar, frase, guardar_ogg, hz, metal,
                             platillo, poner, timbal)


# --- Instrumentos nuevos ---------------------------------------------------------------

def soplo(x, f, fuerza):
    """Agrega el aire del comienzo de una nota de metal: un poco de ruido filtrado cerca del tono."""
    n = min(len(x), int(0.09 * SR))
    t = np.arange(n) / SR
    aire = filtrar(AZAR.normal(0, 1, n), f * 1.5, min(f * 6, 9000))
    aire *= np.exp(-t / 0.03) * 0.05 * fuerza / (np.abs(aire).max() + 1e-9)
    x = x.copy()
    x[:n] += aire
    return x


def glockenspiel(f, fuerza=0.6):
    """Láminas de metal golpeadas: parciales inarmónicos que se apagan solos."""
    n = int(1.6 * SR)
    t = np.arange(n) / SR
    s = np.zeros(n)
    for razon, amp, cae in ((1.0, 1.0, 0.7), (2.76, 0.35, 0.25), (5.40, 0.15, 0.08), (8.93, 0.06, 0.04)):
        s += amp * np.sin(2 * np.pi * f * razon * t) * np.exp(-t / cae)
    golpe = filtrar(AZAR.normal(0, 1, n), 3000, 12000) * np.exp(-t / 0.004) * 0.15
    return fuerza * (s + golpe)


def flautin(f, dur, fuerza=0.5):
    """Flautín: casi una sinusoide con un poco de aire y vibrato."""
    n = int((dur + 0.05) * SR)
    t = np.arange(n) / SR
    env = np.clip(t / 0.02, 0, 1) * np.clip((dur + 0.05 - t) / 0.05, 0, 1)
    vib = 1 + 0.005 * np.sin(2 * np.pi * 5.8 * t) * np.clip((t - 0.15) / 0.2, 0, 1)
    fase = 2 * np.pi * np.cumsum(f * vib) / SR
    tono = np.sin(fase) + 0.12 * np.sin(2 * fase) + 0.05 * np.sin(3 * fase)
    aire = filtrar(AZAR.normal(0, 1, n), f * 0.8, f * 3)
    aire *= 0.06 / (np.abs(aire).max() + 1e-9)
    return fuerza * env * (tono + aire)


class Marcha(Banda):
    """La banda de siempre, con metales que soplan y dos instrumentos agudos más."""

    def __init__(self, tempo, pulsos_por_compas, compases):
        super().__init__(tempo, pulsos_por_compas, compases)
        self.agudos = np.zeros_like(self.buf)

    def melodia(self, compas, notas, octava=0, fuerza=0.8, brillo=1.2, picado=0.82, voces=3):
        p = 0.0
        for m, d in notas:
            if m is not None:
                f = hz(m + 12 * octava)
                largo = d * self.pulso * (picado if d < 1 else 0.93)
                fz = fuerza * AZAR.uniform(0.92, 1.05)
                x = soplo(metal(f, largo, fz, brillo, voces=voces), f, fz)
                poner(self.metales, x, self.seg(compas, p) + AZAR.normal(0, 0.005))
            p += d

    def campanas(self, compas, notas, octava=1, fuerza=0.5):
        p = 0.0
        for m, d in notas:
            if m is not None:
                poner(self.agudos, glockenspiel(hz(m + 12 * octava), fuerza), self.seg(compas, p))
            p += d

    def pifano(self, compas, notas, octava=1, fuerza=0.45):
        p = 0.0
        for m, d in notas:
            if m is not None:
                largo = d * self.pulso * (0.8 if d < 1 else 0.92)
                poner(self.agudos, flautin(hz(m + 12 * octava), largo, fuerza), self.seg(compas, p))
            p += d

    def mezclar(self, metales=1.0, tambores=0.55, agudos=0.25, mojado=0.2, largo_sala=1.9):
        from componer_musica import sala, terminar
        mezcla = metales * self.metales / (np.abs(self.metales).max() + 1e-9)
        mezcla += tambores * self.tambores / (np.abs(self.tambores).max() + 1e-9)
        if np.abs(self.agudos).max() > 0:
            mezcla += agudos * self.agudos / np.abs(self.agudos).max()
        return terminar(sala(mezcla, mojado, largo_sala))


def compases_de_tambor(banda, c, acs, fuerza=0.5, rulo_cada=4, timbales=False):
    """Bajo, tambor y platillos para una frase: marcha de dos tiempos."""
    for i, ac in enumerate(acs):
        banda.golpe_bajo(c + i, [0, 1], 0.7, platillos=0.05)
        if timbales:
            raiz, _ = acorde(ac)
            poner(banda.tambores, timbal(hz(raiz), 0.45), banda.seg(c + i))
        if i % rulo_cada == rulo_cada - 1:
            banda.redoble(c + i, [0, 0.5], fuerza, acentos=(0,))
            banda.rulo(c + i, 1.0, 2.0, fuerza)
        else:
            banda.redoble(c + i, [0, 0.5, 0.75, 1.0, 1.5], fuerza * 0.9, acentos=(0, 1.0))


# --- Alemania: marcha prusiana en si bemol, con glockenspiel y flautín ------------------

def marcha_alemana():
    """2/4 a 117 pulsos por minuto, como las marchas prusianas de banda (Alte Kameraden).
    Forma: introducción, A, A', B con flautín, trío en mi bemol con glockenspiel."""
    intro = frase("F4:.5 F4:.25 F4:.25 F4:.5 Bb4:.5 D5:.5 D5:.25 D5:.25 D5:.5 F5:.5 "
                  "Eb5:.5 C5:.5 A4:.5 C5:.5 F5:1 r:1")
    a = frase("D5:1.5 C5:.5 Bb4:.5 F4:.5 Bb4:.5 D5:.5 C5:1 A4:.5 F4:.5 C5:1.5 r:.5 "
              "C5:1.5 Bb4:.5 A4:.5 F4:.5 A4:.5 C5:.5 Eb5:1 D5:.5 C5:.5 D5:1.5 r:.5")
    a2 = frase("D5:1.5 C5:.5 Bb4:.5 F4:.5 Bb4:.5 D5:.5 G5:1 F5:.5 Eb5:.5 D5:1.5 r:.5 "
               "C5:1 Eb5:.75 D5:.25 C5:.5 A4:.5 G4:.5 A4:.5 Bb4:1 F4:.5 D4:.5 Bb4:1.5 r:.5")
    b = frase("F5:.5 Eb5:.5 D5:.5 C5:.5 Bb4:1 G4:1 C5:.5 Bb4:.5 A4:.5 G4:.5 F4:2 "
              "G4:.5 A4:.5 Bb4:.5 C5:.5 D5:1 G5:1 F5:.75 Eb5:.25 D5:.5 C5:.5 C5:1.5 r:.5")
    trio = frase("Bb4:1.5 C5:.5 Eb5:1 G5:1 F5:.75 Eb5:.25 D5:.5 Eb5:.5 C5:2 "
                 "Ab4:1.5 Bb4:.5 C5:1 F5:1 Eb5:.75 D5:.25 C5:.5 D5:.5 Bb4:2 "
                 "Bb4:1.5 C5:.5 Eb5:1 G5:1 Bb5:.75 Ab5:.25 G5:.5 F5:.5 Eb5:1 C5:1 "
                 "Bb4:1 Eb5:1 D5:.75 C5:.25 D5:.5 F5:.5 Eb5:4")
    ac_intro = ["Bb", "Bb", "F7", "F7"]
    ac_a = ["Bb", "Bb", "F", "F", "F7", "F7", "Bb", "Bb"]
    ac_a2 = ["Bb", "Bb", "Eb", "Bb", "Cm", "F7", "Bb", "Bb"]
    ac_b = ["Bb", "Eb", "F", "F", "Gm", "Eb", "F", "F7"]
    ac_trio = ["Eb", "Eb", "Ab", "Ab", "Fm", "Bb7", "Eb", "Eb",
               "Eb", "Eb", "Ab", "Fm", "Bb7", "Bb7", "Eb", "Eb"]
    banda = Marcha(tempo=117, pulsos_por_compas=2, compases=4 + 8 * 4 + 16)
    banda.melodia(0, intro, fuerza=0.95, brillo=1.5)
    banda.melodia(0, intro, octava=-1, fuerza=0.6, brillo=1.0, voces=2)
    for i, ac in enumerate(ac_intro):
        banda.oompah(i, ac, 0.55, contratiempo=False)
    banda.rulo(0, 0, 2.0, 0.5)
    banda.golpe_bajo(2, [0], 0.9, platillos=0.4)
    banda.rulo(3, 0, 2.0, 0.55)
    c = 4
    for mel, acs in [(a, ac_a), (a2, ac_a2), (b, ac_b), (a2, ac_a2)]:
        banda.melodia(c, mel, fuerza=0.88, brillo=1.35)
        banda.melodia(c, mel, octava=-1, fuerza=0.42, brillo=0.8, voces=2)
        if mel is b:
            banda.pifano(c, mel, octava=1, fuerza=0.35)
        banda.choque(c, 0.45)
        for i, ac in enumerate(acs):
            banda.oompah(c + i, ac, 0.52)
        compases_de_tambor(banda, c, acs, 0.5)
        c += 8
    # Trío: cornos cantando, glockenspiel doblando la melodía, tambor más suave.
    banda.melodia(c, trio, fuerza=0.72, brillo=0.9, picado=0.93)
    banda.campanas(c, trio, octava=1, fuerza=0.5)
    banda.choque(c, 0.35)
    for i, ac in enumerate(ac_trio):
        banda.oompah(c + i, ac, 0.4)
        banda.golpe_bajo(c + i, [0], 0.5)
        banda.redoble(c + i, [0.5, 1.5] if i % 4 != 3 else [0, 0.5, 1.0], 0.3)
    banda.rulo(c + 15, 0, 2.0, 0.5)
    return banda.mezclar(tambores=0.55, agudos=0.3)


# --- Finlandia: marcha solemne en si bemol, ritmo con puntillo ---------------------------

def marcha_finlandesa():
    """4/4 a 98 pulsos por minuto, solemne y con ritmo de puntillo, como Porilaisten marssi.
    Forma: fanfarria, A (llamada con puntillo), B en sol menor que crece, A con todo."""
    fanfarria = frase("F4:.75 F4:.25 Bb4:.75 Bb4:.25 D5:.75 D5:.25 F5:1 "
                      "Eb5:.75 C5:.25 A4:.75 F4:.25 C5:2")
    a = frase("F4:.75 F4:.25 Bb4:2 C5:1 D5:.75 C5:.25 Bb4:.75 D5:.25 F5:2 "
              "Eb5:.75 D5:.25 C5:.75 Bb4:.25 A4:.75 Bb4:.25 C5:1 F4:3 r:1 "
              "F4:.75 F4:.25 Bb4:2 C5:1 D5:.75 C5:.25 Bb4:.75 D5:.25 G5:2 "
              "F5:.75 Eb5:.25 D5:.75 C5:.25 Bb4:.75 C5:.25 A4:1 Bb4:3 r:1")
    b = frase("D5:.75 D5:.25 G5:2 F5:1 Eb5:.75 D5:.25 C5:.75 Bb4:.25 A4:2 "
              "Bb4:.75 C5:.25 D5:.75 Eb5:.25 F5:.75 G5:.25 A5:1 F5:3 r:1 "
              "G5:.75 F5:.25 Eb5:2 D5:1 C5:.75 Bb4:.25 A4:.75 G4:.25 F#4:2 "
              "G4:.75 A4:.25 Bb4:.75 C5:.25 D5:.75 Eb5:.25 C5:1 F5:3 r:1")
    ac_fan = ["Bb", "F7"]
    ac_a = ["Bb", "Bb", "Eb", "F", "Bb", "Gm", "Cm", "Bb"]
    ac_b = ["Gm", "Cm", "Bb", "F", "Cm", "D", "Gm", "F7"]
    banda = Marcha(tempo=98, pulsos_por_compas=4, compases=2 + 8 * 3)
    banda.melodia(0, fanfarria, fuerza=0.9, brillo=1.4)
    banda.melodia(0, fanfarria, octava=-1, fuerza=0.55, voces=2)
    for i, ac in enumerate(ac_fan):
        banda.colchon(i, ac, 4, 0.3)
        poner(banda.tambores, timbal(hz(acorde(ac)[0]), 0.6), banda.seg(i))
    banda.rulo(1, 2, 4, 0.5)
    c = 2
    for vuelta, (mel, acs) in enumerate([(a, ac_a), (b, ac_b), (a, ac_a)]):
        fuerte = vuelta == 2
        banda.melodia(c, mel, fuerza=0.92 if fuerte else 0.8, brillo=1.4 if fuerte else 1.1)
        banda.melodia(c, mel, octava=-1, fuerza=0.5, brillo=0.8, voces=2)
        banda.choque(c, 0.5 if fuerte else 0.3)
        for i, ac in enumerate(acs):
            raiz, inter = acorde(ac)
            # Bajo en cada pulso y cornos en los contratiempos, como una marcha de cuatro.
            for pulso in range(4):
                x = metal(hz(raiz - 12 + (7 if pulso % 2 else 0)), banda.pulso * 0.6, 0.55, 0.7,
                          voces=2, vibrato=0)
                poner(banda.metales, x, banda.seg(c + i, pulso))
                for n in inter[:3]:
                    nota = raiz + 12 + n
                    while nota < 55:
                        nota += 12
                    x = metal(hz(nota), banda.pulso * 0.35, 0.22, 0.6, voces=2, vibrato=0)
                    poner(banda.metales, x, banda.seg(c + i, pulso + 0.5))
            banda.golpe_bajo(c + i, [0, 2], 0.7, platillos=0.04 if fuerte else 0)
            poner(banda.tambores, timbal(hz(raiz), 0.35), banda.seg(c + i))
            if i % 4 == 3:
                banda.rulo(c + i, 2.0, 4.0, 0.5)
            else:
                banda.redoble(c + i, [0, 0.75, 1.0, 2.0, 2.75, 3.0], 0.45, acentos=(0, 2.0))
        c += 8
    return banda.mezclar(tambores=0.55, mojado=0.24, largo_sala=2.2)


# --- Polonia: marcha de legiones en do menor, trío en mi bemol mayor ---------------------

def marcha_polaca():
    """2/4 a 112 pulsos por minuto, como Marsz Pierwszej Brygady.
    A en do menor (su primera frase sigue la melodía de la marcha), B que contesta, trío en
    mi bemol mayor con flautín, y vuelta a A."""
    a = frase("D5:.75 C5:.25 Eb5:1 D5:2 Eb5:.5 D5:.5 B4:2 r:1 "
              "C5:.75 D5:.25 Eb5:.5 C5:.5 G4:1 G5:1 Ab4:.5 F#4:.5 G4:2.5 r:.5 "
              "D5:.75 C5:.25 Eb5:1 D5:2 Eb5:.5 D5:.5 B4:2 D5:.5 F5:.5 "
              "Eb5:.75 D5:.25 C5:.5 Eb5:.5 D5:.5 B4:.5 G4:.5 B4:.5 C5:4")
    b = frase("Eb5:.75 Eb5:.25 G5:1 F5:.5 Eb5:.5 D5:1 C5:.75 C5:.25 F5:1 Eb5:.5 D5:.5 C5:1 "
              "B4:.5 C5:.5 D5:.5 Eb5:.5 F5:.5 D5:.5 B4:.5 G4:.5 Ab4:.75 G4:.25 F4:.5 Eb4:.5 D4:2 "
              "Eb5:.75 Eb5:.25 G5:1 F5:.5 Eb5:.5 D5:1 C5:.75 C5:.25 Ab5:1 G5:.5 F5:.5 Eb5:1 "
              "D5:.5 Eb5:.5 F5:.5 D5:.5 Eb5:.5 C5:.5 B4:.5 D5:.5 C5:4")
    trio = frase("Bb4:.5 Eb5:1 G5:.5 F5:.75 Eb5:.25 D5:.5 Eb5:.5 F5:3.5 r:.5 "
                 "Ab4:.5 D5:1 F5:.5 Eb5:.75 D5:.25 C5:.5 D5:.5 Eb5:3.5 r:.5 "
                 "Bb4:.5 Eb5:1 G5:.5 Bb5:.75 Ab5:.25 G5:.5 F5:.5 G5:2 C5:2 "
                 "Bb4:.5 Eb5:.5 G5:.5 F5:.5 Eb5:1 D5:1 Eb5:3.5 r:.5")
    ac_a = ["G", "Cm", "G", "G", "Cm", "Cm", "Cm", "G",
            "G", "Cm", "G", "G", "Cm", "G7", "G7", "Cm"]
    ac_b = ["Cm", "Cm", "Fm", "Fm", "G", "G", "Ab", "G",
            "Cm", "Cm", "Fm", "Ab", "Bb", "Cm", "G7", "Cm"]
    ac_trio = ["Eb", "Eb", "Bb", "Bb", "Bb7", "Bb7", "Eb", "Eb",
               "Eb", "Eb", "Eb", "Ab", "Eb", "Bb7", "Eb", "Eb"]
    banda = Marcha(tempo=112, pulsos_por_compas=2, compases=16 * 4)
    c = 0
    for mel, acs, tipo in [(a, ac_a, "a"), (b, ac_b, "b"), (trio, ac_trio, "trio"), (a, ac_a, "a")]:
        if tipo == "trio":
            banda.melodia(c, mel, fuerza=0.75, brillo=1.0, picado=0.9)
            banda.pifano(c, mel, octava=1, fuerza=0.4)
            banda.choque(c, 0.4)
            for i, ac in enumerate(acs):
                banda.oompah(c + i, ac, 0.42)
                banda.golpe_bajo(c + i, [0], 0.5)
                banda.redoble(c + i, [0.5, 1.5], 0.3)
            banda.rulo(c + 15, 0, 2.0, 0.5)
        else:
            banda.melodia(c, mel, fuerza=0.88, brillo=1.3)
            banda.melodia(c, mel, octava=-1, fuerza=0.48, brillo=0.85, voces=2)
            banda.choque(c, 0.45)
            for i, ac in enumerate(acs):
                banda.oompah(c + i, ac, 0.55)
            compases_de_tambor(banda, c, acs, 0.52, timbales=True)
        c += 16
    return banda.mezclar(tambores=0.58, agudos=0.22)


if __name__ == "__main__":
    guardar_ogg("batalla_de", marcha_alemana())
    guardar_ogg("batalla_fi", marcha_finlandesa())
    guardar_ogg("batalla_pl", marcha_polaca())
