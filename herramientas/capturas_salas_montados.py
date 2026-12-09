"""8/12/2026 · Lanza herramientas/captura_salas_montados.gd nivel a nivel (un proceso de Godot por nivel Pt*) para todas las salas de la tanda
«montados» del laboratorio de conceptos. Las fotos quedan en docs/conceptos/montados/juego/<id>.jpg y <id>_cerca.jpg (nivel 2 de la revisión).

  python herramientas/capturas_salas_montados.py [PtNivel ...] [--faltan]
      sin niveles: todos los de docs/conceptos/montados/conceptos.json; --faltan: solo los niveles con alguna sala sin foto.
Necesita ventana (se ve parpadear Godot). Tarda ~35 s por nivel.
"""
import os, sys, json, subprocess

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GODOT = os.path.join(RAIZ, "tools", "Godot_v4.7.2-stable_win64.exe")
TANDA = os.path.join(RAIZ, "docs", "conceptos", "montados")


def main():
	args = [a for a in sys.argv[1:] if not a.startswith("--")]
	conceptos = json.load(open(os.path.join(TANDA, "conceptos.json"), encoding="utf8"))["puzzles"]
	por_nivel = {}
	for p in conceptos:
		if p.get("nivel"):
			por_nivel.setdefault(p["nivel"], []).append(p["id"])
	niveles = args or sorted(por_nivel)
	if "--faltan" in sys.argv:
		niveles = [n for n in niveles if any(not os.path.exists(os.path.join(TANDA, "juego", i + ".jpg")) for i in por_nivel.get(n, []))]
	malos = []
	for k, n in enumerate(niveles):
		print("[%d/%d] %s" % (k + 1, len(niveles), n), flush=True)
		try:
			r = subprocess.run([GODOT, "--path", RAIZ, "--script", "res://herramientas/captura_salas_montados.gd", "--", n],
				capture_output=True, text=True, encoding="utf8", errors="replace", timeout=400)
			salida = r.stdout + r.stderr
			for l in salida.splitlines():
				if l.startswith(("sala ", "FALLO", "FALLOS")):
					print("   " + l, flush=True)
			if r.returncode != 0:
				malos.append(n)
		except subprocess.TimeoutExpired:
			print("   tiempo agotado", flush=True)
			malos.append(n)
	sin = [p["id"] for p in conceptos if p.get("nivel") and not os.path.exists(os.path.join(TANDA, "juego", p["id"] + ".jpg"))]
	print("niveles con fallos: %s" % (", ".join(malos) or "ninguno"))
	print("salas sin foto: %d %s" % (len(sin), " ".join(sin)))


if __name__ == "__main__":
	main()
