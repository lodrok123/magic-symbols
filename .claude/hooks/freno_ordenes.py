# Hook PreToolUse (PowerShell y Bash): frena dos órdenes que aquí dan problemas.
#
#   1. Lanzar Godot a mano con herramientas/prueba_*.gd o escenario_*.gd -> tools\gd_claude.ps1 (skill probar-godot).
#   2. git commit y git add -A / . / -u / --all -> tools\commit_mio.py (skill cerrar-tarea).
#
# No frena si la orden trabaja en otra carpeta, usa GIT_INDEX_FILE, hay una fusión en marcha o lleva "# a mano: <motivo>".
# Solo sabe negar: nunca contesta "allow", para no saltarse los permisos. Ante cualquier fallo no imprime nada y sale con 0.
# No ejecuta nada: lee la orden como texto. Prueba: python tools\prueba_avisos.py
import json
import os
import re
import sys

A_MANO = re.compile(r"#[ \t]*a[ \t]+mano[ \t]*:[ \t]*[^\s'\"]", re.I)
BINARIO_GODOT = re.compile(r"^godot(_v[\w.\-]*)?(\.exe)?$", re.I)
TEXTO_GODOT = re.compile(r"godot_v|godot[\w.\-]*\.exe", re.I)
GUION = re.compile(r"(?:^|/)herramientas/(?:(?:prueba|escenario)_[^/]*|[^/]*\$[^/]*)\.gd$", re.I)
NOMBRE = re.compile(r"(?<![\w$])((?:prueba|escenario)_\w+)(?:\.gd)?(?![\w$])", re.I)
CAMBIA_CARPETA = {"cd", "chdir", "sl", "set-location", "push-location", "pushd"}
VUELVE_CARPETA = {"popd", "pop-location"}


# ---------------------------------------------------------------- texto que no es orden

def quitar_textos(orden):
    """Vacía here-strings de PowerShell, heredocs y comentarios de bloque; une las líneas partidas."""
    orden = orden.replace("\r\n", "\n")
    orden = re.sub(r"@(['\"])[ \t]*\n.*?\n[ \t]*\1@", "''", orden, flags=re.S)
    orden = re.sub(r"<#.*?#>", " ", orden, flags=re.S)
    lineas = orden.split("\n")
    limpias, i = [], 0
    while i < len(lineas):
        linea = lineas[i]
        limpias.append(linea)
        i += 1
        for marca in re.finditer(r"(?<![<\w])<<(?!<)-?[ \t]*\\?(['\"]?)([A-Za-z_]\w*)\1", linea):
            palabra = marca.group(2)
            fin = next((j for j in range(i, len(lineas)) if lineas[j].strip() == palabra), None)
            if fin is not None:
                i = fin + 1
    return re.sub(r"[`\\]\n", " ", "\n".join(limpias))


def partir(orden, bash):
    """Trocea en órdenes sueltas; cada una es una lista de palabras, ya sin comillas."""
    escape = "\\" if bash else "`"
    ordenes, palabras, letras = [], [], []
    hay = False  # distingue la palabra vacía "" de no tener palabra
    i, n = 0, len(orden)

    def fin_palabra():
        nonlocal hay
        if hay or letras:
            palabras.append("".join(letras))
            letras.clear()
            hay = False

    def fin_orden():
        fin_palabra()
        if palabras:
            ordenes.append(list(palabras))
            palabras.clear()

    while i < n:
        c = orden[i]
        if c in "'\"":
            hay = True
            i += 1
            while i < n:
                d = orden[i]
                if d == c:
                    if not bash and i + 1 < n and orden[i + 1] == c:  # '' o "" dentro de comillas
                        letras.append(c)
                        i += 2
                        continue
                    break
                if c == '"' and d == escape and i + 1 < n and (not bash or orden[i + 1] in '"\\$`'):
                    letras.append(orden[i + 1])
                    i += 2
                    continue
                letras.append(d)
                i += 1
            i += 1
        elif c == escape and i + 1 < n:
            letras.append(orden[i + 1])
            i += 2
        elif c == "#" and not letras and not hay:
            while i < n and orden[i] != "\n":
                i += 1
        elif c == "$" and i + 1 < n and orden[i + 1] == "{":  # ${var}
            fin = orden.find("}", i)
            fin = n - 1 if fin < 0 else fin
            letras.append("$" + orden[i + 2:fin])
            i = fin + 1
        elif c in ";\n|{}()" or (c == "&" and not (letras and letras[-1] == ">")):
            if letras == ["@"]:  # @( ... )
                letras.clear()
            fin_orden()
            i += 1
        elif c in " \t,":
            fin_palabra()
            i += 1
        else:
            letras.append(c)
            i += 1
    fin_orden()
    return ordenes


# ---------------------------------------------------------------- rutas

def normal(ruta):
    """Ruta comparable: barras hacia delante, minúsculas, /c/... como c:/..., sin '.' ni '..'."""
    ruta = ruta.strip().strip("'\"").replace("\\", "/").lower()
    ruta = re.sub(r"^/(?:mnt/|cygdrive/)?([a-z])(?=/|$)", r"\1:", ruta)
    trozos = []
    for trozo in ruta.split("/"):
        if trozo == "..":
            if trozos:
                trozos.pop()
        elif trozo not in (".", "") or not trozos:
            trozos.append(trozo)
    return "/".join(trozos)


def absoluta(ruta):
    return bool(re.match(r"^([a-z]:|/|\\)", ruta, re.I))


class Contexto:
    def __init__(self, raiz, cwd, texto):
        self.raiz = normal(raiz)
        self.carpeta = normal(cwd)
        self.variables = {}
        for m in re.finditer(r"(?:^|[;\n{(])[ \t]*(?:export[ \t]+)?\$?((?:env:)?\w+)[ \t]*\+?=[ \t]*([^;\n]*)", texto, re.I):
            self.variables[m.group(1).lower()] = m.group(2).strip()

    def propia(self, carpeta):
        """¿Es esta carpeta la copia compartida del proyecto?"""
        if carpeta is None:
            return False
        if carpeta != self.raiz and not carpeta.startswith(self.raiz + "/"):
            return False
        return not (carpeta + "/").startswith(self.raiz + "/.claude/worktrees/")

    def expandir(self, texto, vueltas=0):
        """Sustituye las variables de las que se sabe el valor; las demás se quedan como están."""
        def valor(m):
            nombre = m.group(1).lower()
            if nombre in ("pwd", "psscriptroot"):
                return self.carpeta or m.group(0)
            if nombre == "claude_project_dir" or nombre == "env:claude_project_dir":
                return self.raiz
            dicho = self.variables.get(nombre)
            if dicho is None:
                return m.group(0)
            literal = re.match(r"^(['\"])(.*?)\1[ \t]*$", dicho)
            if literal:
                return literal.group(2)
            return dicho if re.match(r"^[\w:/\\.\-~$]+$", dicho) else m.group(0)

        nuevo = re.sub(r"\$((?:env:)?\w+)", valor, texto, flags=re.I)
        return nuevo if nuevo == texto or vueltas > 3 else self.expandir(nuevo, vueltas + 1)

    def resolver(self, ruta):
        """Carpeta a la que apunta una ruta, o None si no se puede saber."""
        ruta = self.expandir(ruta)
        if not ruta or "$" in ruta or "%" in ruta or ruta.startswith("~") or ruta == "-":
            return None
        if absoluta(ruta):
            return normal(ruta)
        return normal(self.carpeta + "/" + ruta) if self.carpeta else None


# ---------------------------------------------------------------- las dos reglas

def sin_prefijos(palabras):
    """Quita lo que va delante de la orden: asignaciones, palabras de control, timeout..."""
    i = 0
    while i < len(palabras):
        p = palabras[i]
        if p in ("then", "do", "else", "!", "time", "nohup", "env", "exec", "call", "."):
            i += 1
        elif p == "timeout" and i + 1 < len(palabras):
            i += 2
        elif re.match(r"^\$(env:)?\w+$", p, re.I) and i + 1 < len(palabras) and palabras[i + 1] in ("=", "+="):
            i += 2
        elif re.match(r"^\$?(env:)?\w+\+?=", p, re.I):
            resto = p.split("=", 1)[1]
            if not resto:
                i += 1
            elif p.startswith("$"):  # $x=orden
                return [resto] + palabras[i + 1:]
            else:  # VAR=valor orden (bash)
                i += 1
        else:
            break
    return palabras[i:]


def es_godot(palabra, ctx):
    nombre = ctx.expandir(palabra).replace("\\", "/").rsplit("/", 1)[-1]
    if BINARIO_GODOT.match(nombre):
        return True
    variable = re.match(r"^\$((?:env:)?\w+)", palabra, re.I)
    if not variable or re.search(r"[/\\]", palabra):
        return False
    dicho = ctx.variables.get(variable.group(1).lower())
    if dicho is None:
        return "godot" in variable.group(1).lower()
    return bool(TEXTO_GODOT.search(dicho))


def prueba_a_mano(palabras, ctx, texto):
    """Si la orden lanza Godot con una prueba de este repo, los nombres detectados; si no, None."""
    programa = palabras[0].lower()
    if programa in ("start-process", "start", "saps"):
        if not any(es_godot(p, ctx) for p in palabras[1:]):
            return None
    elif not es_godot(palabras[0], ctx):
        return None

    # Argumentos, abriendo las listas guardadas en variables ($a o @a) y los que van juntos en un texto.
    args = []
    for palabra in palabras[1:]:
        lista = re.match(r"^[$@](\w+)$", palabra)
        dicho = ctx.variables.get(lista.group(1).lower()) if lista else None
        if dicho and re.search(r"--script|['\"]-s['\"]|(^|\s)-s\s", dicho):
            palabra = dicho
        args.extend(t for t in re.split(r"[\s,'\"()@]+", palabra) if t)
    if programa in ("start-process", "start", "saps") and not any(a in ("--script", "-s") for a in args):
        args = [t for t in re.split(r"[\s,'\"()@;]+", texto) if t]

    carpeta = ctx.carpeta
    for i, a in enumerate(args):
        if a == "--":
            break
        if a in ("--editor", "-e", "--import"):
            return None
        if a == "--path" and i + 1 < len(args):
            carpeta = ctx.resolver(args[i + 1])
    if not ctx.propia(carpeta):
        return None

    for i, a in enumerate(args[:-1]):
        if a not in ("--script", "-s"):
            continue
        guion = ctx.expandir(args[i + 1]).replace("\\", "/")
        guion = re.sub(r"^res://", "", guion, flags=re.I)
        if not GUION.search(guion):
            return None
        if absoluta(guion) and not ctx.propia(normal(guion)):
            return None
        nombre = guion.rsplit("/", 1)[-1]
        if "$" not in nombre:
            return [nombre[:-3]]
        # El nombre viene de una variable (un bucle): valen los que se citen en la orden.
        nombres = list(dict.fromkeys(m.group(1) for m in NOMBRE.finditer(texto)))
        return nombres if nombres or re.match(r"(prueba|escenario)_", nombre, re.I) else None
    return None


def git_frenado(palabras, ctx):
    """'commit' o 'add' si es una de las órdenes de git que se frenan en la copia compartida."""
    if palabras[0].replace("\\", "/").rsplit("/", 1)[-1].lower() not in ("git", "git.exe"):
        return None
    carpeta, i = ctx.carpeta, 1
    while i < len(palabras) and palabras[i].startswith("-"):
        opcion = palabras[i]
        if opcion in ("-C", "--work-tree", "--git-dir") and i + 1 < len(palabras):
            destino = ctx.resolver(palabras[i + 1])
            if not ctx.propia(destino):
                return None
            if opcion == "-C":
                carpeta = destino
            i += 2
        elif opcion.startswith(("--work-tree=", "--git-dir=")):
            if not ctx.propia(ctx.resolver(opcion.split("=", 1)[1])):
                return None
            i += 1
        elif opcion == "-c":
            i += 2
        else:
            i += 1
    if i >= len(palabras) or not ctx.propia(carpeta):
        return None
    orden, resto = palabras[i], palabras[i + 1:]
    if "--help" in resto or "--dry-run" in resto:
        return None
    if orden == "commit":
        return "commit"
    if orden == "add":
        opciones = resto[:resto.index("--")] if "--" in resto else resto
        for a in opciones:
            if a in ("--all", "--update") or re.match(r"^-[a-zA-Z]*[Au]", a):
                return "add"
        if any(a in (".", "./", ".\\", ":/") for a in resto):
            return "add"
    return None


def revisar(orden, cwd, raiz, bash):
    """Motivos para frenar la orden (lista vacía: no se frena)."""
    if "GIT_INDEX_FILE" in orden or os.path.exists(os.path.join(raiz, ".git", "MERGE_HEAD")):
        return []
    texto = quitar_textos(orden)
    if A_MANO.search(texto):
        return []
    ctx = Contexto(raiz, cwd, texto)
    if not ctx.propia(ctx.carpeta):
        return []
    pruebas, git, pila = [], None, []
    lanza_godot = False
    for palabras in partir(texto, bash):
        palabras = sin_prefijos(palabras)
        if not palabras:
            continue
        programa = palabras[0].lower()
        if programa in CAMBIA_CARPETA:
            destino = [p for p in palabras[1:] if not p.startswith("-") and p.lower() != "/d"]
            pila.append(ctx.carpeta)
            ctx.carpeta = ctx.resolver(destino[0]) if destino else None
        elif programa in VUELVE_CARPETA:
            if pila:
                ctx.carpeta = pila.pop()
        else:
            nombres = prueba_a_mano(palabras, ctx, texto)
            if nombres is not None:
                lanza_godot = True
                pruebas.extend(n for n in nombres if n not in pruebas)
            git = git or git_frenado(palabras, ctx)

    # Una copia aparte (worktree) tiene su propio índice, y puede no traer todavía el lanzador.
    if not os.path.isdir(os.path.join(raiz, ".git")):
        git = None
    if not os.path.isfile(os.path.join(raiz, "tools", "gd_claude.ps1")):
        lanza_godot = False

    motivos = []
    if lanza_godot:
        motivos.append(
            "Lanzar a mano una prueba de Godot da fallos falsos. Usa el lanzador (skill probar-godot):\n"
            "powershell -NoProfile -ExecutionPolicy Bypass -File tools\\gd_claude.ps1 %s"
            % (" ".join(pruebas) or "<nombres de las pruebas>"))
    if git:
        motivos.append(
            "Varias sesiones comparten el índice de git: un `git %s` normal puede llevarse el trabajo de otra. "
            "Usa (skill cerrar-tarea):\n"
            "python tools\\commit_mio.py --mensaje <msg.txt> --archivo <ruta> [--ensayo]" % git)
    return motivos


def main():
    datos = json.loads(sys.stdin.buffer.read().decode("utf-8-sig"))
    herramienta = datos.get("tool_name")
    if herramienta not in ("PowerShell", "Bash"):
        return
    orden = datos["tool_input"]["command"]
    # Lo que no nombra ni godot ni git no se analiza.
    if not re.search(r"godot|git", orden, re.I):
        return
    raiz = os.environ.get("CLAUDE_PROJECT_DIR") or os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    motivos = revisar(orden, datos.get("cwd") or "", raiz, herramienta == "Bash")
    if not motivos:
        return
    motivos.append("Si de verdad hace falta así, repite la orden añadiendo al final el comentario `# a mano: <motivo>`.")
    salida = {"hookSpecificOutput": {"hookEventName": "PreToolUse", "permissionDecision": "deny",
                                     "permissionDecisionReason": "\n".join(motivos)}}
    sys.stdout.buffer.write(json.dumps(salida, ensure_ascii=False).encode("utf-8"))


if __name__ == "__main__":
    try:
        main()
    except BaseException:
        pass  # nunca estropear una sesión
    sys.exit(0)
