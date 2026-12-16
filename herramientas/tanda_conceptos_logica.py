# -*- coding: utf-8 -*-
"""Tanda de conceptos «logica_visible»: qué objeto enseña O, NO, memoria, reloj y orden (16/12/2026).

Fase 1 de docs/PRINCIPIOS_PUZLES_2026-12-16.md (R3 y R4: la lógica es una pieza que se ve). La pieza `logica`
(objetos/logica_3d.gd) ya funciona; falta su aspecto. Por modo, una lámina con tres objetos posibles (A, B, C), cada uno
dibujado en reposo → activo, de frente a la reja. La Y ya está decidida (un cerrojo por entrada) y sale como referencia.
Genera docs/conceptos/logica_visible: conceptos.json, analisis.json y <id>.jpg. No pisa revision.json.
    python herramientas/tanda_conceptos_logica.py
Abrir: Godot --path . res://laboratorios/LabRevisionConceptos.tscn -- res://docs/conceptos/logica_visible
"""
import json
import math
import os

from PIL import Image, ImageDraw, ImageFont

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEST = os.path.join(RAIZ, "docs", "conceptos", "logica_visible")

W, H, PW = 1560, 600, 520          # tres viñetas de 520
FONDO, TINTA = (243, 234, 214), (58, 44, 34)
PIEDRA, LOSA, MADERA, HIERRO = (150, 146, 138), (204, 196, 180), (178, 132, 84), (92, 96, 104)
SURCO = (120, 112, 104)
FUEGO, AGUA, CADENA = (226, 92, 40), (82, 150, 220), (150, 150, 160)   # los colores de ConexionesPuzle3D (fuego rojo-naranja, nunca amarillo)
ROJO, VERDE, ARENA, CERA = (196, 70, 52), (84, 150, 84), (214, 178, 112), (236, 226, 200)
SUELO_Y = 420


def fuente(t):
    for n in ("arialbd.ttf", "arial.ttf", "DejaVuSans.ttf"):
        try:
            return ImageFont.truetype(n, t)
        except OSError:
            pass
    return ImageFont.load_default()


F_T, F_N, F_P = fuente(21), fuente(16), fuente(15)


class V:
    """Una viñeta (opción A, B o C): coordenadas locales 0..520 × 0..600. Dentro, dos escenas: reposo (x 0..260) y activo (260..520)."""

    def __init__(self, d, i, letra, titulo, pie, recomendada=False):
        self.d, self.x0 = d, i * PW
        d.rectangle([self.x0 + 6, 6, self.x0 + PW - 6, H - 6], outline=(VERDE if recomendada else TINTA), width=(5 if recomendada else 2))
        d.text((self.x0 + 18, 14), "%s · %s" % (letra, titulo), font=F_T, fill=TINTA)
        if recomendada:
            d.text((self.x0 + 18, 40), "recomendada", font=F_P, fill=VERDE)
        d.line([(self.x0 + 260, 70), (self.x0 + 260, SUELO_Y + 40)], fill=(200, 188, 166), width=2)
        d.text((self.x0 + 22, 70), "en reposo", font=F_P, fill=(120, 104, 90))
        d.text((self.x0 + 276, 70), "activo", font=F_P, fill=(120, 104, 90))
        y = H - 112
        for linea in pie:
            d.text((self.x0 + 18, y), linea, font=F_P, fill=TINTA)
            y += 20

    def p(self, x, y):
        return (self.x0 + x, y)

    def rect(self, x, y, w, h, c, borde=TINTA, g=2):
        self.d.rectangle([self.p(x, y), self.p(x + w, y + h)], fill=c, outline=borde, width=g)

    def poli(self, pts, c, borde=TINTA):
        self.d.polygon([self.p(*q) for q in pts], fill=c, outline=borde)

    def linea(self, pts, c=TINTA, g=3):
        self.d.line([self.p(*q) for q in pts], fill=c, width=g)

    def disco(self, x, y, r, c, borde=TINTA):
        self.d.ellipse([self.p(x - r, y - r), self.p(x + r, y + r)], fill=c, outline=borde, width=2)

    def txt(self, x, y, s, c=TINTA, f=None):
        self.d.text(self.p(x, y), s, font=f or F_N, fill=c)

    def flecha(self, a, b, c=VERDE):
        self.linea([a, b], c, 4)
        ang = math.atan2(b[1] - a[1], b[0] - a[0])
        for s in (2.6, -2.6):
            self.linea([b, (b[0] + 12 * math.cos(ang + s), b[1] + 12 * math.sin(ang + s))], c, 4)

    # --- piezas -------------------------------------------------------------------------------------------------------
    def suelo(self, x0, x1):
        self.rect(x0, SUELO_Y, x1 - x0, 40, LOSA)

    def reja(self, x, abierta, ancho=96, alto=150):
        """La reja de frente: marco de piedra y barrotes que suben al abrirse. Devuelve (x izq. del marco, y alto del marco)."""
        y0 = SUELO_Y - alto
        self.rect(x - 14, y0 - 14, 14, alto + 14, PIEDRA)
        self.rect(x + ancho, y0 - 14, 14, alto + 14, PIEDRA)
        self.rect(x - 14, y0 - 28, ancho + 28, 16, PIEDRA)
        sube = alto - 22 if abierta else 0
        for k in range(6):
            bx = x + 8 + k * (ancho - 16) / 5
            self.linea([(bx, y0 - sube), (bx, SUELO_Y - sube)], HIERRO, 5)
        self.linea([(x, SUELO_Y - 18 - sube), (x + ancho, SUELO_Y - 18 - sube)], HIERRO, 4)
        return x - 14, y0

    def surco(self, pts, lleno=None):
        """Surco por el suelo (vista frontal: rayas en el suelo y subiendo por el marco). lleno = color de lo que corre o None."""
        self.linea(pts, SURCO, 9)
        if lleno is not None:
            self.linea(pts, lleno, 5)

    def cerrojo(self, x, y, abierto, color=HIERRO):
        """Cerrojo en el marco: pestillo horizontal. Abierto = corrido a un lado y verde."""
        self.rect(x - 9, y - 9, 18, 18, color)
        if abierto:
            self.linea([(x - 9, y), (x - 30, y)], VERDE, 6)
        else:
            self.linea([(x + 9, y), (x + 32, y)], HIERRO, 6)

    def brasero(self, x, encendido):
        self.poli([(x - 16, SUELO_Y - 30), (x + 16, SUELO_Y - 30), (x + 8, SUELO_Y), (x - 8, SUELO_Y)], HIERRO)
        if encendido:
            self.poli([(x - 11, SUELO_Y - 30), (x, SUELO_Y - 62), (x + 11, SUELO_Y - 30)], FUEGO, FUEGO)

    def placa(self, x, pisada):
        self.rect(x - 20, SUELO_Y - (2 if pisada else 8), 40, 8 if not pisada else 2, (VERDE if pisada else (170, 150, 120)))
        if pisada:
            self.disco(x, SUELO_Y - 20, 16, PIEDRA)


# ---------------------------------------------------------------------------------------------------------------------
#  Escenas comunes
# ---------------------------------------------------------------------------------------------------------------------

def dos_entradas(v, ox, a, b):
    """Brasero a la izquierda y placa a la derecha de la reja (x local ox..ox+260). a, b = si están activas."""
    v.suelo(ox + 8, ox + 252)
    v.brasero(ox + 30, a)
    v.placa(ox + 230, b)


# ---------------------------------------------------------------------------------------------------------------------
#  O
# ---------------------------------------------------------------------------------------------------------------------

def o(d):
    for i, (letra, titulo, rec, pie) in enumerate([
            ("A", "Dos surcos, un cerrojo", True, ["Los dos surcos se juntan en una T antes", "del marco y llegan a UN cerrojo.", "Cualquiera de los dos lo llena y abre."]),
            ("B", "Un cerrojo de dos tiradores", False, ["Cada surco tira de un lado del mismo", "pestillo: basta con uno. Más difícil de", "leer de lejos que la T."]),
            ("C", "Balancín", False, ["Un balancín de piedra sobre el marco: cada", "surco empuja un brazo y cualquiera lo", "inclina y suelta la reja."])]):
        v = V(d, i, letra, titulo, pie, rec)
        for ox, act in ((0, False), (260, True)):
            dos_entradas(v, ox, act, False)
            rx = ox + 82
            _, ytop = v.reja(rx, act)
            cf = FUEGO if act else None
            if letra == "A":
                v.surco([(ox + 30, SUELO_Y + 8), (ox + 130, SUELO_Y + 8)], cf)
                v.surco([(ox + 230, SUELO_Y + 8), (ox + 130, SUELO_Y + 8)], None)
                v.surco([(ox + 130, SUELO_Y + 8), (ox + 130, SUELO_Y + 30), (ox + 196, SUELO_Y + 30), (ox + 196, ytop + 30)], cf)
                v.cerrojo(ox + 196, ytop + 30, act)
            elif letra == "B":
                v.surco([(ox + 30, SUELO_Y + 8), (ox + 60, SUELO_Y + 8), (ox + 60, ytop + 30)], cf)
                v.surco([(ox + 230, SUELO_Y + 8), (ox + 200, SUELO_Y + 8), (ox + 200, ytop + 30)], None)
                v.rect(ox + 60, ytop + 24, 140, 12, HIERRO)
                v.cerrojo(ox + 130, ytop + 30, act)
            else:
                v.surco([(ox + 30, SUELO_Y + 8), (ox + 60, SUELO_Y + 8), (ox + 60, ytop - 40)], cf)
                v.surco([(ox + 230, SUELO_Y + 8), (ox + 200, SUELO_Y + 8), (ox + 200, ytop - 40)], None)
                inc = 12 if act else 0
                v.linea([(ox + 70, ytop - 50 + inc), (ox + 190, ytop - 50 - inc)], MADERA, 10)
                v.poli([(ox + 122, ytop - 40), (ox + 138, ytop - 40), (ox + 130, ytop - 54)], PIEDRA)
        v.txt(300, 100, "solo el brasero", VERDE)


# ---------------------------------------------------------------------------------------------------------------------
#  NO
# ---------------------------------------------------------------------------------------------------------------------

def no(d):
    for i, (letra, titulo, rec, pie) in enumerate([
            ("A", "Cerrojo con contrapeso", True, ["El surco lleno SOSTIENE el cerrojo echado.", "Al apagarse el brasero el contrapeso cae", "y corre el cerrojo: la reja se abre."]),
            ("B", "Reja colgada de la llama", False, ["Una cuerda sobre el brasero aguanta la", "reja bajada; apagado, un contrapeso la", "sube. Solo vale con fuego."]),
            ("C", "Cerrojo marcado «al revés»", False, ["El cerrojo de siempre, con un disco rojo", "tachado: se lee como «apaga esto».", "Símbolo, no mecanismo: menos claro."])]):
        v = V(d, i, letra, titulo, pie, rec)
        for ox, apagado in ((0, False), (260, True)):
            v.suelo(ox + 8, ox + 252)
            v.brasero(ox + 36, not apagado)
            rx = ox + 110
            _, ytop = v.reja(rx, apagado)
            cf = None if apagado else FUEGO
            if letra == "A":
                v.surco([(ox + 36, SUELO_Y + 8), (ox + 80, SUELO_Y + 8), (ox + 80, ytop + 30)], cf)
                v.cerrojo(ox + 96, ytop + 30, apagado)
                py = ytop + 110 if apagado else ytop + 54
                v.linea([(ox + 230, ytop - 20), (ox + 230, py)], TINTA, 2)
                v.rect(ox + 220, py, 20, 26, PIEDRA)
                v.linea([(ox + 230, ytop - 20), (ox + 104, ytop - 20), (ox + 104, ytop + 22)], TINTA, 2)
            elif letra == "B":
                v.linea([(ox + 36, SUELO_Y - 66), (ox + 36, ytop - 50), (ox + 160, ytop - 50), (ox + 160, ytop - 28)], TINTA if not apagado else (160, 150, 140), 2)
                if not apagado:
                    v.txt(ox + 44, ytop - 30, "tensa", ROJO)
                v.rect(ox + 226, (ytop + 20) if apagado else (ytop - 40), 18, 24, PIEDRA)
            else:
                v.surco([(ox + 36, SUELO_Y + 8), (ox + 80, SUELO_Y + 8), (ox + 80, ytop + 30)], cf)
                v.cerrojo(ox + 96, ytop + 30, apagado)
                v.disco(ox + 96, ytop - 4, 12, (240, 230, 220), ROJO)
                v.linea([(ox + 88, ytop + 4), (ox + 104, ytop - 12)], ROJO, 3)
        v.txt(276, 100, "brasero apagado", VERDE)


# ---------------------------------------------------------------------------------------------------------------------
#  MEMORIA
# ---------------------------------------------------------------------------------------------------------------------

def memoria(d):
    for i, (letra, titulo, rec, pie) in enumerate([
            ("A", "Pasador que clava el cerrojo", True, ["Al abrirse cae un pasador de hierro con", "un «clac» y deja el cerrojo clavado:", "aunque la placa se suelte, sigue abierta."]),
            ("B", "El cerrojo se rompe y cae", False, ["El pestillo salta y queda en el suelo.", "Muy claro, pero se lee como «roto»,", "no como «resuelto»."]),
            ("C", "Testigo encendido en el marco", False, ["Una lámpara del marco se enciende y no", "se apaga. Avisa, pero no explica por", "qué la reja no vuelve a bajar."])]):
        v = V(d, i, letra, titulo, pie, rec)
        for ox, hecho in ((0, False), (260, True)):
            v.suelo(ox + 8, ox + 252)
            v.placa(ox + 36, False)
            rx = ox + 110
            _, ytop = v.reja(rx, hecho)
            v.surco([(ox + 36, SUELO_Y + 8), (ox + 80, SUELO_Y + 8), (ox + 80, ytop + 30)], None)
            if letra == "A":
                v.cerrojo(ox + 96, ytop + 30, hecho)
                py = ytop + 10 if hecho else ytop - 22
                v.rect(ox + 70, py, 6, 26, HIERRO)
                v.disco(ox + 73, py - 4, 6, HIERRO)
                if hecho:
                    v.txt(ox + 30, ytop - 10, "clac", VERDE)
            elif letra == "B":
                if hecho:
                    v.rect(ox + 150, SUELO_Y - 8, 26, 8, HIERRO)
                    v.linea([(ox + 156, SUELO_Y - 12), (ox + 170, SUELO_Y - 2)], ROJO, 2)
                else:
                    v.cerrojo(ox + 96, ytop + 30, False)
            else:
                v.cerrojo(ox + 96, ytop + 30, hecho)
                v.disco(ox + 160, ytop - 44, 10, FUEGO if hecho else (150, 140, 130))
        v.txt(276, 100, "placa ya soltada", VERDE)


# ---------------------------------------------------------------------------------------------------------------------
#  RELOJ
# ---------------------------------------------------------------------------------------------------------------------

def reloj(d):
    for i, (letra, titulo, rec, pie) in enumerate([
            ("A", "Columna de agua que gotea", True, ["La columna con flotador de siempre, con", "un agujero: se vacía a la vista y el", "flotador baja; gotea más deprisa al final."]),
            ("B", "Clepsidra de arena", False, ["Un reloj de arena junto al marco: se da", "la vuelta al activarse. Claro, pero es", "una pieza nueva y no avisa del final."]),
            ("C", "Vela que se consume", False, ["Una vela se enciende con la entrada y", "se gasta; el agua la apaga antes de", "tiempo (choca con los hechizos: R1)."])]):
        v = V(d, i, letra, titulo, pie, rec)
        for ox, corre in ((0, False), (260, True)):
            v.suelo(ox + 8, ox + 252)
            v.placa(ox + 36, corre)
            rx = ox + 110
            _, ytop = v.reja(rx, corre)
            if letra == "A":
                cx, cy, ch = ox + 76, ytop - 6, 120
                v.rect(cx - 12, cy, 24, ch, (230, 232, 236))
                nivel = 0.45 if corre else 0.0
                if nivel > 0:
                    v.rect(cx - 10, cy + ch * (1 - nivel), 20, ch * nivel - 2, AGUA, AGUA)
                v.rect(cx - 9, cy + ch * (1 - nivel) - 8, 18, 8, MADERA)
                v.surco([(ox + 36, SUELO_Y + 8), (cx, SUELO_Y + 8), (cx, cy + ch)], AGUA if corre else None)
                if corre:
                    for k in range(3):
                        v.disco(cx + 18, cy + ch - 10 + k * 14, 3, AGUA, AGUA)
                    v.txt(ox + 20, ytop - 40, "se vacía", AGUA)
            elif letra == "B":
                cx, cy = ox + 70, ytop + 40
                v.poli([(cx - 16, cy - 30), (cx + 16, cy - 30), (cx, cy)], CERA)
                v.poli([(cx, cy), (cx - 16, cy + 30), (cx + 16, cy + 30)], CERA)
                if corre:
                    v.poli([(cx - 8, cy - 15), (cx + 8, cy - 15), (cx, cy)], ARENA, ARENA)
                    v.poli([(cx, cy + 16), (cx - 12, cy + 28), (cx + 12, cy + 28)], ARENA, ARENA)
                else:
                    v.poli([(cx, cy), (cx - 15, cy + 29), (cx + 15, cy + 29)], ARENA, ARENA)
            else:
                cx = ox + 70
                alto = 40 if corre else 70
                v.rect(cx - 7, ytop + 60 - alto, 14, alto, CERA)
                if corre:
                    v.poli([(cx - 5, ytop + 60 - alto), (cx, ytop + 40 - alto), (cx + 5, ytop + 60 - alto)], FUEGO, FUEGO)
        v.txt(276, 100, "cuenta: abierta un rato", VERDE)


# ---------------------------------------------------------------------------------------------------------------------
#  ORDEN
# ---------------------------------------------------------------------------------------------------------------------

def orden(d):
    for i, (letra, titulo, rec, pie) in enumerate([
            ("A", "Muescas numeradas en el marco", True, ["Tres muescas I, II, III sobre la reja; cada", "entrada en su turno llena la suya. Una fuera", "de turno las vacía todas con un golpe seco."]),
            ("B", "Cerrojos en escalera", False, ["Tres cerrojos uno encima de otro; solo el", "de arriba está al alcance del surco. Muy", "legible, pero ocupa mucho marco."]),
            ("C", "Rueda dentada que avanza", False, ["Una rueda con tres dientes gira un paso", "por entrada correcta; la equivocada la", "hace volver. El orden no se lee en ella."])]):
        v = V(d, i, letra, titulo, pie, rec)
        for ox, hechas in ((0, 1), (260, 3)):
            v.suelo(ox + 8, ox + 252)
            for k, bx in enumerate((ox + 26, ox + 64, ox + 232)):
                v.brasero(bx, k < hechas if k < 2 else hechas >= 3)
                v.txt(bx - 6, SUELO_Y + 14, ["I", "II", "III"][k], TINTA, F_P)
            rx = ox + 110
            _, ytop = v.reja(rx, hechas >= 3, 90)
            if letra == "A":
                for k in range(3):
                    mx = rx + 14 + k * 30
                    v.rect(mx - 9, ytop - 26, 18, 12, FUEGO if k < hechas else (110, 104, 96))
                    v.txt(mx - 6, ytop - 50, ["I", "II", "III"][k], TINTA, F_P)
            elif letra == "B":
                for k in range(3):
                    v.cerrojo(rx - 4, ytop + 20 + k * 34, k < hechas)
                    v.txt(rx - 46, ytop + 12 + k * 34, ["I", "II", "III"][k], TINTA, F_P)
            else:
                cx, cy = rx + 45, ytop - 52
                v.disco(cx, cy, 20, MADERA)
                ang = -math.pi / 2 + hechas * 2 * math.pi / 3
                v.linea([(cx, cy), (cx + 18 * math.cos(ang), cy + 18 * math.sin(ang))], HIERRO, 4)
        v.txt(22, 100, "va por la I", (120, 104, 90))
        v.txt(276, 100, "I, II y III en su orden", VERDE)


# ---------------------------------------------------------------------------------------------------------------------

PUZLES = [
    ("o", "O: ¿qué objeto dice «basta con uno»?", o,
     "Pieza `logica modo=o` · referencia: la Y ya es «un cerrojo por entrada» (decidido)",
     "Que la jugadora vea, sin texto, que cualquiera de las entradas abre la reja (y no que hagan falta todas, como en la Y).",
     "Ejemplo: una reja que abren el brasero O la placa; las dos llegan por surco. Hoy la pieza funciona pero no se ve: con cerrojos por entrada parecería una Y.",
     "A · Dos surcos que se juntan en una T y llegan a un solo cerrojo (aprovecha la pieza en T que ya hace el surco). B · Un cerrojo con dos tiradores. C · Un balancín sobre el marco.",
     "Qué falta: que ConexionesPuzle3D junte las entradas de una O en una T antes del marco y ponga un cerrojo para todas.",
     {"existe": "Surco con cerrojo por entrada (Y), pieza en T del surco (cuando un activador abre dos cosas), colores por contenido (fuego, agua, pulso, cadena).",
      "falta": "Juntar surcos de entradas DISTINTAS en una T (hoy la T sale de un mismo activador) y un cerrojo compartido.",
      "riesgo": "Si los dos surcos son de contenido distinto (fuego y agua), el tramo común no sabe de qué color va: se pinta con lo que llegue.",
      "mejora": "Que el tramo común se ilumine con el color de la entrada que lo llena: se ve cuál ha abierto.",
      "coste": "pequeño", "recomendacion": "aceptar"}),
    ("no", "NO: ¿qué objeto dice «abre cuando esto se apague»?", no,
     "Pieza `logica modo=no`",
     "Que se entienda que la reja se abre al APAGAR (o soltar, o vaciar) la entrada, no al encenderla.",
     "Ejemplo: un brasero encendido mantiene la reja cerrada; el agua lo apaga y la reja se abre. Hoy se escribía con `si=!br.encendido`, invisible.",
     "A · Cerrojo con contrapeso: el surco lleno lo sostiene echado y, al vaciarse, el contrapeso cae y lo corre. B · La reja colgada de una cuerda sobre la llama. C · El cerrojo de siempre con un disco rojo tachado.",
     "Qué falta: el contrapeso colgado del marco que cae cuando el surco se vacía (pieza pequeña) y el surco «al revés»: lleno = cerrado.",
     {"existe": "Surco y cerrojo, contrapeso de la reja (ContrapesoReja) y peso colgante con cuerda (PesoColgante3D) como modelos.",
      "falta": "Cerrojo con contrapeso como variante del cerrojo de ConexionesPuzle3D; dibujo del surco de una entrada negada.",
      "riesgo": "Al empezar la sala la reja ya está abierta o cerrada según la entrada: si nace abierta, no hay puzle. Las plantillas con NO deben empezar con la entrada activa.",
      "mejora": "Que el contrapeso cuelgue a la vista ANTES de resolver, tenso: invita a preguntarse qué lo sujeta.",
      "coste": "pequeño", "recomendacion": "aceptar"}),
    ("memoria", "Memoria: ¿qué objeto dice «ya no se cierra»?", memoria,
     "Pieza `logica memoria=si` (o flag=)",
     "Que se vea que lo resuelto queda resuelto: soltar la placa o apagar el brasero ya no cierra la reja.",
     "Ejemplo: una placa que hay que pisar una vez; la jugadora se baja y la reja sigue abierta. También es lo que se ve al volver a una sala ya resuelta (flag).",
     "A · Un pasador de hierro que cae con un «clac» y clava el cerrojo. B · El cerrojo salta y queda roto en el suelo. C · Una lámpara del marco que se queda encendida.",
     "Qué falta: el pasador como pieza del cerrojo, su sonido y que al cargar la partida salga ya clavado.",
     {"existe": "Cerrojo del surco, flags de partida (la reja recuerda), sonidos de mecanismo del foley.",
      "falta": "Pasador en el cerrojo y estado «clavado» al montar con la flag puesta.",
      "riesgo": "Casi invisible a la distancia de la cámara: el pasador es pequeño. Se apoya en el sonido y en que el surco quede lleno.",
      "mejora": "Dejar el surco iluminado para siempre (no se vacía) además del pasador: se lee de lejos.",
      "coste": "pequeño", "recomendacion": "aceptar"}),
    ("reloj", "Reloj: ¿qué objeto enseña el tiempo que queda?", reloj,
     "Pieza `logica modo=reloj dura=s` · reglas del temporizador del 21/11: visible, avisa antes de acabar, rearmable, no mata",
     "Que se vea cuánto tiempo queda abierta la reja, que avise antes de cerrarse y que se entienda que se puede volver a cargar.",
     "Ejemplo: una placa abre la reja 6 s; no da tiempo a llegar andando, hay que rearmarla con agua o con una roca. Hoy la cuenta no se ve.",
     "A · La columna con flotador de la pila de agua, con un agujero: se vacía a la vista y gotea más deprisa al final. B · Una clepsidra de arena que se da la vuelta. C · Una vela que se consume.",
     "Qué falta: la columna «que gotea» (la columna y el flotador ya existen en los tres biomas) y el goteo del final.",
     {"existe": "Columna con flotador por bioma (embudo, columna, flotador de Meshy), agua del mundo aprobada, sonido de agua.",
      "falta": "Que la columna baje según queda() de la pieza y el aviso de los últimos 2 s (goteo rápido y sonido).",
      "riesgo": "Si la entrada es fuego o una placa, una columna de AGUA confunde (¿de dónde sale el agua?).",
      "mejora": "Reloj de agua para entradas de agua, y la clepsidra (B) para el resto: dos objetos para el mismo modo.",
      "coste": "medio", "recomendacion": "aceptar"}),
    ("orden", "Orden: ¿qué objeto enseña qué va primero?", orden,
     "Pieza `logica modo=orden`",
     "Que se lea el orden de las entradas antes de probar, cuál va ya y que fallar lo vuelve a empezar.",
     "Ejemplo: tres braseros que hay que encender I, II, III; si enciendes el III antes, todo se reinicia. Hoy solo los braseros con muescas hacen esto.",
     "A · Tres muescas numeradas sobre la reja que se llenan por turno (como los braseros con muescas). B · Cerrojos en escalera. C · Una rueda dentada que avanza un paso.",
     "Qué falta: las muescas en el marco, el número junto a cada entrada y el golpe seco al reiniciar.",
     {"existe": "Braseros con muescas (el orden ya se enseña así en los braseros), señales avance y fallo de la pieza.",
      "falta": "Muescas en el marco de cualquier reja o puerta y la marca del número junto a cada entrada.",
      "riesgo": "Si las entradas están lejos del marco, el número junto a cada una es lo que se lee; sin él, las muescas no dicen cuál es cuál.",
      "mejora": "Pintar en cada surco el mismo número que en su muesca (I, II, III): une entrada y turno sin texto.",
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
        json.dump({"fecha": "2026-12-16", "autor": "Claude", "titulo": "Lógica visible: O, NO, memoria, reloj y orden", "juego": False,
                   "etiqueta_recomendacion": "Claude recomienda",
                   "nota": "Qué objeto enseña cada modo de la pieza `logica` (fase 1, R3/R4). Cada lámina: tres opciones A, B y C, cada una en reposo → activo; "
                           "la recomendada lleva el borde verde. «Aceptado» = la recomendada; si prefieres otra, «A cambiar» con la letra en el comentario. "
                           "La Y ya está decidida: un cerrojo por entrada. Esquema de frente, no el aspecto final.",
                   "puzles": analisis}, f, ensure_ascii=False, indent=1)
    print("Tanda en", DEST, "·", len(PUZLES), "modos")


if __name__ == "__main__":
    main()
