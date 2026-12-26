"""22/12/2026 (playtest, regla 3): prueba de «cómo se resolvió cada sala» de metricas_partida.py con un diario inventado (los campos son los del juego).
    python herramientas/prueba_metricas_logro.py     # sale con 1 si algo falla
"""
import contextlib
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
    print(("ok: " if c else "FALLO: ") + msg)
    if not c:
        fallos += 1


def cast(t, *glifos):
    return {"evento": "cast", "t": t, "elemento": "fuego", "glifos": list(glifos), "forma": "x_mano", "zona": "z"}


def logro(t, senal, pieza, sala, **mas):
    return {"evento": "puzle_logro", "t": t, "nivel": "Bosque01", "senal": senal, "pieza": pieza, "sala": sala, "repetido": False, **mas}


INFO = {"evento": "nivel_info", "nivel": "Bosque01", "t": 0.0, "sellos": ["fuego"], "glifos": ["flecha"], "huecos": 2, "paginas": 1}
ev = [
    INFO,
    # Una sala que avisa cuatro veces (paso, contador, cofre que aparece y cofre abierto) es UNA sala, y manda el primer cierre.
    cast(10.0, "flecha"),
    logro(10.4, "paso_puzle", "cats8_luces", "pz_b1_tres_braseros"),
    logro(10.5, "puzle_resuelto", "cats8_luces", "pz_b1_tres_braseros"),
    logro(10.5, "puzle_resuelto", "cats8_luces", "pz_b1_tres_braseros", repetido=True),
    logro(11.0, "cofre_aparece", "cats8_cofre", "pz_b1_tres_braseros"),
    logro(14.0, "cofre_abierto", "cats8_cofre", "pz_b1_tres_braseros"),
    # Barril empujado con F y prendido con un toque: la explosión se apunta en el mismo fotograma, detrás del logro.
    {"evento": "barril_rueda", "t": 38.0, "celda": [1, 1], "dir": [1, 0], "encendido": False},
    cast(39.0),
    logro(41.0, "puzle_resuelto", "cats9_puerta", "pz_contrafuego"),
    {"evento": "barril_explota", "t": 41.01, "id": "cats9_barril"},
    # Cofre tras un obstáculo: nada más cerró la sala. El muro (ᛁ vertical) está en la plantilla; el gesto de abrir el cofre no es una idea.
    cast(80.0, "linea_z", "linea_z", "linea_z"),
    {"evento": "gesto", "t": 84.0, "rol": "abrir_cofre_pequeno", "dur": 1.3},
    logro(85.0, "cofre_abierto", "cats6_cofre", "pz_b1_cortina_zarzas"),
    # Haz (ᛁ horizontal) y F contra una roca.
    cast(120.0, "linea_x"),
    {"evento": "golpe", "t": 121.0, "enemigos": 0, "escudos": 0, "rompibles": 0, "bloques": 1, "movidos": 1},
    logro(122.0, "puerta_abierta", "torcido_reja", "claro_3"),
    # La placa se pisó con una roca empujada andando: solo lo dice lo que pesa.
    logro(200.0, "puzle_resuelto", "cat2_reja", "pz_no_existe", pesa={"cat2_placa": ["BloqueEmpujable3D"]}),
    # Sala de combate: ni ella, ni su cerrojo, ni el cofre que la premia son un puzle. Un cofre suelto, tampoco.
    logro(300.0, "sala_limpia", "Goblin", "pz_b2_jabali_arquero"),
    logro(301.0, "puerta_abierta", "cerrojo_7", "pz_b2_jabali_arquero"),
    logro(302.0, "cofre_aparece", "cats10_cofre", "pz_b2_jabali_arquero"),
    logro(330.0, "cofre_abierto", "tesoro", "claro_0"),
    # Partida nueva (el reloj vuelve a 0) dentro del mismo tramo: lo de antes no cuenta como hecho previo.
    cast(400.0, "flecha"),
    {"evento": "inicio_partida", "t": 0.0},
    logro(5.0, "puzle_resuelto", "cat7_reja", "pz_otra_cosa"),
]
catalogo = tempfile.TemporaryDirectory()
for nombre, solucion in (("b1_tres_braseros", "A: golpe fuego br desde 3:2 | espera luces todos"), ("contrafuego", "A: golpe fuego barril con linea_x desde 2:2"),
        ("b1_cortina_zarzas", "A: golpe fuego 3:1 con linea_z+linea_z+linea_z desde 3:2 | espera ra consumido")):
    with open(os.path.join(catalogo.name, nombre + ".txt"), "w", encoding="utf-8") as fd:
        fd.write("; catalogo %s\n; prueba nada: nunca br encendido\n; prueba solucion %s\n" % (nombre, solucion))
filas, combate = m.salas_resueltas(ev, catalogo.name)
f = {x["sala"]: x for x in filas}
print("\n".join(m.tabla_salas(filas)))
ok(len(filas) == 6, "seis salas de puzle (hay %d)" % len(filas))
ok(f["pz_b1_tres_braseros"]["senal"] == "puzle_resuelto", "una sala que avisa varias veces cuenta una, con su primer cierre")
ok(f["pz_b1_tres_braseros"]["idea"] == "flecha de fuego" and f["pz_b1_tres_braseros"]["dec"] == "sí", "flecha de fuego, declarada en la plantilla")
ok(f["pz_contrafuego"]["idea"] == "empujar + toque de fuego + explosión", "barril: empujar + toque + explosión («%s»)" % f["pz_contrafuego"]["idea"])
ok(f["pz_contrafuego"]["dec"].startswith("NO"), "y no estaba declarada (%s)" % f["pz_contrafuego"]["dec"])
ok(f["pz_b1_cortina_zarzas"]["idea"] == "muro de fuego" and f["pz_b1_cortina_zarzas"]["dec"] == "sí", "linea_z = muro, declarado; abrir el cofre no es una idea")
ok(f["torcido_reja"]["idea"] == "empujar + haz de fuego", "linea_x = haz, y la F contra una roca = empujar")
ok(f["pz_no_existe"]["idea"] == "empujar" and f["pz_no_existe"]["dec"] == "no se sabe", "lo que pesa en la placa dice que se empujó; sin plantilla, no se sabe")
ok("pesa: BloqueEmpujable3D en cat2_placa" in f["pz_no_existe"]["hechos"], "y el hecho va al lado")
ok(f["pz_otra_cosa"]["idea"] == "sin causa apuntada", "no se miran hechos de antes de una partida nueva")
ok(combate == {"pz_b2_jabali_arquero"} and "tesoro" not in f, "la sala de combate va aparte y un cofre suelto no es un puzle")
tabla = m.tabla_niveles({"Bosque01": filas})[-1]
print(tabla)
ok("| Bosque01 | 6 | 5 | 1 |" in tabla, "tabla del nivel: 6 salas, 5 ideas distintas, 1 fuera de la plantilla")
ok("flecha 1 (1)" in tabla and "haz 1 (0)" in tabla and "| 3 (1) |" in tabla, "reparto: en cuántas salas intervino cada cosa y en cuántas bastó sola")
ok(m.declaradas_de("pz_b1_cortina_zarzas") == [{"muro de fuego"}], "lee la plantilla de verdad de la cortina de zarzas")
# F al aire o contra una roca que no se mueve no resuelve nada; llevar un barril y usar una pieza sí son pasos declarados.
def golpe(**r):
    return {"evento": "golpe", "t": 1.0, "enemigos": 0, "escudos": 0, "rompibles": 0, "bloques": 0, "movidos": 0, **r}
ok(m.idea_probable([golpe(), golpe(bloques=1)], None)[0] == set(), "F al aire o contra una roca quieta no es una idea")
ok(m.idea_probable([golpe(rompibles=1)], None)[0] == {"F"} and m.idea_probable([golpe(bloques=1, movidos=1)], None)[0] == {"empujar"}, "F que toca algo cuenta, y F que mueve una roca es empujar")
# Gondemunde no nombra sus zonas `pz_`: la plantilla sale de las flags de la pieza en el mapa (cat1_rj … abierto=gondcasas.gs_horno.puerta).
g = m.salas_resueltas([cast(1.0, "flecha"), dict(logro(2.0, "puerta_abierta", "cat1_rj", "mazmorra_techada"), nivel="GondCasas"),
    dict(logro(3.0, "cofre_abierto", "cat1_cofre", "mazmorra_techada"), nivel="GondCasas")])[0]
ok([x["sala"] for x in g] == ["pz_gs_horno"] and g[0]["dec"] == "sí", "la sala de Gondemunde se reconoce por el mapa (%s)" % [(x["sala"], x["dec"]) for x in g])
ok({"flecha de fuego", "flecha de agua", "llevar cosas"} in (m.declaradas_de("pz_gs_caneria") or []), "«lleva» también es un paso declarado")
# Dos visitas al mismo nivel (morir, cargar): la sala repetida cuenta una vez en el reparto.
dos = m.tabla_niveles({"Bosque01": filas + filas})[-1]
ok(dos == tabla, "resolver otra vez la misma sala igual no infla el reparto (%s)" % dos)
viejo = [e for e in ev if e["evento"] != "puzle_logro"]
ok(m.salas_resueltas(viejo) == ([], set()), "un registro sin el evento no revienta")

# El programa entero, con un registro nuevo y uno viejo (escribe en una carpeta temporal).
with tempfile.TemporaryDirectory() as d:
    m.SALIDA = d
    for nombre, lista in (("nuevo", ev), ("viejo", viejo)):
        ruta = os.path.join(d, "run_%s.jsonl" % nombre)
        with open(ruta, "w", encoding="utf-8") as fd:
            fd.write("\n".join(json.dumps(e, ensure_ascii=False) for e in lista))
        sys.argv = ["metricas_partida.py", ruta]
        with contextlib.redirect_stdout(io.TextIOWrapper(io.BytesIO(), encoding="utf-8")):
            m.main()
        with open(os.path.join(d, "run_%s.md" % nombre), encoding="utf-8") as fd:
            txt = fd.read()
        if nombre == "nuevo":
            ok("idea PROBABLE" in txt and "| Bosque01 | 6 |" in txt, "el resumen lleva la tabla de salas y la del nivel")
        else:
            ok("Sin `puzle_logro` en este registro" in txt, "el registro viejo dice que no se sabe")
print("FALLOS: %d" % fallos)
sys.exit(1 if fallos else 0)
