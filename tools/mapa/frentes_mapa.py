"""Cómo calza cada mapa pintado de Gemini con la longitud y la latitud: uno por frente.

Lo usan tools/mapa/alinear_mapa.py (la deformación) y tools/mapa/costas.py (las costas).
«marco»: la zona del dibujo que es mapa (sin el borde de papel), en pixeles del original.
«puntos»: puntos de control leídos a ojo, (longitud, latitud) → pixel del original. Anclan el
ajuste; después las costas lo afinan solas.
«limites»: oeste, sur, este, norte (grados) de las costas que se guardan.
«grilla»: oeste, sur, este, norte, paso (grados) de la deformación que se guarda.
«centro»: (lon0, escala, lat0, escala) para normalizar (lon, lat): el ajuste queda estable.
"""

PUNTOS_EUROPA = [
    ((25.78, 71.17), (1010, 122)),   # cabo Norte
    ((24.15, 65.85), (945, 500)),    # Tornio, fondo del golfo de Botnia
    ((32.4, 67.15), (1190, 420)),    # Kandalaksha
    ((30.3, 59.93), (1140, 825)),    # San Petersburgo
    ((31.5, 60.9), (1175, 775)),     # lago Ladoga
    ((20.0, 60.2), (860, 810)),      # Åland
    ((18.1, 59.3), (800, 860)),      # Estocolmo
    ((18.5, 57.5), (820, 955)),      # Gotland
    ((16.6, 56.7), (770, 990)),      # Öland
    ((24.1, 57.0), (965, 970)),      # Riga
    ((24.9, 60.17), (1020, 808)),    # Helsinki
    ((24.75, 59.44), (1020, 850)),   # Tallin
    ((10.6, 57.74), (605, 855)),     # Skagen
    ((14.9, 55.1), (725, 1070)),     # Bornholm
    ((18.65, 54.4), (840, 1110)),    # Gdańsk
    ((7.05, 57.98), (520, 925)),     # Lindesnes
    ((5.3, 60.4), (460, 760)),       # Bergen
    ((12.1, 67.8), (660, 385)),      # Lofoten
    ((-5.7, 50.07), (175, 1310)),    # Land's End
    ((-3.37, 58.67), (230, 885)),    # Dunnet Head
    ((-1.3, 60.3), (290, 800)),      # Shetland
    ((-9.8, 51.45), (55, 1245)),     # Mizen Head
    ((-7.4, 55.38), (130, 1060)),    # Malin Head
    ((1.76, 52.48), (378, 1185)),    # Lowestoft
    ((1.35, 51.13), (360, 1255)),    # Dover
    ((4.76, 52.96), (460, 1155)),    # Den Helder
    ((-4.5, 54.2), (205, 1110)),     # isla de Man
    ((-4.8, 48.4), (195, 1380)),     # punta de Bretaña
    ((-9.3, 43.0), (75, 1620)),      # Finisterre
    ((-7.7, 43.8), (100, 1585)),     # Estaca de Bares
    ((-1.5, 43.5), (285, 1590)),     # Bayona
    ((-9.5, 38.8), (70, 1820)),      # cabo da Roca
    ((-9.0, 37.0), (80, 1905)),      # cabo San Vicente
    ((-5.35, 36.14), (170, 1950)),   # Gibraltar
    ((-2.2, 36.7), (290, 1895)),     # cabo de Gata
    ((0.2, 38.7), (345, 1735)),      # cabo de la Nao
    ((3.3, 42.3), (410, 1630)),      # cabo de Creus
    ((5.3, 43.3), (480, 1630)),      # Marsella
    ((8.9, 44.4), (550, 1580)),      # Génova
    ((3.0, 39.6), (405, 1785)),      # Mallorca
    ((9.4, 43.0), (578, 1635)),      # norte de Córcega
    ((8.9, 38.9), (570, 1820)),      # sur de Cerdeña
    ((12.3, 45.4), (660, 1525)),     # Venecia
    ((18.4, 39.8), (825, 1785)),     # tacón de Italia
    ((15.65, 38.0), (755, 1860)),    # Reggio
    ((12.4, 37.8), (665, 1870)),     # Marsala
    ((15.1, 36.7), (735, 1915)),     # cabo Passero
    ((22.5, 36.4), (940, 1935)),     # cabo Matapán
    ((23.6, 35.5), (960, 1970)),     # oeste de Creta
    ((26.3, 35.2), (1040, 1965)),    # este de Creta
    ((22.9, 40.6), (950, 1755)),     # Tesalónica
    ((30.7, 46.5), (1175, 1470)),    # Odesa
    ((33.5, 44.6), (1245, 1570)),    # Sebastopol
    ((36.5, 45.3), (1295, 1525)),    # estrecho de Kerch
    ((29.6, 45.2), (1110, 1545)),    # delta del Danubio
    ((27.9, 43.2), (1085, 1630)),    # Varna
    ((29.0, 41.1), (1115, 1720)),    # Bósforo
    ((26.4, 40.1), (1050, 1750)),    # Dardanelos
    ((35.1, 42.0), (1260, 1680)),    # Sinop
    ((28.2, 36.2), (1080, 1940)),    # Rodas
]

PUNTOS_MEDITERRANEO = [
    ((-5.7, 50.07), (298, 275)),     # Land's End
    ((-4.8, 48.4), (310, 325)),      # punta de Bretaña
    ((-9.8, 51.45), (202, 225)),     # Mizen Head
    ((1.35, 51.13), (448, 232)),     # Dover
    ((-1.6, 49.65), (380, 290)),     # Cherburgo
    ((-9.3, 43.0), (227, 508)),      # Finisterre
    ((-7.7, 43.8), (254, 483)),      # Estaca de Bares
    ((-9.5, 38.8), (221, 642)),      # cabo da Roca
    ((-9.0, 37.0), (231, 696)),      # cabo San Vicente
    ((-5.6, 36.0), (298, 729)),      # Tarifa, estrecho de Gibraltar
    ((-2.2, 36.7), (379, 688)),      # cabo de Gata
    ((0.2, 38.7), (415, 633)),       # cabo de la Nao
    ((3.3, 42.3), (477, 512)),       # cabo de Creus
    ((3.0, 39.6), (479, 618)),       # Mallorca
    ((9.4, 43.0), (607, 512)),       # norte de Córcega
    ((8.9, 38.9), (596, 646)),       # sur de Cerdeña
    ((11.05, 37.08), (637, 692)),    # cabo Bon
    ((12.4, 37.8), (668, 667)),      # Marsala
    ((15.1, 36.7), (721, 704)),      # cabo Passero
    ((15.65, 38.0), (754, 662)),     # Reggio
    ((18.4, 39.8), (792, 608)),      # tacón de Italia
    ((22.5, 36.4), (869, 721)),      # cabo Matapán
    ((23.6, 35.5), (893, 746)),      # oeste de Creta
    ((26.3, 35.2), (954, 754)),      # este de Creta
    ((34.6, 35.7), (1122, 739)),     # este de Chipre
    ((32.3, 35.0), (1071, 762)),     # oeste de Chipre
    ((36.1, 36.8), (1145, 705)),     # golfo de Alejandreta
    ((34.4, 31.5), (1132, 850)),     # Gaza
    ((32.55, 29.95), (1075, 900)),   # Suez
    ((35.0, 29.5), (1123, 914)),     # Áqaba
    ((34.25, 27.73), (1114, 955)),   # Ras Muhammad, punta del Sinaí
    ((48.0, 29.9), (1400, 889)),     # desembocadura del Shatt al-Arab
    ((42.9, 38.65), (1295, 645)),    # lago Van
    ((45.4, 37.7), (1343, 668)),     # lago Urmia
    ((29.0, 41.1), (1000, 564)),     # Bósforo
    ((33.5, 44.6), (1105, 455)),     # Sebastopol
    ((36.5, 45.3), (1164, 441)),     # estrecho de Kerch
    ((35.1, 42.0), (1141, 541)),     # Sinop
    ((41.6, 41.6), (1264, 541)),     # Batumi
    ((-17.5, 14.7), (48, 1270)),     # cabo Verde, Dakar
    ((-17.05, 20.77), (62, 1130)),   # cabo Blanco
    ((-14.5, 26.1), (105, 1010)),    # cabo Bojador
    ((-15.6, 27.9), (75, 940)),      # Gran Canaria
    ((-7.7, 4.4), (250, 1520)),      # cabo Palmas
    ((9.5, 4.0), (600, 1536)),       # fondo del golfo de Biafra
    ((8.7, 3.5), (585, 1545)),       # Bioko
    ((6.6, 0.3), (541, 1620)),       # Santo Tomé
    ((6.1, 4.3), (509, 1518)),       # delta del Níger
    ((14.0, 13.0), (693, 1311)),     # lago Chad
    ((12.3, -6.0), (664, 1773)),     # boca del Congo
    ((43.4, 12.6), (1289, 1344)),    # Bab el-Mandeb
    ((51.3, 11.8), (1455, 1344)),    # cabo Guardafui
    ((37.3, 12.0), (1170, 1341)),    # lago Tana
    ((33.0, -1.0), (1077, 1664)),    # lago Victoria
    ((45.3, 2.0), (1345, 1573)),     # Mogadiscio
    ((39.7, -4.05), (1227, 1705)),   # Mombasa
    ((18.5, -34.35), (782, 2475)),   # cabo de Buena Esperanza
    ((20.0, -34.8), (805, 2488)),    # cabo Agujas
    ((25.6, -33.9), (950, 2450)),    # bahía de Algoa
    ((31.0, -29.9), (1048, 2340)),   # Durban
    ((16.45, -28.6), (748, 2310)),   # boca del Orange
    ((32.7, -26.0), (1080, 2250)),   # bahía de Maputo
    ((36.3, -18.8), (1120, 2100)),   # boca del Zambeze
    ((49.25, -11.95), (1417, 1908)), # cabo de Ámbar, norte de Madagascar
    ((45.1, -25.6), (1342, 2242)),   # cabo Santa María, sur de Madagascar
    ((43.3, -11.6), (1292, 1904)),   # Gran Comora
]

PUNTOS_ATLANTICO = [
    ((-43.9, 59.8), (595, 555)),     # cabo Farewell, sur de Groenlandia
    ((-53.6, 69.8), (465, 240)),     # isla Disko
    ((-61.3, 66.6), (352, 358)),     # cabo Dyer, Baffin
    ((-64.7, 61.5), (315, 512)),     # isla Resolution
    ((-64.4, 60.4), (317, 542)),     # cabo Chidley
    ((-68.4, 58.1), (272, 600)),     # fondo de la bahía de Ungava
    ((-77.6, 62.6), (145, 488)),     # cabo Wolstenholme
    ((-79.5, 56.2), (127, 652)),     # islas Belcher
    ((-79.5, 51.5), (125, 760)),     # fondo de la bahía James
    ((-55.6, 51.6), (432, 787)),     # cabo Bauld, Terranova
    ((-59.3, 47.6), (390, 842)),     # cabo Ray
    ((-53.1, 46.65), (472, 865)),    # cabo Race
    ((-62.9, 49.4), (342, 805)),     # Anticosti
    ((-64.2, 48.8), (325, 825)),     # Gaspé
    ((-59.8, 46.0), (382, 867)),     # este de Cabo Bretón
    ((-60.0, 43.95), (380, 913)),    # isla Sable
    ((-65.6, 43.4), (305, 922)),     # cabo Sable, Nueva Escocia
    ((-70.0, 41.8), (252, 950)),     # cabo Cod
    ((-75.5, 35.25), (163, 1072)),   # cabo Hatteras
    ((-80.8, 26.9), (104, 1207)),    # lago Okeechobee
    ((-80.9, 25.15), (102, 1242)),   # punta de Florida
    ((-84.95, 21.86), (52, 1285)),   # cabo San Antonio, Cuba
    ((-74.1, 20.2), (192, 1310)),    # punta Maisí
    ((-77.3, 18.1), (147, 1340)),    # Jamaica
    ((-68.3, 18.6), (270, 1335)),    # cabo Engaño, La Española
    ((-66.4, 18.2), (292, 1340)),    # Puerto Rico
    ((-61.3, 10.45), (360, 1450)),   # Trinidad
    ((-71.6, 9.8), (225, 1458)),     # lago de Maracaibo
    ((-81.3, -4.68), (100, 1663)),   # punta Pariñas
    ((-69.4, -15.8), (253, 1810)),   # lago Titicaca
    ((-34.8, -7.15), (712, 1700)),   # punta do Seixas
    ((-54.95, -34.97), (453, 2100)), # punta del Este
    ((-56.7, -36.3), (418, 2125)),   # cabo San Antonio, Argentina
    ((-57.5, -38.0), (412, 2157)),   # Mar del Plata
    ((-64.0, -42.5), (325, 2240)),   # península Valdés
    ((-59.5, -51.7), (385, 2415)),   # Malvinas
    ((-64.3, -54.8), (325, 2490)),   # isla de los Estados
    ((-36.6, -54.3), (685, 2477)),   # Georgia del Sur
    ((-12.3, -37.1), (1003, 2142)),  # Tristán de Acuña
    ((-9.9, -40.3), (1040, 2201)),   # isla Gough
    ((-14.4, -7.95), (975, 1702)),   # Ascensión
    ((-5.7, -15.95), (1092, 1817)),  # Santa Elena
    ((18.5, -34.35), (1408, 2098)),  # cabo de Buena Esperanza
    ((8.7, 3.5), (1280, 1550)),      # Bioko
    ((7.4, 1.6), (1265, 1575)),      # Príncipe
    ((6.6, 0.3), (1255, 1593)),      # Santo Tomé
    ((5.6, -1.4), (1243, 1616)),     # Annobón
    ((14.5, 13.0), (1355, 1410)),    # lago Chad
    ((-17.5, 14.7), (937, 1383)),    # cabo Verde, Dakar
    ((-25.2, 17.05), (833, 1357)),   # Santo Antão
    ((-22.8, 16.1), (865, 1373)),    # Boa Vista
    ((-23.6, 15.05), (858, 1387)),   # Santiago, Cabo Verde
    ((-16.9, 32.7), (945, 1118)),    # Madeira
    ((-15.6, 27.95), (955, 1192)),   # Gran Canaria
    ((-13.6, 29.0), (985, 1180)),    # Lanzarote
    ((-31.2, 39.4), (757, 1003)),    # Flores, Azores
    ((-27.2, 38.7), (800, 1015)),    # Terceira
    ((-25.5, 37.8), (833, 1045)),    # São Miguel
    ((-5.6, 36.0), (1093, 1060)),    # estrecho de Gibraltar
    ((-9.0, 37.0), (1050, 1040)),    # cabo San Vicente
    ((-9.3, 43.0), (1045, 935)),     # Finisterre
    ((-4.8, 48.4), (1102, 832)),     # punta de Bretaña
    ((-5.7, 50.07), (1100, 800)),    # Land's End
    ((-9.8, 51.45), (1028, 762)),    # Mizen Head
    ((-7.4, 55.4), (1078, 682)),     # Malin Head
    ((-1.3, 60.3), (1140, 545)),     # Shetland
    ((-7.0, 62.0), (1065, 495)),     # Feroe
    ((-8.5, 71.0), (1050, 207)),     # Jan Mayen
    ((-24.5, 65.6), (848, 385)),     # noroeste de Islandia
    ((-13.5, 65.1), (985, 405)),     # este de Islandia
    ((-19.1, 63.4), (935, 452)),     # sur de Islandia
    ((7.05, 57.98), (1252, 598)),    # Lindesnes
    ((10.6, 57.74), (1312, 577)),    # Skagen
    ((8.1, 55.56), (1277, 665)),     # Blåvandshuk
    ((14.9, 55.1), (1366, 677)),     # Bornholm
]

FRENTES = {
    "europa": {
        "imagen": "res://assets/mapa/fondo.jpg",
        "carpeta": "",
        "datos": "mapa_fondo.json",
        "costas": "mapa_europa.json",
        "marco": (40, 50, 1415, 2540),
        "puntos": PUNTOS_EUROPA,
        "limites": (-12.0, 34.0, 42.0, 71.0),
        "grilla": (-14.0, 32.0, 44.0, 73.0, 0.5),
        "centro": (15.0, 30.0, 52.0, 20.0),
    },
    "mediterraneo": {
        "carpeta": "mediterraneo",
        "datos": "mapa_fondo_mediterraneo.json",
        "costas": "mapa_mediterraneo.json",
        "marco": (38, 38, 1474, 2648),
        "vista": (38, 38, 1436, 2610),  # x, y, ancho, alto: lo que se ve con el zoom al mínimo
        "puntos": PUNTOS_MEDITERRANEO,
        "limites": (-20.0, -37.0, 58.0, 60.0),
        "grilla": (-21.0, -38.0, 59.0, 61.0, 1.0),
        "centro": (19.0, 40.0, 12.0, 48.0),
    },
    "atlantico": {
        "carpeta": "atlantico",
        "datos": "mapa_fondo_atlantico.json",
        "costas": "mapa_atlantico.json",
        "marco": (36, 48, 1412, 2515),
        "vista": (36, 48, 1376, 2467),  # x, y, ancho, alto: lo que se ve con el zoom al mínimo
        "puntos": PUNTOS_ATLANTICO,
        "limites": (-100.0, -62.0, 30.0, 84.0),
        "grilla": (-100.5, -63.0, 31.5, 85.5, 1.5),
        "centro": (-35.0, 65.0, 12.0, 72.0),
    },
}
