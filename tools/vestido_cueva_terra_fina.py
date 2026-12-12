"""Vestido de la ESCENA COMPLETA de la Cueva de Terra Fina sobre el nivel rehecho (9/12/2026; Pablo: «Sí, el rehecho»).

Uso (desde la raíz del repo; solo librería estándar):   python tools/vestido_cueva_terra_fina.py

Escribe mundo/datos_nivel/mapas/Cueva_Terrafina_vestido.txt: solo líneas `; atrezo`, `; antorcha` y `; techo`. Lo lee la escena
escenas/CuevaTerraFina.tscn (export `mapa_vestido` de cueva_terrafina_luz.gd). El mapa real (Cueva_Terrafina.txt) NO se toca: es del
generador de mapas y lleva los puzles.

Usa las mismas reglas que el vestido de la prueba (tools/mapa_cueva_terrafina_luz.py: paletas, grupos de plantas, antorchas separadas), con
tres diferencias:
  · la rejilla no se cambia (no se adelgazan muros: movería los puzles);
  · la sala de cada casilla sale de las zonas con nombre del mapa (`; zona … nombre=pz_…`), traducidas a un tema (TEMA_DE_ZONA);
  · no se viste nada en los pasillos de una casilla ni a una casilla de cualquier pieza de puzle (vagonetas, bloques, placas, braseros…).
"""
import importlib.util
import io
import os
import re

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MAPA = os.path.join(RAIZ, "mundo", "datos_nivel", "mapas", "Cueva_Terrafina.txt")
DESTINO = os.path.join(RAIZ, "mundo", "datos_nivel", "mapas", "Cueva_Terrafina_vestido.txt")

# Tema (paleta del vestido de la prueba) de cada zona del mapa rehecho. Lo que no está en ninguna zona con nombre es «galeria».
TEMA_DE_ZONA = {
	"claro_0": "boca",                    # La entrada
	"pz_vagoneta_pista": "mina", "pz_vagoneta_boton": "mina", "pz_barril_muro": "mina",
	"pz_rele_braseros": "santuario", "pz_braseros_premio": "santuario", "pz_braseros_puerta": "santuario",
	"pz_pista_dos_piedras": "santuario",
	"pz_cristal_receptor": "cristales",
	"claro_13": "setas",                  # El claro del tesoro
	"claro_15": "boca",                   # El paso a Bosque_01
}

spec = importlib.util.spec_from_file_location("vestido_prueba", os.path.join(RAIZ, "tools", "mapa_cueva_terrafina_luz.py"))
vp = importlib.util.module_from_spec(spec)
spec.loader.exec_module(vp)


def leer():
	rejilla, notas = [], []
	for linea in io.open(MAPA, encoding="utf-8"):
		linea = linea.rstrip("\n")
		if linea.startswith(";"):
			notas.append(linea)
		elif linea.strip():
			rejilla.append(list(linea))
	ancho = max(len(f) for f in rejilla)
	for f in rejilla:
		f.extend("#" * (ancho - len(f)))
	return rejilla, notas


def main():
	rejilla, notas = leer()
	alto, ancho = len(rejilla), len(rejilla[0])
	# Zonas con nombre -> tema por casilla (la última declarada manda, como en Zonas3D).
	tema = {}
	for n in notas:
		m = re.match(r";\s*zona\s+(\d+),(\d+)\.\.(\d+),(\d+)\s+\S+.*?nombre=(\S+)", n)
		if m and m.group(5) in TEMA_DE_ZONA:
			x0, y0, x1, y1 = (int(m.group(i)) for i in range(1, 5))
			for y in range(y0, y1 + 1):
				for x in range(x0, x1 + 1):
					tema[(x, y)] = TEMA_DE_ZONA[m.group(5)]
	vp.sala_de = lambda x, y: tema.get((x, y), "galeria")
	# Casillas que no se visten: piezas de puzle (y sus `celdas=`), letras T/S y pasillos de una casilla.
	vp.OCUPADAS_ORIGINAL.clear()
	vp.BRASEROS_ORIGINAL.clear()
	vp.HEROES.clear()
	# 12/12 (piezas de Meshy del pasadizo, herramientas/separar_pasadizo_cueva.py): un arco en cada salida, contra la pared que tiene al lado. La que va a un bosque,
	# el arco de peñas con musgo; la otra (Terra Fina), el arco de ladrillo de los Mouros. Solo aspecto.
	for n in notas:
		t = n.lstrip(";").split()
		if len(t) >= 5 and t[0] == "pieza" and t[2] == "salida":
			x, y = int(t[3]), int(t[4])
			for dx, dy, giro in ((0, -1, 0.0), (-1, 0, 90.0), (0, 1, 180.0), (1, 0, 270.0)):
				if not (0 <= x + dx < ancho and 0 <= y + dy < alto) or rejilla[y + dy][x + dx] in "# ":
					vp.HEROES.append(("arco_penas_musgo" if "bosque" in n.lower() else "arco_moura_ladrillo", x, y, {"giro": giro, "dx": dx * 0.9, "dz": dy * 0.9, "sin_cuerpo": "si"}))
					break
	for n in notas:
		t = n.lstrip(";").split()
		if len(t) >= 5 and t[0] == "pieza" and t[3].lstrip("-").isdigit() and t[4].lstrip("-").isdigit():
			vp.OCUPADAS_ORIGINAL.add((int(t[3]), int(t[4])))
			if t[2] == "brasero":
				vp.BRASEROS_ORIGINAL.add((int(t[3]), int(t[4])))
			for k in t[5:]:
				if k.startswith("celdas="):
					for a, b in re.findall(r"(\d+),(\d+)", k):
						vp.OCUPADAS_ORIGINAL.add((int(a), int(b)))
	suelo = lambda x, y: 0 <= x < ancho and 0 <= y < alto and rejilla[y][x] != "#" and rejilla[y][x] != " "
	pasillos = 0
	for y in range(alto):
		for x in range(ancho):
			if rejilla[y][x] in "TS":
				vp.OCUPADAS_ORIGINAL.add((x, y))
			elif suelo(x, y) and ((not suelo(x - 1, y) and not suelo(x + 1, y)) or (not suelo(x, y - 1) and not suelo(x, y + 1))):
				vp.OCUPADAS_ORIGINAL.add((x, y))
				pasillos += 1
	print("zonas con tema:", len(set(tema.values())), "· casillas en pasillo de 1:", pasillos, "· piezas de puzle y letras:", len(vp.OCUPADAS_ORIGINAL) - pasillos)
	salida = [
		"; VESTIDO de la escena completa de la Cueva de Terra Fina (9/12/2026). Lo GENERA tools/vestido_cueva_terra_fina.py: cambiar allí y volver a lanzar.",
		"; Lo lee escenas/CuevaTerraFina.tscn (cueva_terrafina_luz.gd, `mapa_vestido`). El mapa del nivel es Cueva_Terrafina.txt y no se toca.",
		";",
		"; --- techo de sombra (solo lo usan las luces con techo) ---",
		"; techo -12 -12 %d %d alto=9 bruma=0.08 polvo=d8c8a8" % (ancho + 11, alto + 11),
		";",
	]
	salida.extend(vp.vestir(rejilla))
	io.open(DESTINO, "w", encoding="utf-8", newline="\n").write("\n".join(salida) + "\n")
	print("escrito", DESTINO)


if __name__ == "__main__":
	main()
