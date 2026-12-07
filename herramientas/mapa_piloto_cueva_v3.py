"""Mapa del PILOTO DE CUEVA V3 (7/12/2026): la cueva de prueba de Terra Fina con relieve en el centro de las salas anchas.

Uso (desde la raíz del repo; solo librería estándar):
    python herramientas/mapa_piloto_cueva_v3.py

Qué hace:
  Copia mundo/datos_nivel/mapas/CuevaTerrafinaLuz.txt (que NO se toca) a CuevaTerrafinaLuzV3.txt y mete AFLORAMIENTOS de roca (casillas «#»,
  con cuerpo: no se atraviesan) en lo abierto de la galería, la mina y el río del este. La V2 vio que ahí el suelo pardo vacío era el 70 % de
  la imagen. Reglas:
    - cada afloramiento es una mancha de 2 × 2 a 3 × 3 casillas (nunca de una de ancho: el muro de una casilla con suelo a los dos lados se
      dibuja como laja fina y se leería como tabique);
    - deja al menos 2 casillas de paso a su alrededor y queda lejos de las piezas del nivel (puzles, cofres, braseros, jarrones), de las
      antorchas, de los boquetes del techo, del agua y del inicio;
    - el suelo sigue de una pieza: si un afloramiento partiera la cueva o dejara aislada una pieza, no se pone.
  Quita las líneas de atrezo que caían en las casillas nuevas y apunta cada afloramiento con `; v3_isla x y` (lo lee el piloto para vestir
  su pie). Mismo resultado cada vez (semilla fija). Para cambiar lo que sale, tocar SALAS, MAX_ISLAS o FORMAS y volver a lanzar.
"""
import os
import random

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ORIGEN = os.path.join(RAIZ, "mundo", "datos_nivel", "mapas", "CuevaTerrafinaLuz.txt")
DESTINO = os.path.join(RAIZ, "mundo", "datos_nivel", "mapas", "CuevaTerrafinaLuzV3.txt")
SEMILLA = 7122026

# Salas que reciben afloramientos: nombre -> (x0, y0, x1, y1) inclusive, y cuántos como mucho.
SALAS = {
	"galeria": ((12, 3, 44, 22), 5),
	"mina": ((29, 23, 45, 35), 2),
	"este": ((44, 13, 63, 31), 3),
}
SUELO = set(".gSTz,")
PASO = 2            # casillas libres alrededor de cada afloramiento
LEJOS_PIEZA = 2     # casillas a cualquier pieza del nivel
LEJOS_AGUA = 1
LEJOS_LUZ = 1       # antorchas y boquetes
SEPARACION = 4      # entre afloramientos
# Formas (casillas relativas). Ninguna tiene una fila o columna de una sola casilla con suelo a los dos lados.
FORMAS = [
	[(0, 0), (1, 0), (0, 1), (1, 1)],
	[(0, 0), (1, 0), (2, 0), (0, 1), (1, 1), (2, 1)],
	[(0, 0), (1, 0), (0, 1), (1, 1), (0, 2), (1, 2)],
	[(0, 0), (1, 0), (2, 0), (0, 1), (1, 1), (2, 1), (1, 2), (2, 2)],
	[(1, 0), (2, 0), (0, 1), (1, 1), (2, 1), (0, 2), (1, 2)],
]


def leer():
	with open(ORIGEN, encoding="utf-8") as f:
		lineas = f.read().split("\n")
	idx = [i for i, l in enumerate(lineas) if l and not l.startswith(";")]
	rejilla = [list(lineas[i]) for i in idx]
	return lineas, idx, rejilla


def protegidas(lineas):
	"""Casillas que no se pueden tocar, con su radio: piezas, antorchas, boquetes."""
	puntos = []
	for l in lineas:
		t = l.lstrip(";").split()
		if len(t) >= 5 and t[0] == "pieza" and t[3].isdigit() and t[4].isdigit():
			puntos.append((int(t[3]), int(t[4]), LEJOS_PIEZA))
		elif len(t) >= 4 and t[0] == "antorcha" and t[2].isdigit() and t[3].isdigit():
			puntos.append((int(t[2]), int(t[3]), LEJOS_LUZ))
		elif len(t) >= 4 and t[0] == "boquete":
			puntos.append((int(float(t[1])), int(float(t[2])), LEJOS_LUZ + 1))
	return puntos


def componentes(rejilla):
	"""Número de trozos de suelo (agua incluida, se cruza con puentes y hechizos) conectados en cruz."""
	h, w = len(rejilla), len(rejilla[0])
	visto = set()
	n = 0
	for y in range(h):
		for x in range(w):
			if (x, y) in visto or rejilla[y][x] == "#":
				continue
			n += 1
			pila = [(x, y)]
			visto.add((x, y))
			while pila:
				cx, cy = pila.pop()
				for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
					q = (cx + dx, cy + dy)
					if 0 <= q[0] < w and 0 <= q[1] < h and q not in visto and rejilla[q[1]][q[0]] != "#":
						visto.add(q)
						pila.append(q)
	return n


# Piloto V5 (7/12/2026, revisión de Pablo: «siguen las vagonetas fuera de vía»): las vagonetas sueltas y el raíl roto de la mina se
# quitan; el piloto V5 pone un apartadero con sus vagonetas.
QUITAR_ATREZO = {("lost_trolley_c", 31, 28), ("lost_trolley_c", 35, 29), ("lost_brokenrail_a", 32, 26)}


def main():
	rng = random.Random(SEMILLA)
	lineas, idx, rejilla = leer()
	h, w = len(rejilla), len(rejilla[0])
	prot = protegidas(lineas)
	trozos0 = componentes(rejilla)

	def letra(x, y):
		return rejilla[y][x] if 0 <= x < w and 0 <= y < h else "#"

	def libre_alrededor(x, y, r, que):
		return all(letra(x + dx, y + dy) in que for dy in range(-r, r + 1) for dx in range(-r, r + 1))

	islas = []
	for sala, ((x0, y0, x1, y1), maximo) in SALAS.items():
		candidatas = [(x, y, f) for y in range(y0, y1 + 1) for x in range(x0, x1 + 1) for f in range(len(FORMAS))]
		rng.shuffle(candidatas)
		puestas = 0
		for (x, y, f) in candidatas:
			if puestas >= maximo:
				break
			forma = FORMAS[f]
			celdas = [(x + dx, y + dy) for dx, dy in forma]
			if not all(x0 <= cx <= x1 and y0 <= cy <= y1 for cx, cy in celdas):
				continue
			# Suelo seco (sin agua cerca) con PASO casillas de suelo alrededor de cada casilla.
			if not all(libre_alrededor(cx, cy, PASO, SUELO) for cx, cy in celdas):
				continue
			if not all(libre_alrededor(cx, cy, LEJOS_AGUA, SUELO | {"#"}) for cx, cy in celdas):
				continue
			if any(max(abs(cx - px), abs(cy - py)) <= r for cx, cy in celdas for px, py, r in prot):
				continue
			if any(max(abs(cx - ix), abs(cy - iy)) < SEPARACION for cx, cy in celdas for isla in islas for ix, iy in isla[1]):
				continue
			if any(letra(cx, cy) == "S" for cx, cy in celdas):
				continue
			antes = [letra(cx, cy) for cx, cy in celdas]
			for cx, cy in celdas:
				rejilla[cy][cx] = "#"
			if componentes(rejilla) != trozos0:
				for (cx, cy), a in zip(celdas, antes):
					rejilla[cy][cx] = a
				continue
			islas.append((sala, celdas))
			puestas += 1

	tapadas = {c for _, celdas in islas for c in celdas}
	salida = []
	quitadas = 0
	for i, l in enumerate(lineas):
		if i in idx:
			salida.append("".join(rejilla[idx.index(i)]))
			continue
		t = l.lstrip(";").split()
		if len(t) >= 4 and t[0] == "atrezo" and t[2].isdigit() and t[3].isdigit() and (int(t[2]), int(t[3])) in tapadas:
			quitadas += 1
			continue
		if len(t) >= 4 and t[0] == "atrezo" and t[2].isdigit() and t[3].isdigit() and (t[1], int(t[2]), int(t[3])) in QUITAR_ATREZO:
			quitadas += 1
			continue
		salida.append(l)
	cabecera = [
		"; PILOTO DE CUEVA V3 (7/12/2026). Lo GENERA herramientas/mapa_piloto_cueva_v3.py a partir de CuevaTerrafinaLuz.txt: cambiar allí y volver a lanzar.",
		"; Igual que CuevaTerrafinaLuz con %d afloramientos de roca en lo abierto de galería, mina y río del este. Escena: laboratorios/piloto_cueva/PilotoCuevaV3.tscn." % len(islas),
	]
	salida = cabecera + salida
	salida.append("; --- afloramientos del piloto V3 (casillas de cada uno) ---")
	for sala, celdas in islas:
		salida.append("; v3_isla %s %s" % (sala, " ".join("%d,%d" % c for c in celdas)))
	with open(DESTINO, "w", encoding="utf-8", newline="\n") as f:
		f.write("\n".join(salida))
	for sala, celdas in islas:
		print("%-8s %2d casillas desde %s" % (sala, len(celdas), celdas[0]))
	print("%d afloramientos, %d casillas, %d atrezos quitados, trozos de suelo %d -> %d" % (len(islas), len(tapadas), quitadas, trozos0, componentes(rejilla)))


if __name__ == "__main__":
	main()
