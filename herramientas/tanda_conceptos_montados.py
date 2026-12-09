"""TANDA «MONTADOS» DEL LABORATORIO DE CONCEPTOS (8/12/2026).

Regla de Pablo (8/12): «Todos los puzzles los vamos a dejar para validar ahí», también los que ya están montados. Este script lee las plantillas
del catálogo (herramientas/generador_mapas/catalogo/*.txt, sin los muestrarios `; solo_mano si`) y escribe en docs/conceptos/montados/:

  conceptos.json  : un puzle por plantilla (id = id de la plantilla), con su descripción, piezas, reglas y pruebas.
  analisis.json   : dónde está montado (nivel Pt* y sala), pruebas, notas de playtest y el estado que tiene hoy en el catálogo
                    (`; validacion`). `"juego": true` hace que el laboratorio pase cada decisión también al registro de revisiones del juego
                    (user://playtest_logs/revisiones.jsonl), de donde `python tools/validacion_puzles.py importar` la lleva a la hoja y a la plantilla.
  revision.json   : solo si no existe. Arranca con lo que ya decidió Pablo en el catálogo (aceptado, ajustes -> «a cambiar» con su nota, rechazado),
                    marcado `"origen": "catálogo"`. Si ya existe no se toca: ahí están las decisiones del laboratorio.
  <id>.jpg        : esquema de la sala dibujado desde la rejilla de la plantilla, con sus piezas.

  python herramientas/tanda_conceptos_montados.py            (vuelve a generar todo menos revision.json)
Abrir: Godot --path E:\\magic-symbols res://laboratorios/LabRevisionConceptos.tscn -- res://docs/conceptos/montados
"""
import os, re, json, datetime
from PIL import Image, ImageDraw, ImageFont

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CATALOGO = os.path.join(RAIZ, "herramientas", "generador_mapas", "catalogo")
MAPAS = os.path.join(RAIZ, "mundo", "datos_nivel", "mapas")
SALIDA = os.path.join(RAIZ, "docs", "conceptos", "montados")
GODOT = r"E:\magic-symbols\tools\Godot_v4.7.2-stable_win64.exe --path E:\magic-symbols res://escenas/Prueba%s.tscn"

REC = {"aceptado": "aceptar", "ajustes": "cambiar", "rechazado": "rechazar"}
DECISION = {"aceptado": "aceptado", "ajustes": "cambiar", "rechazado": "rechazado"}
COLOR = {"#": (58, 50, 44), ".": (196, 184, 150), " ": (24, 20, 18), "~": (70, 120, 170), "c": (90, 150, 200), "C": (90, 150, 200),
         "W": (50, 95, 150), "T": (70, 120, 60), "z": (120, 140, 60), "R": (150, 120, 90), "v": (130, 110, 160), "A": (200, 170, 110),
         "g": (120, 170, 90)}


def donde_playtest():
	res = {}
	for f in os.listdir(MAPAS):
		# Los `_copia_<fecha>` son copias de seguridad de mapas (sin escena): no cuentan como nivel de playtest.
		if f.startswith("Pt") and f.endswith(".txt") and "_copia_" not in f \
				and os.path.exists(os.path.join(RAIZ, "escenas", "Prueba%s.tscn" % f[:-4])):
			for l in open(os.path.join(MAPAS, f), encoding="utf8"):
				m = re.search(r"nombre=pt_(\w+) rotulo=(\d+)\.", l)
				if m:
					res[m.group(1)] = (f[:-4], int(m.group(2)))
	return res


def leer(ruta):
	e = {"titulo": "", "tipo": "", "necesita": "", "validacion": "pendiente", "notas": [], "texto": [], "pruebas": [], "piezas": [], "reglas": [],
	     "rejilla": [], "solo_mano": ""}
	for l in open(ruta, encoding="utf8"):
		l = l.rstrip("\n")
		if not l.startswith(";"):
			if l.strip("\r") != "" or e["rejilla"]:
				e["rejilla"].append(l.rstrip("\r"))
			continue
		m = re.match(r";\s*(titulo|tipo|necesita|validacion|solo_mano|bioma|dificultad)\s+(.*)", l)
		if m:
			e[m.group(1)] = m.group(2).strip()
		elif l.startswith("; nota_playtest"):
			e["notas"].append(l[len("; nota_playtest"):].strip())
		elif l.startswith("; prueba "):
			e["pruebas"].append(l[len("; prueba "):].strip())
		elif l.startswith("; pieza "):
			e["piezas"].append(l[len("; pieza "):].split())
		elif l.startswith("; puzle "):
			e["reglas"].append(l[len("; puzle "):].strip())
		elif l.startswith(";  "):
			e["texto"].append(l[3:].strip())
	while e["rejilla"] and e["rejilla"][-1].strip() == "":
		e["rejilla"].pop()
	return e


def esquema(e, destino):
	filas = e["rejilla"] or ["."]
	ancho = max(len(f) for f in filas)
	alto = len(filas)
	lado = max(14, min(40, int(min(1100 / max(ancho, 1), 330 / max(alto, 1)))))
	img = Image.new("RGB", (1200, 360), (28, 24, 20))
	d = ImageDraw.Draw(img)
	try:
		fuente = ImageFont.truetype("arial.ttf", max(10, lado // 2))
		pequena = ImageFont.truetype("arial.ttf", 13)
	except OSError:
		fuente = pequena = ImageFont.load_default()
	x0 = (1200 - ancho * lado) // 2
	y0 = (360 - alto * lado) // 2
	for y, f in enumerate(filas):
		for x in range(ancho):
			ch = f[x] if x < len(f) else " "
			col = COLOR.get(ch, (170, 150, 120))
			r = [x0 + x * lado, y0 + y * lado, x0 + (x + 1) * lado - 1, y0 + (y + 1) * lado - 1]
			d.rectangle(r, fill=col, outline=(40, 34, 30))
			if ch not in "#. ":
				d.text((r[0] + lado // 2, r[1] + lado // 2), ch, fill=(20, 16, 12), font=fuente, anchor="mm")
	for p in e["piezas"]:
		if len(p) < 4:
			continue
		try:
			x, y = int(p[2]), int(p[3])
		except ValueError:
			continue
		cx, cy = x0 + x * lado + lado // 2, y0 + y * lado + lado // 2
		rr = lado * 0.42
		d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], fill=(240, 170, 70), outline=(30, 20, 10), width=2)
		d.text((cx, cy - rr - 2), (p[0] if len(p[0]) <= 6 else p[1])[:10], fill=(255, 236, 200), font=pequena, anchor="mb", stroke_width=2, stroke_fill=(20, 16, 12))
	d.text((8, 6), "Esquema de la plantilla (no es captura del juego): # muro · . suelo · ~ c W agua · T z setos/árboles · R roca · círculo = pieza",
	       fill=(200, 190, 170), font=pequena)
	img.save(destino, quality=90)


def main():
	os.makedirs(SALIDA, exist_ok=True)
	donde = donde_playtest()
	todos = []
	for f in sorted(os.listdir(CATALOGO)):
		if f.endswith(".txt"):
			e = leer(os.path.join(CATALOGO, f))
			if e["solo_mano"] != "si":
				e["id"] = f[:-4]
				e["lugar"] = donde.get(e["id"])
				todos.append(e)
	# Primero lo que está en un nivel de playtest, por nivel y sala; luego lo demás.
	todos.sort(key=lambda e: (0, e["lugar"][0], e["lugar"][1], e["id"]) if e["lugar"] else (1, "", 0, e["id"]))
	conceptos, analisis, revision_inicial = [], {}, {}
	hoy = datetime.date.today().isoformat()
	for e in todos:
		cid = e["id"]
		soluciones = [p for p in e["pruebas"] if p.startswith("solucion")]
		atajos = [p.split(":")[0] for p in e["pruebas"] if not p.startswith("solucion")]
		lugar = "%s, sala %d" % e["lugar"] if e["lugar"] else "sin nivel de playtest"
		conceptos.append({
			"id": cid,
			"titulo": e["titulo"] or cid,
			"nivel": e["lugar"][0] if e["lugar"] else "",
			"sala": e["lugar"][1] if e["lugar"] else 0,
			"receta": "necesita %s · tipo %s · %s%s" % (e["necesita"] or "—", e["tipo"] or "—", lugar,
				(" · bioma " + e["bioma"]) if e.get("bioma") else ""),
			"objetivo": " ".join(e["texto"]) or "(la plantilla no trae descripción)",
			"antes": "Piezas: " + (", ".join("%s = %s" % (p[0], p[1]) for p in e["piezas"] if len(p) > 1) or "ninguna") +
				("\nReglas: " + " · ".join(e["reglas"]) if e["reglas"] else ""),
			"solucion": "\n".join(soluciones) or "(sin prueba de solución)",
			"reutilizacion_y_trabajo_pendiente": "Plantilla herramientas/generador_mapas/catalogo/%s.txt" % cid,
		})
		analisis[cid] = {
			"existe": "Montado en %s.%s %d pruebas en el comprobador (%d de solución%s)." % (
				lugar, (" Abrir: " + GODOT % e["lugar"][0] + " (busca la sala %d)" % e["lugar"][1]) if e["lugar"] else "",
				len(e["pruebas"]), len(soluciones), ("; atajos cerrados: " + ", ".join(atajos)) if atajos else ""),
			"falta": "Estado en el catálogo: %s." % e["validacion"] + ("" if e["lugar"] else " No está en ningún nivel Pt*: no se puede jugar suelto."),
			"riesgo": "\n".join("Playtest: " + n for n in e["notas"]) or "Sin notas de playtest.",
			"mejora": "Sin análisis a mano: si lo marcas «A cambiar», Claude lo estudia con tu comentario.",
			"coste": "montado",
			"recomendacion": REC.get(e["validacion"], ""),
		}
		if e["validacion"] in DECISION:
			revision_inicial[cid] = {"decision": DECISION[e["validacion"]], "comentario": " / ".join(e["notas"]),
				"fecha": "", "origen": "catálogo"}
		esquema(e, os.path.join(SALIDA, cid + ".jpg"))
	json.dump({"puzzles": conceptos}, open(os.path.join(SALIDA, "conceptos.json"), "w", encoding="utf8", newline="\n"), ensure_ascii=False, indent=1)
	json.dump({"fecha": hoy, "autor": "Claude", "titulo": "Puzles ya montados (catálogo del generador)", "juego": True,
		"etiqueta_recomendacion": "Estado en el catálogo",
		"nota": "Tanda generada por herramientas/tanda_conceptos_montados.py. La «recomendación» es el estado `; validacion` de la plantilla, no un análisis.",
		"puzles": analisis}, open(os.path.join(SALIDA, "analisis.json"), "w", encoding="utf8", newline="\n"), ensure_ascii=False, indent=1)
	ruta_rev = os.path.join(SALIDA, "revision.json")
	if not os.path.exists(ruta_rev):
		json.dump({"tanda": "Puzles ya montados (catálogo del generador)", "actualizado": hoy, "puzles": revision_inicial},
			open(ruta_rev, "w", encoding="utf8", newline="\n"), ensure_ascii=False, indent=1)
	print("montados: %d puzles (%d en niveles Pt*), %d ya decididos en el catálogo" % (
		len(todos), sum(1 for e in todos if e["lugar"]), len(revision_inicial)))


if __name__ == "__main__":
	main()
