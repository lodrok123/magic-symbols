# -*- coding: utf-8 -*-
"""UN commit solo con lo mío, en una copia que comparten varias sesiones.

  python tools\\commit_mio.py --mensaje msg.txt [--archivo ruta]... [--al-final docs/DIARIO.md entrada.md]... [--parche mio.patch]...
                             [--ensayo] [--aunque-este-preparado]

--archivo   el archivo entero tal como está en disco (nuevo, cambiado o borrado).
--al-final  añade TEXTO al final de DOC en disco; en el commit va «DOC de HEAD + TEXTO», sin los cambios ajenos sin confirmar.
--parche    se aplica sobre HEAD (no sobre el disco). Generarlo con «git diff --output=mio.patch», no con «>» de PowerShell.
--ensayo    enseña lo que entraría y no escribe nada.

Por qué existe: el índice de git es uno para todas las sesiones. Un «git add» + «git commit» se lleva lo que otra tenga preparado, y
«git commit archivo» se lleva el archivo entero con sus cambios ajenos. Aquí el commit se monta en un índice aparte (GIT_INDEX_FILE en %TEMP%)
sobre un HEAD fijado, y la rama solo avanza si sigue en ese HEAD: si otra sesión confirmó entre medias, se repite desde el nuevo.
Solo biblioteca estándar.
"""
import argparse
import os
import shutil
import stat
import subprocess
import sys
import tempfile
import time

INTENTOS = 5
HOOKS_QUE_DECIDEN = ("pre-commit", "prepare-commit-msg", "commit-msg")


class Rechazo(Exception):
    """Algo que no se puede hacer: se dice por qué y no se confirma nada."""


def antes_de_mover_rama():
    """No hace nada. Las pruebas la sustituyen para que otra «sesión» confirme justo antes de mover la rama."""


# ---------------------------------------------------------------- git

class Git:
    def __init__(self, raiz=None):
        self.raiz = raiz
        self.entorno = dict(os.environ)
        self.entorno.pop("GIT_INDEX_FILE", None)
        # Rutas literales (hay nombres con corchetes) y nada de refrescar el índice compartido solo por mirar.
        self.entorno.update(GIT_LITERAL_PATHSPECS="1", GIT_OPTIONAL_LOCKS="0")

    def probar(self, *orden, env=None, entrada=None):
        e = dict(self.entorno)
        e.update(env or {})
        return subprocess.run(["git", "-c", "core.quotepath=off"] + list(orden), cwd=self.raiz, env=e, input=entrada, capture_output=True)

    def __call__(self, *orden, env=None, entrada=None):
        p = self.probar(*orden, env=env, entrada=entrada)
        if p.returncode != 0:
            raise Rechazo("git %s falló: %s" % (" ".join(orden), texto(p.stderr).strip()))
        return p.stdout

    def linea(self, *orden, env=None, entrada=None):
        return texto(self(*orden, env=env, entrada=entrada)).strip()


def texto(b):
    return b.decode("utf-8", "replace")


def entrada_de_indice(git, ruta, env=None):
    """(modo, sha) de una ruta en un índice, o None."""
    filas = [f for f in texto(git("ls-files", "-s", "-z", "--", ruta, env=env)).split("\0") if f]
    if not filas:
        return None
    modo, sha, fase = filas[0].split("\t")[0].split()
    if fase != "0":
        raise Rechazo("%s está en conflicto en el índice" % ruta)
    return modo, sha


def entrada_de_commit(git, commit, ruta):
    filas = [f for f in texto(git("ls-tree", "-z", commit, "--", ruta)).split("\0") if f]
    if not filas:
        return None
    modo, _tipo, sha = filas[0].split("\t")[0].split()
    return modo, sha


# ---------------------------------------------------------------- comprobaciones

def leer_texto(archivo, que):
    """Mensaje o entrada de diario. PowerShell 5.1 deja UTF-16 con «>» y UTF-8 con marca con Out-File: se admiten los dos."""
    try:
        with open(archivo, "rb") as f:
            crudo = f.read()
        codigo = "utf-16" if crudo[:2] in (b"\xff\xfe", b"\xfe\xff") else "utf-8-sig"
        t = crudo.decode(codigo).replace("\r\n", "\n")
    except FileNotFoundError:
        raise Rechazo("No existe el archivo %s (%s)" % (archivo, que))
    except UnicodeDecodeError:
        raise Rechazo("%s no está en UTF-8 (%s): guardarlo con -Encoding utf8" % (archivo, que))
    t = t.strip("\n").rstrip()
    if not t.strip():
        raise Rechazo("Está vacío: %s (%s)" % (archivo, que))
    return t


def ruta_del_repo(git, ruta):
    """De lo que se escriba en la línea de órdenes a la ruta dentro del repo, con las mayúsculas que tiene de verdad."""
    completa = os.path.realpath(os.path.abspath(ruta))
    try:
        rel = os.path.relpath(completa, os.path.realpath(git.raiz))
    except ValueError:  # otra unidad de disco
        rel = ".."
    rel = rel.replace("\\", "/")
    if rel == ".." or rel.startswith("../"):
        raise Rechazo("Fuera del repo: %s" % ruta)
    if rel == "." or os.path.isdir(completa):
        raise Rechazo("Es una carpeta: %s (hay que nombrar archivos)" % ruta)
    if ".git" in rel.lower().split("/"):
        raise Rechazo("Dentro de .git: %s" % ruta)
    if not os.path.exists(completa):  # borrado: git distingue mayúsculas y aquí el disco ya no puede decirlas
        en_head = texto(git("ls-tree", "-r", "-z", "--name-only", "HEAD")).split("\0")
        if rel not in en_head:
            iguales = [r for r in en_head if r.casefold() == rel.casefold()]
            if len(iguales) != 1:
                raise Rechazo("No existe ni en disco ni en HEAD: %s" % ruta)
            rel = iguales[0]
    return rel


def estado_del_repo(git):
    """La rama, si se puede confirmar en ella."""
    p = git.probar("symbolic-ref", "-q", "HEAD")
    if p.returncode != 0:
        raise Rechazo("HEAD suelto (detached): no hay rama en la que confirmar")
    rama = texto(p.stdout).strip()
    if git.probar("rev-parse", "--verify", "-q", "HEAD").returncode != 0:
        raise Rechazo("La rama todavía no tiene ningún commit")
    for marca in ("MERGE_HEAD", "rebase-merge", "rebase-apply", "CHERRY_PICK_HEAD", "REVERT_HEAD"):
        if os.path.exists(os.path.join(git.raiz, git.linea("rev-parse", "--git-path", marca))):
            raise Rechazo("Hay una fusión, rebase o cherry-pick a medias (%s)" % marca)
    return rama


def vigilar_hooks(git):
    """commit-tree no ejecuta los hooks de commit: si hay alguno activo, saltárselo sin decirlo sería hacer trampa."""
    carpeta = os.path.join(git.raiz, git.linea("rev-parse", "--git-path", "hooks"))

    def activo(nombre):
        h = os.path.join(carpeta, nombre)
        return os.path.isfile(h) and (os.name == "nt" or os.access(h, os.X_OK))

    activos = [h for h in HOOKS_QUE_DECIDEN if activo(h)]
    # git moderno admite además hooks declarados en la configuración.
    p = git.probar("config", "--get-regexp", r"^hook\..*\.event$")
    activos += [l for l in texto(p.stdout).splitlines() if l.split()[-1] in HOOKS_QUE_DECIDEN]
    if activos:
        raise Rechazo("Hay hooks de commit activos y este modo se los saltaría: %s. Confirmar con git commit." % ", ".join(activos))
    if activo("post-commit"):
        print("AVISO: hay un hook post-commit y no se va a ejecutar.")


# ---------------------------------------------------------------- añadir al final

def fin_de_linea(datos):
    """El que más use el archivo (DIARIO.md tiene algunas líneas sueltas con CRLF entre miles con LF)."""
    crlf = datos.count(b"\r\n")
    return b"\r\n" if crlf > datos.count(b"\n") - crlf else b"\n"


def esta_al_final(datos, nuevo):
    d = datos.replace(b"\r\n", b"\n").rstrip()
    n = nuevo.encode("utf-8").rstrip()
    return d == n or d.endswith(b"\n" + n)


def contiene_bloque(datos, nuevo):
    return (b"\n" + nuevo.encode("utf-8") + b"\n") in (b"\n" + datos.replace(b"\r\n", b"\n") + b"\n")


def trozo(anterior, nuevo, eol):
    """Lo que hay que pegar detrás de «anterior»: una línea en blanco, el texto y su fin de línea."""
    delante = b""
    if anterior:
        if not anterior.endswith(b"\n"):
            delante = eol + eol
        elif not anterior.endswith((b"\n\n", b"\n\r\n")):
            delante = eol
    return delante + nuevo.encode("utf-8").replace(b"\n", eol) + eol


def blob_con_texto(git, base, doc, textos, env):
    """El DOC de HEAD byte a byte, más los textos tal como git los guardaría para esa ruta (.gitattributes y autocrlf)."""
    atributos = texto(git("check-attr", "-z", "filter", "working-tree-encoding", "--", doc, env=env)).split("\0")
    if any(v not in ("unspecified", "unset") for v in atributos[2::3]):
        raise Rechazo("%s tiene un filtro de git (LFS u otro): no se le puede añadir al final" % doc)
    anterior = git("cat-file", "blob", "%s:%s" % (base, doc))
    nuevo = anterior
    for t in textos:
        if esta_al_final(anterior, t):
            raise Rechazo("Ese texto ya está confirmado al final de %s en HEAD (¿reintento?). Mirar git log antes de repetir." % doc)
        pegado = trozo(nuevo, t, b"\r\n" if fin_de_linea(anterior) == b"\r\n" else b"\n")
        if b"\r\n" not in pegado:
            # Se pasa por los filtros de la ruta por si piden otra cosa que lo que se ha puesto.
            sha = git.linea("hash-object", "-w", "--path=" + doc, "--stdin", env=env, entrada=pegado)
            pegado = git("cat-file", "blob", sha, env=env)
        nuevo += pegado
    return git.linea("hash-object", "-w", "--stdin", "--no-filters", env=env, entrada=nuevo), anterior


def anadir_en_disco(completa, textos, de_head, doc):
    """Modo append: el resto del archivo (con lo de otras sesiones) no se reescribe."""
    for t in textos:
        with open(completa, "rb") as f:
            disco = f.read()
        if esta_al_final(disco, t):
            print("%s: el texto ya estaba al final en disco; no se duplica." % doc)
        elif contiene_bloque(disco, t) and not contiene_bloque(de_head, t):
            print("%s: el texto ya está en disco (con algo detrás); no se duplica." % doc)
        else:
            with open(completa, "ab") as f:
                f.write(trozo(disco, t, fin_de_linea(disco)))


# ---------------------------------------------------------------- montar el árbol

def construir(git, base, pedido, env):
    """Monta en el índice temporal «base + lo mío». Devuelve (árbol, rutas, {ruta: (en base, mía)}, {doc: contenido en base})."""
    git("read-tree", base, env=env)
    rutas, de_base = [], {}
    for r in pedido.archivos:
        antes = entrada_de_commit(git, base, r)
        if antes is None:
            if not os.path.exists(os.path.join(git.raiz, r)):
                raise Rechazo("No existe ni en disco ni en HEAD: %s" % r)
            if git.probar("check-ignore", "-q", "--", r, env=dict(env, GIT_LITERAL_PATHSPECS="0")).returncode == 0:
                raise Rechazo("Git ignora %s" % r)
        git("add", "-A", "--", r, env=env)
        if entrada_de_indice(git, r, env) == antes:
            raise Rechazo("Sin cambios respecto a HEAD: %s" % r)
        rutas.append(r)

    for doc, textos in pedido.al_final.items():
        antes = entrada_de_commit(git, base, doc)
        if antes is None:
            raise Rechazo("%s no está en HEAD: para un archivo nuevo, --archivo" % doc)
        sha, de_base[doc] = blob_con_texto(git, base, doc, textos, env)
        git("update-index", "--cacheinfo", "%s,%s,%s" % (antes[0], sha, doc), env=env)
        rutas.append(doc)

    for parche in pedido.parches:
        p = git.probar("apply", "--numstat", "-z", parche, env=env)
        if p.returncode != 0:
            raise Rechazo("No se entiende el parche %s: %s" % (parche, texto(p.stderr).strip()))
        tocadas = [f.split("\t", 2)[-1] for f in texto(p.stdout).split("\0") if f]
        repetidas = [t for t in tocadas if t in pedido.archivos or t in pedido.al_final]
        if repetidas:
            raise Rechazo("El parche toca rutas que ya van por --archivo o --al-final: %s" % ", ".join(repetidas))
        p = git.probar("apply", "--cached", "--recount", "--whitespace=nowarn", parche, env=env)
        if p.returncode != 0:
            raise Rechazo("El parche %s no entra sobre HEAD: %s" % (parche, texto(p.stderr).strip()))

    if pedido.parches:
        cambiadas = [r for r in texto(git("diff", "--cached", "--name-only", "--no-renames", "-z", base, env=env)).split("\0") if r]
        rutas += [r for r in cambiadas if r not in rutas]
    arbol = git.linea("write-tree", env=env)
    if arbol == git.linea("rev-parse", base + "^{tree}"):
        raise Rechazo("No hay nada que confirmar")
    entradas = {r: (entrada_de_commit(git, base, r), entrada_de_indice(git, r, env)) for r in rutas}
    return arbol, rutas, entradas, de_base


def preparado_ajeno(git, entradas):
    """Rutas mías que en el índice compartido tienen algo que no es ni HEAD ni mi versión: al ponerlo al día se perdería."""
    return [r for r, (en_base, mia) in entradas.items() if entrada_de_indice(git, r) not in (en_base, mia)]


class Cerrojo:
    """Dos commit_mio a la vez, de uno en uno: comparten el final de los archivos en disco y el índice. Los git commit ajenos los cubre update-ref."""

    def __init__(self, ruta):
        self.ruta = ruta

    def __enter__(self):
        limite = time.time() + 180
        while True:
            try:
                os.close(os.open(self.ruta, os.O_CREAT | os.O_EXCL | os.O_WRONLY))
                return self
            except (FileExistsError, PermissionError):
                try:
                    if time.time() - os.stat(self.ruta).st_mtime > 600:  # quedó de un proceso muerto
                        os.remove(self.ruta)
                        continue
                except OSError:
                    pass
                if time.time() > limite:
                    raise Rechazo("Otro commit_mio tiene el cerrojo (%s)" % self.ruta)
                time.sleep(0.2)

    def __exit__(self, *_):
        try:
            os.remove(self.ruta)
        except OSError:
            pass


class SinCerrojo:
    def __enter__(self):
        return self

    def __exit__(self, *_):
        pass


# ---------------------------------------------------------------- el commit

def confirmar(git, pedido, temporal):
    env = {"GIT_INDEX_FILE": os.path.join(temporal, "indice")}
    if pedido.ensayo:
        # Ni siquiera objetos sueltos en el repo: se escriben en una carpeta temporal que lee además los de verdad.
        objetos = os.path.join(temporal, "objetos")
        os.makedirs(objetos)
        env.update(GIT_OBJECT_DIRECTORY=objetos,
                   GIT_ALTERNATE_OBJECT_DIRECTORIES=os.path.abspath(os.path.join(git.raiz, git.linea("rev-parse", "--git-path", "objects"))))
    asunto = pedido.mensaje.split("\n")[0]

    for intento in range(1, INTENTOS + 1):
        rama = estado_del_repo(git)
        vigilar_hooks(git)
        base = git.linea("rev-parse", "HEAD")
        if os.path.exists(env["GIT_INDEX_FILE"]):
            os.remove(env["GIT_INDEX_FILE"])
        arbol, rutas, entradas, de_base = construir(git, base, pedido, env)

        ajenas = preparado_ajeno(git, entradas)
        if ajenas and not pedido.aunque_este_preparado:
            raise Rechazo("Alguien tiene preparado en el índice algo distinto en: %s. Al poner el índice al día se perdería esa preparación; "
                          "si da igual, --aunque-este-preparado." % ", ".join(ajenas))
        if ajenas:
            print("AVISO: se va a quitar lo preparado en el índice para: %s" % ", ".join(ajenas))

        # --archivo se lleva el archivo ENTERO: el recuento es la única forma de ver que va algo que no es mío.
        print("Entra en el commit (sobre %s):" % base[:9])
        print(texto(git("diff", "--cached", "--stat=160", "--no-renames", base, env=env)).rstrip())
        if pedido.ensayo:
            print("ENSAYO: no se ha escrito nada.")
            return 0

        firma = ["-S"] if git.probar("config", "--get", "--type=bool", "commit.gpgsign").stdout.strip() == b"true" else []
        nuevo = git.linea("commit-tree", arbol, "-p", base, *firma, "-F", "-", entrada=(pedido.mensaje + "\n").encode("utf-8"))
        antes_de_mover_rama()
        if texto(git("symbolic-ref", "HEAD")).strip() != rama:
            raise Rechazo("Otra sesión ha cambiado de rama a mitad: no se confirma nada")
        # Con el valor anterior: si otra sesión confirmó entre medias, falla en vez de deshacer su commit.
        p = git.probar("update-ref", "-m", "commit_mio: " + asunto, rama, nuevo, base)
        if p.returncode == 0:
            break
        if git.linea("rev-parse", "HEAD") != base:
            print("HEAD ha cambiado mientras tanto; se repite desde el nuevo (intento %d de %d)." % (intento + 1, INTENTOS))
        else:
            time.sleep(1)  # la referencia estaba cogida
        if intento == INTENTOS:
            raise Rechazo("No se pudo mover %s tras %d intentos: %s" % (rama, INTENTOS, texto(p.stderr).strip()))

    # A partir de aquí el commit ya existe: lo que falle se cuenta, no se deshace.
    salida = 0
    for doc, textos in pedido.al_final.items():
        try:
            anadir_en_disco(os.path.join(git.raiz, doc), textos, de_base[doc], doc)
        except OSError as e:
            print("ATENCIÓN: el commit está hecho pero no se pudo añadir el texto a %s en disco (%s). Añadirlo a mano." % (doc, e))
            salida = 3

    al_dia = list(rutas)
    if not pedido.aunque_este_preparado:
        tarde = preparado_ajeno(git, entradas)
        if tarde:
            print("ATENCIÓN: mientras se confirmaba, alguien preparó algo en %s: no se toca su índice. Revisar con git diff --cached." % ", ".join(tarde))
            al_dia = [r for r in al_dia if r not in tarde]
    for _ in range(40):
        if not al_dia:
            break
        p = git.probar("reset", "-q", "HEAD", "--", *al_dia)
        if p.returncode == 0:
            break
        time.sleep(0.25)  # index.lock de otra orden de git
    else:
        print("ATENCIÓN: el commit está hecho pero el índice compartido no se pudo poner al día. Ejecutar: git reset -q HEAD -- %s"
              % " ".join('"%s"' % r for r in al_dia))
        salida = 3

    print("\nConfirmado %s en %s: %s" % (nuevo[:9], rama.replace("refs/heads/", ""), asunto))
    print(texto(git("show", "--stat=160", "--no-renames", "--format=", nuevo)).rstrip())
    quedan = texto(git("status", "--porcelain", "--untracked-files=all", "--", *rutas)).rstrip()
    if quedan:
        print("Siguen sin confirmar en mis rutas (ajenos, o no incluidos):")
        print(quedan)
        print(texto(git("diff", "--stat=160", "HEAD", "--", *rutas)).rstrip())
    else:
        print("No queda nada sin confirmar en mis rutas.")
    return salida


def borrar_temporal(carpeta):
    """Los objetos que git escribe en el ensayo son de solo lectura y en Windows rmtree no puede con ellos sin quitarles la marca."""
    def reintentar(funcion, ruta, _error):
        try:
            os.chmod(ruta, stat.S_IWRITE)
            funcion(ruta)
        except OSError:
            pass
    shutil.rmtree(carpeta, onerror=reintentar)

def preparar(argv):
    p = argparse.ArgumentParser(prog="commit_mio.py", description="Un commit solo con lo mío", allow_abbrev=False)
    p.add_argument("--mensaje", required=True)
    p.add_argument("--archivo", action="append", default=[])
    p.add_argument("--al-final", action="append", nargs=2, default=[], metavar=("DOC", "TEXTO"))
    p.add_argument("--parche", action="append", default=[])
    p.add_argument("--ensayo", action="store_true")
    p.add_argument("--aunque-este-preparado", action="store_true")
    a = p.parse_args(argv)
    if not (a.archivo or a.al_final or a.parche):
        raise Rechazo("No se ha dicho qué confirmar (--archivo, --al-final o --parche)")

    sonda = Git()
    r = sonda.probar("rev-parse", "--show-toplevel")
    if r.returncode != 0:
        raise Rechazo("Aquí no hay un repo de git")
    git = Git(texto(r.stdout).strip())
    estado_del_repo(git)

    a.mensaje = leer_texto(a.mensaje, "mensaje")
    a.archivos = list(dict.fromkeys(ruta_del_repo(git, x) for x in a.archivo))
    a.al_final, parejas = {}, a.al_final
    for doc, entrada in parejas:
        if not os.path.isfile(doc):
            raise Rechazo("No existe en disco: %s" % doc)
        rel = ruta_del_repo(git, doc)
        if rel in a.archivos:
            raise Rechazo("%s va a la vez por --archivo y por --al-final: elegir uno" % rel)
        a.al_final.setdefault(rel, []).append(leer_texto(entrada, "texto para " + rel))
    a.parches = []
    for x in a.parche:
        try:
            with open(x, "rb") as f:
                marca = f.read(2)
        except OSError as e:
            raise Rechazo("No se puede leer el parche %s: %s" % (x, e))
        if marca in (b"\xff\xfe", b"\xfe\xff"):
            raise Rechazo("%s está en UTF-16 (hecho con «>» en PowerShell): rehacerlo con git diff --output=%s" % (x, os.path.basename(x)))
        a.parches.append(os.path.abspath(x))
    return git, a


def main(argv=None):
    for salida in (sys.stdout, sys.stderr):
        salida.reconfigure(encoding="utf-8", errors="replace", line_buffering=True)
    temporal = None
    try:
        git, pedido = preparar(argv)
        temporal = tempfile.mkdtemp(prefix="commit_mio_")
        ruta = os.path.join(git.raiz, git.linea("rev-parse", "--git-path", "commit_mio.cerrojo"))
        with (SinCerrojo() if pedido.ensayo else Cerrojo(ruta)):
            return confirmar(git, pedido, temporal)
    except Rechazo as e:
        print("RECHAZADO: %s" % e, file=sys.stderr)
        return 1
    finally:
        if temporal:
            borrar_temporal(temporal)


if __name__ == "__main__":
    sys.exit(main())
