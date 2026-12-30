"""30/12/2026 (I-7): prueba de las métricas por sala y por nivel de metricas_partida.py, con mapas y diarios inventados (los campos son los del juego).
    python herramientas/prueba_metricas_salas.py     # sale con 1 si algo falla
"""
import contextlib
import csv
import io
import json
import os
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import metricas_partida as m

fallos = 0


def ok(c, msg):
    global fallos
    print(("ok: " if c else "FALLO: ") + str(msg))
    if not c:
        fallos += 1


def ev(k, t, **mas):
    return {"evento": k, "t": float(t), **mas}


def pos(t, x, y=1, zona="ruinas"):
    return ev("pos", t, celda=[x, y], zona=zona)


# Dos salas separadas por una reja y un paso estrecho; la primera se cierra con su cofre, la segunda no.
ISLAS = """; ---- LA PRIMERA (gs_uno) · x ----
; pieza cat1_cofre cofre 1 1 abierto=prueba.gs_uno.cofre
; puzle cat1_a cuando=cat1_cofre.abierto hace=flag.poner(prueba.uno)
; ---- LA SEGUNDA (gs_dos) · x ----
; pieza cat2_cofre cofre 7 1 abierto=prueba.gs_dos.cofre
; puzle cat2_a cuando=cat2_cofre.abierto hace=flag.poner(prueba.dos)
###########
#...#.#...#
#...R.....#
#...#.#...#
###########
"""
ZONAS = """; zona 0,0..20,20 bosque rotulo=Todo
; zona 1,1..3,3 bosque nombre=pz_alfa rotulo=La_alfa
; pieza cats1_cofre cofre 2 2 abierto=zonas.cats1.cofre
"""

with tempfile.TemporaryDirectory() as d:
    for nombre, texto in (("Islas", ISLAS), ("Zonas", ZONAS)):
        with open(os.path.join(d, nombre + ".txt"), "w", encoding="utf-8") as f:
            f.write(texto)
    m.MAPAS = d

    vueltas, subs, nombres = m.datos_de_niveles()
    ok(vueltas == {("CuevaCanouro", "PuestoLeonardo"), ("PuestoLeonardo", "BosqueProto02")}, "las dos vueltas de la ruta salen de niveles.gd: %s" % vueltas)
    ok(subs.get("GondCasas") == "Ruinas_01" and nombres.get("MonteSumicio") == "Monte Sumicio", "y los subniveles y los nombres visibles")

    p = m.Plano("Islas", "Islas", d)
    ok(sorted(set(p.celda_sala.values())) == ["La primera", "La segunda"], "dos islas con su título: %s" % set(p.celda_sala.values()))
    ok(p.puzles == {"La primera", "La segunda"}, "las dos son de puzle: %s" % p.puzles)
    ok(set(m.Plano("NoHay", "Monte", d).celda_sala) == set() and m.Plano("Zonas", "Z", d).zonas == {"pz_alfa"}, "sin mapa no revienta; las zonas con nombre mandan")

    info = ev("nivel_info", 0, nivel="Islas", version="abc1234", cofres=["prueba.gs_uno.cofre", "prueba.gs_dos.cofre", "prueba.viejo", "prueba.suelto"],
              cofres_abiertos=["prueba.viejo"])
    partida = [ev("inicio_partida", 0), info,
        pos(2, 1), pos(4, 2), ev("cast", 7, elemento="fuego", glifos=["flecha"]), pos(8, 2),
        ev("libro", 9, segundos=3.4, paginas=2), ev("flag", 10, nombre="prueba.gs_uno.cofre", valor=True),
        pos(10, 7), ev("cast", 14, elemento="fuego", glifos=[]), ev("dano_jugador", 14, cantidad=12), ev("muerte", 15), ev("reaparece", 16),
        pos(20, 1), pos(30, 7), ev("transicion", 40, de="Islas", a="Otro"),
        ev("inicio_nivel", 40), ev("nivel_info", 40, nivel="Otro", version="abc1234"), pos(42, 1), ev("transicion", 44, de="Otro", a="Islas"),
        ev("inicio_nivel", 44), dict(info, t=44.0), pos(46, 1), ev("cast", 47, elemento="fuego", glifos=[]), pos(48, 1),
        ev("inicio_partida", 0), ev("medicion_3d_activa", 0), dict(info, t=0.0), pos(2, 1), pos(4, 1)]
    n = m.por_niveles(partida, d)
    a, s = n["Islas"], n["Islas"]["salas"]
    ok(abs(s["La primera"]["seg"] - (10 + 10 + 4 + 4)) < 0.01, "tiempo de la primera sala, sin la carga: %s" % s["La primera"]["seg"])
    ok(abs(s["La segunda"]["seg"] - (10 + 10)) < 0.01, "tiempo de la segunda, hasta salir del nivel: %s" % s["La segunda"]["seg"])
    ok(abs(s["La primera"]["primero"] - 7) < 0.01 and abs(s["La segunda"]["primero"] - 4) < 0.01, "primer intento: %s y %s" % (s["La primera"]["primero"], s["La segunda"]["primero"]))
    ok(a["resueltas"] == {"La primera"} and a["abandonadas"] == ["La segunda"], "resuelta y abandonada: %s / %s" % (a["resueltas"], a["abandonadas"]))
    ok(s["La segunda"]["reintentos"] == 1 and a["recargas"] == 1 and a["reintentos"] == 2, "una reaparición en la sala y una carga: %d" % a["reintentos"])
    ok(a["cofres_abiertos"] == 1 and a["cofres_ignorados"] == 2, "cofres: 1 abierto, 2 ignorados (el ya abierto no cuenta): %s %s" % (a["cofres_abiertos"], a["cofres_ignorados"]))
    ok(s["La primera"]["vueltas"] == 1 and s["La segunda"]["vueltas"] == 1 and a["retrocesos_nivel"] == 1, "vueltas a sala y al nivel: %d" % a["retrocesos"])
    ok(abs(a["libro"] - 3.4) < 0.01 and a["paginas"] == 2 and a["muertes"] == 1 and a["dano"] == 12 and a["hechizos"] == 3, "libro, muertes, daño y hechizos")
    ok(a["seg"] > 0 and a["commit"] == "abc1234", "duración positiva aunque haya carga y commit: %.0f %s" % (a["seg"], a["commit"]))
    ok(n["Otro"]["cofres_ignorados"] == m.NO_SE and list(n["Otro"]["salas"]) == ["Otro"], "nivel sin mapa: una sala y los cofres no se saben")

    # Las vueltas que pide la ruta y los subniveles no son retrocesos; volver otra vez, sí.
    ruta = ["BosqueProto02", "PuestoLeonardo", "CuevaCanouro", "PuestoLeonardo", "BosqueProto02", "MonteSumicio", "Ruinas_01", "GondCasas", "Ruinas_01", "GondCasas", "Ruinas_01", "MonteSumicio"]
    viaje = [ev("inicio_partida", 0)]
    for i, x in enumerate(ruta):
        viaje += [ev("nivel_info", i * 10, nivel=x), pos(i * 10 + 2, 1), pos(i * 10 + 4, 1), pos(i * 10 + 6, 1), pos(i * 10 + 8, 1)]
        if i + 1 < len(ruta):
            viaje.append(ev("transicion", i * 10 + 9, de=x, a=ruta[i + 1]))
    r = {k: v["retrocesos_nivel"] for k, v in m.por_niveles(viaje, d).items()}
    ok(r == {"BosqueProto02": 0, "PuestoLeonardo": 0, "CuevaCanouro": 0, "MonteSumicio": 1, "Ruinas_01": 0, "GondCasas": 0}, "solo cuenta la vuelta a Sumicio: %s" % r)

    # Zonas con nombre: la sala va en el campo `zona` y lo demás son pasillos.
    z = m.por_niveles([ev("nivel_info", 0, nivel="Zonas"), pos(2, 9, 9, "bosque"), pos(4, 2, 2, "pz_alfa"), ev("cast", 5, zona="pz_alfa", elemento="fuego", glifos=[]), pos(6, 9, 9, "bosque")], d)["Zonas"]
    ok(set(z["salas"]) == {"pasillos", "pz_alfa"} and z["abandonadas"] == ["pz_alfa"] and z["plano"].etiqueta("pz_alfa") == "pz_alfa (La alfa)", "zonas con nombre: %s" % list(z["salas"]))

    # El historial: una fila por nivel y partida; repetir sustituye.
    csv_ruta = os.path.join(d, "historial.csv")
    filas = m.filas_historial("run_2026-12-30T10-20-30.jsonl", n)
    m.guardar_historial(csv_ruta, m.filas_historial("run_2026-12-29T09-00-00.jsonl", n))
    m.guardar_historial(csv_ruta, filas)
    m.guardar_historial(csv_ruta, filas)
    with open(csv_ruta, "rb") as f:
        crudo = f.read()
    with open(csv_ruta, encoding="utf-8-sig", newline="") as f:
        leidas = list(csv.DictReader(f, delimiter=";"))
    ok(crudo.startswith(b"\xef\xbb\xbf") and len(leidas) == 4, "BOM y 2 partidas x 2 niveles sin duplicar: %d" % len(leidas))
    ok(leidas[2]["fecha"] == "2026-12-30 10:20" and leidas[2]["cofres ignorados"] == "2" and leidas[2]["commit"] == "abc1234" and "daño" in leidas[2], "columnas: %s" % leidas[2])

    # Un registro viejo (sin versión, cofres, libro ni rótulos) da su resumen sin errores y dice que no se sabe.
    m.SALIDA = d
    viejo = [ev("inicio_partida", 0), ev("nivel_info", 0, nivel="Zonas", sellos=[], glifos=[]), pos(2, 2, 2, "pz_alfa"), ev("zona", 3, anterior="bosque", segundos=2.0), pos(4, 2, 2, "pz_alfa")]
    ruta_log = os.path.join(d, "run_viejo.jsonl")
    with open(ruta_log, "w", encoding="utf-8") as f:
        f.write("\n".join(json.dumps(e) for e in viejo))
    sys.argv = ["metricas_partida.py", ruta_log]
    with contextlib.redirect_stdout(io.TextIOWrapper(io.BytesIO(), encoding="utf-8")):
        m.main()
    with open(os.path.join(d, "run_viejo.md"), encoding="utf-8") as f:
        txt = f.read()
    ok("Libro: no se sabe" in txt and "ignorados no se sabe" in txt and "pista" not in txt.lower().replace("vagoneta_pista", ""), "registro viejo: resumen con «no se sabe» y sin pistas")
    with open(os.path.join(d, "historial.csv"), encoding="utf-8-sig") as f:
        ok("run_viejo;" in f.read(), "y su fila en el historial")

print("FALLOS: %d" % fallos)
sys.exit(1 if fallos else 0)
