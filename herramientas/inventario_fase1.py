"""Referencias locales pendientes. Ejecutar desde cualquier ruta, sin alterar el índice."""
from pathlib import Path
import re
import subprocess
import sys
import json

def inventario(repo):
    def git(*args):
        return subprocess.check_output(["git", "-C", str(repo), *args, "-z"]).decode("utf8").strip("\0").split("\0")
    nuevos = set(git("ls-files", "--others", "--exclude-standard"))
    cola = list(filter(None,git("diff", "HEAD", "--name-only", "--diff-filter=ACMR")))
    vistos, referencias = set(), []
    while cola:
        archivo = cola.pop()
        if archivo in vistos or not archivo.endswith((".gd",".tscn",".tres",".gdshader")):
            continue
        vistos.add(archivo)
        for i, linea in enumerate((repo/archivo).read_text(encoding="utf8").splitlines(),1):
            if linea.lstrip().startswith("#"):
                continue
            for destino in re.findall(r'["\x27]res://([^"\x27]+)["\x27]',linea):
                if destino in nuevos:
                    referencias.append((archivo,i,destino))
                    cola.append(destino)
    return sorted(referencias)

if __name__ == "__main__":
    ruta = Path(sys.argv[1]).resolve() if len(sys.argv)>1 else Path(__file__).resolve().parents[1]
    filas = inventario(ruta)
    print(json.dumps(filas,indent=2,ensure_ascii=True))
    print("Recursos sin seguimiento:",len({f[2] for f in filas}),file=sys.stderr)
