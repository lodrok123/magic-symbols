# Prueba de los dos hooks de .claude/hooks: los lanza como Claude Code, con JSON por stdin.
#
#   python tools\prueba_avisos.py
#
# No ejecuta ninguna de las órdenes de los casos: el freno solo las lee. Lo que necesita disco (fusión en marcha, tabla rota)
# se monta en una carpeta temporal.
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time

sys.dont_write_bytecode = True
RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
HOOKS = os.path.join(RAIZ, ".claude", "hooks")
AVISO = os.path.join(HOOKS, "aviso_skill.py")
FRENO = os.path.join(HOOKS, "freno_ordenes.py")
try:
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
except (AttributeError, ValueError):
    pass

total = 0
fallos = 0
tiempos = {AVISO: [], FRENO: []}


def lanzar(guion, entrada, raiz=RAIZ):
    if not isinstance(entrada, bytes):
        entrada = json.dumps(entrada, ensure_ascii=False).encode("utf-8")
    entorno = dict(os.environ, CLAUDE_PROJECT_DIR=raiz)
    entorno.pop("PYTHONIOENCODING", None)  # como en la consola de Windows
    antes = time.perf_counter()
    r = subprocess.run([sys.executable, guion], input=entrada, capture_output=True, env=entorno, timeout=30)
    tiempos.setdefault(guion, []).append((time.perf_counter() - antes) * 1000)
    return r


def apunta(nombre, bien, detalle=""):
    global total, fallos
    total += 1
    fallos += 0 if bien else 1
    print("%s  %s%s" % ("OK   " if bien else "FALLO", nombre, "" if bien else "  -> " + detalle))


def leer(r, evento):
    """Salida del hook: None si calla; el bloque hookSpecificOutput si habla; excepción si no es lo esperado."""
    assert r.returncode == 0, "sale con %d" % r.returncode
    assert not r.stderr, "escribe en stderr: %r" % r.stderr[:200]
    if not r.stdout:
        return None
    bloque = json.loads(r.stdout.decode("utf-8"))["hookSpecificOutput"]
    assert bloque["hookEventName"] == evento, "evento %r" % bloque["hookEventName"]
    return bloque


def aviso(nombre, mensaje, *esperadas, **kw):
    try:
        r = lanzar(kw.get("guion", AVISO), {"prompt": mensaje, "cwd": RAIZ, "hook_event_name": "UserPromptSubmit"})
        bloque = leer(r, "UserPromptSubmit")
        texto = bloque["additionalContext"] if bloque else ""
        salen = re.findall(r"la skill `([^`]+)`", texto)
        apunta(nombre, sorted(salen) == sorted(esperadas), "salen %s, se esperaba %s" % (salen, list(esperadas)))
    except Exception as e:
        apunta(nombre, False, str(e))


def freno(nombre, orden, frena, cwd=RAIZ, herramienta="PowerShell", raiz=RAIZ, contiene=()):
    try:
        r = lanzar(FRENO, {"tool_name": herramienta, "tool_input": {"command": orden}, "cwd": cwd}, raiz)
        bloque = leer(r, "PreToolUse")
        if bloque:
            assert bloque["permissionDecision"] == "deny", "decide %r" % bloque["permissionDecision"]
        motivo = bloque["permissionDecisionReason"] if bloque else ""
        bien = bool(bloque) == frena and all(t in motivo for t in contiene)
        apunta(nombre, bien, "frena=%s motivo=%r" % (bool(bloque), motivo[:300]))
    except Exception as e:
        apunta(nombre, False, str(e))


def calla(nombre, guion, entrada):
    try:
        r = lanzar(guion, entrada)
        apunta(nombre, r.returncode == 0 and not r.stdout and not r.stderr,
               "código %d, salida %r %r" % (r.returncode, r.stdout[:100], r.stderr[:200]))
    except Exception as e:
        apunta(nombre, False, str(e))


L, P, C = "lamina-a-resultado", "probar-godot", "cerrar-tarea"
G = r"C:\Apps\Godot_v4.7.2-stable_win64_console.exe"
VAR = '$g="%s"; ' % G

print("== aviso_skill.py")
aviso("lámina adjunta", "Te paso la lámina del jabalí nuevo, móntalo", L)
aviso("sin acentos ni mayúsculas", "TE PASO LA LAMINA DEL JABALI", L)
aviso("otra pasada", "Sigue sin parecerse, sobre todo la silueta de la cabeza", L)
aviso("iterar hasta exacto", "Itera el modelo en Blender hasta que sea exacto", L)
aviso("storyboard", "Monta la escena del storyboard", L)
aviso("pasar pruebas", "Pasa las pruebas de lo que has tocado", P)
aviso("error de Godot", "Al abrir el nivel me sale un error rojo", P)
aviso("¿funciona?", "¿Funciona ya la palanca?", P)
aviso("captura", "Sácame una captura del claro", P)
aviso("commit", "Vale, haz commit", C)
aviso("súbelo con acento", "Súbelo", C)
aviso("tablero y diario", "Apúntalo en el diario y crea la tarjeta", C)
aviso("dos a la vez, varias líneas", "Comprueba que funciona\ny después haz \"push\"", P, C)
aviso("revisar código", "Revisa el código del tirachinas", "code-review")
aviso("limpiar código", "Limpia el código repetido de las palancas", "simplify")
aviso("excel", "Añade una columna al Excel de enemigos", "anthropic-skills:xlsx")
aviso("presentación en PowerPoint", "Prepárame un PowerPoint de la cueva", "anthropic-skills:pptx")
aviso("otros juegos", "Mira cómo lo hacen otros juegos con las trampas", "anthropic-skills:deep-research")
aviso("ordenar la memoria", "Ordena tu memoria", "anthropic-skills:consolidate-memory")
aviso("tokens", "¿En qué se han gastado los tokens?", "anthropic-skills:explain-usage")
aviso("permisos", "Me pides demasiados permisos", "fewer-permission-prompts")
aviso("puzles", "Prepara tres puzles para la torre", "puzles")
aviso("puzzles con dos zetas", "Ideas de puzzles con viento", "puzles")
aviso("mecanismo", "El mecanismo de la torre es confuso", "puzles")
aviso("mirar el playtest", "Ya he jugado la cueva, mira el playtest", "mirar-playtest")
aviso("vídeo", "Te paso el vídeo de la torre", "mirar-playtest")
aviso("atasco jugando", "No supe por dónde seguir en la torre", "mirar-playtest")
aviso("preparar un playtest no es mirarlo", "Quiero preparar un playtest para enero")
aviso("rig", "Ponle huesos y riggea el sapo", "rig-de-glb")
aviso("glb sin huesos", "Aquí va el GLB del sapo sin rigear", "rig-de-glb")
aviso("se estira", "El brazo del goblin se estira al correr", "rig-de-glb")
aviso("cada cierto tiempo", "Mira cada 10 minutos cómo va el horneado", "loop")
aviso("avísame no es un bucle", "Avísame cuando acabes")
aviso("bucle de animación no es loop", "Que el loop de la animación sea suave", "rig-de-glb")
aviso("gráfica", "Hazme una gráfica del daño por hechizo", "dataviz")
aviso("tarjeta gráfica no es una gráfica", "Qué tarjeta gráfica hace falta para la demo", C)
aviso("fugas de memoria no es la memoria de Claude", "Limpia la memoria: hay fugas en el nivel")
aviso("la presentación del jefe no es PowerPoint", "La presentación del jefe es cómica")
aviso("nada que avisar", "¿Qué enemigos tiene la cueva?")
aviso("la cabaña del guardabosques no es guardar", "Quiero más muebles en la cabaña del guardabosques")
aviso("escena de prueba no es probar", "Prepara una escena de prueba para la cueva")
aviso("automático: tarea", "<task-notification>haz commit de la lámina</task-notification>")
aviso("automático: otra sesión", "Another Claude session sent a message: haz push")
aviso("automático: informe de un agente", '<agent-message from="a1">\n[Subagent hand-back] falla el commit de la lámina\n</agent-message>')
aviso("automático: informe con presentación", 'Message from an agent:\n<agent-message from="a1">prueba con error, haz push</agent-message>')
aviso("automático: resumen", "This session is being continued from a previous one. Hubo un error y un commit")
aviso("automático: recordatorio", "<system-reminder>commit</system-reminder> The app was quit")
aviso("orden con barra", "/code-review commit")
aviso("texto pegado no se mira", "Mira esto <pasted_content id=\"a1\">error en el commit de la lámina</pasted_content id=\"a1\">")
aviso("lo de fuera del pegado sí", "Haz commit <pasted_content id=\"a1\">lámina</pasted_content id=\"a1\">", C)

print("== freno_ordenes.py: frena")
freno("Godot directo con prueba", '& "%s" --headless --path . --script res://herramientas/prueba_haz.gd' % G, True,
      contiene=("tools\\gd_claude.ps1 prueba_haz", "# a mano:"))
freno("Godot por variable y escenario", VAR + "& $g --headless --fixed-fps 30 --path . -s herramientas/escenario_torno.gd 2>&1 | Select-Object -Last 5",
      True, contiene=("gd_claude.ps1 escenario_torno",))
freno("varias pruebas en un bucle", VAR + "foreach($t in 'prueba_a','prueba_b'){ & $g --path . --script \"res://herramientas/$t.gd\" }",
      True, contiene=("gd_claude.ps1 prueba_a prueba_b",))
freno("Start-Process", VAR + 'Start-Process -FilePath $g -ArgumentList "--path",".","--script","res://herramientas/prueba_haz.gd" -Wait',
      True, contiene=("prueba_haz",))
freno("Start-Process con la lista en variable", VAR + '$a=@("--headless","-s","herramientas/prueba_x.gd"); Start-Process $g -ArgumentList $a', True)
freno("orden sin git ni Godot (esta no frena)", "cd /c/x; true", False, herramienta="Bash")
freno("Godot desde Bash", '"/c/Apps/Godot_v4.7.2-stable_win64_console.exe" --headless -s herramientas/prueba_haz.gd | tail -5',
      True, herramienta="Bash")
freno("ruta /c/Users como cwd", "git commit -m x", True, herramienta="Bash",
      cwd="/" + RAIZ.replace("\\", "/").replace(":", "", 1))
freno("mayúsculas y barras en la ruta", "git commit -m x", True, cwd=RAIZ.upper().replace("\\", "/"))
freno("git commit", 'git commit -m "Arreglo del haz"', True, contiene=("tools\\commit_mio.py", "# a mano:"))
freno("commit con here-string", "git add -- a.gd\ngit commit -m @'\nTítulo con acentos; y «comillas»\n'@", True)
freno("commit tras ;", "git status; git commit -q -F msg.txt", True)
freno("commit dentro de if", "if ($?) { git commit -m x }", True)
freno("commit con heredoc", "git commit -F - <<'EOF'\nmensaje\nEOF", True, herramienta="Bash")
freno("cd a la propia raíz", 'cd "%s"; git commit -m x' % RAIZ, True)
freno("git add -A", "git add -A", True)
freno("git add .", "git add .", True)
freno("git add -u", "git add -u", True)
freno("git add --all", "git status && git add --all", True, herramienta="Bash")
freno("motivo vacío no vale", "git commit -m x # a mano:", True)
freno("Godot y git juntos", VAR + "& $g -s herramientas/prueba_haz.gd; git add .", True, contiene=("gd_claude.ps1", "commit_mio.py"))

print("== freno_ordenes.py: no frena")
for nombre, guion in (("captura_", "herramientas/captura_haz.gd"), ("medir_", "herramientas/medir_fugas.gd"),
                      ("depurar_", "herramientas/depurar_x.gd"), ("comprobar_", "herramientas/comprobar_mapa.gd"),
                      ("guion del scratchpad", "C:/Temp/scratchpad/prueba_mia.gd"), ("subcarpeta", "herramientas/cabana_kit/prueba_puesto.gd")):
    freno("Godot con " + nombre, VAR + "& $g --headless --path . --script " + guion, False)
freno("editor", VAR + "& $g --editor --path . -s herramientas/prueba_haz.gd", False)
freno("importar", VAR + "& $g --headless --path . --import", False)
freno("el lanzador", r"powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 prueba_haz prueba_b", False)
freno("tools cmd", r"tools\prueba_una.cmd prueba_haz", False)
freno("buscar en archivos", r"Select-String -Path herramientas\prueba_*.gd -Pattern 'Godot_v4.*--script'", False)
freno("solo mencionar Godot", 'Get-Process Godot*; "& $g --script res://herramientas/prueba_haz.gd"', False)
freno("commit-tree", "$c = git commit-tree $t -p $h -F msg.txt", False)
freno("commit-graph", "git commit-graph write", False)
freno("git add de un archivo", "git add -- docs/DIARIO.md .claude/hooks/avisos.json", False)
freno("commit_mio", r"python tools\commit_mio.py --mensaje m.txt --archivo a.gd", False)
freno("git log con 'commit' dentro", "git log --grep 'git commit' --oneline", False)
freno("texto entre comillas", 'Write-Output "luego: git commit -m x"', False)
freno("here-string que no es git", "$t = @'\ngit commit -m x\ngit add -A\n'@\nSet-Content n.txt $t -Encoding utf8", False)
freno("heredoc que no es git", "cat > n.md <<EOF\ngit add .\nEOF", False, herramienta="Bash")
freno("comentario", "git status  # no hacer git commit", False)
freno("cd a otra carpeta", r"cd E:\otra; git add -A; git commit -m x", False)
freno("Set-Location a un repo de ensayo", r"$r = 'C:\Temp\repo'; Set-Location $r; git add .", False)
freno("Push-Location a variable desconocida", "Push-Location $destino; git commit -m x", False)
freno("git -C otra", r'git -C "E:\otra" commit -m x', False)
freno("--path otra", VAR + r"& $g --path E:\otra -s herramientas/prueba_haz.gd", False)
freno("cwd fuera", "git commit -m x", False, cwd=r"C:\Temp")
freno("cwd en un worktree", "git commit -m x", False, cwd=os.path.join(RAIZ, ".claude", "worktrees", "uno"))
freno("cd a un worktree", r"cd .claude\worktrees\uno; git add -A", False)
freno("GIT_INDEX_FILE", r'$env:GIT_INDEX_FILE="C:\Temp\i"; git add -A; git commit -m x', False)
freno("# a mano con motivo", "git commit -m x  # a mano: rematar un rebase", False)
freno("# a mano para Godot", VAR + "& $g -s herramientas/prueba_haz.gd # a mano: ver la salida entera", False)
freno("otra herramienta", "git commit -m x", False, herramienta="Read")

temporal = tempfile.mkdtemp(prefix="ms_avisos_")
try:
    os.makedirs(os.path.join(temporal, ".git"))
    freno("sin fusión, en raíz temporal", "git commit -m x", True, cwd=temporal, raiz=temporal)
    open(os.path.join(temporal, ".git", "MERGE_HEAD"), "w").close()
    freno("fusión en marcha", "git commit -m x", False, cwd=temporal, raiz=temporal)
    copia = os.path.join(temporal, "copia")
    os.makedirs(copia)
    with open(os.path.join(copia, ".git"), "w") as f:  # en un worktree, .git es un archivo
        f.write("gitdir: otra")
    freno("sesión abierta en un worktree", "git commit -m x", False, cwd=copia, raiz=copia)
    freno("worktree sin gd_claude.ps1", VAR + "& $g -s herramientas/prueba_haz.gd", False, cwd=copia, raiz=copia)

    print("== entradas raras")
    for guion, corto in ((AVISO, "aviso"), (FRENO, "freno")):
        for nombre, entrada in (("JSON roto", b'{"prompt": "haz comm'), ("vacío", b""), ("bytes que no son UTF-8", b"\xff\xfe\x00"),
                                ("lista", b"[1,2]"), ("sin campos", b"{}"),
                                ("tipos raros", b'{"prompt": 7, "tool_name": "Bash", "tool_input": {"command": null}}')):
            calla("%s: %s" % (corto, nombre), guion, entrada)
    calla("freno: comillas sin cerrar", FRENO, {"tool_name": "PowerShell", "tool_input": {"command": 'echo "git'}, "cwd": RAIZ})
    shutil.copy(AVISO, temporal)
    with open(os.path.join(temporal, "avisos.json"), "w", encoding="utf-8") as f:
        f.write("[{rota")
    calla("aviso: tabla rota", os.path.join(temporal, "aviso_skill.py"), {"prompt": "haz commit"})
    with open(os.path.join(temporal, "avisos.json"), "w", encoding="utf-8") as f:
        json.dump([{"skill": L, "cuando": "x", "si": ["(sin cerrar", "l\u00e1mina"]}, {"skill": P},
                   {"skill": C, "cuando": "y", "si": ["commit"], "no": ["ensayo"]}], f)
    copia = os.path.join(temporal, "aviso_skill.py")
    aviso("tabla con una expresión y una entrada malas", "la lamina y el commit", L, C, guion=copia)
    aviso("la lista «no» anula", "commit de ensayo", guion=copia)
finally:
    shutil.rmtree(temporal, ignore_errors=True)

for guion in (AVISO, FRENO):
    t = sorted(tiempos[guion])
    print("tiempo %s: mediana %.0f ms, p90 %.0f ms, peor %.0f ms (%d llamadas)"
          % (os.path.basename(guion), t[len(t) // 2], t[int(len(t) * 0.9)], t[-1], len(t)))
print("CASOS: %d  FALLOS: %d" % (total, fallos))
sys.exit(1 if fallos else 0)
