# -*- coding: utf-8 -*-
"""Prueba de tools/playtest.py con registros y vídeos inventados en una carpeta temporal.

  python tools\\prueba_playtest.py

No toca los registros ni los vídeos de verdad y no lanza Blender (las hojas se comprueban a ojo).
"""
import contextlib
import datetime as dt
import io
import json
import os
import re
import random
import shutil
import struct
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True
AQUI = os.path.dirname(os.path.abspath(__file__))
GUION = os.path.join(AQUI, "playtest.py")
TMP = tempfile.mkdtemp(prefix="prueba_playtest_")
LOGS, VIDEOS, SALIDA = (os.path.join(TMP, n) for n in ("logs", "videos", "salida"))
for d in (LOGS, VIDEOS, SALIDA):
    os.makedirs(d)
ENTORNO = dict(os.environ, PLAYTEST_LOGS=LOGS, PLAYTEST_VIDEOS=VIDEOS, PLAYTEST_SALIDA=SALIDA,
               PYTHONDONTWRITEBYTECODE="1", PYTHONIOENCODING="cp1252")
AYER = (dt.datetime.now() - dt.timedelta(days=1)).replace(hour=10, minute=0, second=0, microsecond=0)

fallos = total = 0


def mira(nombre, bien, extra=""):
    global fallos, total
    total += 1
    fallos += 0 if bien else 1
    print("%s  %s" % ("OK   " if bien else "FALLO", nombre))
    if not bien and extra:
        print("       " + extra.replace("\n", "\n       ")[-1500:])


def correr(*args):
    p = subprocess.run([sys.executable, GUION] + list(args), env=ENTORNO, capture_output=True, timeout=50)
    return p.returncode, (p.stdout + p.stderr).decode("cp1252", "replace")


def ev(t, evento, zona="patio", partida=1, **datos):
    return dict(t=round(t, 2), evento=evento, zona=zona, partida=partida, **datos)


def escribir(nombre, inicio, sucesos, cola=""):
    sucesos = sorted(sucesos, key=lambda e: (e["partida"], e["t"]))
    ruta = os.path.join(LOGS, "run_%s%s.jsonl" % (inicio.strftime("%Y-%m-%dT%H-%M-%S"), nombre))
    with open(ruta, "w", encoding="utf-8", newline="\n") as f:
        for e in sucesos:
            f.write(json.dumps(e, ensure_ascii=False) + "\n")
        f.write(cola)
    fin = inicio.timestamp() + sum(max(e["t"] for e in sucesos if e["partida"] == p) for p in {e["partida"] for e in sucesos})
    os.utime(ruta, (fin, fin))
    return os.path.basename(ruta)[4:-6]


def paseo(semilla, dur, zona="patio", cada=2.0, partida=1, desde=0.0):
    """`pos` cada `cada` segundos con un camino propio de cada semilla."""
    azar, x, y, out, t = random.Random(semilla), 10, 10, [], desde + cada
    while t <= dur:
        x, y = x + azar.choice((-1, 0, 1, 1)), y + azar.choice((-1, 0, 1))
        out.append(ev(t, "pos", zona, partida, celda=[x, y], vida=100.0))
        t += cada
    return out


def nivel(nombre, partida=1):
    return [ev(0, "inicio_partida", "", partida), ev(0, "nivel_info", "", partida, nivel=nombre)]


def cast(t, zona="patio", partida=1):
    return ev(t, "cast", zona, partida, elemento="fuego", forma="x_mano", glifos=["flecha"])


def video(nombre, inicio, dur):
    """Un MP4 mínimo: solo la cabecera que lee playtest (moov/mvhd)."""
    def caja(tipo, cuerpo):
        return struct.pack(">I4s", len(cuerpo) + 8, tipo) + cuerpo
    creado = int(inicio.timestamp()) + 2082844800
    mvhd = bytes(4) + struct.pack(">IIII", creado, creado, 1000, int(dur * 1000)) + bytes(80)
    ruta = os.path.join(VIDEOS, nombre)
    with open(ruta, "wb") as f:
        f.write(caja(b"ftyp", b"isom") + caja(b"moov", caja(b"mvhd", mvhd)))
    fin = inicio.timestamp() + dur
    os.utime(ruta, (fin, fin))
    return ruta


def preparar():
    R = {}
    # 1. Pablo: dibuja en el libro, anda, se atasca de las tres maneras
    s = nivel("PtPrueba") + paseo(1, 200)
    s += [ev(5, "libro_rojo_trazo", aceptado=True, escrito="fuego", leido="fuego", espera="sello"),
          ev(7, "libro_rojo_trazo", aceptado=False, escrito="flecha", leido="retardo", rival="haz", espera="glifo"),
          ev(8, "fallo", tipo="glifo", parece="rayo", rival="flecha")]
    s += [cast(t) for t in (20, 25, 30, 35, 40)]                                 # cinco sin reacción
    s += [ev(40.3, "cast_cancelado", motivo="movimiento", desde_disparo=0.2),
          ev(42, "cast_sin_tinta", forma="x_mano"), cast(70), ev(70.4, "golpe_objeto", reacciona=True),
          ev(90, "puzle_logro", pieza="reja", senal="puzle_resuelto", repetido=False),
          ev(100, "dano_jugador", cantidad=40.0, vida=60.0, de="Goblin ᛁ añejo"),
          ev(101, "consola", tipo="error", texto='Parameter "material" is null.'),
          ev(102, "consola", tipo="error", texto='Parameter "material" is null.'),
          ev(150, "muerte", celda=[1, 1]), ev(151, "nada", celda=[1, 1])]
    for i, z in enumerate(("sala_a", "sala_b", "sala_a", "sala_b", "sala_a")):   # ir y volver
        s += [ev(201 + i * 4, "pos", z, celda=[20 + i, 20], vida=60.0)]
    R["pablo"] = escribir("", AYER, s, cola='{"t": 230.0, "evento": "po')          # a medio escribir
    with open(os.path.join(LOGS, "run_%s.jsonl" % R["pablo"]), "a", encoding="utf-8") as f:
        f.write('\nbasura que no es json\n[1,2]\n')
    os.utime(os.path.join(LOGS, "run_%s.jsonl" % R["pablo"]), (AYER.timestamp() + 217,) * 2)
    # 2. prueba: reloj acelerado, aunque dibuje
    s = nivel("PtRapida") + paseo(2, 60, cada=0.2) + [ev(3, "libro_rojo_trazo", aceptado=True)]
    R["rapida"] = escribir("", AYER + dt.timedelta(minutes=10), s)
    # 3. prueba: el mismo recorrido en tres archivos
    for i in range(3):
        R["bot%d" % i] = escribir("", AYER + dt.timedelta(minutes=20 + i * 5), nivel("Bot") + paseo(3, 120))
    # 4. prueba: cortísima
    R["corta"] = escribir("", AYER + dt.timedelta(minutes=40), nivel("Corta") + paseo(4, 4))
    # 5. dudosa: abierta sin tocar; 6. la misma cosa con un vídeo encima, que la hace suya
    quieta = [ev(t, "pos", celda=[5, 5], vida=100.0) for t in range(2, 80, 2)]
    R["quieta"] = escribir("", AYER + dt.timedelta(minutes=50), nivel("Quieta") + quieta)
    R["grabada"] = escribir("", AYER + dt.timedelta(minutes=60), nivel("Grabada") + quieta)
    # 7. Pablo sin dibujar: anda y lanza; dos partidas (reinicio), con los dos relojes
    s = nivel("PtDos") + paseo(7, 50) + [cast(t) for t in (10, 21, 37)]
    s += nivel("PtDos", 2) + paseo(8, 40, partida=2) + [ev(12, "puzle_logro", partida=2, pieza="x", senal="s")]
    R["dos"] = escribir("", AYER + dt.timedelta(minutes=70), s)
    # 8. toques contados a mano: dan el 1.º (brasero), el 5.º (seca la sal) y el 6.º; el 2.º solo asusta
    toque = lambda t: ev(t, "cast", elemento="fuego", forma="x_mano", glifos=[])
    s = nivel("PtToques") + paseo(9, 140)
    s += [ev(9.99, "golpe_objeto", reacciona=True, objeto="brasero"), toque(10),
          toque(13), ev(13.01, "gatopedro_huye"),
          toque(20), ev(20.05, "gatopedro_se_calma"), ev(20.1, "gatipedro_conducta", a="vigila", de="huye"),
          toque(30), ev(31.9, "sal", diluida=True),
          ev(32.49, "golpe_objeto", reacciona=True, objeto="Gatopedro3D"), toque(32.5),
          ev(40, "sal", diluida=False), toque(40)]
    s += [ev(50.0, "conjuro", cancelado=True, elemento="fuego"), ev(50.0, "gatipedro_lengua_corta")]
    s += [ev(60, "gatipedro_capturado"), ev(61, "gatipedro_capturado"), ev(79, "gatipedro_capturado")]
    s += [ev(80 + i, "suceso_raro_%02d" % i) for i in range(20)]
    s = [e for e in s if not (e["evento"] == "pos" and 100 < e["t"] < 130)]          # pausa o libro
    s += [ev(139, "resumen_3d", fps_medio=60, ms_media=16.67, ms_p95=16.67, ms_peor=16.67)]
    R["toques"] = escribir("", AYER + dt.timedelta(minutes=80), s)
    video("20260101-0920-00.3.mp4", AYER + dt.timedelta(minutes=80, seconds=20), 30)
    v = video("20260101-0900-00.1.mp4", AYER + dt.timedelta(seconds=30), 40)
    shutil.copy2(v, os.path.join(VIDEOS, "Grabación de pantalla copia.mp4"))       # la segunda copia
    video("20260101-0901-00.2.mp4", AYER + dt.timedelta(minutes=60, seconds=10), 30)
    with open(os.path.join(VIDEOS, "a_medias.mp4"), "wb") as f:                      # todavía grabándose
        f.write(b"\0\0\0\x10ftypisom\0\0\0\0")
    return R


def main():
    R = preparar()

    c, s = correr("lista")
    mira("lista termina bien", c == 0, s)
    mira("la partida con dibujo es de Pablo", R["pablo"] in s, s)
    mira("la de dos partidas, sin dibujar, es de Pablo", R["dos"] in s, s)
    mira("quedan fuera la acelerada, los bots, la corta", not any(R[k] in s for k in ("rapida", "bot0", "bot2", "corta")), s)
    mira("la quieta sin vídeo no cuenta como suya", ("  %s " % R["quieta"]) not in s, s)
    mira("la quieta con vídeo sí", ("  %s " % R["grabada"]) in s, s)
    mira("cada vídeo sale una vez aunque tenga dos copias", s.count("vídeo:") == 3 and s.count("(0:40)") == 1, s)
    mira("recuento de hechizos y muertes", "6 hech.  1 muertes" in s, s)

    c, s = correr("lista", "--todas")
    mira("--todas dice por qué se descarta", all(x in s for x in (
        "reloj acelerado", "recorrido repetido", "dura menos de", "casi sin tocar")), s)

    c, s = correr("resumen", R["pablo"])
    mira("resumen termina bien con líneas rotas y archivo a medias", c == 0 and "3 líneas rotas" in s, s)
    mira("acentos en consola cp1252 (y una runa no la rompe)", "LÍNEA DE TIEMPO" in s and "Goblin ? añejo" in s, s)
    mira("hechizos agrupados: a algo y a nada", "Flecha de fuego ×6: 1 dieron a algo, 5 a nada" in s, s)
    mira("cortar el gesto no cuenta como fallo", "gesto cortado después de salir (no es un fallo): 1" in s
         and "  cancelado ×" not in s, s)
    mira("sin tinta sí, con número y minuto", "sin tinta ×1: 0:42" in s, s)
    mira("trazos fallidos con su confusión", "quería flecha, leyó retardo (rival haz)" in s
         and "se parecía a rayo / flecha" in s, s)
    mira("daño por fuente y muerte", "añejo 40 (1 golpes) · muertes: 1" in s and "MUERTE" in s, s)
    mira("errores de consola agrupados", 'error ×2  Parameter "material" is null.' in s, s)
    mira("atasco: más de 45 s sin logro", "88 s jugando en «patio» sin ningún logro" in s, s)
    mira("atasco: mismo hechizo sin efecto", "5 veces seguidas sin dar a nada" in s, s)
    mira("atasco: ir y volver", "va y viene entre «sala_a» y «sala_b»" in s, s)
    mira("nadar se llama nadar", "nadando" in s, s)

    c, s = correr("resumen", "ultima")
    mira("«ultima» es la última de Pablo, no la última escrita", c == 0 and s.startswith(R["toques"]), s)
    c, s = correr("resumen", R["dos"])
    mira("dos partidas: avisa y suma los relojes", "Hay 2 partidas" in s and "partida 2 (reinicio)" in s, s)

    c, s = correr("momento", R["pablo"], "1:40", "--antes", "1", "--despues", "2")
    mira("momento acepta m:ss y saca solo la ventana", c == 0 and "dano_jugador" in s and "muerte" not in s
         and "cantidad=40.0" in s, s)
    c, s = correr("momento", R["dos"], "12", "--partida", "2", "--antes", "0.5", "--despues", "0.5")
    mira("momento --partida usa el reloj de esa partida", "puzle_logro" in s and "cast" not in s, s)
    c, s = correr("momento", R["dos"], "62", "--antes", "0.5", "--despues", "0.5")
    mira("momento sin --partida usa el de la sesión", "puzle_logro" in s, s)

    c, s = correr("alinear", R["pablo"], "0900-00")
    mira("alinear por horas (el nombre del registro no lleva décimas: +0,5) y el error esperado", c == 0 and "+ 29.5" in s and "±1,5 s" in s, s)
    c, s = correr("alinear", R["pablo"], "0900-00", "--desfase", "31.5")
    mira("alinear a mano", c == 0 and "+ 31.5" in s and "diferencia 2.0" in s, s)
    c, s = correr("resumen", R["pablo"])
    mira("el desfase guardado lo usan las demás", "31.5 s; puesto a mano" in s, s)

    # ---- las correcciones del ensayo a ciegas, una por punto
    c, s = correr("resumen", R["toques"])
    zonas = s.split("NIVELES Y ZONAS")[-1].split("LÍNEA DE TIEMPO")[0]
    mira("1. nombres como los ve Pablo", "Toque de fuego ×6" in s and "x_mano" not in s.split("TODOS LOS")[0], s)
    mira("2. lo que no salió: número, minuto y causa a la vista",
         "conjuro cancelado antes de salir ×1: 0:50  · causa: gatipedro_lengua_corta" in s
         and s.index("NO SALIERON (1)") < s.index("HECHIZOS"), s)
    mira("3. impacto antes del cast, sin robar el del siguiente; huir o calmarse no es dar",
         "Toque de fuego ×6: 3 dieron a algo, 3 a nada" in s and "brasero" in s and "gato" in s and "sal" in s
         and "a nada en: 0:13, 0:20, 0:30  (en 1 de ellos" in s, s)
    mira("4. todos los nombres de suceso, sin «y N más»",
         all("suceso_raro_%02d ×1" % i in s for i in range(20)) and "y " + "1 más" not in s.split("TODOS LOS")[1], s)
    mira("5. el hueco sin `pos` es pausa o libro y se descuenta",
         "pausa o libro (sin `pos`)" in s and "1:40 a 2:10" in s and re.search(r"patio +1:50", zonas), zonas)
    mira("6. tramo que cubre el vídeo, lo que falta y fps con aviso",
         "cubre T 0:19 a 0:49" in s and "SIN VÍDEO: 0:00 a 0:19, 0:49 a 2:20" in s
         and "media 60" in s and "OJO: el peor" in s, s)
    mira("10. capturado: solo se juntan a menos de 3 s", "1:00  gatipedro capturado ×2" in s
         and "1:19  gatipedro capturado" in s, s)

    c, s = correr("eventos", R["toques"], "--de", "sal,lengua", "--desde", "0:31", "--hasta", "0:55")
    mira("4. `eventos` filtra por nombre y tramo", c == 0 and "3 sucesos" in s and "gatipedro_lengua_corta" in s
         and "cast " not in s, s)

    c, s = correr("resumen", R["bot1"])
    mira("7. `resumen` da el mismo veredicto que `lista`", "prueba (recorrido repetido" in s, s)
    c, s = correr("resumen", R["grabada"])
    mira("7. y los mismos vídeos (dudosa ascendida por el vídeo)", "pablo (hay un vídeo" in s and "Vídeo 11:00" in s, s)
    ficha = os.path.join(SALIDA, "indice.json")
    with open(ficha, encoding="utf-8") as h:
        guardadas = len(json.load(h)["registros"])
    ruta = os.path.join(LOGS, "run_%s.jsonl" % R["corta"])
    with open(ruta, "a", encoding="utf-8") as h:
        h.write(json.dumps(ev(60, "muerte")) + "\n")
    c, s = correr("lista", "--todas")
    mira("7. índice por archivo, y relee el que cambia", guardadas == 10 and "1 muertes  %s" % R["corta"] in s, s)

    c, s = correr("lista", "--nivel", "toques")
    mira("8. --nivel", R["toques"] in s and R["pablo"] not in s, s)
    c, s = correr("lista", "--hora", "11:10")
    mira("8. --hora", R["dos"] in s and R["toques"] not in s, s)

    c, s = correr("momento", R["toques"], "0:50", "--antes", "0:01", "--despues", "0:01")
    mira("9. momento en m:ss", c == 0 and "conjuro" in s, s)
    c, s = correr("hojas", R["toques"], "--reloj", "registro", "--desde", "1:30", "--hasta", "1:40")
    mira("9. --reloj registro sin vídeo que lo cubra: lo dice", c == 1 and "Ningún vídeo cubre T 1:30 a 1:40" in s
         and "T 0:19 a 0:49" in s, s)

    sys.path.insert(0, AQUI)
    os.environ.update(PLAYTEST_LOGS=LOGS, PLAYTEST_VIDEOS=VIDEOS, PLAYTEST_SALIDA=SALIDA)
    import playtest
    run = playtest.buscar_run(R["pablo"])
    mira("rótulo de la hoja: segundo del vídeo y T", playtest.rotulo(run, 30.0, 60) == "V 1:00 | T 90.0 patio",
         playtest.rotulo(run, 30.0, 60))
    mira("rótulo fuera del registro", "FUERA" in playtest.rotulo(run, 30.0, 900))

    trabajos = []

    def sin_blender(trabajo):
        with open(trabajo, encoding="utf-8") as h:
            trabajos.append(json.load(h))

    playtest.lanzar_blender = sin_blender
    with contextlib.redirect_stdout(io.StringIO()):
        playtest.main(["hojas", R["toques"], "--reloj", "registro", "--desde", "0:25", "--hasta", "0:26", "--cada", "0:00.5"])
    j = trabajos[-1] if trabajos else {"segundos": [], "rotulos": [""]}
    mira("9. --reloj registro pasa de T a segundos del vídeo, con décimas", j["segundos"] == [5.5, 6.0, 6.5]
         and j["rotulos"][0].startswith("V 0:05.5 | T 25.0"), str(j))

    c, s = correr("resumen", "no-existe")
    mira("registro que no existe: error claro y código 1", c == 1 and "No hay ningún registro" in s, s)
    c, s = correr("momento", "2026", "3")
    mira("nombre ambiguo: lo dice", c == 1 and "afina" in s, s)
    c, s = correr("hojas", R["quieta"])
    mira("hojas de una partida sin vídeo: lo dice", c == 1 and "ningún vídeo" in s, s)


if __name__ == "__main__":
    try:
        main()
    except Exception as x:
        mira("la prueba no revienta", False, repr(x))
    finally:
        shutil.rmtree(TMP, ignore_errors=True)
    print("\n%d de %d OK, %d fallos" % (total - fallos, total, fallos))
    sys.exit(1 if fallos else 0)
