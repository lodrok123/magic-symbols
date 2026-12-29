"""Copia JUGABLE de la Cueva de Terra Fina con el concepto de GRAFOS (29/12/2026; Pablo: «si, monta la copia jugable de la cueva»).

Uso (desde la raíz del repo; solo librería estándar):   python tools/montar_cueva_concepto.py [concepto.json]

Lee el concepto (herramientas/generador_mapas/conceptos/Cueva_Terrafina.json) y el nivel de la ruta (Cueva_Terrafina.txt, de donde copia la arena del Xigantón)
y escribe CuevaTerrafinaConcepto01.txt y su vestido. El nivel de la ruta NO se toca.

Qué cambia respecto a lo que saca el generador:
  · la arena del Xigantón es la del juego (redonda, charcas, columnas, braseros, jefe de verdad y presentación), EN ESPEJO: aquí se entra por el este;
  · el elemental da el tercer hueco de glifo al caer y no hay cofre; la puerta del norte se abre entonces;
  · las raíces del haz usan la misma ventana (0.3) que la sala validada en el juego;
  · sin salida de vuelta a TerraFina, como el nivel de la ruta.
Las casillas de la arena van con ESTE plano (semilla 133): si el concepto cambia de sitio las salas, el script lo dice y no escribe nada.
"""
import importlib.util
import io
import json
import os
import re
import sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MAPAS = os.path.join(RAIZ, "mundo", "datos_nivel", "mapas")
NIVEL = "CuevaTerrafinaConcepto01"
RUTA = os.path.join(MAPAS, "Cueva_Terrafina.txt")
DESTINO = os.path.join(MAPAS, NIVEL + ".txt")
VESTIDO = os.path.join(MAPAS, NIVEL + "_vestido.txt")
FLAG = NIVEL.lower() + "."

# La arena: casilla (x, y) del nivel de la ruta -> (91 - x, y + 18) de la copia.
ARENA_RUTA = (71, 3, 80, 12)
A = lambda x, y: (91 - x, y + 18)
SALA_JEFE = "camara 11,20..20,29"           # donde el concepto pone la sala del jefe

TEMAS = {
	"claro_0": "boca", "pz_vagoneta_boton": "mina", "pz_barril_muro": "mina", "pz_vagoneta_pista": "mina", "pz_braseros_puerta": "santuario",
	"pz_lf_secreto_sombras": "santuario", "pz_pista_dos_piedras": "santuario", "pz_piedra_premio": "santuario", "pz_qe_galeria_cortada": "mina",
	"claro_24": "boca", "pz_muro_raices_dos": "setas",
}
# Salas que ya traen su propio decorado en el mapa: el vestido no les pone nada.
VESTIDAS = [(13, 69, 26, 74), (23, 43, 31, 47)]


def partir(texto):
	filas, lineas = [], []
	for l in texto:
		l = l.rstrip("\r\n")
		if l.startswith(";"):
			lineas.append(l)
		elif l.strip():
			filas.append(list(l))
	return filas, lineas


def leer(ruta):
	return partir(io.open(ruta, encoding="utf-8"))


def pasar(par):
	x, y = (int(n) for n in par.split(","))
	return "%d,%d" % A(x, y)


def arena():
	"""Las líneas de la arena del nivel de la ruta, con las casillas en espejo. Sin su cofre: el premio es el hueco, y lo suelta el jefe."""
	res = []
	for l in leer(RUTA)[1]:
		t = l.lstrip(";").split()
		if len(t) < 4 or t[0] not in ("pieza", "puzle") or not t[1].startswith("jefe1") or t[1] == "jefe1_cofre":
			continue
		if t[0] == "pieza":
			t[3], t[4] = (str(n) for n in A(int(t[3]), int(t[4])))
			for i, k in enumerate(t):
				if k.startswith("cierra="):
					t[i] = "cierra=" + "+".join(pasar(p) for p in k[7:].split("+"))
				elif k.startswith("de="):
					x0, y0, x1, y1 = ARENA_RUTA
					t[i] = "de=%d,%d..%d,%d" % (A(x1, y0) + A(x0, y1))
		res.append("; " + " ".join(t))
	return res


def montar(concepto):
	j = json.load(io.open(concepto, encoding="utf-8"))
	filas, lineas = partir(j["mapa_txt"])
	if "; " + SALA_JEFE not in lineas or "".join(filas[26][20:23]) != ".g.":
		sys.exit("El concepto ha cambiado de sitio la sala del jefe: hay que recolocar la arena (constantes de este script). No se ha escrito nada.")
	# Plano: la sala del jefe fuera y la arena del juego en su sitio, una casilla más abajo; al norte, el paso a la sala de la salida.
	ruta_f = leer(RUTA)[0]
	for y in range(19, 31):
		for x in range(11, 21):
			filas[y][x] = "#"
	x0, y0, x1, y1 = ARENA_RUTA
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			nx, ny = A(x, y)
			filas[ny][nx] = ruta_f[y][x]
	filas[20][15] = "."
	filas[19][15] = "g"
	filas[25][21] = "g"                          # la boca, de dos casillas, como en el juego
	filas[26][21] = "g"
	res = []
	for l in lineas:
		t = l.lstrip(";").split()
		cl = t[0] if t else ""
		if cl in ("pieza", "puzle") and (t[1].startswith("jefe1") or t[1] in ("a_salida_1", "jarron_s23_1", "brasero_s23_1", "resuelve_jefe1")):
			continue
		if l.startswith(";  GENERADO"):
			l = "; HECHO A MANO sobre el concepto de GRAFOS por tools/montar_cueva_concepto.py (cambiar allí y volver a lanzar). Copia para jugar: no está en la ruta."
		elif l.startswith(";  este archivo") or "salas," in l and "puertas," in l:
			continue
		elif cl == "generador":
			l = l.replace('"nombre":"Cueva_Terrafina"', '"nombre":"%s"' % NIVEL)
		elif cl == "camara" and l == "; " + SALA_JEFE:
			l = "; camara 11,21..20,30"
		elif "claro_23" in l:
			l = "; zona 11,21..20,30 cueva mezcla=0.5 nombre=claro_23 rotulo=La_guarida_del_Xigantón tema=mina"
		elif cl == "pieza" and "rebrota=raices_vena" in l:
			l = re.sub(r"ventana=\S+", "ventana=0.3", l)
		elif cl == "pieza" and t[1] == "a_salida_2":
			l = "; pieza a_salida_2 salida 14 13 a=Bosque01Prototipo01:inicio"
		elif cl == "pieza" and t[1] == "llegada_m1":
			l = "; pieza llegada_m1 entrada 14 15"
		res.append(l)
	res.append("; La arena del Xigantón, copiada del nivel de la ruta en espejo (aquí se entra por el este). Al caer suelta el tercer hueco de glifo (botin_tablas.tsv): sin cofre.")
	res.extend(arena())
	res = [l if l.startswith("; generador") else l.replace("cueva_terrafina.", FLAG) for l in res]
	return filas, res


def vestir(filas, lineas):
	"""El vestido de la escena, con las reglas de tools/vestido_cueva_terra_fina.py sobre este mapa."""
	spec = importlib.util.spec_from_file_location("vestido_tf", os.path.join(RAIZ, "tools", "vestido_cueva_terra_fina.py"))
	v = importlib.util.module_from_spec(spec)
	spec.loader.exec_module(v)
	v.MAPA, v.DESTINO, v.TEMA_DE_ZONA = DESTINO, VESTIDO, TEMAS
	v.main()
	res = []
	for l in io.open(VESTIDO, encoding="utf-8"):
		t = l.lstrip(";").split()
		if len(t) > 3 and t[0] == "atrezo" and any(a <= int(t[2]) <= c and b <= int(t[3]) <= d for a, b, c, d in VESTIDAS):
			continue
		res.append(l)
	res[0] = "; VESTIDO de la copia jugable del concepto (%s). Lo GENERA tools/montar_cueva_concepto.py: cambiar allí y volver a lanzar.\n" % NIVEL
	res[1] = "; Lo lee escenas/Prueba%s.tscn. El mapa es %s.txt.\n" % (NIVEL, NIVEL)
	res.append("; atrezo calca_espiral_suelo 23 33 dx=1.15 dz=0.00\n")
	io.open(VESTIDO, "w", encoding="utf-8", newline="\n").write("".join(res))


if __name__ == "__main__":
	f, l = montar(sys.argv[1] if len(sys.argv) > 1 else os.path.join(RAIZ, "herramientas", "generador_mapas", "conceptos", "Cueva_Terrafina.json"))
	io.open(DESTINO, "w", encoding="utf-8", newline="\n").write("\n".join(["".join(x) for x in f] + l) + "\n")
	print("escrito", DESTINO)
	vestir(f, l)
