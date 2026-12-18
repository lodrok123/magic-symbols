# -*- coding: utf-8 -*-
"""Tanda de conceptos «lugares únicos del bosque» (11/12/2026, Pablo: «genera lugares únicos para bosque. Puedes referenciarte en los pptx y en otros juegos»).

Escribe docs/conceptos/lugares_bosque/: conceptos.json, analisis.json y <n>.jpg (el plano de cada lugar, dibujado aquí).
No pisa revision.json. Se abre con:  godot --path . res://laboratorios/LabRevisionConceptos.tscn -- res://docs/conceptos/lugares_bosque

    python herramientas/tanda_lugares_bosque.py
"""
import io, json, os
from PIL import Image, ImageDraw, ImageFont

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEST = os.path.join(RAIZ, 'docs', 'conceptos', 'lugares_bosque')

# Letras del plano: terreno
TERRENO = {
    '#': ((34, 70, 44), 'árboles (muro)'), '.': ((150, 190, 110), 'claro'), ',': ((120, 170, 95), 'hierba'), 'g': ((176, 142, 96), 'senda'),
    '~': ((70, 130, 190), 'agua'), 'R': ((170, 170, 165), 'losas / vado'), 'M': ((105, 105, 110), 'muro de piedra'), 'P': ((110, 74, 44), 'empalizada'),
    ' ': ((40, 34, 30), 'foso (−1)'), 'r': ((120, 78, 60), 'raíz'), '^': ((135, 150, 120), 'cuesta de roca'),
}
# Letras del plano: objetos (se dibujan sobre claro)
OBJETO = {
    'S': ('entrada', (60, 200, 90)), 'X': ('salida', (230, 210, 60)), 'C': ('cofre', (220, 170, 40)), 'L': ('cofre legendario', (255, 120, 220)), 'E': ('cofre épico', (170, 110, 240)),
    'T': ('brasero / farol', (255, 140, 40)), 'A': ('arco de ladrillo', (190, 110, 80)), 'K': ('carro y fardos', (150, 110, 70)), 'z': ('zarza seca (arde)', (160, 140, 60)),
    'u': ('cuenco de savia', (200, 60, 50)), 'I': ('atril / tabla', (240, 230, 200)), 'O': ('piedra fita', (135, 135, 140)), 'Q': ('laxe con laberinto', (200, 200, 195)),
    'W': ('loberno', (230, 60, 60)), 'J': ('jabalí', (230, 60, 60)), 'G': ('guardia sumicio', (230, 60, 60)), 'H': ('colmena', (240, 200, 80)), 'c': ('calavera', (235, 235, 225)),
    'D': ('molino', (150, 100, 70)), 'm': ('rueda del molino', (120, 80, 50)), 'B': ('compuerta', (90, 90, 100)), 'F': ('fuente', (110, 190, 230)), 'p': ('peto de ánimas', (210, 210, 220)),
    'b': ('banco', (150, 110, 70)), 'k': ('saco del biosbardo', (200, 180, 140)), 'n': ('nota', (255, 255, 255)), 'h': ('huellas', (90, 70, 50)), 'd': ('dedo del titán', (125, 135, 120)),
    'V': ('puerta de leño', (140, 96, 56)), 'y': ('helechos', (70, 150, 80)),
}

LUGARES = [
 {"id": 1, "titulo": "LA BOCA DE LOS TÚNELES", "nivel_destino": "Bosque 01 (llegada desde la cueva)",
  "receta": "LLEGADA · sin combate · guion: Terra Fina (diap. 19 y 45) · juegos: salida de la cueva al mundo abierto (Zelda BotW, Tunic)",
  "objetivo": "El primer sitio del bosque: la boca por la que salen los Mouros Viajeros. Sustituye al claro «La entrada», que hoy está vacío en los cinco bosques.",
  "antes": "Un arco de ladrillo mouro encajado en la roca (la «puerta-túnel con enladrillado» del guion), un farol encendido, el carro y los fardos de un viajero que no está. La senda baja recta hacia un hueco entre árboles por el que se ve el primer claro: la vista enseña adónde ir.",
  "solucion": "Nada que resolver. Un cofre pequeño con poción junto al carro (regalo de viajero) y la tabla con el aviso de los rateros del bosque. Es el punto de reaparición del nivel.",
  "reutilizacion_y_trabajo_pendiente": "Piezas que ya existen: lost_minearch, lost_lantern, prov_cart, lost_bag_a, lost_box_a, calca de runa, cartel, cofre. Trabajo: plano de 9 × 8 a mano y plantilla de lugar.",
  "plano": ["#########", "###MAM###", "###.S.###", "##K.g.T##", "##C.g.I##", "###.g.###", "####g####", "####X####"],
  "analisis": {"existe": "Todas las piezas (arco de mina de Lost Cave, farol con luz, carro, fardos, cartel, cofre). El generador ya coloca lugares a mano en un claro del bosque.",
               "falta": "Solo el plano y la plantilla. El texto de la tabla.",
               "riesgo": "Que el arco de Lost Cave no case con la roca del borde del bosque (materiales de cueva en exterior).",
               "mejora": "Usarlo también como entrada desde la cueva en BosqueProto01: hoy se aparece en un claro sin nada.",
               "coste": "bajo", "recomendacion": "aceptar"}},
 {"id": 2, "titulo": "LA RAÍZ QUE SANGRA", "nivel_destino": "Bosque 01 o 02 (desvío con premio)",
  "receta": "FUEGO PRECISO → PREMIO DE VIDA · guion: Terra Fina (diap. 14, la sangre de Giamonios) · juegos: raíces del Gran Árbol Deku (Zelda), santuarios de Kena",
  "objetivo": "Una raíz de Giamonios, gruesa como un tronco, cruza el claro; de sus grietas aflora savia rojiza que alguien recogía en cuencos. Es el sitio del fragmento de savia del nivel.",
  "antes": "La raíz parte el claro en dos. A este lado, tres cuencos de piedra con savia y el atril de un aprendiz. Al otro, el cofre épico, a la vista. Un zarzal seco tapa el único hueco bajo la raíz.",
  "solucion": "Se quema el zarzal y se pasa por debajo de la raíz. La savia de los cuencos arde: si la flecha va descuidada prende los cuencos y hay que esperar. Premio: fragmento de savia.",
  "reutilizacion_y_trabajo_pendiente": "Piezas que ya existen: raiz_mundo, raices_musgo, lost_root_*, cuenco_piedra, atril, seto (zarza), cofre épico, pieza vena. Trabajo: plano de 11 × 8 y plantilla; decidir si la savia de los cuencos arde.",
  "plano": ["###########", "##...E...##", "##.......##", "rrrrrzrrrrr", "##.u.g.u.##", "##.I.g.u.##", "###..g..###", "#####S#####"],
  "analisis": {"existe": "Modelo de raíz grande (raiz_mundo), cuencos, atril, zarza que arde, cofre épico con fragmento de savia.",
               "falta": "Savia que arde en el cuenco (opcional). Sin eso es un puzle de un paso.",
               "riesgo": "Demasiado fácil: quemar una zarza ya se hace en muchas salas.",
               "mejora": "Que el paso bajo la raíz sea de una casilla y el zarzal tenga dos tramos con un cuenco entre medias: quemar el primero sin prender el cuenco.",
               "coste": "bajo", "recomendacion": "aceptar"}},
 {"id": 3, "titulo": "LA LAXE DEL LABERINTO", "nivel_destino": "Bosque 01 (lugar del glifo Rebote)",
  "receta": "LUGAR DEL GLIFO · guion: mapa conceptual (Bosque 01 da Rebote) · Galicia: petroglifos de Mogor · juegos: páginas doradas de Tunic, santuarios de Zelda",
  "objetivo": "El sitio donde se gana el glifo del nivel. Hoy el cofre legendario va en un claro cualquiera («El claro del tesoro»).",
  "antes": "Una losa de granito grande con un laberinto grabado, dentro de un corro de piedras fitas. En el centro, el cofre legendario. Dos braseros apagados a los lados, cada uno detrás de una piedra fita.",
  "solucion": "El cofre se abre sin más y da el Rebote. Al cogerlo, la salida del corro se cierra con zarzas verdes: los dos braseros solo se encienden rebotando la flecha en las piedras. Encendidos, las zarzas se retiran.",
  "reutilizacion_y_trabajo_pendiente": "Piezas que ya existen: calca_petroglifo_suelo, calca_espiral_suelo, piedra_est_*, lost_totemrock_*, pila_ofrenda, braseros, cofre legendario; el puzle es rebote_brasero_pared con otra forma. Trabajo: plano de 11 × 10 y plantilla.",
  "plano": ["###########", "###.O.O.###", "##O.....O##", "##.T.Q.T.##", "#O..QLQ..O#", "##...Q...##", "##O.....O##", "###.OgO.###", "#####g#####", "#####S#####"],
  "analisis": {"existe": "Calcas de petroglifo y espiral, piedras fitas, braseros, cofre legendario, mecánica de rebote y su plantilla aceptada.",
               "falta": "El cierre de zarzas que se retira (hoy hay verja y seto).",
               "riesgo": "La calca del laberinto a escala de la losa puede verse borrosa. El rebote en piedras redondas no es predecible: usar caras planas.",
               "mejora": "Menhires de cara plana orientados para que el rebote sea de 90°.",
               "coste": "bajo", "recomendacion": "aceptar"}},
 {"id": 4, "titulo": "EL FOXO DEL LOBO", "nivel_destino": "Bosque 02 (combate con premio)",
  "receta": "EMBOSCADA · LOBERNOS · Galicia: foxos do lobo (trampas de muros convergentes) · juegos: arenas que se cierran de Hades y Death's Door",
  "objetivo": "Un combate con sitio propio y con premio. Hoy los claros de combate apartados no dan nada.",
  "antes": "Dos muros de piedra seca que se van juntando en embudo hasta un foso. Calaveras de animal en los muros. Al fondo del embudo, antes del foso, un cofre épico a la vista.",
  "solucion": "Al abrir el cofre, tres lobernos saltan por encima de los muros (es una emboscada: no salen al encuentro). El embudo deja poco sitio: se pelea de espaldas al foso o se sale hacia la boca ancha. Premio: el cofre épico y, al limpiar, un segundo cofre.",
  "reutilizacion_y_trabajo_pendiente": "Piezas que ya existen: shd_stone_fence, muro_curvo_piedra, shd_animalskull, loberno, vigía con sale=no, foso a −1. Trabajo: plano de 11 × 10 y plantilla.",
  "plano": ["###########", "####   ####", "###M   M###", "###M.E.M###", "##WM...MW##", "##M.....M##", "#M.c...c.M#", "#M.......M#", "#....g....#", "#####S#####"],
  "analisis": {"existe": "Lobernos, emboscada (vigía con sale=no), muros de piedra seca, calaveras, concepto de alturas con foso −1.",
               "falta": "El fondo y las paredes del foso en el bosque (tarjeta de los fosos −1).",
               "riesgo": "El salto del loberno por encima de un muro no está probado. Caer al foso: está abierta la pregunta de si quita vida.",
               "mejora": "Si el salto sobre el muro falla, que entren por dos portillos rotos del muro.",
               "coste": "medio", "recomendacion": "aceptar"}},
 {"id": 5, "titulo": "EL CORTÍN", "nivel_destino": "Bosque 01 o Bosque del Guardabosques",
  "receta": "DEFENSA · JABALÍ · Galicia: cortíns de Os Ancares (colmenares cercados contra el oso) · guion: Botánica y Herboristería (Monte Sumicio, diap. 36)",
  "objetivo": "Mete en el bosque al jabalí, que está en la tabla del bioma y no sale en ningún nivel. Da un sitio a las colmenas.",
  "antes": "Un cercado redondo de piedra, alto, con una puerta estrecha. Dentro, colmenas. Fuera, un jabalí con barda de madera hoza junto al muro.",
  "solucion": "El jabalí embiste a quien se acerca. Su barda es de madera: arde. Dentro del cortín no cabe, así que la puerta es refugio. Vencido el jabalí, se recoge de las colmenas con calma.",
  "reutilizacion_y_trabajo_pendiente": "Piezas que ya existen: muro_curvo_piedra, colmena, verraco con barda de madera, zona de recolectables. Trabajo: plano de 11 × 9 y plantilla; decidir qué dan las colmenas.",
  "plano": ["###########", "##,,,,,,,##", "#,,MMMMM,,#", "#,M.H.H.M,#", "#,M.....MJ#", "#,M.H.H.M,#", "#,,MM.MM,,#", "##,,,g,,,##", "#####S#####"],
  "analisis": {"existe": "Colmena (pieza), muro curvo de piedra, jabalí con barda de madera débil al fuego.",
               "falta": "No hay objeto «miel»: hoy la colmena da lo que dé en Bosque_02. El muro curvo hay que comprobar que cierra un círculo.",
               "riesgo": "El jabalí necesita sitio para embestir: el anillo de hierba de fuera tiene que tener 3 casillas.",
               "mejora": "Agrandar el claro a 13 × 11.",
               "coste": "bajo", "recomendacion": "aceptar"}},
 {"id": 6, "titulo": "EL MUÍÑO DE LA RIBERA", "nivel_destino": "Bosque del Guardabosques (el puente que se alimenta con agua)",
  "receta": "AGUA → PASO · guion: mapa conceptual («hay un puente que hay que alimentar con agua para pasar») · Galicia: muíños de río · juegos: molinos de Zelda",
  "objetivo": "Convierte el cruce del río, que hoy es un vado genérico en todos los bosques, en un lugar reconocible. Es el paso con agua que pide el mapa conceptual.",
  "antes": "Un molino de piedra sobre el río con la rueda parada. El canal que lo alimenta está seco: una compuerta lo cierra aguas arriba. El puente de tablas del molino está recogido.",
  "solucion": "Se llena el canal (agua en la poza de arriba o abrir la compuerta), la rueda gira y tiende el puente. Cofre dentro del molino.",
  "reutilizacion_y_trabajo_pendiente": "Piezas que ya existen: prov_watermill_house, prov_watermill_wheel, molino (pieza con umbral), cuenca, compuerta, puente que se tiende por regla. Es puente_aliviadero con edificio. Trabajo: plano de 13 × 9 sobre el río y plantilla.",
  "plano": ["#############", "##..~~~..,,##", "##..~B~..,,##", "#,..~~~RmD.,#", "#S.g~~~RRDC,#", "#,..~~~..,,X#", "##..~~~..,,##", "##,.~~~.,,###", "#############"],
  "analisis": {"existe": "Casa y rueda de molino del pack, pieza molino que gira con caudal, compuertas con su modelo, puente que se tiende.",
               "falta": "Colocar un lugar ENCIMA del río del generador: hoy los lugares van en claros. La rueda del pack no gira (es decorado).",
               "riesgo": "Es el más caro de encajar en un bosque generado: el río lo traza el algoritmo.",
               "mejora": "Primera versión con su propio tramo de río dentro del plano del lugar, en un claro al lado del cauce.",
               "coste": "medio", "recomendacion": "aceptar"}},
 {"id": 7, "titulo": "EL APOSTADERO DEL BIOSBARDO", "nivel_destino": "Bosque 02 (las notas de la misión)",
  "receta": "HISTORIA · NOTA · guion: Monte Sumicio (diap. 32, la prueba del Biosbardo) y mapa conceptual (misión 01 b) · juegos: notas de Tunic y Hob",
  "objetivo": "El sitio donde se encuentran las notas de la misión del biosbardo. Cuenta la broma de los guardias sin diálogo.",
  "antes": "Un claro pequeño y oscuro. Un saco abierto sujeto con estacas, un farol apagado y una tabla con la rima («Biosbardo, vinte pró saco…»). Huellas grandes que no son de biosbardo rodean el saco y se van al bosque.",
  "solucion": "Se enciende el farol, como manda la rima. No viene ningún biosbardo: la luz enseña la nota dentro del saco. Las huellas señalan hacia la guarida del Canouro.",
  "reutilizacion_y_trabajo_pendiente": "Piezas que ya existen: lost_bag_a, lost_lantern (farol que se enciende), cartel, calca de huellas (por hacer con una calca existente). Trabajo: plano de 7 × 7; se repite con variantes, una por nota.",
  "plano": ["#######", "##h.h##", "#h.k.h#", "#T.n.I#", "##...##", "###g###", "###S###"],
  "analisis": {"existe": "Saco, farol que se enciende con fuego, cartel con texto.",
               "falta": "El objeto «nota» y su lectura no existen. Calca de huellas.",
               "riesgo": "Sin sistema de notas el lugar se queda en decorado.",
               "mejora": "Primera versión: la nota es un cofre pequeño que da un objeto de misión con texto.",
               "coste": "medio", "recomendacion": "aceptar"}},
 {"id": 8, "titulo": "EL PORTÓN DE LEÑO", "nivel_destino": "Bosque 02 (salida hacia Monte Sumicio)",
  "receta": "REMATE DEL NIVEL · guion: Monte Sumicio (diap. 3 y 4, el camino de subida y la muralla de leño) · juegos: puertas de aldea de Zelda",
  "objetivo": "Da final al nivel: hoy el claro de salida está vacío. Es donde los guardias se ríen de Mid hasta que trae las notas.",
  "antes": "La senda sale de los helechos y sube por roca desnuda. Arriba, una empalizada de troncos aguzados y una puerta cerrada. Dos guardias sumicios asoman por encima.",
  "solucion": "Sin las notas, los guardias sueltan la rima y no abren. Con las notas, la puerta se abre y es la salida a Monte Sumicio.",
  "reutilizacion_y_trabajo_pendiente": "Piezas que ya existen: empalizada del campamento goblin, prov_fence, puerta con condición (abre con una flag), rocas de montaña. Trabajo: plano de 11 × 8 y plantilla.",
  "plano": ["PPPPPXPPPPP", "PPG.PVP.GPP", "###^^^^^###", "##^^^g^^^##", "##y^^g^^y##", "#yy,,g,,yy#", "##y,,g,,y##", "#####S#####"],
  "analisis": {"existe": "Empalizada, puerta que abre con una flag, salida de nivel.",
               "falta": "Guardias que hablen desde lo alto (hoy los personajes con diálogo están en Monte Sumicio). El suelo de roca de la cuesta en el bosque.",
               "riesgo": "Depende de la misión de las notas, que no está montada.",
               "mejora": "Primera versión sin misión: puerta abierta y guardias de adorno.",
               "coste": "medio", "recomendacion": "aceptar"}},
 {"id": 9, "titulo": "LA FUENTE DEL PETO", "nivel_destino": "Cualquier bosque (a media ruta)",
  "receta": "DESCANSO · Galicia: petos de ánimas y fuentes de cruce de caminos · juegos: fuente de Hades, banco de Hollow Knight, hoguera de Dark Souls",
  "objetivo": "Una pausa a mitad de la ruta, que hoy tiene tramos de hasta 60 casillas sin nada. Sitio seguro y punto de reaparición.",
  "antes": "Un cruce de sendas. Un peto de ánimas de piedra con una vela, una fuente con su pila y un banco. Ningún enemigo se acerca.",
  "solucion": "Beber de la fuente cura y rellena la tinta. Encender la vela del peto fija aquí la reaparición.",
  "reutilizacion_y_trabajo_pendiente": "Piezas que ya existen: prov_shrine, prov_shrine_candle, manantial, pila_ofrenda, prov_bench, tintero (rellena tinta). Trabajo: plano de 9 × 7; curar al beber y fijar la reaparición.",
  "plano": ["####g####", "###.g.###", "#p..g..F#", "ggggggggg", "#b..g..y#", "###.g.###", "####S####"],
  "analisis": {"existe": "Peto y vela del pack, manantial, banco, tintero que rellena la tinta.",
               "falta": "Curar al beber y elegir punto de reaparición no existen como pieza.",
               "riesgo": "Abarata el combate si cura gratis y sin límite.",
               "mejora": "Una cura por visita al nivel.",
               "coste": "medio", "recomendacion": "aceptar"}},
 {"id": 10, "titulo": "LA MANO DE GIAMONIOS", "nivel_destino": "Bosque 02 (hito alto del nivel)",
  "receta": "HITO · guion: mapa conceptual («partes visibles del titán a tener en cuenta en el mapa») y Terra Fina (diap. 2 y 12) · juegos: Shadow of the Colossus, Zelda BotW",
  "objetivo": "El hito del nivel, visible desde lejos por encima de las copas: recuerda que el bosque crece sobre el titán.",
  "antes": "Cuatro dedos de piedra musgosa salen de la tierra en arco, más altos que los árboles. Entre ellos, la palma hace un claro hundido con helechos.",
  "solucion": "Se entra entre dos dedos. En la palma, un cofre épico y una vena de savia. Desde aquí la cámara abre y enseña el resto del nivel.",
  "reutilizacion_y_trabajo_pendiente": "Piezas que ya existen: vena, musgo, helechos, cofre épico; el rostro de Giamonios ya está modelado (misma piedra). Trabajo: modelo de los dedos (Meshy), plano de 11 × 9.",
  "plano": ["###########", "##d.d.d.d##", "##d.d.d.d##", "#..y...y..#", "#.y..E..y.#", "#d...r...,#", "#d.y.g.y.,#", "##...g...##", "#####S#####"],
  "analisis": {"existe": "El rostro de Giamonios (misma familia de piedra), vena de savia, vegetación.",
               "falta": "El modelo de los dedos: no hay nada parecido en los packs.",
               "riesgo": "Es el único que depende de un modelo nuevo. La cámara fija no enseña la altura: el hito se lee poco desde arriba.",
               "mejora": "Probar antes con rocas grandes del pack apiladas para ver si la silueta se lee con la cámara del juego.",
               "coste": "alto", "recomendacion": "cambiar"}},
]

CELDA = 56


def fuente(t):
    for n in ('arialbd.ttf', 'arial.ttf'):
        try:
            return ImageFont.truetype(os.path.join(os.environ.get('WINDIR', 'C:/Windows'), 'Fonts', n), t)
        except OSError:
            pass
    return ImageFont.load_default()


def dibujar(lugar):
    plano = lugar['plano']
    w, h = max(len(f) for f in plano), len(plano)
    usados_t, usados_o = [], []
    margen, cab, ley = 24, 64, 380
    im = Image.new('RGB', (margen * 2 + w * CELDA + ley, max(cab + h * CELDA + margen, cab + 520)), (246, 242, 232))
    d = ImageDraw.Draw(im)
    d.text((margen, 16), '%d · %s' % (lugar['id'], lugar['titulo']), font=fuente(30), fill=(40, 30, 20))
    f_obj = fuente(22)
    for y, fila in enumerate(plano):
        for x, ch in enumerate(fila.ljust(w, '#')):
            x0, y0 = margen + x * CELDA, cab + y * CELDA
            base = ch if ch in TERRENO else ('g' if ch in 'SX' else '.')
            col = TERRENO[base][0]
            d.rectangle([x0, y0, x0 + CELDA - 1, y0 + CELDA - 1], fill=col, outline=tuple(max(0, c - 18) for c in col))
            if base == '#':
                d.ellipse([x0 + 6, y0 + 6, x0 + CELDA - 7, y0 + CELDA - 7], fill=(46, 92, 56))
            if base not in usados_t:
                usados_t.append(base)
            if ch in OBJETO:
                nombre, c = OBJETO[ch]
                d.ellipse([x0 + 8, y0 + 8, x0 + CELDA - 9, y0 + CELDA - 9], fill=c, outline=(30, 30, 30), width=2)
                tw = d.textlength(ch, font=f_obj)
                d.text((x0 + (CELDA - tw) / 2, y0 + 14), ch, font=f_obj, fill=(20, 20, 20))
                if ch not in usados_o:
                    usados_o.append(ch)
    lx, ly = margen * 2 + w * CELDA, cab
    f_ley = fuente(19)
    for ch in usados_o:
        nombre, c = OBJETO[ch]
        d.ellipse([lx, ly, lx + 26, ly + 26], fill=c, outline=(30, 30, 30), width=2)
        d.text((lx + 7, ly + 2), ch, font=fuente(17), fill=(20, 20, 20))
        d.text((lx + 36, ly + 2), nombre, font=f_ley, fill=(40, 30, 20))
        ly += 32
    ly += 8
    for b in usados_t:
        d.rectangle([lx, ly, lx + 26, ly + 26], fill=TERRENO[b][0], outline=(30, 30, 30))
        d.text((lx + 36, ly + 2), TERRENO[b][1], font=f_ley, fill=(40, 30, 20))
        ly += 32
    d.text((lx, im.height - 58), '%d × %d casillas' % (w, h), font=f_ley, fill=(90, 80, 70))
    d.text((lx, im.height - 32), 'Esquema de Claude, no captura', font=fuente(15), fill=(120, 110, 100))
    return im


def main():
    os.makedirs(DEST, exist_ok=True)
    conceptos = {"fecha": "2026-12-11", "herramienta": "herramientas/tanda_lugares_bosque.py (planos dibujados, no imágenes generadas)",
                 "encargo": "Lugares únicos para el bosque, con referencia en los PPTX (Terra Fina, Monte Sumicio), el mapa conceptual de la demo, Galicia y otros juegos.",
                 "estado": "Propuestas. No hay nada montado: se monta lo que se acepte.", "puzzles": []}
    analisis = {"fecha": "2026-12-11", "autor": "Claude", "titulo": "Lugares únicos del bosque (10)",
                "nota": "En esta tanda cada ficha es un LUGAR, no un puzle. Los campos se leen así: receta = función y referencias; objetivo = para qué sirve en el nivel; antes = qué se ve; solución = qué se hace allí. coste: bajo = plano y plantilla con piezas que existen; medio = falta una pieza o regla pequeña; alto = modelo nuevo. Ya existen y no se repiten aquí: la cabaña del guardabosques, el campamento goblin y la arena del elemental.",
                "puzles": {}}
    for l in LUGARES:
        conceptos["puzzles"].append({"id": l["id"], "titulo": l["titulo"], "receta": l["receta"], "objetivo": l["objetivo"] + " Va en: " + l["nivel_destino"] + ".",
                                     "antes": l["antes"], "solucion": l["solucion"], "reutilizacion_y_trabajo_pendiente": l["reutilizacion_y_trabajo_pendiente"]})
        analisis["puzles"][str(l["id"])] = l["analisis"]
        dibujar(l).save(os.path.join(DEST, '%d.jpg' % l["id"]), quality=90)
        io.open(os.path.join(DEST, '%d_lamina.txt' % l["id"]), 'w', encoding='utf-8').write('plano de tanda_lugares_bosque.py')
    io.open(os.path.join(DEST, 'conceptos.json'), 'w', encoding='utf-8').write(json.dumps(conceptos, ensure_ascii=False, indent=1))
    io.open(os.path.join(DEST, 'analisis.json'), 'w', encoding='utf-8').write(json.dumps(analisis, ensure_ascii=False, indent=1))
    print('escritos %d lugares en %s' % (len(LUGARES), DEST))


if __name__ == '__main__':
    main()
