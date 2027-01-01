# -*- coding: utf-8 -*-
"""Leer y cambiar el tablero local (tablero\\tablero.json) desde la línea de órdenes. Lo usan las sesiones de Claude.

  python tools\\tablero.py listas
  python tools\\tablero.py ver 12
  python tools\\tablero.py buscar "texto" [--lista revisar]
  python tools\\tablero.py novedades [--dias 7]
  python tools\\tablero.py nueva --lista L --titulo T [--nota N | --nota-archivo F] [--etiquetas a,b] [--quien Claude] [--origen O]
                                [--mirar T]... [--ver V] [--decide D] [--pablo-lo-ha-visto]
  python tools\\tablero.py mover 12 --lista L [--mirar T]... [--ver V] [--decide D] [--pablo-lo-ha-visto]
  python tools\\tablero.py mover 12 --superada-por 40
  python tools\\tablero.py comentar 12 (--texto T | --texto-archivo F)
  python tools\\tablero.py borrar 12 --decidida "texto que ya está en docs/DIARIO.md"
  python tools\\tablero.py numerar     (da número a las tarjetas que no lo tienen; toda escritura lo hace también)

--archivo RUTA (antes o después de la orden) trabaja sobre otra copia del json.

Por qué existe: el json pasa de 1,5 MB; leerlo entero para mirar una tarjeta gasta el contexto de la sesión, y editarlo a mano puede romperlo o
pisar lo que Pablo está haciendo en la página. Aquí además van las reglas de Pablo sobre qué puede hacer Claude con el tablero.
Desde PowerShell 5.1, un texto con comillas dobles llega roto a python: para eso están --nota-archivo y --texto-archivo.
Solo biblioteca estándar.
"""
import argparse
import datetime
import json
import os
import random
import re
import shutil
import sys
import time
import unicodedata

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATOS = os.path.join(RAIZ, "tablero", "tablero.json")
DIARIO = os.path.join(RAIZ, "docs", "DIARIO.md")
PREFIJO = "MS-"
# Entregar en estas listas es pedirle algo a Pablo: tiene que ir en formato corto (campo «revisar») y con su etiqueta.
ENTREGAS = {"para probar (playtest)": "Playtest", "para revisar": "Revisión"}


class Rechazo(Exception):
    """Algo que no se puede hacer: se dice por qué y no se escribe nada."""


def llano(texto):
    """Sin mayúsculas ni acentos, para comparar y buscar."""
    d = unicodedata.normalize("NFD", texto or "")
    return "".join(c for c in d if not unicodedata.combining(c)).casefold()


# ---------------------------------------------------------------- lectura y escritura

def leer(ruta):
    """Devuelve (datos, marca de modificación, fin de línea que usa el archivo)."""
    for intento in range(5):
        try:
            marca = os.stat(ruta).st_mtime_ns
            with open(ruta, "rb") as f:
                crudo = f.read()
            datos = json.loads(crudo.decode("utf-8-sig"))
            # El servidor escribe con \n, pero el archivo puede venir con \r\n: se respeta lo que haya para que el diff sea solo el cambio.
            return datos, marca, "\r\n" if b"\r\n" in crudo else "\n"
        except FileNotFoundError:
            raise Rechazo("No existe %s" % ruta)
        except (ValueError, PermissionError) as e:
            if intento == 4:
                raise Rechazo("No se pudo leer %s: %s" % (ruta, e))
            time.sleep(0.2)


def copia_del_dia(ruta):
    """La misma que hace servidor.py: una por día, antes del primer guardado, en «copias» junto al json."""
    copias = os.path.join(os.path.dirname(os.path.abspath(ruta)), "copias")
    os.makedirs(copias, exist_ok=True)
    destino = os.path.join(copias, "tablero_%s.json" % time.strftime("%Y-%m-%d"))
    if not os.path.exists(destino):
        shutil.copy2(ruta, destino)


class Cerrojo:
    """Para que dos sesiones que usan esta herramienta no escriban a la vez (la marca de modificación sola deja un hueco)."""

    def __init__(self, ruta):
        self.ruta = ruta + ".cerrojo"

    def __enter__(self):
        limite = time.time() + 15
        while True:
            try:
                os.close(os.open(self.ruta, os.O_CREAT | os.O_EXCL | os.O_WRONLY))
                return self
            except (FileExistsError, PermissionError):
                try:
                    if time.time() - os.stat(self.ruta).st_mtime > 30:  # quedó de un proceso muerto
                        os.remove(self.ruta)
                        continue
                except OSError:
                    pass
                if time.time() > limite:
                    raise Rechazo("Otro proceso tiene el tablero cogido (%s)" % self.ruta)
                time.sleep(0.1)

    def __exit__(self, *_):
        try:
            os.remove(self.ruta)
        except OSError:
            pass


def normalizar(datos):
    """Lo mismo que normalizar() de tablero.html al cargar: completa lo que falte y numera las tarjetas sin MS-n. Devuelve cuántas ha numerado.

    Se hace en cada escritura porque una tarjeta sin número no se puede mover ni comentar desde aquí.
    """
    datos["titulo"] = datos.get("titulo") or "Tablero"
    datos["etiquetas"] = datos.get("etiquetas") or []
    datos["listas"] = datos.get("listas") or []
    mayor = max([t.get("n") or 0 for _, t in todas(datos)] + [0])
    datos["siguiente"] = max(datos.get("siguiente") or 1, mayor + 1)  # el número no se reutiliza nunca
    numeradas = 0
    for lista in datos["listas"]:
        lista["id"] = lista.get("id") or nuevo_id()
        lista["tarjetas"] = lista.get("tarjetas") or []
        for t in lista["tarjetas"]:
            t["id"] = t.get("id") or nuevo_id()
            for clave in ("titulo", "nota", "quien", "origen"):
                t[clave] = t.get(clave) or ""
            for clave in ("etiquetas", "imagenes", "comentarios"):
                t[clave] = t.get(clave) or []
            if not t.get("n"):
                t["n"] = datos["siguiente"]
                datos["siguiente"] += 1
                numeradas += 1
            # La página añadiría «arte» junto a «Arte»: aquí se usa la que ya existe, si solo cambian mayúsculas o acentos.
            t["etiquetas"] = list(dict.fromkeys(next((v for v in datos["etiquetas"] if llano(v) == llano(e)), e) for e in t["etiquetas"]))
            for e in t["etiquetas"]:
                if e not in datos["etiquetas"]:
                    datos["etiquetas"].append(e)
    return numeradas


def cambiar(ruta, operacion):
    """operacion(datos) modifica los datos y devuelve (mensaje, comprobacion(datos) -> bool). Sin operación, solo se numera.

    Se repite entera si el archivo cambió entre leerlo y escribirlo, para que las reglas se miren sobre lo que hay de verdad.
    """
    temporal = "%s.%d.tmp" % (ruta, os.getpid())
    with Cerrojo(ruta):
        for _ in range(5):
            datos, marca, fin = leer(ruta)
            numeradas = normalizar(datos)
            if operacion is not None:
                mensaje, comprobar = operacion(datos)
            elif numeradas:
                mensaje, comprobar = "Tablero numerado.", lambda d: all(t.get("n") for _, t in todas(d))
            else:
                print("Todas las tarjetas tienen número: no se escribe nada.")
                return
            copia_del_dia(ruta)
            with open(temporal, "w", encoding="utf-8", newline=fin) as f:
                json.dump(datos, f, ensure_ascii=False, indent=1)
                f.write("\n")
            try:
                if os.stat(ruta).st_mtime_ns != marca:
                    time.sleep(0.3)
                    continue
                os.replace(temporal, ruta)
            except PermissionError:  # la página o el servidor lo tienen abierto justo ahora
                time.sleep(0.3)
                continue
            finally:
                if os.path.exists(temporal):
                    os.remove(temporal)
            if not comprobar(leer(ruta)[0]):
                raise Rechazo("Se escribió, pero al releer el cambio no está (¿alguien guardó encima?). Mirar el tablero antes de repetir.")
            print(mensaje)
            if numeradas:
                print("Numeradas %d tarjetas que no tenían MS-n." % numeradas)
            return
    raise Rechazo("El tablero no paraba de cambiar mientras se escribía: no se ha guardado nada.")


# ---------------------------------------------------------------- búsquedas dentro de los datos

def todas(datos):
    for lista in datos.get("listas", []):
        for t in lista.get("tarjetas", []):
            yield lista, t


def tarjeta(datos, n):
    halladas = [(l, t) for l, t in todas(datos) if t.get("n") == n]
    if not halladas:
        raise Rechazo("No hay ninguna tarjeta %s%d" % (PREFIJO, n))
    if len(halladas) > 1:
        raise Rechazo("Hay %d tarjetas con el número %s%d: arreglarlo en la página antes de tocarlas" % (len(halladas), PREFIJO, n))
    return halladas[0]


def lista_de(datos, nombre):
    """Admite un trozo del nombre si solo casa con una."""
    listas = datos.get("listas", [])
    q = llano(nombre).strip()
    if not q:
        raise Rechazo("Falta el nombre de la lista")
    halladas = [l for l in listas if llano(l["nombre"]) == q] or [l for l in listas if q in llano(l["nombre"])]
    if len(halladas) == 1:
        return halladas[0]
    opciones = halladas or listas
    motivo = "casa con varias" if halladas else "no casa con ninguna"
    raise Rechazo("La lista «%s» %s. Opciones: %s" % (nombre, motivo, " | ".join(l["nombre"] for l in opciones)))


def sugerir_numerar(datos):
    sin = sum(1 for _, t in todas(datos) if not t.get("n"))
    if sin:
        print("Hay %d tarjetas sin número (MS-?): «python tools\\tablero.py numerar» se lo pone." % sin)


def numero(t):
    return "%s%s" % (PREFIJO, t.get("n") or "?")


def ahora():
    return datetime.datetime.now().strftime("%Y-%m-%d %H:%M")


def nuevo_id():
    """Como nuevoId() de tablero.html: la hora en milisegundos en base 36 y cinco caracteres al azar."""
    cifras = "0123456789abcdefghijklmnopqrstuvwxyz"
    n, base = int(time.time() * 1000), ""
    while n:
        n, resto = divmod(n, 36)
        base = cifras[resto] + base
    return base + "".join(random.choice(cifras) for _ in range(5))


def texto_de(directo, archivo):
    if archivo is None:
        return (directo or "").strip()
    try:
        with open(archivo, "rb") as f:
            crudo = f.read()
        # PowerShell 5.1 guarda en UTF-16 con «>» y Out-File: se reconoce por la marca del principio.
        codigo = "utf-16" if crudo[:2] in (b"\xff\xfe", b"\xfe\xff") else "utf-8-sig"
        return crudo.decode(codigo).replace("\r\n", "\n").strip()
    except FileNotFoundError:
        raise Rechazo("No existe el archivo %s" % archivo)
    except UnicodeDecodeError:
        raise Rechazo("%s no está en UTF-8: guardarlo con -Encoding utf8" % archivo)


# ---------------------------------------------------------------- reglas de entrega

def aplicar_revisar(t, a):
    """Lo que se dé por la línea de órdenes sustituye a lo que hubiera en el campo «revisar»."""
    if a.mirar is None and a.ver is None and a.decide is None:
        return
    r = dict(t.get("revisar") or {})
    nuevos = [("mirar", None if a.mirar is None else [m.strip() for m in a.mirar if m.strip()]),
              ("ver", None if a.ver is None else a.ver.strip()),
              ("decide", None if a.decide is None else a.decide.strip())]
    for clave, valor in nuevos:
        if valor is None:
            continue
        if any("\n" in x for x in (valor if isinstance(valor, list) else [valor])):
            raise Rechazo("--%s va en una sola línea" % clave)
        if clave == "mirar" and len(valor) > 3:
            raise Rechazo("Como mucho 3 --mirar (van %d)" % len(valor))
        r[clave] = valor
    t["revisar"] = {"mirar": r.get("mirar", []), "ver": r.get("ver", ""), "decide": r.get("decide", "")}


def entregar(datos, destino, t):
    etiqueta = ENTREGAS.get(llano(destino["nombre"]))
    if not etiqueta:
        return
    r = t.get("revisar") or {}
    faltan = []
    if not r.get("mirar"):
        faltan.append("--mirar (de 1 a 3 puntos de una línea)")
    elif len(r["mirar"]) > 3:
        faltan.append("--mirar (la tarjeta trae %d y el máximo son 3)" % len(r["mirar"]))
    if not r.get("ver"):
        faltan.append("--ver (un solo comando o ruta)")
    if not r.get("decide"):
        faltan.append("--decide (una pregunta de sí o no)")
    if faltan:
        raise Rechazo("Para entregar en «%s» falta: %s" % (destino["nombre"], "; ".join(faltan)))
    if etiqueta not in t.setdefault("etiquetas", []):
        t["etiquetas"].append(etiqueta)


def vigilar_hecho(destino, visto):
    if llano(destino["nombre"]) == "hecho" and not visto:
        raise Rechazo("Solo Pablo da algo por hecho: para «Hecho» hace falta --pablo-lo-ha-visto (o --superada-por, si es una versión vieja)")


# ---------------------------------------------------------------- órdenes de lectura

def o_listas(a):
    datos = leer(a.archivo)[0]
    for l in datos.get("listas", []):
        print("%4d  %s" % (len(l.get("tarjetas", [])), l["nombre"]))


def o_ver(a):
    datos = leer(a.archivo)[0]
    try:
        lista, t = tarjeta(datos, a.n)
    except Rechazo:
        sugerir_numerar(datos)  # puede ser una de las que la página aún no ha numerado
        raise
    print("%s  %s" % (numero(t), t.get("titulo", "")))
    print("Lista: %s" % lista["nombre"])
    print("Etiquetas: %s" % ", ".join(t.get("etiquetas") or []))
    for clave, rotulo in (("quien", "Responsable"), ("origen", "Origen"), ("creada", "Creada")):
        if t.get(clave):
            print("%s: %s" % (rotulo, t[clave]))
    r = t.get("revisar")
    if r:
        print("Revisar:")
        for m in r.get("mirar") or []:
            print("  mirar: %s" % m)
        print("  ver: %s\n  decide: %s" % (r.get("ver", ""), r.get("decide", "")))
    if t.get("nota"):
        print("\nNota:\n%s" % t["nota"])
    for i in t.get("imagenes") or []:
        i = i if isinstance(i, dict) else {"archivo": i}  # las hay guardadas solo con el nombre
        print("Imagen: tablero\\imagenes\\%s (%s)" % (i.get("archivo"), i.get("nombre", "")))
    for c in t.get("comentarios") or []:
        print("\n[%s · %s]\n%s" % (c.get("autor", "—"), c.get("fecha", ""), c.get("texto", "")))


def o_buscar(a):
    datos = leer(a.archivo)[0]
    q = llano(a.texto)
    solo = lista_de(datos, a.lista) if a.lista else None
    halladas = [(l, t) for l, t in todas(datos)
                if (solo is None or l is solo) and (q in llano(t.get("titulo")) or q in llano(t.get("nota")))]
    for l, t in halladas:
        print("%s  [%s]  %s" % (numero(t), l["nombre"], t.get("titulo", "")))
    print("%d tarjetas" % len(halladas))
    if any(not t.get("n") for _, t in halladas):
        sugerir_numerar(datos)


def leer_fecha(texto):
    for formato in ("%Y-%m-%d %H:%M", "%Y-%m-%d", "%Y-%m-%d %H:%M:%S", "%Y-%m-%dT%H:%M", "%Y-%m-%dT%H:%M:%S",
                    "%d/%m/%Y", "%d/%m/%Y %H:%M"):
        try:
            return datetime.datetime.strptime((texto or "").strip(), formato).date()
        except ValueError:
            pass
    return None


def o_novedades(a):
    datos = leer(a.archivo)[0]
    desde = datetime.date.today() - datetime.timedelta(days=a.dias)
    nuevas, raras = [], []
    for l, t in todas(datos):
        for c in t.get("comentarios") or []:
            if c.get("autor") == "Claude":
                continue
            fecha = leer_fecha(c.get("fecha"))
            if fecha is None:
                raras.append((t, c))
            elif fecha >= desde:
                nuevas.append((fecha, l, t, c))
    # El veredicto de un clic de la página empieza por «Veredicto:»: es lo primero que hay que atender.
    nuevas.sort(key=lambda x: (x[0], str(x[3].get("fecha"))), reverse=True)
    for _, l, t, c in nuevas:
        texto = (c.get("texto") or "").strip()
        marca = ">>> VEREDICTO <<< " if texto.startswith("Veredicto:") else ""
        print("%s%s  [%s]  %s" % (marca, numero(t), l["nombre"], t.get("titulo", "")))
        print("    %s · %s: %s" % (c.get("fecha"), c.get("autor", "—"), " ".join(texto.split())))
    print("%d comentarios que no son de Claude desde %s" % (len(nuevas), desde.isoformat()))
    for t, c in raras:
        print("FECHA QUE NO ENTIENDO en %s: «%s» (%s): %s" % (numero(t), c.get("fecha"), c.get("autor", "—"), " ".join((c.get("texto") or "").split())[:200]))
    if any(not x[2].get("n") for x in nuevas) or any(not t.get("n") for t, _ in raras):
        sugerir_numerar(datos)


# ---------------------------------------------------------------- órdenes que escriben

def o_nueva(a):
    titulo = " ".join(a.titulo.split())
    nota = texto_de(a.nota, a.nota_archivo)
    etiquetas = [e.strip() for e in (a.etiquetas or "").split(",") if e.strip()]
    if not titulo:
        raise Rechazo("El título está vacío")

    def operacion(datos):
        destino = lista_de(datos, a.lista)
        vigilar_hecho(destino, a.pablo_lo_ha_visto)
        for l, t in todas(datos):
            if llano(" ".join((t.get("titulo") or "").split())) == llano(titulo):
                raise Rechazo("Ya existe con ese título: %s en «%s». No se crea otra." % (numero(t), l["nombre"]))
        validas = datos.get("etiquetas", [])
        puestas = []
        for e in etiquetas:
            buena = next((v for v in validas if llano(v) == llano(e)), None)
            if buena is None:
                raise Rechazo("La etiqueta «%s» no existe. Válidas: %s" % (e, ", ".join(validas)))
            if buena not in puestas:
                puestas.append(buena)
        quien = a.quien
        if quien is None:
            quien = "Pablo" if llano(destino["nombre"]) == "decide pablo" else ""
        # Igual que normalizar() de la página: «siguiente» nunca baja del mayor número usado + 1.
        mayor = max([t.get("n") or 0 for _, t in todas(datos)] + [0])
        n = max(datos.get("siguiente") or 1, mayor + 1)
        datos["siguiente"] = n + 1
        t = {"id": nuevo_id(), "n": n, "titulo": titulo, "nota": nota, "etiquetas": puestas, "quien": quien,
             "origen": (a.origen or "").strip(), "imagenes": [], "comentarios": [], "creada": ahora()[:10]}
        aplicar_revisar(t, a)
        entregar(datos, destino, t)
        destino.setdefault("tarjetas", []).append(t)
        return ("Creada %s%d en «%s»: %s" % (PREFIJO, n, destino["nombre"], titulo),
                lambda d: any(x.get("id") == t["id"] for _, x in todas(d)))

    cambiar(a.archivo, operacion)


def o_mover(a):
    if a.superada_por is None and not a.lista:
        raise Rechazo("Falta --lista (o --superada-por)")
    if a.superada_por is not None and a.lista:
        raise Rechazo("--superada-por ya lleva la tarjeta a «Hecho»: sobra --lista")

    def operacion(datos):
        origen, t = tarjeta(datos, a.n)
        if a.superada_por is not None:
            if a.superada_por == a.n:
                raise Rechazo("Una tarjeta no puede superarse a sí misma")
            tarjeta(datos, a.superada_por)  # tiene que existir
            destino = next((l for l in datos["listas"] if llano(l["nombre"]) == "hecho"), None)
            if destino is None:
                raise Rechazo("No encuentro la lista «Hecho»")
            comentario = {"autor": "Claude", "fecha": ahora(), "texto": "Superada por %s%d" % (PREFIJO, a.superada_por)}
            t.setdefault("comentarios", []).append(comentario)
        else:
            destino = lista_de(datos, a.lista)
            vigilar_hecho(destino, a.pablo_lo_ha_visto)
            aplicar_revisar(t, a)
            entregar(datos, destino, t)
            if destino is origen and a.mirar is None and a.ver is None and a.decide is None:
                raise Rechazo("%s ya está en «%s»" % (numero(t), destino["nombre"]))
        if destino is not origen:
            origen["tarjetas"] = [x for x in origen["tarjetas"] if x is not t]
            destino.setdefault("tarjetas", []).insert(0, t)  # arriba, como al moverla en la página
        nombre = destino["nombre"]
        return ("%s: «%s» → «%s»" % (numero(t), origen["nombre"], nombre),
                lambda d: tarjeta(d, a.n)[0]["nombre"] == nombre and tarjeta(d, a.n)[1] == t)

    cambiar(a.archivo, operacion)


def o_numerar(a):
    cambiar(a.archivo, None)


def o_comentar(a):
    texto = texto_de(a.texto, a.texto_archivo)
    if not texto:
        raise Rechazo("El comentario está vacío")

    def operacion(datos):
        _, t = tarjeta(datos, a.n)
        c = {"autor": "Claude", "fecha": ahora(), "texto": texto}
        t.setdefault("comentarios", []).append(c)
        return ("Comentario añadido a %s" % numero(t), lambda d: c in tarjeta(d, a.n)[1].get("comentarios", []))

    cambiar(a.archivo, operacion)


def o_borrar(a):
    decidida = " ".join(a.decidida.split())

    def operacion(datos):
        lista, t = tarjeta(datos, a.n)
        if llano(lista["nombre"]) != "decide pablo":
            raise Rechazo("Solo se borran tarjetas de «Decide Pablo»; %s está en «%s»" % (numero(t), lista["nombre"]))
        try:
            with open(DIARIO, "r", encoding="utf-8-sig") as f:
                diario = f.read()
        except OSError as e:
            raise Rechazo("No se pudo leer %s: %s" % (DIARIO, e))
        # La decisión tiene que estar ya en el diario: una tarjeta borrada sin anotarla se pierde. Los saltos de línea no cuentan.
        por_texto = len(decidida) >= 20 and decidida in " ".join(diario.split())
        por_numero = re.search(r"\b%s%d(?!\d)" % (PREFIJO, a.n), diario) is not None
        if not (por_texto or por_numero):
            corto = " (el texto tiene menos de 20 caracteres)" if len(decidida) < 20 else ""
            raise Rechazo("Ni ese texto%s ni %s aparecen en docs\\DIARIO.md: anotar antes la decisión allí" % (corto, numero(t)))
        lista["tarjetas"] = [x for x in lista["tarjetas"] if x is not t]
        # La tarjeta entera se enseña antes de perderla; las imágenes se dejan en tablero\imagenes.
        mensaje = "Borrada %s. Era:\n%s" % (numero(t), json.dumps(t, ensure_ascii=False, indent=1))
        return (mensaje, lambda d: not any(x.get("n") == a.n for _, x in todas(d)))

    cambiar(a.archivo, operacion)


# ---------------------------------------------------------------- línea de órdenes

def numero_de(texto):
    m = re.fullmatch(r"(?i)(?:ms-)?(\d+)", texto.strip())
    if not m:
        raise argparse.ArgumentTypeError("número de tarjeta no válido: %s" % texto)
    return int(m.group(1))


def main():
    for salida in (sys.stdout, sys.stderr):
        salida.reconfigure(encoding="utf-8", errors="replace")
    comun = argparse.ArgumentParser(add_help=False)
    comun.add_argument("--archivo", default=argparse.SUPPRESS, help="otra copia del json")
    p = argparse.ArgumentParser(prog="tablero.py", description="Tablero local de Magic Symbols", parents=[comun], allow_abbrev=False)
    sub = p.add_subparsers(dest="orden", required=True)

    def orden(nombre, funcion):
        s = sub.add_parser(nombre, parents=[comun], allow_abbrev=False)
        s.set_defaults(funcion=funcion)
        return s

    def de_entrega(s):
        s.add_argument("--mirar", action="append")
        s.add_argument("--ver")
        s.add_argument("--decide")
        s.add_argument("--pablo-lo-ha-visto", action="store_true")

    orden("listas", o_listas)
    orden("numerar", o_numerar)
    orden("ver", o_ver).add_argument("n", type=numero_de)
    s = orden("buscar", o_buscar)
    s.add_argument("texto")
    s.add_argument("--lista")
    orden("novedades", o_novedades).add_argument("--dias", type=int, default=7)
    s = orden("nueva", o_nueva)
    s.add_argument("--lista", required=True)
    s.add_argument("--titulo", required=True)
    g = s.add_mutually_exclusive_group()
    g.add_argument("--nota")
    g.add_argument("--nota-archivo")
    s.add_argument("--etiquetas")
    s.add_argument("--quien", choices=["Claude", "Pablo", ""])
    s.add_argument("--origen")
    de_entrega(s)
    s = orden("mover", o_mover)
    s.add_argument("n", type=numero_de)
    s.add_argument("--lista")
    s.add_argument("--superada-por", type=numero_de)
    de_entrega(s)
    s = orden("comentar", o_comentar)
    s.add_argument("n", type=numero_de)
    g = s.add_mutually_exclusive_group(required=True)
    g.add_argument("--texto")
    g.add_argument("--texto-archivo")
    s = orden("borrar", o_borrar)
    s.add_argument("n", type=numero_de)
    s.add_argument("--decidida", required=True)

    a = p.parse_args()
    a.archivo = os.path.abspath(getattr(a, "archivo", DATOS))
    try:
        a.funcion(a)
    except Rechazo as e:
        print("RECHAZADO: %s" % e, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
