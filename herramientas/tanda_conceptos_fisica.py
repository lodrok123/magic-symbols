# -*- coding: utf-8 -*-
"""Tanda de conceptos «fisica_totk»: carga, cadena y torno (15/12/2026).

Genera docs/conceptos/fisica_totk: conceptos.json, analisis.json y un esquema <id>.jpg por puzle
(tres viñetas de perfil). No pisa revision.json.
    python herramientas/tanda_conceptos_fisica.py
Abrir: Godot --path . res://laboratorios/LabRevisionConceptos.tscn -- res://docs/conceptos/fisica_totk
"""
import json
import math
import os

from PIL import Image, ImageDraw, ImageFont

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEST = os.path.join(RAIZ, "docs", "conceptos", "fisica_totk")

W, H, PW = 1560, 560, 520          # tres viñetas de 520
FONDO, TINTA = (243, 234, 214), (58, 44, 34)
AGUA, TIERRA, PIEDRA, MADERA = (96, 168, 196), (150, 112, 78), (150, 146, 138), (178, 132, 84)
ROJO, VERDE, HIERRO, FUEGO = (196, 70, 52), (84, 150, 84), (92, 96, 104), (228, 120, 44)


def fuente(t):
    for n in ("arialbd.ttf", "arial.ttf", "DejaVuSans.ttf"):
        try:
            return ImageFont.truetype(n, t)
        except OSError:
            pass
    return ImageFont.load_default()


F_T, F_N, F_P = fuente(22), fuente(17), fuente(15)


class V:
    """Una viñeta: coordenadas locales 0..520 × 0..560, suelo en y=400."""

    def __init__(self, d, i, titulo, pie):
        self.d, self.x0 = d, i * PW
        d.rectangle([self.x0 + 6, 6, self.x0 + PW - 6, H - 6], outline=TINTA, width=2)
        d.text((self.x0 + 18, 14), "%d · %s" % (i + 1, titulo), font=F_T, fill=TINTA)
        y = H - 74
        for linea in pie:
            d.text((self.x0 + 18, y), linea, font=F_P, fill=TINTA)
            y += 20

    def p(self, x, y):
        return (self.x0 + x, y)

    def rect(self, x, y, w, h, c, borde=TINTA):
        self.d.rectangle([self.p(x, y), self.p(x + w, y + h)], fill=c, outline=borde, width=2)

    def poli(self, pts, c):
        self.d.polygon([self.p(*q) for q in pts], fill=c, outline=TINTA)

    def linea(self, pts, c=TINTA, g=3):
        self.d.line([self.p(*q) for q in pts], fill=c, width=g)

    def disco(self, x, y, r, c):
        self.d.ellipse([self.p(x - r, y - r), self.p(x + r, y + r)], fill=c, outline=TINTA, width=2)

    def txt(self, x, y, s, c=TINTA, f=None):
        self.d.text(self.p(x, y), s, font=f or F_N, fill=c)

    def flecha(self, a, b, c=ROJO):
        self.linea([a, b], c, 4)
        ang = math.atan2(b[1] - a[1], b[0] - a[0])
        for s in (2.6, -2.6):
            self.linea([b, (b[0] + 14 * math.cos(ang + s), b[1] + 14 * math.sin(ang + s))], c, 4)

    def girado(self, cx, cy, w, h, grados, c):
        a = math.radians(grados)
        pts = []
        for dx, dy in ((-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)):
            pts.append((cx + dx * math.cos(a) - dy * math.sin(a), cy + dx * math.sin(a) + dy * math.cos(a)))
        self.poli(pts, c)

    # piezas
    def suelo(self, x, w, y=400, h=70):
        self.rect(x, y, w, h, TIERRA)

    def agua(self, x, w, y, fondo=440):
        self.rect(x, y, w, fondo - y, AGUA, AGUA)
        self.linea([(x, y), (x + w, y)], (40, 110, 150), 3)

    def balsa(self, cx, y, grados=0.0, ancho=150):
        self.girado(cx, y, ancho, 18, grados, MADERA)

    def reja(self, x, y_base, sube=0.0, alto=110):
        y = y_base - alto - sube
        for i in range(5):
            self.linea([(x + i * 9, y), (x + i * 9, y + alto)], HIERRO, 4)
        self.linea([(x - 3, y), (x + 39, y)], HIERRO, 5)

    def molino(self, cx, cy, r=42, gira=True):
        self.disco(cx, cy, r, MADERA)
        for k in range(8):
            a = k * math.pi / 4
            self.linea([(cx, cy), (cx + r * math.cos(a), cy + r * math.sin(a))], TINTA, 2)
        self.disco(cx, cy, 7, HIERRO)
        if gira:
            self.flecha((cx - r - 12, cy - 18), (cx - r + 6, cy - r - 12), VERDE)

    def tinaja(self, x, y, llena=True):
        self.poli([(x, y), (x + 36, y), (x + 44, y + 40), (x - 8, y + 40)], (190, 120, 90))
        if llena:
            self.rect(x + 2, y + 4, 32, 10, AGUA, AGUA)


# ---------------------------------------------------------------------------------------------------------------------
#  Los seis esquemas
# ---------------------------------------------------------------------------------------------------------------------

def canal(v, nivel=330, x=20, w=480):
    v.rect(x, 440, w, 30, TIERRA)
    v.agua(x, w, nivel)


def carga_calado(d):
    v = V(d, 0, "La viga baja la frena", ["La balsa vacía flota alta.", "Choca con la viga y no pasa."])
    canal(v)
    v.balsa(170, 326)
    v.rect(150, 292, 34, 26, (200, 160, 60))
    v.txt(140, 268, "cofre")
    v.rect(330, 240, 30, 72, PIEDRA)
    v.txt(318, 226, "viga")
    v.flecha((250, 300), (318, 300))
    v.txt(256, 262, "no pasa", ROJO)
    v = V(d, 1, "Tierra encima: se hunde", ["Un bloque de tierra sobre la balsa", "la hunde lo justo y pasa por debajo."])
    canal(v)
    v.balsa(250, 350)
    v.rect(226, 316, 34, 26, (200, 160, 60))
    v.rect(264, 318, 40, 24, TIERRA)
    v.txt(262, 292, "tierra")
    v.rect(330, 240, 30, 72, PIEDRA)
    v.flecha((320, 372), (400, 372), VERDE)
    v = V(d, 2, "El vado: sobra peso", ["Con el bloque encalla en el vado.", "Rómpelo (o espera a que caiga)", "y la balsa vuelve a subir."])
    canal(v)
    v.rect(260, 372, 200, 68, TIERRA)
    v.txt(318, 398, "vado")
    v.balsa(200, 350)
    v.rect(214, 304, 40, 38, TIERRA)
    v.linea([(214, 304), (254, 342)], ROJO, 4)
    v.linea([(254, 304), (214, 342)], ROJO, 4)
    v.balsa(360, 326)
    v.flecha((290, 300), (330, 300), VERDE)


def carga_escora(d):
    v = V(d, 0, "La roca viaja al centro", ["Empujas la roca a la balsa.", "Al centro, la balsa va nivelada."])
    canal(v)
    v.balsa(240, 338, 0, 190)
    v.disco(240, 308, 22, PIEDRA)
    v.flecha((350, 320), (420, 320), VERDE)
    v = V(d, 1, "Tierra en un extremo", ["Atracada junto a la placa, un bloque", "de tierra en la punta la hace escorar."])
    canal(v, 330, 20, 360)
    v.rect(380, 300, 120, 170, TIERRA)
    v.rect(410, 292, 60, 8, ROJO)
    v.txt(404, 268, "placa")
    v.balsa(250, 338, 9, 190)
    v.disco(250, 306, 22, PIEDRA)
    v.rect(318, 300, 34, 34, TIERRA)
    v.flecha((335, 250), (335, 292))
    v = V(d, 2, "La roca rueda a la placa", ["La roca cae del lado cargado,", "pisa la placa de peso y abre la reja."])
    canal(v, 330, 20, 360)
    v.rect(380, 300, 120, 170, TIERRA)
    v.rect(410, 296, 60, 6, VERDE)
    v.balsa(250, 338, 9, 190)
    v.rect(318, 300, 34, 34, TIERRA)
    v.disco(440, 274, 22, PIEDRA)
    v.flecha((290, 290), (400, 270), VERDE)


def tablas(v, x, y, angulos, largo=58):
    for a in angulos:
        r = math.radians(a)
        x2, y2 = x + largo * math.cos(r), y + largo * math.sin(r)
        v.linea([(x, y), (x2, y2)], MADERA, 12)
        v.disco(x, y, 5, HIERRO)
        x, y = x2, y2


def foso(v):
    v.rect(20, 300, 110, 170, TIERRA)
    v.rect(390, 300, 110, 170, TIERRA)
    v.rect(130, 440, 260, 30, TIERRA)


def cadena_puente(d):
    v = V(d, 0, "Foso seco: cuelga", ["Las tablas, unidas por bisagras,", "cuelgan del borde hasta el fondo."])
    foso(v)
    tablas(v, 130, 300, [80, 70, 25, 5])
    v = V(d, 1, "A medio llenar: rampa", ["La punta flota y las tablas suben.", "Aún no llega a la otra orilla."])
    foso(v)
    v.agua(130, 260, 372)
    tablas(v, 130, 300, [42, 28, 8, 0])
    v.txt(270, 330, "falta agua", ROJO)
    v = V(d, 2, "Foso lleno: puente", ["Con el foso lleno queda a ras y se cruza.", "Si lo vacías, vuelve a caer."])
    foso(v)
    v.agua(130, 260, 306)
    tablas(v, 130, 300, [0, 0, 0, 0], 65)
    v.flecha((180, 270), (360, 270), VERDE)


def mazo(v, grados, x=250, y=150, largo=150, roto=False):
    r = math.radians(90 - grados)
    x2, y2 = x + largo * math.cos(r), y + largo * math.sin(r)
    if not roto:
        n = 6
        for i in range(n):
            v.disco(x + (x2 - x) * i / n, y + (y2 - y) * i / n, 4, HIERRO)
        v.linea([(x, y), (x2, y2)], HIERRO, 2)
    v.disco(x2, y2, 26, PIEDRA)
    return x2, y2


def cadena_pendulo(d):
    def base(v):
        v.rect(20, 360, 130, 110, TIERRA)
        v.rect(370, 360, 130, 110, TIERRA)
        v.rect(150, 440, 220, 30, TIERRA)
        v.rect(120, 120, 280, 14, MADERA)
    v = V(d, 0, "El mazo cuelga quieto", ["Un mazo de piedra cuelga de una cadena", "sobre el foso. La tinaja queda lejos."])
    base(v)
    mazo(v, 0)
    v.tinaja(410, 320)
    v.txt(400, 292, "tinaja")
    v = V(d, 1, "Tierra de lado: oscila", ["Un golpe de tierra lo balancea (tope 45°).", "En la ida rompe la tinaja."])
    base(v)
    mazo(v, 40)
    v.flecha((60, 290), (150, 290))
    v.txt(40, 262, "tierra")
    v.tinaja(410, 320, False)
    v.linea([(404, 316), (452, 362)], ROJO, 4)
    v.linea([(452, 316), (404, 362)], ROJO, 4)
    v = V(d, 2, "Fuego a la cuerda: cae", ["El fuego quema el amarre: el mazo cae", "y pisa la placa del fondo."])
    base(v)
    v.rect(220, 434, 60, 6, VERDE)
    v.disco(250, 406, 26, PIEDRA)
    v.disco(250, 150, 12, FUEGO)
    v.flecha((250, 200), (250, 370), VERDE)


def torno(v, sube, gira, marcha, llena=True):
    v.suelo(20, 480)
    v.tinaja(40, 250, llena)
    if llena:
        v.linea([(84, 290), (130, 300)], AGUA, 5)
    v.molino(150, 340, 42, gira)
    v.linea([(150, 340), (290, 250)], TINTA, 2)
    v.disco(290, 250, 24 if marcha == "rápida" else 12, HIERRO)
    v.txt(250, 196, "marcha " + marcha)
    v.linea([(290, 250), (420, 250), (420, 290 - sube)], TINTA, 2)
    v.reja(402, 400, sube)


def torno_marchas(d):
    v = V(d, 0, "Marcha rápida: no puede", ["El agua mueve el molino, pero la reja", "pesa demasiado: el torno no arranca."])
    torno(v, 0, False, "rápida")
    v.txt(440, 300, "no sube", ROJO)
    v = V(d, 1, "Marcha lenta: sube poco", ["Cambias la palanca: sube despacio…", "y la tinaja se vacía a media altura."])
    torno(v, 50, True, "lenta", False)
    v = V(d, 2, "Cuña de tierra: aguanta", ["Tierra en el engranaje: la reja no baja.", "Rellenas la tinaja y terminas de subirla."])
    torno(v, 100, True, "lenta")
    v.rect(272, 268, 36, 26, TIERRA)
    v.txt(262, 300, "cuña")


def torno_cesta(v, sube, rocas, gira):
    v.suelo(20, 480)
    v.molino(90, 340, 40, gira)
    v.linea([(90, 340), (210, 240)], TINTA, 2)
    v.disco(210, 240, 16, HIERRO)
    v.disco(360, 200, 14, HIERRO)
    v.linea([(210, 240), (300, 200), (360, 200)], TINTA, 2)
    v.linea([(300, 200), (300, 290 - sube)], TINTA, 2)
    v.reja(282, 400, sube)
    yc = 300 + sube * 0.6
    v.linea([(374, 200), (430, 200), (430, yc)], TINTA, 2)
    v.poli([(400, yc), (460, yc), (452, yc + 36), (408, yc + 36)], MADERA)
    for i in range(rocas):
        v.disco(418 + i * 24, yc - 10, 12, PIEDRA)
    v.txt(404, yc + 42, "cesta")


def torno_contrapeso(d):
    v = V(d, 0, "El molino solo no puede", ["Con la cesta vacía, la reja", "pesa más que la fuerza del molino."])
    torno_cesta(v, 0, 0, False)
    v = V(d, 1, "Una roca: abre y cierra", ["Con una roca en la cesta el molino", "la sube; sin agua, baja sola."])
    torno_cesta(v, 100, 1, True)
    v = V(d, 2, "Dos rocas: se dispara", ["Con dos, la reja sube sola y ya no baja:", "no puedes cerrarla detrás de ti."])
    torno_cesta(v, 100, 2, False)
    v.txt(270, 150, "no baja", ROJO)


PUZLES = [
    ("carga_calado", "Carga: la balsa cargada pasa bajo la viga", carga_calado,
     "Puzle nuevo · agua y tierra · piezas: balsa, viga baja, vado",
     "Llevar el cofre de la balsa al muelle. Una viga baja corta el canal y, más allá, hay un vado poco profundo.",
     "Qué enseñó la física: el casco cala 0,20 vacío y 0,28 con carga, igual a 30, 60 y 120 pasos (ensayo «carga»). El peso cambia por dónde cabe la balsa.",
     "Tierra sobre la balsa para hundirla y pasar bajo la viga. Antes del vado, romper el bloque (o dejar que caiga) para que vuelva a flotar alta.",
     "Qué falta: que la balsa de puzle lea su carga (hoy tiene un calado fijo), la viga como obstáculo por altura de flotación y el bloque de tierra apoyado sobre la balsa.",
     {"existe": "La balsa de ruta con calado y vado (Balsa3D), el bloque de tierra del hechizo, el flotador con densidad y el ensayo de carga medido.",
      "falta": "Calado de la balsa según lo que lleva encima, la viga baja y que el bloque de tierra viaje con la balsa.",
      "riesgo": "Que no se lea a simple vista cuánto se ha hundido. Necesita una marca de calado en el casco y en la viga.",
      "mejora": "Pintar en el costado de la balsa una línea que quede bajo el agua al cargarla; la viga, con la misma marca.",
      "coste": "medio", "recomendacion": "aceptar"}),
    ("carga_escora", "Carga: la balsa escora y descarga la roca", carga_escora,
     "Puzle nuevo · agua y tierra · piezas: balsa, roca empujable, placa de peso",
     "Pisar con una roca una placa de peso que está al otro lado del agua, en una orilla a la que no llegas.",
     "Qué enseñó la física: la carga en un extremo inclina el casco hacia ese lado, de forma simétrica, y sin cambiar el calado medio (ensayo «carga»).",
     "Empujar la roca a la balsa, dejar que la lleve, y en el atraque poner tierra en la punta que mira a la placa: la balsa escora y la roca rueda hasta ella.",
     "Qué falta: escora visible en la balsa de puzle y que la roca ruede una casilla hacia el lado bajo.",
     {"existe": "Roca empujable, placa con peso mínimo, balsa de ruta y la escora medida en el ensayo (seno 0,05 con la carga a 0,65 del centro).",
      "falta": "La balsa de puzle no se inclina. Regla «la carga rueda una casilla hacia el lado bajo» y roca que sube a la balsa.",
      "riesgo": "La escora real medida es pequeña (3°): habría que exagerarla para que se vea, y deja de ser la física medida.",
      "mejora": "Resolverlo por casillas: bloque en la punta = la roca pasa a la casilla vecina de ese lado, con la inclinación solo como animación.",
      "coste": "medio", "recomendacion": "cambiar"}),
    ("cadena_puente", "Cadena: puente de tablas que el agua levanta", cadena_puente,
     "Puzle nuevo · agua · piezas: foso, tinaja o compuerta, puente de tablas articulado",
     "Cruzar un foso. Las tablas del puente cuelgan dentro, unidas por bisagras a un solo borde.",
     "Qué enseñó la física: una cadena de bisagras aguanta sin separarse (menos de 3 cm con 18 tramos a 30 pasos) y respeta su tope de giro (ensayo «bisagras»).",
     "Llenar el foso: las tablas flotan y suben con el nivel. A medio llenar hacen rampa y no llegan; lleno, quedan a ras. Vaciarlo las deja caer otra vez.",
     "Qué falta: la pieza «puente de tablas» (bisagras + flotación) y decidir a partir de qué nivel se puede pisar.",
     {"existe": "Foso que se llena y se vacía, detector de nivel, flotación (Flotador3D), el puente de losas y el de raíces como referencia de paso, y las bisagras medidas.",
      "falta": "Pieza nueva: tablas con HingeJoint3D que flotan; regla de «pisable» según el nivel; modelo de las tablas.",
      "riesgo": "Cuerpos rígidos bajo los pies de la jugadora: el paso debe decidirlo el nivel del agua, no la física de las tablas.",
      "mejora": "Usar el mismo puente en dos fosos comunicados: llenar uno vacía el otro, y solo un puente está a ras cada vez.",
      "coste": "medio", "recomendacion": "aceptar"}),
    ("cadena_pendulo", "Cadena: el mazo colgado que la tierra balancea", cadena_pendulo,
     "Puzle nuevo · tierra y fuego · piezas: mazo colgado, tinaja frágil o pared hueca, placa de peso",
     "Romper algo que está al otro lado de un foso y, después, pisar la placa del fondo, adonde no puedes bajar.",
     "Qué enseñó la física: el tramo único llega justo a su tope de 45° y vuelve; la respuesta al mismo empujón es la misma a 30, 60 y 120 pasos (ensayo «bisagras»).",
     "Golpe de tierra de lado: el mazo oscila hasta el tope y rompe la tinaja del otro lado. Luego, fuego al amarre: el mazo cae y pisa la placa.",
     "Qué falta: la pieza «mazo colgado» que recibe el empujón de la tierra y golpea lo que alcanza en el tope.",
     {"existe": "Peso colgante con cuerda que el fuego quema (colgante arde=si), tinaja frágil, pared hueca, placa de peso, el empuje de la tierra y el mazo de las trampas como modelo.",
      "falta": "Pieza nueva con una bisagra y tope; que el golpe del mazo cuente como impacto de tierra en lo que toca.",
      "riesgo": "Depende de acertar el lado del golpe. Si el mazo puede golpear a la jugadora, pasa de puzle a trampa.",
      "mejora": "Dos dianas, una a cada lado: el orden importa, porque tras quemar el amarre ya no hay péndulo.",
      "coste": "medio", "recomendacion": "aceptar"}),
    ("torno_marchas", "Torno: dos marchas y una cuña de tierra", torno_marchas,
     "Puzle nuevo · agua y tierra · piezas: tinaja, molino, torno con palanca, reja pesada",
     "Subir una reja pesada con un molino que mueve el agua de una tinaja, que no da para subirla de una vez.",
     "Qué enseñó la física: con la misma fuerza, la carga 4 no se mueve en marcha directa y sí con reducción 0,35, más despacio; el freno la retiene sin deriva (ensayo «transmisión»).",
     "Palanca a marcha lenta para que el molino pueda. Cuando la tinaja se vacía, tierra en el engranaje para que la reja no baje; rellenar la tinaja y terminar.",
     "Qué falta: la palanca de dos marchas en el torno y que la tierra en el engranaje haga de freno de la reja.",
     {"existe": "Molino con atasco por tierra (atasco=si), tinaja que vierte, SistemaPoleas con `relacion` y `retenido`, la reja con contrapeso (ContrapesoReja) y el ensayo medido.",
      "falta": "Palanca de marchas como pieza, unir molino → torno → reja con la carga real, y enseñar «no puede» sin texto.",
      "riesgo": "Tres pasos y dos elementos: es el más largo de la tanda. Si «no puede» no se ve (molino que tiembla sin girar), parece roto.",
      "mejora": "RF de molino ya previsto: que el molino libre suene distinto del que engrana. Aquí serviría de pista de la marcha.",
      "coste": "grande", "recomendacion": "aceptar"}),
    ("torno_contrapeso", "Torno: ayudar al molino con la cesta", torno_contrapeso,
     "Puzle nuevo · agua y tierra · piezas: molino, reja, cesta de contrapeso, rocas",
     "Abrir una reja que el molino solo no puede subir, pero poder cerrarla después detrás de ti.",
     "Qué enseñó la física: la reja se mueve según la diferencia de pesos; con el cazo lleno abre entera y al vaciarlo vuelve, veinte ciclos sin deriva (ensayo «transmisión»).",
     "Una roca en la cesta: el molino ya puede y, sin agua, la reja baja sola. Con dos rocas la reja sube sin molino y no vuelve a bajar.",
     "Qué falta: sumar la fuerza del molino al sistema de poleas de la cesta. Las dos piezas existen por separado.",
     {"existe": "Cesta con rocas y reja de contrapeso (colgante tipo=cesta, PtRevisionPeso), molino de agua, rocas empujables de dos tamaños y SistemaPoleas.",
      "falta": "Que molino y cesta tiren de la misma reja; una razón en la sala para querer cerrarla (retener agua o dejar fuera a un goblin).",
      "riesgo": "Se parece a «la cesta y las rocas», ya montado. Solo aporta si cerrar la reja importa de verdad.",
      "mejora": "Que la reja cerrada sea la presa de la siguiente sala: abierta de más, se queda sin agua.",
      "coste": "pequeño", "recomendacion": "aceptar"}),
]


def main():
    os.makedirs(DEST, exist_ok=True)
    conceptos = []
    analisis = {}
    for pid, titulo, dibujo, receta, objetivo, antes, solucion, falta, an in PUZLES:
        img = Image.new("RGB", (W, H), FONDO)
        dibujo(ImageDraw.Draw(img))
        img.save(os.path.join(DEST, pid + ".jpg"), quality=90)
        conceptos.append({"id": pid, "titulo": titulo, "nivel": "", "sala": 0, "receta": receta, "objetivo": objetivo,
                          "antes": antes, "solucion": solucion, "reutilizacion_y_trabajo_pendiente": falta})
        analisis[pid] = an
    with open(os.path.join(DEST, "conceptos.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"puzzles": conceptos}, f, ensure_ascii=False, indent=1)
    with open(os.path.join(DEST, "analisis.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"fecha": "2026-12-15", "autor": "Claude", "titulo": "Física: carga, cadena y torno", "juego": False,
                   "etiqueta_recomendacion": "Claude recomienda",
                   "nota": "Seis puzles a partir de los ensayos de herramientas/fisica_pc2 (paquete PruebasFisica). Ninguno está montado. "
                           "El dibujo es un esquema de perfil en tres pasos, no el aspecto final. Solo fuego, agua y tierra.",
                   "puzles": analisis}, f, ensure_ascii=False, indent=1)
    print("Tanda en", DEST, "·", len(PUZLES), "puzles")


if __name__ == "__main__":
    main()
