# -*- coding: utf-8 -*-
"""«Mira el playtest»: cruza el registro que escribe el juego (nucleo/playlog.gd) con el vídeo de Recortes.

  python tools\\playtest.py lista [--dias N] [--todas] [--nivel texto] [--hora 09:30]
  python tools\\playtest.py resumen <run|ultima>
  python tools\\playtest.py momento <run> <t> [--antes 10] [--despues 10] [--partida N]
  python tools\\playtest.py hojas <vídeo|run|ultima> [--desde s] [--hasta s] [--cada s] [--columnas 4]
  python tools\\playtest.py eventos <run> [--de texto,texto] [--desde s] [--hasta s] [--partida N]
  python tools\\playtest.py alinear <run> <vídeo> [--desfase s]

Todos los tiempos admiten segundos o m:ss. `hojas --reloj registro` toma --desde/--hasta en T (el del registro).
`output/playtest/indice.json` guarda lo ya leído de cada registro (por nombre, tamaño y fecha); se puede borrar.

<run> es la ruta, el nombre del archivo o un trozo suyo («09-28-18»). Los registros y los vídeos solo se leen.
Carpetas cambiables (para la prueba): PLAYTEST_LOGS, PLAYTEST_VIDEOS (varias con «;»), PLAYTEST_SALIDA.

QUÉ PARTIDA ES DE PABLO (casi todos los registros son de pruebas automáticas). Cada archivo sale como
«pablo», «dudosa» o «prueba», con el motivo (`lista --todas`). En este orden:
  1. prueba  dura menos de 10 s.
  2. prueba  reloj acelerado: el juego apunta `pos` cada 2 s DE JUEGO y `t` es reloj real; si el 10 % o más de
             los intervalos baja de 1,85 s, iba con --fixed-fps. Una persona nunca (abrir el libro los alarga).
  3. prueba  recorrido repetido: la mitad o más de sus tramos de 12 casillas salen en 3 archivos o más (guiones
             que andan a ritmo real; nadie repite el mismo camino casilla a casilla).
  4. prueba  recorre niveles en cadena: 10 cargas o más, a menos de 15 s cada una.
  5. pablo   ritmo real y dibuja en el libro (`libro_rojo_trazo`).
  6. pablo   ritmo real, lanza o rueda 3 veces o más y anda (5 pasos o más, sin ir a saltos).
  7. prueba  pasa por 3 niveles o más sin andar ni tocar nada.
  8. dudosa  ritmo real pero solo anda, solo lanza quieto o está abierto sin tocar: los datos no lo distinguen.
             Si encima hay un vídeo grabado, pasa a «pablo».
  9. prueba  lo demás (sin recorrido que medir y sin dibujar, o teletransportes).
Límites: un guion que dibuje en el libro a ritmo real pasaría por Pablo; un paseo suyo sin tocar nada sale «dudosa».

EL RELOJ. `t` vuelve a 0 en cada partida nueva (reiniciar con R). Aquí «T» es el reloj de la sesión: segundos
desde que se abrió el archivo (la hora de su nombre); con una sola partida es el mismo que `t`. Todo usa T
(`momento --partida N` usa el `t` de esa partida). El desfase con un vídeo: T = segundo_del_vídeo + desfase.
Por las horas de los archivos el desfase sale con ±1,5 s (medido el 28/12 en dos vídeos: 0,1 y 0,2 s).

OJO al leer el registro: el evento `nada` es NADAR, no «no hizo nada»; y `cast_cancelado` justo después de un
`cast` solo corta la animación (el hechizo ya había salido).
"""
import argparse
import collections
import datetime as dt
import json
import os
import re
import struct
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True
AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(AQUI)

NOMBRE_RUN = re.compile(r"run_(\d{4}-\d\d-\d\dT\d\d-\d\d-\d\d)(_\d+)?\.jsonl$")
MIN_DUR = 10.0
ATASCO_S = 45.0


class Error(Exception):
    pass


# ------------------------------------------------------------------ carpetas
def dir_logs():
    return os.environ.get("PLAYTEST_LOGS") or os.path.join(
        os.environ.get("APPDATA", ""), "Godot", "app_userdata", "Magic_Symbols", "playtest_logs")


def dirs_videos():
    v = os.environ.get("PLAYTEST_VIDEOS")
    if v:
        return [d for d in v.split(os.pathsep) if d]
    casa = os.path.expanduser("~")
    return [os.path.join(casa, "Videos", "Grabaciones de pantalla"),
            os.path.join(os.environ.get("LOCALAPPDATA", ""), "Packages",
                         "Microsoft.ScreenSketch_8wekyb3d8bbwe", "TempState", "Recordings")]


def dir_salida():
    return os.environ.get("PLAYTEST_SALIDA") or os.path.join(RAIZ, "output", "playtest")


# ------------------------------------------------------------------ registros
class Run:
    def __init__(self, ruta):
        self.ruta = ruta
        self.nombre = os.path.basename(ruta)
        m = NOMBRE_RUN.search(self.nombre)
        self.ev, self.rotas = [], 0
        with open(ruta, encoding="utf-8", errors="replace") as f:
            for linea in f:
                if not linea.strip():
                    continue
                try:
                    e = json.loads(linea)
                    e["t"] = float(e["t"])
                    e["evento"] = str(e["evento"])
                    e["partida"] = int(e.get("partida", 1))
                    e["zona"] = str(e.get("zona", ""))
                except (ValueError, KeyError, TypeError):
                    self.rotas += 1          # línea rota o a medio escribir (juego abierto)
                    continue
                self.ev.append(e)
        mtime = dt.datetime.fromtimestamp(os.path.getmtime(ruta))
        if m:
            self.inicio = dt.datetime.strptime(m.group(1), "%Y-%m-%dT%H-%M-%S") + dt.timedelta(seconds=0.5)
        else:
            self.inicio = mtime
        self._relojes(mtime)
        self.cuenta = collections.Counter(e["evento"] for e in self.ev)
        self.veredicto, self.motivo = "", ""
        self.videos = []

    def _relojes(self, mtime):
        """Pone e['T']: reloj de sesión, sumando las partidas."""
        partidas = []
        for e in self.ev:
            if not partidas or partidas[-1][0] != e["partida"]:
                partidas.append([e["partida"], []])
            partidas[-1][1].append(e)
        desde = 0.0
        self.desfases = {}
        for i, (p, evs) in enumerate(partidas):
            off = desde
            ultimo = max(e["t"] for e in evs)
            if i > 0 and i == len(partidas) - 1:
                # la última escritura del archivo es el último suceso: fija dónde empezó la última partida
                real = (mtime - self.inicio).total_seconds() - ultimo
                if desde <= real <= desde + 600:
                    off = real
            self.desfases[p] = off
            for e in evs:
                e["T"] = e["t"] + off
            desde = off + ultimo
        self.dur = desde

    @property
    def fin(self):
        return self.inicio + dt.timedelta(seconds=self.dur)

    def niveles(self):
        out = []
        for e in self.ev:
            if e["evento"] == "nivel_info" and e.get("nivel") and (not out or out[-1] != e["nivel"]):
                out.append(str(e["nivel"]))
        return out

    def id(self):
        return self.nombre[4:-6] if self.nombre.startswith("run_") else self.nombre


def pasos(run):
    """(intervalo en s, casillas movidas) entre `pos` seguidos de la misma partida y el mismo nivel."""
    out, previo = [], None
    for e in run.ev:
        if e["evento"] in ("inicio_partida", "inicio_nivel", "transicion"):
            previo = None
        if e["evento"] != "pos" or not isinstance(e.get("celda"), list) or len(e["celda"]) < 2:
            continue
        if previo and previo["partida"] == e["partida"]:
            m = max(abs(e["celda"][0] - previo["celda"][0]), abs(e["celda"][1] - previo["celda"][1]))
            out.append((e["t"] - previo["t"], m))
        previo = e
    return out


def camino(run):
    out = []
    for e in run.ev:
        if e["evento"] == "pos" and isinstance(e.get("celda"), list):
            c = tuple(e["celda"])
            if not out or out[-1] != c:
                out.append(c)
    return out


def tramos(c, n=12):
    return [hash(tuple(c[i:i + n])) for i in range(len(c) - n + 1)]


VERSION_INDICE = 1
ACTOS = ("modo_lanzar", "voltereta", "golpe_inicio", "cast")


class Ficha:
    """Lo que hace falta saber de un registro para listarlo y clasificarlo, sin releerlo."""
    CAMPOS = ("dur", "niveles", "cargas", "cast", "muertes", "dibuja", "actos", "pasos", "rapidos", "andados",
              "saltos", "tramos", "vacia")

    def __init__(self, ruta, datos):
        self.ruta = ruta
        self.nombre = os.path.basename(ruta)
        for k in self.CAMPOS + ("inicio",):
            setattr(self, k, datos[k])
        self.inicio = dt.datetime.fromisoformat(self.inicio)
        self.veredicto, self.motivo, self.videos = "", "", []

    @property
    def fin(self):
        return self.inicio + dt.timedelta(seconds=self.dur)

    def id(self):
        return self.nombre[4:-6] if self.nombre.startswith("run_") else self.nombre

    @staticmethod
    def datos(run):
        p = pasos(run)
        return {"inicio": run.inicio.isoformat(), "dur": run.dur, "niveles": run.niveles(), "vacia": not run.ev,
                "cargas": run.cuenta["nivel_info"], "cast": run.cuenta["cast"], "muertes": run.cuenta["muerte"],
                "dibuja": run.cuenta["libro_rojo_trazo"], "actos": sum(run.cuenta[k] for k in ACTOS),
                "pasos": len(p), "rapidos": sum(1 for g, _ in p if g < 1.85),
                "andados": sum(1 for _, m in p if 1 <= m <= 5), "saltos": sum(1 for _, m in p if m > 5),
                "tramos": tramos(camino(run))}


def clasificar(f, huellas):
    if f.dur < MIN_DUR:
        return "prueba", "dura menos de %d s" % MIN_DUR
    if f.pasos >= 5 and f.rapidos / f.pasos >= 0.10:
        return "prueba", "reloj acelerado: %d %% de los `pos` llegan antes de 2 s" % round(f.rapidos * 100 / f.pasos)
    if f.tramos:
        rep = sum(1 for h in f.tramos if huellas[h] >= 3) / len(f.tramos)
        if rep >= 0.5:
            return "prueba", "recorrido repetido en otros archivos (%d %% del camino)" % round(rep * 100)
    if f.cargas >= 10 and f.dur / f.cargas < 15:
        return "prueba", "carga %d niveles en %d s" % (f.cargas, f.dur)
    if f.pasos >= 3:
        if f.dibuja:
            return "pablo", "ritmo real y dibuja en el libro (%d)" % f.dibuja
        if f.saltos > 0.3 * (f.andados + f.saltos) and f.saltos >= 2:
            return "prueba", "se mueve a saltos (teletransportes)"
        if not f.actos and not f.andados and f.cargas >= 3:
            return "prueba", "pasa por %d niveles sin andar ni tocar nada" % f.cargas
        if f.actos >= 3 and f.andados >= 5:
            return "pablo", "ritmo real, anda y actúa"
        if f.actos:
            return "dudosa", "ritmo real y lanza, pero casi sin andar ni dibujar"
        if f.andados >= 10:
            return "dudosa", "solo anda: no toca nada"
        return "dudosa", "abierto y casi sin tocar"
    if f.dibuja:
        return "dudosa", "dibuja pero no hay recorrido para medir el ritmo"
    return "prueba", "sin recorrido ni dibujo"


def rutas_runs():
    d = dir_logs()
    if not os.path.isdir(d):
        raise Error("No existe la carpeta de registros: %s" % d)
    return [os.path.join(d, n) for n in os.listdir(d) if n.startswith("run_") and n.endswith(".jsonl")]


def indice(videos=None, extra=None):
    """Todos los registros, clasificados y con sus vídeos, del más antiguo al más nuevo. Lo usan todas las órdenes,
    así que una partida tiene el mismo veredicto se mire como se mire. Solo se releen los archivos que han cambiado."""
    guardado = os.path.join(dir_salida(), "indice.json")
    try:
        with open(guardado, encoding="utf-8") as h:
            viejo = json.load(h)
        viejo = viejo["registros"] if viejo.get("version") == VERSION_INDICE and viejo.get("carpeta") == dir_logs() else {}
    except (OSError, ValueError, KeyError, AttributeError):
        viejo = {}
    nuevo, fichas, leidos = {}, [], 0
    rutas = rutas_runs()
    if extra and os.path.abspath(extra) not in [os.path.abspath(r) for r in rutas]:
        rutas.append(extra)
    for ruta in rutas:
        try:
            st = os.stat(ruta)
            clave, firma = os.path.abspath(ruta), [st.st_size, st.st_mtime]
            g = viejo.get(clave)
            if not g or g["firma"] != firma:
                g = {"firma": firma, "datos": Ficha.datos(Run(ruta))}
                leidos += 1
            nuevo[clave] = g
            if not g["datos"]["vacia"]:
                fichas.append(Ficha(ruta, g["datos"]))
        except (OSError, KeyError):
            continue
    if leidos or len(nuevo) != len(viejo):
        try:
            os.makedirs(dir_salida(), exist_ok=True)
            tmp = "%s.%d" % (guardado, os.getpid())
            with open(tmp, "w", encoding="utf-8") as h:
                json.dump({"version": VERSION_INDICE, "carpeta": dir_logs(), "registros": nuevo}, h, separators=(",", ":"))
            os.replace(tmp, guardado)
        except OSError:
            pass                                  # sin índice solo se tarda más
    fichas.sort(key=lambda f: (f.inicio, f.nombre))
    huellas = collections.Counter()
    for f in fichas:
        huellas.update(set(f.tramos))
    for f in fichas:
        f.veredicto, f.motivo = clasificar(f, huellas)
    emparejar(fichas, videos if videos is not None else listar_videos())
    return fichas


def recientes(fichas, dias):
    corte = dt.date.today() - dt.timedelta(days=dias)
    return [f for f in fichas if f.inicio.date() >= corte]


def buscar_run(texto, dias=60):
    """El registro entero, con el veredicto y los vídeos que le da el índice."""
    fichas = None
    if texto == "ultima":
        fichas = indice()
        suyas = [f for f in recientes(fichas, dias) if f.veredicto == "pablo"]
        if not suyas:
            raise Error("No encuentro ninguna partida de Pablo en los últimos %d días (mira `lista --todas`)." % dias)
        ruta = suyas[-1].ruta
    elif os.path.isfile(texto) and texto.endswith(".jsonl"):
        ruta = os.path.abspath(texto)
    else:
        todas = rutas_runs()
        clave = os.path.basename(texto)
        hay = [r for r in todas if os.path.basename(r) in (clave, "run_%s.jsonl" % clave)]
        hay = hay or [r for r in todas if clave in os.path.basename(r)]
        if not hay:
            raise Error("No hay ningún registro que se llame «%s»." % texto)
        if len(hay) > 1:
            raise Error("«%s» vale para %d registros, afina: %s" % (
                texto, len(hay), ", ".join(sorted(os.path.basename(r) for r in hay)[-6:])))
        ruta = hay[0]
    run = Run(ruta)
    if not run.ev:
        raise Error("El registro está vacío o roto: %s" % run.nombre)
    for f in fichas or indice(extra=ruta):
        if os.path.abspath(f.ruta) == os.path.abspath(ruta):
            run.veredicto, run.motivo, run.videos = f.veredicto, f.motivo, f.videos
            break
    return run


# ------------------------------------------------------------------ vídeos
def cajas(f, a, b):
    p = a
    while p + 8 <= b:
        f.seek(p)
        s, n = struct.unpack(">I4s", f.read(8))
        h = 8
        if s == 1:
            s = struct.unpack(">Q", f.read(8))[0]
            h = 16
        if s == 0:
            s = b - p
        if s < h:
            return
        yield n, p + h, p + s
        p += s


def datos_mp4(ruta):
    """(duración en s, hora de creación local o None) leídas de la cabecera `mvhd`."""
    with open(ruta, "rb") as f:
        for n, a, b in cajas(f, 0, os.path.getsize(ruta)):
            if n != b"moov":
                continue
            for n2, a2, _ in cajas(f, a, b):
                if n2 != b"mvhd":
                    continue
                f.seek(a2)
                version = f.read(4)[0]
                if version:
                    c, _m, escala, dur = struct.unpack(">QQIQ", f.read(28))
                else:
                    c, _m, escala, dur = struct.unpack(">IIII", f.read(16))
                creado = None
                if c:
                    utc = dt.datetime(1904, 1, 1, tzinfo=dt.timezone.utc) + dt.timedelta(seconds=c)
                    creado = utc.astimezone().replace(tzinfo=None)
                return dur / escala, creado
    raise ValueError("sin cabecera de vídeo (¿se está grabando todavía?)")


class Video:
    def __init__(self, ruta):
        self.ruta = ruta
        self.nombres = [os.path.basename(ruta)]       # el mismo vídeo suele tener dos copias con nombres distintos
        self.dur, creado = datos_mp4(ruta)
        fin = dt.datetime.fromtimestamp(os.path.getmtime(ruta))
        # Empezó = última escritura menos duración (fino). Si el archivo se ha tocado después, la hora de dentro.
        self.inicio = fin - dt.timedelta(seconds=self.dur)
        if creado and abs((self.inicio - creado).total_seconds()) > 3:
            self.inicio = creado + dt.timedelta(seconds=0.5)
        self.clave = "%d_%.2f_%s" % (os.path.getsize(ruta), self.dur, creado.strftime("%Y%m%d%H%M%S") if creado else "")

    @property
    def fin(self):
        return self.inicio + dt.timedelta(seconds=self.dur)

    def se_llama(self, texto):
        return texto in self.carpeta() or any(texto in n for n in self.nombres)

    def carpeta(self):
        return "video_" + self.inicio.strftime("%Y-%m-%d_%H-%M-%S")

    def etiqueta(self):
        return "%s (%s)" % (self.inicio.strftime("%H:%M:%S"), mmss(self.dur))


def listar_videos():
    vistos = {}
    for d in dirs_videos():
        if not os.path.isdir(d):
            continue
        for n in sorted(os.listdir(d)):
            if not n.lower().endswith(".mp4"):
                continue
            try:
                v = Video(os.path.join(d, n))
            except (OSError, ValueError, struct.error, IndexError):
                continue
            if v.clave in vistos:                  # las dos copias de Recortes cuentan una vez
                vistos[v.clave].nombres.append(n)
            else:
                vistos[v.clave] = v
    return sorted(vistos.values(), key=lambda v: v.inicio)


def solape(run, v):
    return (min(run.fin, v.fin) - max(run.inicio, v.inicio)).total_seconds()


def emparejar(runs, videos):
    """Cada vídeo va a la partida que lo cubre: primero las de Pablo; si no hay, a una dudosa, que asciende."""
    for r in runs:
        r.videos = []
    for v in videos:
        minimo = min(5.0, v.dur * 0.5)
        hay = [r for r in runs if solape(r, v) >= minimo]
        for tipo in ("pablo", "dudosa", ""):        # "" = run suelto sin clasificar
            mejores = [r for r in hay if r.veredicto == tipo]
            if mejores:
                r = max(mejores, key=lambda r: solape(r, v))
                r.videos.append(v)
                if tipo == "dudosa" and solape(r, v) >= v.dur * 0.5:
                    r.veredicto, r.motivo = "pablo", "hay un vídeo grabado encima (%s)" % r.motivo
                break


def buscar_video(texto):
    videos = listar_videos()
    if os.path.isfile(texto) and texto.lower().endswith(".mp4"):
        return Video(os.path.abspath(texto))
    hay = [v for v in videos if v.se_llama(os.path.basename(texto))]
    if not hay:
        raise Error("No hay ningún vídeo que se llame «%s»." % texto)
    if len(hay) > 1:
        raise Error("«%s» vale para %d vídeos, afina: %s" % (texto, len(hay), ", ".join(v.carpeta() for v in hay[-6:])))
    return hay[0]


# ------------------------------------------------------------------ alineación
def ruta_alineacion():
    return os.path.join(dir_salida(), "alineacion.json")


def alineaciones():
    try:
        with open(ruta_alineacion(), encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return {}


def desfase_de(run, v):
    """(desfase, origen): T_registro = segundo_vídeo + desfase."""
    g = alineaciones().get("%s|%s" % (run.nombre, v.clave))
    if g:
        return float(g["desfase"]), g.get("origen", "guardado")
    return (v.inicio - run.inicio).total_seconds(), "horas de los archivos, ±1,5 s"


# ------------------------------------------------------------------ texto
def mmss(s):
    signo = "-" if s < 0 else ""
    s = int(abs(s))
    return "%s%d:%02d" % (signo, s // 60, s % 60)


def corto(v, n=90):
    s = v if isinstance(v, str) else json.dumps(v, ensure_ascii=False)
    s = " ".join(s.split())
    return s if len(s) <= n else s[:n - 1] + "…"


def contado(c, n=8):
    cosas = ["%s ×%d" % (k, v) if v > 1 else str(k) for k, v in c.most_common(n)]
    if len(c) > n:
        cosas.append("y %d más" % (len(c) - n))
    return ", ".join(cosas)


# ------------------------------------------------------------------ lista
def a_la_hora(f, texto):
    m = re.match(r"^(\d{1,2})[:.h](\d\d)$", texto)
    if not m:
        raise Error("--hora se escribe 09:30, no «%s»." % texto)
    t = f.inicio.replace(hour=int(m.group(1)) % 24, minute=int(m.group(2)) % 60, second=0, microsecond=0)
    return f.inicio - dt.timedelta(minutes=2) <= t + dt.timedelta(seconds=59) and t <= f.fin + dt.timedelta(minutes=2)


def orden_lista(a):
    runs = recientes(indice(), a.dias)
    ver = runs if a.todas else [r for r in runs if r.veredicto == "pablo"]
    if a.nivel:
        ver = [r for r in ver if any(a.nivel.lower() in n.lower() for n in r.niveles)]
    if a.hora:
        ver = [r for r in ver if a_la_hora(r, a.hora)]
    filtro = "".join([", nivel «%s»" % a.nivel if a.nivel else "", ", a las %s" % a.hora if a.hora else ""])
    print("%s de los últimos %d días%s (%d):" % ("Registros" if a.todas else "Partidas de Pablo", a.dias, filtro, len(ver)))
    for r in ver:
        linea = "%s  %6s  %4d hech. %2d muertes  %-24s  %s" % (
            r.inicio.strftime("%d/%m %H:%M"), mmss(r.dur), r.cast, r.muertes, r.id(), " > ".join(r.niveles[:5]) or "-")
        if len(r.niveles) > 5:
            linea += " (+%d)" % (len(r.niveles) - 5)
        if r.videos:
            linea += "\n%14svídeo: %s" % ("", "; ".join(v.etiqueta() for v in r.videos))
        if a.todas:
            linea += "\n%14s%s: %s" % ("", r.veredicto.upper(), r.motivo)
        print(linea)
    otros = collections.Counter(r.veredicto for r in runs)
    print("\n%d registros mirados: %d de Pablo, %d dudosos, %d de pruebas." % (
        len(runs), otros["pablo"], otros["dudosa"], otros["prueba"]))
    if not a.todas and not a.nivel and not a.hora:
        dud = [r for r in runs if r.veredicto == "dudosa" and r.dur >= 45]
        if dud:
            print("Dudosos de 45 s o más (puede que sean suyos): " + ", ".join(
                "%s (%s)" % (r.id(), mmss(r.dur)) for r in dud[-8:]))
    return 0


# ------------------------------------------------------------------ resumen
LOGRO = re.compile(r"^(puzle_logro|cofre_abierto|mision|tarea|runas|victoria|fin_demo|torre_planta|obra_resuelta|ii_solucion)$"
                   r"|_(vencido|derrotado|capturado|muere|rota|roto|cae)$")
NO_LOGRO = {"guardia_rota", "compana_rota", "rompible_roto", "barril_cae", "roca_cae", "piedra_tierra_cae",
            "maldicion_cae", "anima_maldicion_cae", "enemigo_cae", "piedra_tierra_rota"}
RUIDO = {"pos", "cast", "receta_v2", "conjuro", "castpoint", "modo_lanzar", "modo_lanzar_cancelado", "gesto",
         "gesto_3d", "consola", "medida", "sonda_c2", "sobrecarga", "sobrecarga_lista", "cast_clip", "trazo",
         "libro_rojo_trazo", "libro_rojo_muestra", "golpe_inicio", "voltereta", "recogible_perdido", "sin_vida"}
NO_HECHO = {"cast_sin_tinta": "sin tinta", "cast_bloqueado": "recargando", "cast_cancelado": "cancelados",
            "cast_anulado": "anulados", "cast_rechazado_altura": "rechazados por altura",
            "cast_rechazado_construccion": "rechazados al construir", "suelo_rechazado": "suelo rechazado",
            "estado_en_altura_rechazado": "rechazados en altura"}


def es_logro(e):
    n = e["evento"]
    if n == "combate_acaba":
        return e.get("limpia") is True
    if n == "puzle_logro":
        return not e.get("repetido")
    return bool(LOGRO.search(n)) and n not in NO_LOGRO and n != "goblin_muere"


# Como los nombra el libro (nucleo/nombre_hechizo.gd + playlog_3d.forma_jugada). El registro no trae los rasgos de
# tamaño («larga», «grande»), así que de ellos no se dice nada.
GLIFOS = {"linea_x": "Haz", "linea": "Haz", "haz": "Haz", "linea_z": "Muro", "muro": "Muro", "flecha": "Flecha",
          "suelo": "Suelo", "rebote": "Rebote", "buscar": "Buscar", "perforar": "Perforar", "retorno": "Retorno",
          "raido": "Pulso", "posicion": "Posición"}
ACCIONES = (("retorno", "que vuelve"), ("buscar", "que busca"), ("rebote", "que rebota"), ("raido", "que pulsa"))


def nombre_hechizo(e, propios=None):
    """«Toque de fuego», «Flecha de agua», «Chorro de fuego (Haz ×2)»…"""
    glifos = [str(x) for x in e.get("glifos") or []]
    elemento = e.get("elemento", "?")
    lista = collections.Counter(GLIFOS.get(g, g) for g in glifos)
    if not glifos:
        base = "Toque"
    elif lista["Muro"] and lista["Muro"] >= lista["Haz"] and not lista["Suelo"]:
        base = "Muro"
    elif lista["Haz"] and not lista["Flecha"]:
        base = "Chorro"
    elif lista["Suelo"]:
        base = "Plataforma" if elemento in ("tierra", "hielo") else "Trampa"
    else:
        base = "Flecha"
    nombre = "%s de %s" % (base, elemento)
    accion = next((t for g, t in ACCIONES if g in glifos), "")
    if accion:
        nombre += " " + accion
    if (propios or {}).get(e.get("pagina")):
        nombre = "%s («%s»)" % (propios[e["pagina"]], nombre)
    if lista and not (len(lista) == 1 and lista[base] == 1):
        nombre += " [%s]" % ", ".join("%s ×%d" % (g, n) if n > 1 else g for g, n in lista.items())
    return nombre


# Sucesos que dicen que el hechizo tocó algo.
IMPACTOS = {"golpe_objeto", "golpe_goblin", "escudo_bloquea", "coraza_recibe", "tinta_reaccion", "suelo_plantado", "hielo",
            "quimica", "rompible_roto", "elemental_agua", "limo_absorbe", "barrera_aplica_elemento", "sal",
            "golem_tumbado", "barril_explota", "puzle_logro"}


def es_impacto(f, elemento):
    n = f["evento"]
    if n == "sal":                                  # solo la que moja o seca el hechizo, no el estornudo del gato
        return f.get("diluida") is (elemento == "agua")
    if n.endswith("_impacto"):
        return bool(f.get("elemento"))
    return n in IMPACTOS


def reaccion_de(f):
    """Alguien se asusta, huye o despierta. Calmarse o volver a lo suyo no es reaccionar a un hechizo."""
    n = f["evento"]
    if n == "gatipedro_conducta":
        return f.get("a") in ("susto", "huye", "alerta")
    return n.endswith(("_huye", "_despierta", "_ve_al_jugador", "_se_cubre"))


def a_que(f):
    if f["evento"] == "sal":
        return "sal"
    o = str(f.get("objeto") or f.get("nombre") or "")
    if o.startswith("Combate") or o == "ChoqueEscudo":
        return "escudo" if o == "ChoqueEscudo" else str(f.get("pieza", "enemigo"))
    if o.startswith("@"):
        return "pieza sin nombre"
    return o.replace("3D", "").replace("Gatopedro", "gato") if o else ""


def lanzamientos(run):
    """[(cast, a qué dio (lista), quién reaccionó (bool))]. El juego apunta el impacto justo ANTES del `cast`, así que
    se mira desde 0,15 s antes; hasta el `modo_lanzar` o `cast` siguiente, con tope (un toque golpea en el acto)."""
    out = []
    ev = run.ev
    casts = [i for i, e in enumerate(ev) if e["evento"] == "cast"]
    for k, i in enumerate(casts):
        e = ev[i]
        t = e["T"]
        fin = t + (0.5 if not e.get("glifos") else 3.0)
        if k + 1 < len(casts):
            fin = min(fin, ev[casts[k + 1]]["T"] - 0.15)
        fin_quien = min(t + 1.5, ev[casts[k + 1]]["T"] - 0.15 if k + 1 < len(casts) else t + 1.5)
        for f in ev[i + 1:]:
            if f["evento"] == "modo_lanzar" and f["T"] > t + 0.1:
                fin, fin_quien = min(fin, f["T"] - 0.01), min(fin_quien, f["T"] - 0.01)
                break
            if f["T"] > t + 3.0:
                break
        dio, golpes, quien = [], False, False
        j = i
        while j > 0 and ev[j - 1]["T"] >= t - 0.15:
            j -= 1
        for f in ev[j:]:
            if f["T"] > max(fin, fin_quien):
                break
            if f["partida"] != e["partida"]:
                continue
            if f["T"] <= fin and es_impacto(f, e.get("elemento")):
                golpes = True
                x = a_que(f)
                if x and x not in dio:
                    dio.append(x)
            elif f["T"] <= fin_quien and f["T"] >= t - 0.1 and reaccion_de(f):
                quien = True
        out.append((e, dio if dio or not golpes else ["algo"], quien))
    return out


RUIDO_CAUSA = RUIDO | {"gatipedro_conducta", "flag"}


def no_salieron(run):
    """[(T, qué, causa)]: lo que Pablo intentó lanzar y no llegó a salir."""
    out, lanzado = [], -9.0
    for i, e in enumerate(run.ev):
        n, que = e["evento"], None
        if n == "cast":
            lanzado = e["T"]
        elif n == "conjuro" and e.get("cancelado"):
            que = "conjuro cancelado antes de salir"
        elif n == "cast_cancelado":
            if not (e.get("desde_disparo", 0) > 0 and e["T"] - lanzado < 1.5):
                que = "cancelado"
        elif n == "modo_lanzar_cancelado":
            que = "apuntado y soltado sin lanzar"
        elif n in NO_HECHO:
            que = NO_HECHO[n]
        if not que:
            continue
        causa = []
        if e.get("motivo"):
            causa.append(str(e["motivo"]))
        if "hay" in e:
            causa.append("tinta %g de %g" % (e["hay"], e.get("coste", 0)))
        if "queda" in e:
            causa.append("faltan %g s" % e["queda"])
        for f in [] if causa else run.ev[max(0, i - 6):i + 7]:      # solo si el propio suceso no dice por qué
            if f is not e and abs(f["T"] - e["T"]) <= 0.15 and f["evento"] not in RUIDO_CAUSA \
                    and f["evento"] not in NO_HECHO and f["evento"] not in causa:
                causa.append(f["evento"])
        out.append((e["T"], que, ", ".join(causa)))
    return out


def gestos_cortados(run):
    n, lanzado = 0, -9.0
    for e in run.ev:
        if e["evento"] == "cast":
            lanzado = e["T"]
        elif e["evento"] == "cast_cancelado" and e.get("desde_disparo", 0) > 0 and e["T"] - lanzado < 1.5:
            n += 1
    return n


def pausas(run):
    """[(T, T)] sin ningún `pos` donde tocaba: el juego en pausa o el libro abierto."""
    out, previo = [], None
    for e in run.ev:
        if e["evento"] in ("inicio_partida", "inicio_nivel", "transicion"):
            previo = None
        if e["evento"] != "pos":
            continue
        if previo and previo["partida"] == e["partida"] and e["T"] - previo["T"] > 4.0:
            out.append((previo["T"], e["T"]))
        previo = e
    return out


def parado(huecos, a, b):
    """Segundos de pausa dentro de [a, b] (de cada hueco se descuentan los 2 s que tocaban de `pos`)."""
    return sum(max(0.0, min(b, y) - max(a, x + 2.0)) for x, y in huecos)


def estancias(run):
    """Tramos seguidos en una zona: [zona, T entrada, T salida, [T de los logros]]."""
    out = []
    for e in run.ev:
        z = e["zona"]
        if z and (not out or out[-1][0] != z):
            if out:
                out[-1][2] = e["T"]
            out.append([z, e["T"], e["T"], []])
        if out:
            out[-1][2] = e["T"]
            if es_logro(e):
                out[-1][3].append(e["T"])
    return out


def atascos(run):
    out = []
    est = estancias(run)
    huecos = pausas(run)
    for z, a, b, logros in est:
        marcas = [a] + logros + [b]
        for i in range(len(marcas) - 1):
            x, y = marcas[i], marcas[i + 1]
            quieto = parado(huecos, x, y)
            if y - x - quieto > ATASCO_S:
                out.append((x, "%d s jugando en «%s» sin ningún logro (%s a %s%s)" % (
                    y - x - quieto, z, mmss(x), mmss(y),
                    ", sin contar %d s de pausa o libro" % quieto if quieto >= 1 else "")))
    racha = []

    def cerrar():
        if len(racha) >= 4:
            out.append((racha[0]["T"], "«%s» %d veces seguidas sin dar a nada, en «%s» (%s a %s)" % (
                nombre_hechizo(racha[0]), len(racha), racha[0]["zona"], mmss(racha[0]["T"]), mmss(racha[-1]["T"]))))
        del racha[:]

    for e, dio, _ in lanzamientos(run):
        if racha and (dio or nombre_hechizo(e) != nombre_hechizo(racha[0])):
            cerrar()
        if not dio:
            racha.append(e)
    cerrar()
    # ir y volver: A B A B A entre las mismas dos zonas (dos vueltas)
    i = 0
    while i + 3 < len(est):
        j = i + 2
        while j < len(est) and est[j][0] == est[j - 2][0]:
            j += 1
        if j - i >= 4 and len({est[k][0] for k in range(i, j)}) == 2:
            out.append((est[i][1], "va y viene entre «%s» y «%s», %d entradas (%s a %s)" % (
                est[i][0], est[i + 1][0], j - i, mmss(est[i][1]), mmss(est[j - 1][2]))))
            i = j - 1
        else:
            i += 1
    return [s for _, s in sorted(out)]


def linea_de_tiempo(run):
    """[(T, partida, texto)] con lo importante; las repeticiones seguidas se juntan."""
    out, visto_error, zona, nivel = [], set(), "", ""
    partida, ultimo = None, 0.0
    for e in run.ev:
        n, txt = e["evento"], None
        if e["partida"] != partida:
            if partida is not None:
                out.append([e["T"], e["partida"], "--- partida %d (reinicio) ---" % e["partida"], 1])
                zona = ""
            partida = e["partida"]
        if n == "nivel_info":
            if e.get("nivel") != nivel:
                nivel = e.get("nivel")
                txt = "NIVEL %s" % nivel
        elif e["zona"] and e["zona"] != zona:
            zona = e["zona"]
            out.append([e["T"], partida, "entra en «%s»" % zona, 1])
        if n == "rotulo_zona" and e.get("texto"):
            txt = "rótulo: %s" % corto(e["texto"], 70)
        elif n == "puzle_logro" and not e.get("repetido"):
            txt = "puzle: %s %s" % (e.get("senal", "logrado"), e.get("pieza", ""))
        elif n == "cofre_abierto":
            txt = "cofre: %s" % e.get("objeto", "")
        elif n == "combate_empieza":
            txt = "combate empieza (%s enemigos)" % e.get("enemigos", "?")
        elif n == "combate_acaba":
            txt = "combate acaba (%s)" % ("limpio" if e.get("limpia") else "quedan enemigos")
        elif n == "muerte":
            txt = "MUERTE"
        elif n == "reintentar":
            txt = "reintenta"
        elif n == "cae_sima":
            txt = "cae a una sima"
        elif n == "dano_jugador":
            vida = e.get("vida", 100)
            fuerte = e.get("cantidad", 0) >= 20 or vida <= 30
            if fuerte:
                txt = "daño fuerte de %s" % e.get("de", "?")
        elif n == "consola" and e.get("tipo") == "error":
            k = e.get("texto", "")
            if k not in visto_error:
                visto_error.add(k)
                txt = "error de consola: %s" % corto(k, 70)
        elif n == "revision_puzle":
            txt = "veredicto %s: %s %s" % (e.get("puzle", ""), e.get("decision", ""), corto(e.get("comentario", ""), 60))
        elif n == "habla":
            txt = "lee/habla: %s" % e.get("nombre", "")
        elif es_logro(e) and n not in ("puzle_logro", "cofre_abierto", "combate_acaba"):
            txt = n.replace("_", " ") + (" %s" % e["nombre"] if e.get("nombre") else "")
        if txt:
            if out and out[-1][2] == txt and e["T"] - ultimo < 3.0:
                out[-1][3] += 1
            else:
                out.append([e["T"], partida, txt, 1])
            ultimo = e["T"]
    return [(T, p, t + (" ×%d" % c if c > 1 else "")) for T, p, t, c in out]


def trazos_fallidos(run):
    c = collections.Counter()
    for e in run.ev:
        if e["evento"] == "libro_rojo_trazo" and not e.get("aceptado"):
            c["libro: quería %s, leyó %s%s%s" % (
                e.get("escrito") or e.get("espera", "?"), e.get("leido") or "nada",
                " (rival %s)" % e["rival"] if e.get("rival") else "",
                " «%s»" % corto(e["aviso"], 50) if e.get("aviso") else "")] += 1
        elif e["evento"] == "fallo":
            tipo = e.get("tipo", "?")
            if tipo in ("elemento", "glifo"):
                c["no entra %s: se parecía a %s%s" % (
                    tipo, e.get("parece", "?"), " / %s" % e["rival"] if e.get("rival") else "")] += 1
            elif tipo == "bloqueado":
                c["bloqueado (aún no lo tiene): %s" % e.get("parece", "?")] += 1
            else:
                c["%s: %s" % (tipo, e.get("nuevo", ""))] += 1
    return c


def orden_resumen(a):
    r = buscar_run(a.run)
    print("%s  ·  %s  ·  %s  ·  %s (%s)" % (r.id(), r.inicio.strftime("%d/%m/%Y %H:%M:%S"), mmss(r.dur),
                                            r.veredicto, r.motivo))
    if r.rotas:
        print("Aviso: %d líneas rotas o a medias, saltadas (¿juego abierto?)." % r.rotas)
    for v in r.videos:
        d, origen = desfase_de(r, v)
        print("Vídeo %s: su segundo 0 es T=%s (%.1f s; %s)\n  %s" % (v.etiqueta(), mmss(d), d, origen, v.ruta))
    if len(r.desfases) > 1:
        print("Hay %d partidas; los tiempos son de la sesión entera (T)." % len(r.desfases))

    cubierto = []
    for v in r.videos:
        d = desfase_de(r, v)[0]
        x, y = max(0.0, d), min(r.dur, d + v.dur)
        if y > x:
            print("  cubre T %s a %s" % (mmss(x), mmss(y)) + "  (%s)" % v.carpeta())
            cubierto.append((x, y))
    if cubierto:
        sin, desde = [], 0.0
        for x, y in sorted(cubierto) + [(r.dur, r.dur)]:
            if x - desde >= 1:
                sin.append((desde, x))
            desde = max(desde, y)
        falta = sum(y - x for x, y in sin)
        print("SIN VÍDEO: %s (%s de %s, %d %%)" % (
            ", ".join("%s a %s" % (mmss(x), mmss(y)) for x, y in sin) or "nada",
            mmss(falta), mmss(r.dur), round(falta * 100 / max(r.dur, 1))))
    else:
        print("Sin vídeo.")
    imprimir_fps(r)

    print("\nNIVELES Y ZONAS (tiempo jugando)")
    total, veces, orden = collections.Counter(), collections.Counter(), []
    huecos = pausas(r)
    for z, ini, fin, _ in estancias(r):
        if z not in total:
            orden.append(z)
        total[z] += fin - ini - parado(huecos, ini, fin)
        veces[z] += 1
    print("  niveles: %s" % (" > ".join(r.niveles()) or "-"))
    for z in orden:
        print("  %-30s %6s%s" % (z, mmss(total[z]), "  (%d visitas)" % veces[z] if veces[z] > 1 else ""))
    if huecos:
        print("  %-30s %6s  (%s)" % ("pausa o libro (sin `pos`)", mmss(parado(huecos, 0, r.dur)),
                                     ", ".join("%s a %s" % (mmss(x), mmss(y)) for x, y in huecos[:10])))

    print("\nLÍNEA DE TIEMPO")
    lt = linea_de_tiempo(r)
    if len(lt) > 80:
        print("  (%d sucesos; salen los primeros 40 y los últimos 40: usa `momento`)" % len(lt))
        lt = lt[:40] + lt[-40:]
    for T, _, txt in lt:
        print("  %6s  %s" % (mmss(T), txt))

    nos = no_salieron(r)
    print("\nNO SALIERON (%d)" % len(nos))
    grupos = collections.OrderedDict()
    for T, que, causa in nos:
        grupos.setdefault(que, []).append((T, causa))
    for que, lista in grupos.items():
        causas = {c for _, c in lista}
        if len(causas) == 1:
            detalle = ", ".join(mmss(T) for T, _ in lista) + ("  · causa: %s" % lista[0][1] if lista[0][1] else "")
        else:
            detalle = ", ".join("%s%s" % (mmss(T), " (%s)" % c if c else "") for T, c in lista)
        print("  %s ×%d: %s" % (que, len(lista), detalle))

    ls = lanzamientos(r)
    propios = {}
    for e in r.ev:
        if e["evento"] == "hechizo_renombrado":
            propios[e.get("pagina")] = e.get("nombre") if e.get("propio") else None
    print("\nHECHIZOS (%d lanzados)" % len(ls))
    por = collections.OrderedDict()
    for e, dio, quien in ls:
        por.setdefault(nombre_hechizo(e, propios), []).append((e, dio, quien))
    for k, lista in sorted(por.items(), key=lambda kv: -len(kv[1])):
        dieron = [d for _, d, _ in lista if d]
        nada = [(e, q) for e, d, q in lista if not d]
        print("  %s ×%d: %d dieron a algo, %d a nada" % (k, len(lista), len(dieron), len(nada)))
        if dieron:
            print("      dio a: " + contado(collections.Counter(x for d in dieron for x in d)))
        if nada:
            sustos = sum(1 for _, q in nada if q)
            print("      a nada en: %s%s" % (", ".join(mmss(e["T"]) for e, _ in nada),
                  "  (en %d de ellos alguien reaccionó sin recibirlo)" % sustos if sustos else ""))
    cortes = gestos_cortados(r)
    if cortes:
        print("  gesto cortado después de salir (no es un fallo): %d" % cortes)
    if r.cuenta["nada"]:
        print("  nadando (evento `nada`): %d veces" % r.cuenta["nada"])

    tf = trazos_fallidos(r)
    print("\nTRAZOS en el libro: %d aceptados, %d fallos" % (
        sum(1 for e in r.ev if e["evento"] == "libro_rojo_trazo" and e.get("aceptado")), sum(tf.values())))
    for k, n in tf.most_common(8):
        print("  %s%s" % (k, " ×%d" % n if n > 1 else ""))

    dano, veces = collections.Counter(), collections.Counter()
    for e in r.ev:
        if e["evento"] == "dano_jugador":
            dano[e.get("de", "?")] += e.get("cantidad", 0)
            veces[e.get("de", "?")] += 1
    print("\nDAÑO RECIBIDO: %s · muertes: %d" % (
        ", ".join("%s %d (%d golpes)" % (k, v, veces[k]) for k, v in dano.most_common()) or "ninguno",
        r.cuenta["muerte"]))

    print("\nDONDE SE ATASCA")
    for s in atascos(r) or ["nada que cumpla los criterios (>45 s sin logro, 4+ lanzamientos sin reacción, ir y volver)"]:
        print("  " + s)

    err, tipos = collections.Counter(), {}
    for e in r.ev:
        if e["evento"] == "consola":
            k = corto(e.get("texto", ""), 110)
            err[k] += 1
            tipos[k] = e.get("tipo", "?")
    print("\nCONSOLA: %d mensajes, %d distintos" % (sum(err.values()), len(err)))
    for k, n in sorted(err.items(), key=lambda kv: (tipos[kv[0]] != "error", -kv[1]))[:8]:
        print("  %s ×%d  %s" % (tipos[k], n, k))

    print("\nTODOS LOS SUCESOS DEL REGISTRO (%d nombres; para verlos: `eventos %s --de nombre`)" % (len(r.cuenta), r.id()))
    linea = " "
    for k, n in r.cuenta.most_common():
        trozo = " %s ×%d," % (k, n)
        if len(linea) + len(trozo) > 115:
            print(linea)
            linea = " "
        linea += trozo
    print(linea.rstrip(","))
    return 0


def imprimir_fps(r):
    hay = [e for e in r.ev if e["evento"] == "resumen_3d" and "fps_medio" in e]
    if not hay:
        print("FPS: sin `resumen_3d` (el juego sigue abierto o se cerró a la fuerza).")
    for e in hay:
        media, p95, peor = e.get("ms_media", 0), e.get("ms_p95", 0), e.get("ms_peor", 0)
        print("FPS (solo los últimos 300 fotogramas antes de salir, unos 5 s, en T %s): media %s · p95 %s ms · peor %s ms"
              % (mmss(e["T"]), e["fps_medio"], p95, peor))
        if peor - media < 0.5:
            print("  OJO: el peor es igual que la media: el motor entrega el paso alisado y los tirones no quedan "
                  "apuntados. No sirve para decir que no los hubo.")


# ------------------------------------------------------------------ momento
def imprimir_sucesos(r, hay, reloj):
    partida = None
    for e in hay:
        if e["partida"] != partida and len(r.desfases) > 1:
            print("--- partida %d (su t = T − %.1f)" % (e["partida"], r.desfases[e["partida"]]))
        partida = e["partida"]
        datos = " ".join("%s=%s" % (k, corto(v, 110)) for k, v in e.items()
                         if k not in ("t", "T", "evento", "zona", "partida"))
        print("%8.2f  %-22s %-24s %s" % (e[reloj], e["zona"], e["evento"], datos))


def orden_momento(a):
    r = buscar_run(a.run)
    t, antes, despues = segundos(a.t), segundos(a.antes), segundos(a.despues)
    reloj = "T" if a.partida is None else "t"        # T: sesión entera (el de `resumen`); t: dentro de una partida
    hay = [e for e in r.ev if t - antes <= e[reloj] <= t + despues
           and (a.partida is None or e["partida"] == a.partida)]
    print("%s · %s %.1f s (−%g/+%g) · %d sucesos" % (r.id(), reloj, t, antes, despues, len(hay)))
    imprimir_sucesos(r, hay, reloj)
    return 0


def orden_eventos(a):
    r = buscar_run(a.run)
    nombres = [x.strip() for x in ",".join(a.de or []).split(",") if x.strip()]
    desde = segundos(a.desde) if a.desde is not None else -1e9
    hasta = segundos(a.hasta) if a.hasta is not None else 1e9
    reloj = "T" if a.partida is None else "t"
    hay = [e for e in r.ev if desde <= e[reloj] <= hasta and (a.partida is None or e["partida"] == a.partida)
           and (not nombres or any(n in e["evento"] for n in nombres))]
    print("%s · %s%d sucesos" % (r.id(), "de «%s» · " % ", ".join(nombres) if nombres else "", len(hay)))
    imprimir_sucesos(r, hay, reloj)
    if nombres and not hay:
        print("Nombres que hay en este registro: " + ", ".join(sorted(r.cuenta)))
    return 0


def segundos(s):
    """«95», «95.5», «95,5» o «1:35»."""
    texto = str(s).strip()
    signo = -1.0 if texto.startswith("-") else 1.0
    try:
        total = 0.0
        for parte in texto.lstrip("+-").split(":"):
            total = total * 60 + float(parte.replace(",", "."))
        return signo * total
    except ValueError:
        raise Error("Tiempo no entendido: %s" % s)


# ------------------------------------------------------------------ hojas
def buscar_blender():
    exe = os.environ.get("BLENDER_EXE")
    if exe:
        return exe
    hay = []
    for raiz in (r"C:\Program Files\Blender Foundation", r"E:\Program Files\Blender Foundation", r"E:\Blender Foundation"):
        if os.path.isdir(raiz):
            for n in os.listdir(raiz):
                m = re.match(r"Blender (\d+)\.(\d+)", n)
                p = os.path.join(raiz, n, "blender.exe")
                if m and os.path.isfile(p):
                    hay.append(((int(m.group(1)), int(m.group(2))), p))
    if not hay:
        raise Error("No encuentro Blender: pon la ruta de blender.exe en la variable BLENDER_EXE.")
    return max(hay)[1]


def lanzar_blender(trabajo):
    guion = os.path.join(AQUI, "playtest_video.py")
    lanzar = os.path.join(RAIZ, "herramientas", "blender", "comun", "lanzar.ps1")
    p = subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", lanzar, guion, "-Argumentos", trabajo, "-Ultimas", "30"],
                       capture_output=True)
    salida = (p.stdout + p.stderr).decode("utf-8", "replace")
    if p.returncode and "SALIDA" not in salida:
        # este equipo no deja ejecutar .ps1 desde aquí: Blender directo, sin tocar la política
        p = subprocess.run([buscar_blender(), "-b", "--factory-startup", "--python-exit-code", "7",
                            "--python", guion, "--", trabajo], capture_output=True)
        salida = (p.stdout + p.stderr).decode("utf-8", "replace")
    if p.returncode or "HOJAS_HECHAS" not in salida:
        raise Error("Blender falló:\n" + "\n".join(salida.splitlines()[-20:]))


def rotulo(run, desfase, s, decimas=False):
    txt = "V %d:%04.1f" % (int(s + 0.05) // 60, max(0.0, s - 60 * (int(s + 0.05) // 60))) if decimas else "V %s" % mmss(s)
    if run is None:
        return txt
    T = s + desfase
    if T < 0 or T > run.dur + 2:
        return txt + " (FUERA DEL REGISTRO)"
    p, off = 1, 0.0
    for partida, o in run.desfases.items():
        if T >= o:
            p, off = partida, o
    zona = ""
    for e in run.ev:
        if e["T"] > T:
            break
        zona = e["zona"] or zona
    parte = " P%d t %.1f" % (p, T - off) if len(run.desfases) > 1 else ""
    return "%s | T %.1f%s %s" % (txt, T, parte, zona[:18])


def cargar_run_de(v):
    for f in indice():
        if any(x.clave == v.clave for x in f.videos):
            r = Run(f.ruta)
            r.veredicto, r.motivo, r.videos = f.veredicto, f.motivo, f.videos
            return r
    return None


def orden_hojas(a):
    en_t = a.reloj == "registro"
    cada = segundos(a.cada)
    d_pedido = segundos(a.desde) if a.desde is not None else None
    h_pedido = segundos(a.hasta) if a.hasta is not None else None
    if cada <= 0:
        raise Error("--cada tiene que ser mayor que 0.")
    run = None
    if not a.que.lower().endswith(".mp4") and not a.que.startswith("video_"):
        try:
            run = buscar_run(a.que)
        except Error:
            if a.que == "ultima" or not any(v.se_llama(a.que) for v in listar_videos()):
                raise
    if run and not run.videos and a.que == "ultima" and not en_t and listar_videos():
        v = listar_videos()[-1]
        print("La última partida (%s) no tiene vídeo: saco el último grabado." % run.id())
        parejas = [(cargar_run_de(v), v)]
    elif run:
        if not run.videos:
            raise Error("La partida %s no tiene ningún vídeo que coincida en hora." % run.id())
        parejas = [(run, v) for v in run.videos]
    else:
        v = buscar_video(a.que)
        parejas = [(cargar_run_de(v), v)]
    if en_t:
        if not all(r for r, _ in parejas):
            raise Error("Ese vídeo no tiene registro emparejado: pide los tiempos en segundos del vídeo.")
        x, y = d_pedido or 0.0, h_pedido if h_pedido is not None else 1e9
        cubren = [(r, v) for r, v in parejas if desfase_de(r, v)[0] < y and desfase_de(r, v)[0] + v.dur > x]
        if not cubren:
            raise Error("Ningún vídeo cubre T %s a %s. Los que hay cubren: %s." % (
                mmss(x), mmss(y) if y < 1e9 else "el final", "; ".join("T %s a %s" % (
                    mmss(desfase_de(r, v)[0]), mmss(desfase_de(r, v)[0] + v.dur)) for r, v in parejas)))
        parejas = cubren
    for run, v in parejas:
        desfase, origen = desfase_de(run, v) if run else (0.0, "")
        resta = desfase if en_t else 0.0
        desde = max(0.0, d_pedido - resta) if d_pedido is not None else 0.0
        hasta = min(v.dur - 0.05, h_pedido - resta if h_pedido is not None else v.dur)
        if desde > hasta:
            print("Vídeo %s: no llega al segundo %g." % (v.etiqueta(), desde))
            continue
        n = int((hasta - desde) / cada + 1e-6) + 1
        columnas = min(4, max(1, a.columnas))
        por_hoja = columnas * 4
        if n > 160:
            print("Vídeo largo: %d fotogramas en %d hojas (unos %d s). Para gastar menos, --desde/--hasta o --cada %g." % (
                n, -(-n // por_hoja), n // 8, cada * 3))
        carpeta = os.path.join(dir_salida(), v.carpeta())
        os.makedirs(carpeta, exist_ok=True)
        ss = [desde + i * cada for i in range(n)]
        nombre = "hoja_%04d-%04d_%gs" % (int(desde), int(hasta), cada)
        trabajo = os.path.join(carpeta, "trabajo.json")
        with open(trabajo, "w", encoding="utf-8") as f:
            json.dump({"video": v.ruta, "carpeta": carpeta, "nombre": nombre, "segundos": ss, "columnas": columnas,
                       "rotulos": [rotulo(run, desfase, s, cada < 1) for s in ss]}, f, ensure_ascii=False)
        try:
            lanzar_blender(trabajo)
        finally:
            os.remove(trabajo)
        print("Vídeo %s · %s" % (v.etiqueta(), "registro %s, desfase %.1f s (%s)" % (run.id(), desfase, origen)
                                 if run else "sin partida emparejada"))
        for i in range(-(-n // por_hoja)):
            print("  " + os.path.join(carpeta, "%s_%02d.png" % (nombre, i + 1)))
    return 0


# ------------------------------------------------------------------ alinear
def orden_alinear(a):
    r, v = buscar_run(a.run), buscar_video(a.video)
    horas = (v.inicio - r.inicio).total_seconds()
    if a.desfase is None:
        d, origen, error = horas, "horas de los archivos, ±1,5 s", "±1,5 s"
    else:
        d, origen, error = segundos(a.desfase), "puesto a mano", "el que tenga tu medida"
    if solape(r, v) <= 0 and a.desfase is None:
        print("Aviso: por las horas, este vídeo y este registro no coinciden en el tiempo.")
    datos = alineaciones()
    datos["%s|%s" % (r.nombre, v.clave)] = {"desfase": round(d, 2), "origen": origen}
    os.makedirs(dir_salida(), exist_ok=True)
    with open(ruta_alineacion(), "w", encoding="utf-8") as f:
        json.dump(datos, f, ensure_ascii=False, indent=1)
    print("Desfase guardado: T_registro = segundo_del_vídeo + %.1f   (%s; error esperado %s)" % (d, origen, error))
    if a.desfase is not None:
        print("Por las horas de los archivos saldría %.1f (diferencia %.1f s)." % (horas, d - horas))
    casts = [e["T"] - d for e in r.ev if e["evento"] == "cast" and 0 <= e["T"] - d <= v.dur]
    if casts:
        print("Para comprobarlo, hay lanzamientos en los segundos %s del vídeo: saca `hojas` con --cada 0.5 ahí." %
              ", ".join("%.1f" % s for s in casts[:6]))
    return 0


# ------------------------------------------------------------------ órdenes
def main(argv=None):
    for f in (sys.stdout, sys.stderr):
        try:
            f.reconfigure(errors="replace")      # una consola cp1252 no sabe pintar runas
        except (AttributeError, ValueError):
            pass
    ap = argparse.ArgumentParser(prog="playtest.py", description="Mirar un playtest: registro y vídeo.")
    s = ap.add_subparsers(dest="orden", required=True)
    p = s.add_parser("lista")
    p.add_argument("--dias", type=int, default=7)
    p.add_argument("--todas", action="store_true")
    p.add_argument("--nivel")
    p.add_argument("--hora")
    p = s.add_parser("resumen")
    p.add_argument("run")
    p = s.add_parser("momento")
    p.add_argument("run")
    p.add_argument("t")
    p.add_argument("--antes", default="10")
    p.add_argument("--despues", default="10")
    p.add_argument("--partida", type=int, help="t es el de esa partida, no el de la sesión")
    p = s.add_parser("hojas")
    p.add_argument("que")
    p.add_argument("--desde")
    p.add_argument("--hasta")
    p.add_argument("--cada", default="2")
    p.add_argument("--reloj", choices=("video", "registro"), default="video", help="en qué reloj van --desde y --hasta")
    p.add_argument("--columnas", type=int, default=4)
    p = s.add_parser("alinear")
    p.add_argument("run")
    p.add_argument("video")
    p.add_argument("--desfase")
    p = s.add_parser("eventos")
    p.add_argument("run")
    p.add_argument("--de", action="append", help="nombres de suceso (o trozos), separados por comas")
    p.add_argument("--desde")
    p.add_argument("--hasta")
    p.add_argument("--partida", type=int)
    a = ap.parse_args(argv)
    try:
        return globals()["orden_" + a.orden](a)
    except Error as x:
        print("ERROR: %s" % x)
        return 1


if __name__ == "__main__":
    sys.exit(main())
