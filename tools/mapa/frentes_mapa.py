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

# Pacífico: el dibujo cruza la línea de cambio de fecha, así que aquí las longitudes van de 0 a 360
# (Hawái, -155.5, queda en 204.5).
PUNTOS_PACIFICO = [
    ((156.7, 50.87), (820, 505)),    # cabo Lopatka, sur de Kamchatka
    ((164.0, 58.9), (950, 220)),     # isla Karaginski
    ((166.2, 55.0), (992, 365)),     # isla de Bering
    ((167.8, 54.7), (1018, 380)),    # isla Medni
    ((173.0, 52.9), (1100, 440)),    # isla Attu, Aleutianas
    ((179.1, 62.2), (1230, 72)),     # cabo Navarin
    ((190.2, 63.4), (1377, 30)),     # isla San Lorenzo
    ((187.3, 60.4), (1340, 152)),    # isla San Mateo
    ((189.7, 57.2), (1375, 272)),    # isla San Pablo, Pribilof
    ((142.8, 54.4), (560, 385)),     # cabo Elizaveta, norte de Sajalín
    ((144.4, 48.9), (600, 585)),     # cabo Terpenia, Sajalín
    ((143.4, 46.0), (577, 662)),     # cabo Aniva, sur de Sajalín
    ((132.4, 45.0), (352, 705)),     # lago Khanka
    ((141.9, 45.5), (547, 690)),     # cabo Soya, norte de Hokkaido
    ((145.3, 44.35), (618, 712)),    # península de Shiretoko
    ((143.25, 41.9), (578, 790)),    # cabo Erimo
    ((137.3, 37.5), (452, 945)),     # punta de Noto
    ((138.4, 38.05), (477, 925)),    # isla de Sado
    ((139.85, 34.9), (510, 1015)),   # península de Boso
    ((135.77, 33.43), (420, 1063)),  # cabo Shionomisaki, Kii
    ((130.9, 37.5), (327, 943)),     # isla Ulleung
    ((129.0, 35.1), (297, 1003)),    # Busan
    ((129.3, 34.4), (298, 1032)),    # isla Tsushima
    ((126.5, 33.4), (240, 1065)),    # isla Jeju
    ((122.7, 37.4), (162, 952)),     # cabo Chengshan, Shandong
    ((121.2, 38.8), (134, 901)),     # Port Arthur, Liaodong
    ((122.2, 30.0), (166, 1150)),    # islas Zhoushan
    ((121.5, 25.3), (138, 1297)),    # norte de Formosa
    ((120.85, 21.9), (124, 1368)),   # sur de Formosa
    ((120.6, 18.5), (115, 1473)),    # cabo Bojeador, Luzón
    ((122.15, 18.6), (147, 1471)),   # cabo Engaño, Luzón
    ((142.2, 27.0), (556, 1240)),    # islas Bonin
    ((144.75, 13.45), (600, 1603)),  # Guam
    ((138.1, 9.5), (477, 1702)),     # Yap
    ((134.55, 7.45), (404, 1755)),   # Palaos
    ((125.2, 1.5), (212, 1905)),     # punta norte de Célebes
    ((183.4, 51.8), (1265, 470)),    # isla Adak, Aleutianas
    ((195.8, 54.8), (1420, 407)),    # isla Unimak
    ((200.5, 22.05), (1235, 1333)),  # Kauai
    ((202.0, 21.45), (1297, 1357)),  # Oahu
    ((203.3, 20.95), (1357, 1389)),  # Molokai y Maui
    ((204.1, 20.27), (1375, 1407)),  # punta norte de la isla de Hawái
    ((205.2, 19.5), (1422, 1445)),   # cabo Kumukahi, este de la isla de Hawái
    ((204.4, 18.9), (1400, 1472)),   # Ka Lae, sur de la isla de Hawái
    ((127.3, -8.4), (253, 2145)),    # punta este de Timor
    ((123.6, -10.3), (178, 2190)),   # punta oeste de Timor
    ((130.9, -11.55), (333, 2237)),  # isla Melville
    ((142.5, -10.7), (568, 2203)),   # cabo York
    ((140.8, -17.5), (505, 2378)),   # fondo del golfo de Carpentaria
    ((150.7, -10.65), (738, 2192)),  # punta este de Nueva Guinea
    ((148.4, -5.6), (687, 2067)),    # oeste de Nueva Bretaña
    ((155.3, -6.2), (823, 2087)),    # Bougainville
    ((160.1, -9.6), (922, 2168)),    # Guadalcanal
    ((161.0, -9.0), (938, 2143)),    # Malaita
    ((166.8, -15.4), (1053, 2307)),  # Espíritu Santo
    ((168.3, -17.7), (1087, 2370)),  # Efate
    ((164.0, -20.1), (1000, 2432)),  # punta noroeste de Nueva Caledonia
    ((167.0, -22.4), (1058, 2490)),  # punta sureste de Nueva Caledonia
    ((178.0, -17.8), (1250, 2362)),  # Viti Levu
    ((184.8, -21.2), (1395, 2455)),  # Tongatapu
]

PUNTOS_ESTE = [
    ((25.78, 71.17), (400, 122)),    # cabo Norte
    ((31.1, 70.37), (553, 188)),     # Vardø
    ((32.0, 69.9), (588, 224)),      # península de Rybachi
    ((33.4, 69.2), (625, 282)),      # boca del fiordo de Kola (Múrmansk)
    ((39.8, 68.15), (845, 400)),     # Sviatói Nos
    ((43.3, 68.65), (912, 320)),     # cabo Kanin
    ((49.1, 69.25), (1053, 270)),    # isla Kolguev
    ((44.2, 65.85), (1014, 461)),    # Mezén
    ((54.0, 68.15), (1195, 300)),    # delta del Pechora
    ((59.5, 70.1), (1307, 125)),     # isla Vaigach
    ((57.6, 70.5), (1250, 113)),     # Nueva Zembla, puerta de Kara
    ((40.5, 64.55), (850, 645)),     # Arcángel
    ((35.7, 65.05), (702, 622)),     # islas Solovetski
    ((38.1, 63.9), (775, 690)),      # Onega
    ((32.4, 67.15), (591, 467)),     # Kandalaksha
    ((27.6, 69.05), (452, 312)),     # lago Inari
    ((24.15, 65.85), (290, 560)),    # Tornio, fondo del golfo de Botnia
    ((20.0, 60.2), (148, 968)),      # Åland
    ((22.95, 59.82), (250, 1000)),   # Hanko
    ((28.75, 60.7), (462, 958)),     # Víborg
    ((30.3, 59.93), (502, 1003)),    # Leningrado, boca del Nevá
    ((24.75, 59.44), (318, 1030)),   # Tallin
    ((28.05, 59.47), (440, 1050)),   # Narva
    ((31.6, 60.85), (556, 975)),     # lago Ládoga
    ((35.4, 61.7), (690, 860)),      # lago Onega
    ((27.5, 58.65), (408, 1130)),    # lago Peipus
    ((31.3, 58.25), (545, 1140)),    # lago Ilmen
    ((18.5, 57.45), (65, 1218)),     # Gotland
    ((24.1, 56.95), (272, 1215)),    # Riga
    ((21.13, 55.7), (152, 1354)),    # Memel
    ((44.5, 48.7), (1105, 1845)),    # Stalingrado, recodo del Volga
    ((50.15, 53.2), (1265, 1475)),   # Samara, recodo del Volga
    ((47.9, 45.9), (1300, 2030)),    # delta del Volga
    ((29.65, 45.15), (410, 2150)),   # delta del Danubio
    ((32.5, 45.35), (565, 2115)),    # cabo Tarjankut, Crimea
    ((33.4, 44.4), (620, 2190)),     # cabo Sarych, Crimea
    ((36.5, 45.3), (740, 2125)),     # estrecho de Kerch
    ((38.9, 47.2), (870, 1975)),     # Taganrog
    ((27.5, 42.5), (332, 2310)),     # Burgas
    ((29.05, 41.15), (395, 2408)),   # Bósforo
    ((29.9, 40.75), (432, 2445)),    # Izmit
    ((41.63, 41.65), (990, 2348)),   # Batumi
    ((33.4, 38.75), (592, 2595)),    # lago Tuz
    ((43.0, 38.65), (1080, 2590)),   # lago Van
    ((45.3, 40.35), (1188, 2456)),   # lago Seván
    ((45.5, 37.7), (1200, 2645)),    # lago Urmía
    ((50.37, 40.47), (1455, 2420)),  # península de Absherón (Bakú)
    ((48.3, 42.05), (1328, 2328)),   # Derbent
]

PUNTOS_ASIA = [
    ((104.3, 77.7), (605, 88)),      # cabo Cheliuskin
    ((72.6, 66.6), (300, 345)),      # fondo del golfo del Obi
    ((109.4, 55.75), (778, 647)),    # norte del Baikal
    ((103.8, 51.7), (720, 790)),     # sur del Baikal
    ((74.0, 46.3), (205, 975)),      # oeste del Baljash
    ((79.2, 46.6), (303, 945)),      # este del Baljash
    ((77.3, 42.45), (263, 1080)),    # Issyk-Kul
    ((100.2, 36.9), (690, 1255)),    # lago Qinghai
    ((156.7, 50.9), (1470, 490)),    # cabo Lopatka, Kamchatka
    ((142.7, 54.4), (1240, 510)),    # norte de Sajalín
    ((124.3, 39.9), (1160, 1112)),   # boca del Yalu
    ((126.3, 34.6), (1210, 1225)),   # suroeste de Corea
    ((129.1, 35.1), (1265, 1210)),   # Busan
    ((126.5, 33.4), (1230, 1255)),   # Jeju
    ((122.7, 37.4), (1130, 1150)),   # punta de Shandong
    ((121.9, 31.3), (1150, 1365)),   # boca del Yangtsé
    ((121.6, 25.3), (1225, 1548)),   # norte de Taiwán
    ((120.85, 21.9), (1235, 1650)),  # sur de Taiwán
    ((109.8, 19.2), (940, 1742)),    # Hainan
    ((130.66, 31.0), (1335, 1294)),  # cabo Sata, sur de Kiushu
    ((77.55, 8.08), (190, 2085)),    # cabo Comorín
    ((80.6, 5.92), (275, 2138)),     # sur de Ceilán
    ((80.0, 9.8), (250, 2028)),      # Jaffna
    ((72.6, 22.3), (100, 1660)),     # fondo del golfo de Khambhat
    ((88.1, 21.6), (455, 1695)),     # boca del Hugli
    ((95.3, 5.6), (608, 2175)),      # punta norte de Sumatra
    ((104.8, 8.6), (845, 2075)),     # Ca Mau
    ((105.2, -6.8), (865, 2520)),    # oeste de Java
    ((114.4, -8.6), (1105, 2550)),   # este de Java
    ((116.9, 7.0), (1110, 2122)),    # Kudat, norte de Borneo
    ((117.2, 8.4), (1098, 2078)),    # sur de Palawan
    ((125.4, 5.6), (1350, 2120)),    # sur de Mindanao
    ((120.6, 18.6), (1215, 1735)),   # norte de Luzón
    ((121.2, 38.8), (1088, 1120)),   # Port Arthur, punta de Liaodong
    ((72.85, 18.95), (115, 1760)),   # Bombay
    ((83.3, 17.7), (322, 1795)),     # Visakhapatnam
    ((91.8, 22.3), (535, 1705)),     # Chittagong
    ((94.2, 16.0), (605, 1855)),     # cabo Negrais
    ((106.7, 20.85), (868, 1728)),   # Haiphong
    ((108.2, 16.05), (897, 1840)),   # Da Nang
    ((109.46, 12.65), (950, 1935)),  # cabo Varella
    ((141.9, 45.5), (1396, 778)),    # cabo Soya, Hokkaido
    ((145.6, 43.4), (1469, 800)),    # cabo Nosappu, Hokkaido
    ((140.0, 41.45), (1392, 905)),   # cabo Shirakami, Hokkaido
    ((143.25, 41.93), (1435, 867)),  # cabo Erimo, Hokkaido
    ((141.0, 41.5), (1411, 908)),    # Oma, norte de Honshu
    ((140.85, 35.7), (1477, 1090)),  # Choshi
    ((135.8, 33.45), (1408, 1186)),  # cabo Shiono, Kii
    ((133.0, 32.7), (1346, 1202)),   # cabo Ashizuri, Shikoku
    ((130.9, 33.95), (1308, 1202)),  # Shimonoseki
    ((54.0, 70.7), (170, 185)),      # sur de Nueva Zembla
    ((68.5, 76.95), (335, 88)),      # norte de Nueva Zembla
    ((162.0, 54.8), (1478, 395)),    # cabo Kronotski, Kamchatka
    ((164.5, 62.5), (1310, 165)),    # fondo del golfo de Pénzhina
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
    "este": {
        "carpeta": "este",
        "datos": "mapa_fondo_este.json",
        "costas": "mapa_este.json",
        "marco": (2, 2, 1510, 2686),
        "vista": (2, 2, 1508, 2684),  # x, y, ancho, alto: lo que se ve con el zoom al mínimo
        "puntos": PUNTOS_ESTE,
        "limites": (8.0, 33.0, 70.0, 75.0),
        "grilla": (7.5, 33.0, 70.5, 75.0, 1.5),
        "centro": (38.0, 20.0, 55.0, 12.0),
        "huecos": True,  # el Caspio es un hueco de la tierra de Natural Earth: sus costas también cuentan
    },
    "asia": {
        "carpeta": "asia",
        "datos": "mapa_fondo_asia.json",
        "costas": "mapa_asia.json",
        "marco": (2, 2, 1510, 2686),
        "vista": (2, 2, 1508, 2684),  # x, y, ancho, alto: lo que se ve con el zoom al mínimo
        "puntos": PUNTOS_ASIA,
        "limites": (35.0, -14.0, 192.0, 82.0),  # longitudes hasta 192: Chukotka pasa el cambio de fecha
        "grilla": (34.5, -15.0, 192.0, 82.5, 1.5),
        "centro": (110.0, 50.0, 35.0, 45.0),
        "huecos": True,  # el Caspio
    },
    "pacifico": {
        "carpeta": "pacifico",
        "datos": "mapa_fondo_pacifico.json",
        "costas": "mapa_pacifico.json",
        "marco": (2, 2, 1447, 2574),
        "vista": (2, 2, 1445, 2572),  # x, y, ancho, alto: lo que se ve con el zoom al mínimo
        "puntos": PUNTOS_PACIFICO,
        "limites": (95.0, -32.0, 220.0, 72.0),  # longitudes de 0 a 360
        "grilla": (94.5, -33.0, 220.5, 73.5, 1.5),
        "centro": (160.0, 60.0, 20.0, 50.0),
    },
}
