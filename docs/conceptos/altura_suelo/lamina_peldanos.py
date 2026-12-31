# Lámina a escala: cuánto sube cada glifo de altura con Suelo. Medidas del juego (27/12/2026):
#   jugadora 1,0 u · nivel 1,035 u · casilla 2,3 u · se sube 0,55 u (TOLERANCIA_SUELO) · salto: 8,4²/(2·22) = 1,60 u · escalón de tierra + Suelo 0,52 u
import sys
E = 80.0                     # px por unidad del juego (todo a la misma escala)
NIVEL, CAS, SUBE, SALTO, ESCALON, JUG = 1.035, 2.3, 0.55, 8.4 * 8.4 / (2 * 22.0), 0.52, 1.0
W, H = 1600, 1150
VERDE, NARANJA, TINTA, GRIS = "#2f7d32", "#c4580a", "#2b2622", "#6f675e"
o = []


def t(x, y, s, tam=18, color=TINTA, peso="400", ancla="start", cursiva=False):
    o.append('<text x="%.1f" y="%.1f" font-size="%d" fill="%s" font-weight="%s" text-anchor="%s"%s>%s</text>' % (
        x, y, tam, color, peso, ancla, ' font-style="italic"' if cursiva else "", s))


def rect(x, y, w, h, relleno, borde="none", grosor=0, r=0, extra=""):
    o.append('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="%s" stroke="%s" stroke-width="%s" rx="%d" %s/>' % (x, y, w, h, relleno, borde, grosor, r, extra))


def linea(x1, y1, x2, y2, color=GRIS, grosor=1.5, trazo=""):
    o.append('<line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke="%s" stroke-width="%s" %s/>' % (x1, y1, x2, y2, color, grosor, ('stroke-dasharray="%s"' % trazo) if trazo else ""))


def jugadora(x, y, opacidad=1.0):
    """Pies en (x, y); mide JUG unidades."""
    h = JUG * E
    g = '<g opacity="%.2f">' % opacidad
    g += '<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="#3a2f2a"/>' % (x - 0.09 * h, y - 0.14 * h, 0.07 * h, 0.14 * h)
    g += '<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="#3a2f2a"/>' % (x + 0.02 * h, y - 0.14 * h, 0.07 * h, 0.14 * h)
    g += '<polygon points="%.1f,%.1f %.1f,%.1f %.1f,%.1f %.1f,%.1f" fill="#b3261e"/>' % (
        x - 0.13 * h, y - 0.68 * h, x + 0.13 * h, y - 0.68 * h, x + 0.24 * h, y - 0.10 * h, x - 0.24 * h, y - 0.10 * h)
    g += '<circle cx="%.1f" cy="%.1f" r="%.1f" fill="#b3261e"/>' % (x, y - 0.80 * h, 0.20 * h)
    g += '<circle cx="%.1f" cy="%.1f" r="%.1f" fill="#f0c9a4"/>' % (x + 0.03 * h, y - 0.78 * h, 0.12 * h)
    g += "</g>"
    o.append(g)


def cota(x, y_suelo, alto_u, texto, color, lado=1):
    """Flecha vertical de `alto_u` unidades que sube desde y_suelo, con su texto."""
    y2 = y_suelo - alto_u * E
    linea(x, y_suelo, x, y2, color, 2)
    for yy, s in ((y_suelo, -1), (y2, 1)):
        o.append('<polygon points="%.1f,%.1f %.1f,%.1f %.1f,%.1f" fill="%s"/>' % (x, yy, x - 5, yy + s * 9, x + 5, yy + s * 9, color))
    t(x + 9 * lado, (y_suelo + y2) / 2 + 6, texto, 16, color, "600", "start" if lado > 0 else "end")


def panel(x, y, w, h, titulo, sub, color):
    rect(x, y, w, h, "#fbf8f1", "#d8cfbf", 1.5, 10)
    t(x + 18, y + 32, titulo, 22, color, "700")
    t(x + 18, y + 56, sub, 16, GRIS)


def escalera(x0, base, paso_u, n, color, modo, tope_u):
    """Suelo, n peldaños de `paso_u`, y la cornisa a `tope_u`. Devuelve la x del final."""
    suelo_w = 240.0
    rect(x0, base, suelo_w + n * CAS * E + 1.6 * E + 10, 14, "#8aa35c")                      # el suelo (nivel 0)
    jugadora(x0 + 46, base)
    x = x0 + suelo_w
    alto_ant = 0.0
    for i in range(1, n + 1):
        alto = paso_u * i
        rect(x, base - alto * E, CAS * E, alto * E, "#c9a673", "#8a6a3f", 1.5)
        t(x + CAS * E / 2, base - alto * E + 24 if alto * E > 34 else base - alto * E - 30, "peldaño %d" % i, 15, "#5b4526", "600", "middle")
        cota(x - 14 if i > 1 else x - 14, base - alto_ant * E, alto - alto_ant, "+%s %s" % (("%.2f" % (alto - alto_ant)).replace(".", ","), modo), color, -1)
        alto_ant = alto
        x += CAS * E
    rect(x, base - tope_u * E, 1.6 * E, tope_u * E, "#9a9488", "#6c665b", 1.5)                 # la cornisa de roca
    t(x + 0.8 * E, base - tope_u * E + 26, "cornisa", 15, "#3d3a34", "600", "middle")
    resto = tope_u - alto_ant
    cota(x - 14, base - alto_ant * E, resto, "+%s %s" % (("%.2f" % resto).replace(".", ","), modo), color, -1)
    jugadora(x + 0.8 * E, base - tope_u * E)
    return x + 1.6 * E


o.append('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d" font-family="Segoe UI, Arial, sans-serif">' % (W, H, W, H))
rect(0, 0, W, H, "#f3eee3")
t(30, 44, "Altura + Suelo: cuánto sube cada glifo de altura", 30, TINTA, "700")
t(30, 70, "Lámina a escala con las medidas del juego · 27/12/2026 · MS-1038 · nada de esto está programado", 16, GRIS)

# ---------------------------------------------------------------- medidas de hoy
panel(30, 90, 470, 800, "Las medidas de hoy", "La jugadora, un nivel del grid y su salto", TINTA)
base = 470
rect(48, base, 434, 14, "#8aa35c")
jugadora(110, base)
jugadora(110, base - SALTO * E, 0.32)
o.append('<path d="M 110 %.1f L 110 %.1f" stroke="%s" stroke-width="1.5" stroke-dasharray="3 5" fill="none"/>' % (base - JUG * E, base - SALTO * E, GRIS))
rect(190, base - NIVEL * E, 120, NIVEL * E, "#9a9488", "#6c665b", 1.5)
t(250, base - 12, "1 nivel", 16, "#3d3a34", "600", "middle")
for alto, texto, color in ((SALTO, "1,60 · el salto", NARANJA), (NIVEL, "1,035 · un nivel", TINTA),
                           (SUBE, "0,55 · se sube hoy", VERDE)):
    linea(60, base - alto * E, 470, base - alto * E, color, 1.5, "7 5")
    t(470, base - alto * E - 7, texto, 15, color, "600", "end")
t(110, base + 40, "jugadora: 1,0", 15, TINTA, "600", "middle")
y = 552
for linea_txt, peso in (("Lo que dice el juego hoy", "700"),
                        ("· El salto llega a 1,60: más que un nivel (1,035).", "400"),
                        ("· Pero desde el 11/12 (MS-360), saltando no se entra", "400"),
                        ("  en una casilla más de 0,55 por encima del suelo", "400"),
                        ("  del que despegaste. A +1 no se sube saltando.", "400"),
                        ("· Por eso el escalón de tierra + Suelo mide 0,52:", "400"),
                        ("  se encadena 0 → 0,52 → 1,035 andando.", "400"),
                        ("· La casilla mide 2,3 de ancho: cada peldaño de", "400"),
                        ("  los dibujos ocupa una casilla entera.", "400"),
                        ("· Altura está fuera de la demo desde el 27/11,", "400"),
                        ("  y Suelo no le hace caso.", "400"),
                        ("· Ojo: un nivel entero (1,035) también es menos que", "600"),
                        ("  el salto (1,60). Solo lo impide la regla del 11/12.", "600")):
    t(50, y, linea_txt, 18 if peso == "700" else 16 if peso == "400" else 15, TINTA if peso != "600" else NARANJA, peso)
    y += 32 if peso == "700" else 25

# ---------------------------------------------------------------- A · medio nivel
panel(520, 90, 1050, 390, "A · Peldaño de medio nivel: 0,52", "Cada glifo de altura añade un peldaño. Se sube andando; es el escalón que ya existe.", VERDE)
base_a = 440
for alto, texto in ((NIVEL, "nivel +1"), (2 * NIVEL, "nivel +2")):
    linea(540, base_a - alto * E, 1550, base_a - alto * E, "#b9b0a0", 1.2, "4 6")
    t(1548, base_a - alto * E - 6, texto, 14, GRIS, "400", "end")
escalera(560, base_a, ESCALON, 3, VERDE, "andando", 2 * NIVEL)

# ---------------------------------------------------------------- B · con salto
panel(520, 500, 1050, 390, "B · Peldaño con salto: 0,69 (dos tercios de nivel)", "Más alto de lo que se sube hoy: cada peldaño pide saltar y cambiar la regla del 11/12.", NARANJA)
base_b = 850
for alto, texto in ((NIVEL, "nivel +1"), (2 * NIVEL, "nivel +2")):
    linea(540, base_b - alto * E, 1550, base_b - alto * E, "#b9b0a0", 1.2, "4 6")
    t(1548, base_b - alto * E - 6, texto, 14, GRIS, "400", "end")
fin = escalera(560, base_b, 2 * NIVEL / 3, 2, NARANJA, "saltando", 2 * NIVEL)
t(538, 578, "Con 0,80, como te dije, los peldaños no caen en los niveles (0,80 · 1,60 · 2,40). Con 0,69 sí: tres saltos son dos niveles.", 15, GRIS, "400", "start", True)

# ---------------------------------------------------------------- tabla
filas = [("", "A · medio nivel (0,52)", "B · con salto (0,69)"),
         ("Subir a una cornisa +1", "1 glifo de altura", "1 glifo de altura"),
         ("Subir a una cornisa +2", "3 glifos de altura", "2 glifos de altura"),
         ("Cómo se sube", "andando, como el escalón de hoy", "saltando cada peldaño"),
         ("Regla del salto (11/12)", "no se toca", "hay que cambiarla: subir 0,69 saltando"),
         ("Lo que ya existe", "el escalón de tierra + Suelo", "nada: medida nueva")]
x_col = (30, 330, 870)
y = 910
rect(30, y, 1540, 36 * len(filas) + 8, "#fbf8f1", "#d8cfbf", 1.5, 10)
for i, fila in enumerate(filas):
    yy = y + 30 + 36 * i
    if i > 0:
        linea(42, yy - 24, 1558, yy - 24, "#e4dccd", 1)
    for j, celda in enumerate(fila):
        t(x_col[j] + 16, yy, celda, 17, (VERDE if j == 1 else NARANJA if j == 2 else TINTA) if i == 0 else TINTA, "700" if (i == 0 or j == 0) else "400")
o.append("</svg>")
open(sys.argv[1], "w", encoding="utf-8").write("\n".join(o))
print("escrito", sys.argv[1], "· salto %.3f u" % SALTO)
