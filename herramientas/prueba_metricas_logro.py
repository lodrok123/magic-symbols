"""22/12/2026 (playtest, regla 3): prueba de la tabla de «cómo se resolvió cada puzle» de metricas_partida.py con un diario inventado.
    python herramientas/prueba_metricas_logro.py     # sale con 1 si algo falla
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import metricas_partida as m

fallos = 0


def ok(c, msg):
    global fallos
    print(("ok: " if c else "FALLO: ") + msg)
    if not c:
        fallos += 1


ev = [
    {"evento": "nivel_info", "nivel": "Bosque01", "t": 0.0, "sellos": ["fuego"], "glifos": ["flecha"], "huecos": 2, "paginas": 1},
    {"evento": "cast", "t": 10.0, "elemento": "fuego", "glifos": ["flecha"], "forma": "flecha", "zona": "z"},
    {"evento": "puzle_logro", "t": 10.5, "nivel": "Bosque01", "pieza": "cat1_puerta", "senal": "puzle_resuelto", "repetido": False},
    {"evento": "puzle_logro", "t": 10.5, "nivel": "Bosque01", "pieza": "cat1_puerta", "senal": "puzle_resuelto", "repetido": True},
    {"evento": "barril_explota", "t": 40.0, "id": "b1"},
    {"evento": "puzle_logro", "t": 41.0, "nivel": "Bosque01", "pieza": "cat9_muro", "senal": "puerta_abierta", "repetido": False},
    {"evento": "puzle_logro", "t": 90.0, "nivel": "Bosque01", "pieza": "cat3_placa", "senal": "puzle_resuelto", "repetido": False},
]
L = m.tabla_logros(ev, {"cat1_puerta": ["flecha de fuego"]})
txt = "\n".join(L)
print(txt)
ok("3 en 3 piezas" in txt or "resueltos (puzle_logro): 3 en 3" in txt, "cuenta 3 logros (el repetido no cuenta)")
ok("probable: flecha de fuego" in txt and "| sí |" in txt, "idea por hechizo y declarada = sí")
ok("probable: explosión de un barril" in txt and "no se sabe" in txt, "idea por explosión, sin declarar = no se sabe")
ok("sin causa visible" in txt, "sin hechos = sin causa visible")
ok("ideas distintas (probables): 3" in txt, "tres ideas distintas")
L2 = m.tabla_logros([e for e in ev if e["evento"] != "puzle_logro"])
ok(L2 == [], "un registro sin el evento da tabla vacía (no revienta)")
tr = m.tramos(ev)
ok(any("Cómo se resolvieron" in x for x in m.resumen_tramo(tr[0])), "el resumen del nivel lleva la tabla")
sys.exit(1 if fallos else 0)
