# -*- coding: utf-8 -*-
"""Tanda de conceptos «bosque01_doble_rebote» (17/12/2026): la antorcha de los dos rebotes.

Pablo (chat, 17/12): «un puzzle de rebote que necesites 2 glifos de rebote (dos muros que rebotan hasta llegar a una antorcha
lejana)»; hechizo: «viajar + 2x rebote (rebota dos veces). Cada rebote reinicia el vuelo». Plantilla montada y comprobada:
herramientas/generador_mapas/catalogo/b1_doble_rebote.txt. Genera docs/conceptos/bosque01_doble_rebote: conceptos.json,
analisis.json y doble_rebote.jpg. No pisa revision.json.
    python herramientas/tanda_conceptos_bosque01_doble_rebote.py
Abrir: tools\\revisar_conceptos_doble_rebote.cmd
"""
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tanda_conceptos_bosque01_sin_flecha as b01  # noqa: E402  (casillas del bosque ya añadidas)

base = b01.base
DEST = os.path.join(base.RAIZ, "docs", "conceptos", "bosque01_doble_rebote")
base.CASILLAS.update({
    "o": ((226, 220, 200), "", "suelo de la ruina (no se llega a pie)"),
    "m": ((40, 34, 30), "", "murete: pasa el hechizo, no se pisa"),
})

# Mismo plano que la plantilla (R = muro de ruina). La jugadora en 4:6.
FILAS = ["RRRRRRR",
         "RooooAR",
         "RmmRRRR",
         "R.J.RRR",
         "R...RRR",
         "......."]


def trayecto(x, y, ang_grados, rebotes=2, paso=0.01):
    """Un rayo por el plano (rebota en R y en la antorcha mientras le queden rebotes). Devuelve los vértices en casillas."""
    dx, dy = math.cos(math.radians(ang_grados)), math.sin(math.radians(ang_grados))
    pts = [(x, y)]
    for _ in range(4000):
        nx, ny = x + dx * paso, y + dy * paso
        c = FILAS[int(ny)][int(nx)]
        if c == "A" and rebotes <= 0:
            pts.append((nx, ny))
            break
        if c in "RA":
            cx = FILAS[int(y)][int(nx)] in "RA"
            cy = FILAS[int(ny)][int(x)] in "RA"
            if cx or not cy:
                dx = -dx
            if cy or not cx:
                dy = -dy
            rebotes -= 1
            pts.append((x, y))
            continue
        x, y = nx, ny
    return [(px - 0.5, py - 0.5) for px, py in pts]


def main():
    os.makedirs(DEST, exist_ok=True)
    pts = trayecto(2.5, 3.5, 209.5)
    flechas = [(pts[i], pts[i + 1], b01.MORADO) for i in range(len(pts) - 1)]
    titulo = "La antorcha de los dos rebotes (rebote + rebote)"
    textos = [
        ("Qué pide", ["DOS rebotes: la antorcha está al fondo", "de un pasillo bajo de la ruina, a 4", "casillas. No se ve desde la sala."]),
        ("Solución", ["Fuego + flecha + rebote + rebote por los", "muretes: rebota en el fondo, en el", "techo y recorre el pasillo."]),
        ("No vale", ["Un rebote, aunque sean dos flechas:", "muere en la segunda pared. De frente,", "tampoco. (62 tiros comprobados)"]),
        ("Cómo", ["Cada rebote reinicia el vuelo y suma", "el de una flecha: tramos de 4 casillas.", "Se tira desde cuatro casillas."]),
        ("Premio", ["Aparece un cofre normal en la sala."])]
    base.lamina(titulo, FILAS, textos, flechas, [(b01.MORADO, "fuego + flecha + rebote + rebote")]).save(
        os.path.join(DEST, "doble_rebote.jpg"), quality=90)
    conceptos = [{"id": "doble_rebote", "titulo": titulo, "nivel": "Bosque 01 (oficial, en diseño)", "sala": 0,
                  "receta": "Plantilla nueva `b1_doble_rebote` (bosque, espejo no): pasillo bajo de ruina de 4 casillas con la antorcha al fondo, dos muretes `bajo=si` de entrada.",
                  "objetivo": "Un puzle que pida los dos glifos de rebote (Pablo, 17/12).",
                  "antes": "Una sala pequeña bajo una ruina; por dos muretes se ve un pasillo bajo; la antorcha está al fondo, tapada.",
                  "solucion": "Fuego + flecha + rebote + rebote desde el rincón: la llama rebota dos veces y recorre el pasillo hasta la antorcha; aparece un cofre.",
                  "reutilizacion_y_trabajo_pendiente": "Rehecha tras el playtest del 17/12 con «rebote suma una flecha»: 4 soluciones desde 4 casillas, 62 tiros que no deben valer. Sala 6 de PtBosque01Tanda."}]
    analisis = {"doble_rebote": {
        "existe": "Rebote que reinicia el vuelo (`HechizoVivo.REBOTE_RENUEVA_ALCANCE`), `; muros_ruina`, murete `bajo=si`, comprobador con `nunca`.",
        "falta": "Nada para el puzle; decidir dónde va en el Bosque 01 (después de la antorcha escondida, que enseña el primer rebote).",
        "riesgo": "Margen de 2 a 4 grados por casilla: la previsión del apuntado (rombos en cada rebote) es la que guía. Cada intento cuesta tinta.",
        "mejora": "Marcas de hollín en las dos paredes donde rebota: pista de por dónde va la llama.",
        "coste": "pequeño", "recomendacion": "aceptar"}}
    with open(os.path.join(DEST, "conceptos.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"puzzles": conceptos}, f, ensure_ascii=False, indent=1)
    with open(os.path.join(DEST, "analisis.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"fecha": "2026-12-17", "autor": "Claude", "titulo": "Bosque 01: la antorcha de los dos rebotes", "juego": False,
                   "etiqueta_recomendacion": "Claude recomienda",
                   "nota": "Un puzle de doble rebote. Plano de arriba en casillas, el norte arriba; la J es dónde ponerse. Tecla J: fotos del juego.",
                   "puzles": analisis}, f, ensure_ascii=False, indent=1)
    print("Tanda en", DEST, "· vértices", [(round(a, 2), round(b, 2)) for a, b in pts])


if __name__ == "__main__":
    main()
