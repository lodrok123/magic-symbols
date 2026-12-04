"""Láminas MARCADAS del suelo de la Cueva de Terra Fina (4/12/2026). Pablo: «no entiendo las láminas… rehazlas y que se distinga qué has
cambiado; también una lámina donde integres todo y otra inicial de donde hemos partido».

Uso (numpy, scipy y Pillow):
    python tools/laminas_suelo_marcadas.py <carpeta con prueba_NN_<vista>.png> <carpeta de salida>
Las fotos salen de herramientas/captura_cueva_suelo_lab.gd en modo «limpio» (sin rótulo y sin titileo de las luces).

Cada paso se compara con el ANTERIOR: lo que cambia se rodea con un contorno amarillo (y un velo amarillo suave dentro). Se ignoran el agua
(se mueve sola) y las motas sueltas (luciérnagas, chispas). Salen:
    01_partida_43.png              de dónde partimos (la finalista 43 que elegiste), sin marcas
    02..07_paso_N_<…>.png          cada paso, con lo nuevo marcado
    08_todo_integrado_51.png       el resultado con todo, sin marcas
    09_todo_frente_a_partida.png   el resultado con todo lo que cambia respecto a la 43 marcado
"""
import os
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

ENT, SAL = sys.argv[1], sys.argv[2]
os.makedirs(SAL, exist_ok=True)
VISTAS = [("charca", "Charca de cristales (vista de juego)"), ("galeria", "Galería con antorcha (vista de juego)"), ("cerca", "Charca, de cerca")]
PASOS = [
	(43, "Partida · suelo 43 «Tierra de cuento clara»", "La finalista que elegiste, tal cual. Es la base de todo lo demás."),
	(46, "Paso 1 · Pie de las paredes", "Tierra más oscura y grano de grava al pie de los muros (más ancha en rincones) y fragmentos de piedra, más en los rincones."),
	(47, "Paso 2 · Objetos asentados", "Sombra de contacto suave bajo cada objeto y sombras de contacto más marcadas; rocas grandes algo hundidas."),
	(48, "Paso 3 · Zonas amplias de variación", "Paso central más claro y liso, rincones junto al agua más oscuros, depósitos grandes de tierra más cálida."),
	(49, "Paso 4 · Orilla del agua", "Franja húmeda estrecha e irregular junto al agua, y piedras medio metidas en el agua."),
	(50, "Paso 5 · Suelo bajo las plantas", "Tierra húmeda y algo de musgo bajo las plantas, extendiéndose un poco alrededor."),
	(51, "Paso 6 · Lajas semienterradas", "Grupos de lajas planas hundidas junto a algunas paredes: una grande o mediana y dos o tres pequeñas."),
]
# Serie «b» (tercera ronda): python tools/laminas_suelo_marcadas.py <entrada> <salida> b
SERIE = sys.argv[3] if len(sys.argv) > 3 else "a"
if SERIE == "b":
	PASOS = [
		PASOS[0],
		(52, "Comparación 1 · Contactos corregidos y lajas más enterradas",
			"Sombra solo en la base de cada objeto, con su forma y caída rápida (nada en lo diminuto); lajas inclinadas que solo asoman en parte."),
		(53, "Comparación 2 · + acumulaciones pardas estrechas junto a algunos muros",
			"Tierra parda cercana al suelo, la mitad de ancha, solo en algunos tramos, con fragmentos pegados a la roca (no la mancha negra de antes)."),
		(54, "Comparación 3 · + humedad y musgo en tres lugares concretos",
			"Un rincón de la charca, la orilla y una grieta junto al pozo de la galería: tierra húmeda, musgo a parches y plantas que nacen dentro."),
		(55, "Extra · + orilla interrumpida y rocas en el canto del agua",
			"Franja húmeda que cambia de ancho y se corta, y rocas medio metidas en el agua que rompen el canto azul vertical."),
	]
if SERIE == "c":
	# Cuarta ronda: la orilla. Cada entrada: (n, título, texto, prueba con la que se compara).
	PASOS = [
		(55, "Partida · prueba 55", "La 55 tal cual: orilla a tramos (dejaba manchas casi negras) y rocas de canto en el borde.", None),
		(56, "Orilla continua y suave + piedras tumbadas", "Oscurecimiento continuo y moderado desde el agua (se ve la textura, sin islas negras); piedras tumbadas y hundidas, en parte bajo el agua.", 55),
		(57, "Opción A · escalón de roca en un tramo del canto", "Dos losas bajo el agua (0,2 y 0,45 u): una repisa somera tapa la pared vertical en ese tramo.", 56),
		(58, "Opción B · rampa de roca en el mismo tramo", "Una laja grande que baja inclinada (11°) desde el borde hacia el fondo: pendiente tendida bajo el agua.", 56),
	]
ULTIMA = PASOS[-1][0]
ANCHO_FOTO = 860
ALTO_FOTO = int(ANCHO_FOTO * 720 / 1280)
F_TIT = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 46)
F_TXT = ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", 28)
F_PIE = ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", 24)
AMARILLO = np.array([255, 214, 0], dtype=np.float32)


def cargar(n, vista):
	return np.asarray(Image.open(os.path.join(ENT, "prueba_%02d_%s.png" % (n, vista))).convert("RGB"), dtype=np.float32) / 255.0


def agua(img):
	r, g, b = img[..., 0], img[..., 1], img[..., 2]
	return (b > 0.35) & (b > r + 0.18) & (g > r + 0.05)


def cambios(antes, despues):
	d = np.abs(despues - antes).max(axis=2)
	# Los cambios suaves (zonas amplias, suelo bajo las plantas) son de pocos tonos pero en mucha superficie: se mira la diferencia media de la
	# zona (desenfocada) además de la de cada píxel.
	m = (d > 0.045) | (ndimage.gaussian_filter(d, 4) > 0.018)
	m &= ~ndimage.binary_dilation(agua(antes) | agua(despues), iterations=4)
	# fuera también la jugadora (la cámara la sigue: está en el centro y se mueve con la animación de reposo) y las llamas (partículas)
	h, w = d.shape
	yy, xx = np.mgrid[0:h, 0:w]
	m &= ((xx - w / 2) ** 2 + (yy - h / 2) ** 2) > (h * 0.075) ** 2
	llama = lambda im: (im[..., 0] > 0.8) & (im[..., 1] > 0.4) & (im[..., 2] < 0.45)
	m &= ~ndimage.binary_dilation(llama(antes) | llama(despues), iterations=12)
	m = ndimage.binary_opening(m, iterations=2)                   # fuera motas
	m = ndimage.binary_closing(m, iterations=6)                   # junta lo cercano
	etiq, n = ndimage.label(m)
	if n:
		tam = ndimage.sum(m, etiq, range(1, n + 1))
		m = np.isin(etiq, 1 + np.nonzero(tam >= 120)[0])         # fuera manchas diminutas
	return ndimage.binary_fill_holes(m)                           # sin agujeros (el de la jugadora, objetos que no cambian dentro de una zona)


def marcar(img, m):
	o = img.copy()
	if m.any():
		o[m] = o[m] * 0.92 + AMARILLO / 255.0 * 0.08
		borde = ndimage.binary_dilation(m, iterations=4) & ~m
		o[borde] = AMARILLO / 255.0
	return o


def a_pil(arr):
	return Image.fromarray((np.clip(arr, 0, 1) * 255).astype(np.uint8)).resize((ANCHO_FOTO, ALTO_FOTO), Image.LANCZOS)


def lamina(fotos, titulo, texto, nombre, nota):
	margen = 24
	cab = 150
	pie = 60
	w = margen + len(fotos) * (ANCHO_FOTO + margen)
	h = cab + 40 + ALTO_FOTO + pie
	lam = Image.new("RGB", (w, h), (18, 18, 22))
	dr = ImageDraw.Draw(lam)
	dr.text((margen, 18), titulo, font=F_TIT, fill=(255, 240, 210))
	dr.text((margen, 84), texto, font=F_TXT, fill=(215, 215, 220))
	for k, (img, sub) in enumerate(fotos):
		x = margen + k * (ANCHO_FOTO + margen)
		dr.text((x, cab + 2), sub, font=F_PIE, fill=(190, 190, 200))
		lam.paste(img, (x, cab + 40))
	dr.text((margen, cab + 40 + ALTO_FOTO + 14), nota, font=F_PIE, fill=(255, 214, 0) if "amarillo" in nota else (160, 160, 170))
	lam.save(os.path.join(SAL, nombre))
	print("escrito", nombre)


SIN = "Sin marcas."
MARCA = "Contorno amarillo = lo que ha cambiado respecto al paso anterior (el tinte amarillo es solo la marca; el agua, la jugadora y las llamas se ignoran: se mueven solas)."
def cambios_bajo_agua(antes, despues):
	"""Para lo que cambia DENTRO del agua (escalón, rampa): no se excluye el agua; umbral alto y solo las manchas grandes (el oleaje deja ruido fino)."""
	d = ndimage.gaussian_filter(np.abs(despues - antes).max(axis=2), 3)
	m = d > 0.05
	m = ndimage.binary_opening(m, iterations=3)
	etiq, n = ndimage.label(m)
	if n:
		tam = ndimage.sum(m, etiq, range(1, n + 1))
		m = np.isin(etiq, 1 + np.nonzero(tam >= 2500)[0])
	return ndimage.binary_fill_holes(ndimage.binary_closing(m, iterations=6))


if SERIE == "d":
	# Rampas en varios tramos (Pablo elige la 58): partida 56, la 59 marcada frente a la 56 y la 59 sin marcas.
	lamina([(a_pil(cargar(56, v)), t) for v, t in VISTAS], "Partida · prueba 56", "Orilla continua y suave y piedras tumbadas; el canto azul, tal cual.",
		"01_partida_56.png", SIN)
	lamina([(a_pil(marcar(cargar(59, v), cambios(cargar(56, v), cargar(59, v)) | cambios_bajo_agua(cargar(56, v), cargar(59, v)))), t) for v, t in VISTAS],
		"Rampas de roca en varios tramos de la orilla", "Lo elegido (la rampa de la 58) repartido por la orilla: una laja que baja bajo el agua cada pocos metros; corta donde la charca es estrecha.",
		"02_rampas_marcadas.png", "Contorno amarillo = lo que ha cambiado respecto a la 56 (incluye algo de oleaje: lo nuevo está bajo el agua).")
	lamina([(a_pil(cargar(59, v)), t) for v, t in VISTAS], "Resultado · prueba 59", "Suelo 43 con todas las capas, la orilla suave y las rampas.", "03_resultado_59.png", SIN)
	sys.exit(0)

if SERIE == "c":
	lamina([(a_pil(cargar(55, v)), t) for v, t in VISTAS], PASOS[0][1], PASOS[0][2], "01_partida_55.png", SIN)
	for i in range(1, len(PASOS)):
		n, tit, txt, base = PASOS[i]
		fotos = []
		for v, t in VISTAS:
			a, b = cargar(base, v), cargar(n, v)
			m = cambios(a, b) | (cambios_bajo_agua(a, b) if n in (57, 58) else False)
			fotos.append((a_pil(marcar(b, m)), t))
		lamina(fotos, tit, txt, "%02d_prueba_%d.png" % (i + 1, n), "Contorno amarillo = lo que ha cambiado respecto a la prueba %d." % base)
	# el tramo del canto, de cerca y sin marcas: actual, escalón, rampa
	recorte = (0, 150, 800, 720)
	fotos = []
	for n, t in [(56, "Canto actual (56)"), (57, "Opción A · escalón de roca (57)"), (58, "Opción B · rampa de roca (58)")]:
		im = Image.open(os.path.join(ENT, "prueba_%02d_cerca.png" % n)).convert("RGB").crop(recorte).resize((ANCHO_FOTO, int(ANCHO_FOTO * 570 / 800)), Image.LANCZOS)
		fotos.append((im, t))
	ALTO_FOTO = int(ANCHO_FOTO * 570 / 800)
	lamina(fotos, "El canto del agua, de cerca", "El mismo tramo de la charca: el borde de ahora, con un escalón de roca bajo el agua y con una rampa.", "05_canto_comparado.png", SIN)
	sys.exit(0)

# 01 partida
lamina([(a_pil(cargar(43, v)), t) for v, t in VISTAS], PASOS[0][1], PASOS[0][2], "01_partida_43.png", SIN)
# 02-07 pasos
for i in range(1, len(PASOS)):
	n, tit, txt = PASOS[i]
	prev = PASOS[i - 1][0]
	fotos = []
	total = 0
	for v, t in VISTAS:
		a, b = cargar(prev, v), cargar(n, v)
		m = cambios(a, b)
		total += int(m.sum())
		fotos.append((a_pil(marcar(b, m)), t))
	nombre = ("%02d_comparacion_%d.png" if SERIE == "b" else "%02d_paso_%d.png") % (i + 1, i)
	lamina(fotos, tit, txt, nombre, MARCA)
	print("   píxeles marcados:", total)
# todo integrado y frente a la partida
k = len(PASOS) + 1
lamina([(a_pil(cargar(ULTIMA, v)), t) for v, t in VISTAS], "Todo integrado · prueba %d" % ULTIMA,
	" · ".join(p[1].split("·")[-1].strip().lstrip("+ ") for p in PASOS[1:]), "%02d_todo_integrado_%d.png" % (k, ULTIMA), SIN)
lamina([(a_pil(marcar(cargar(ULTIMA, v), cambios(cargar(43, v), cargar(ULTIMA, v)))), t) for v, t in VISTAS], "Todo integrado frente a la partida",
	"Lo marcado es todo lo que ha cambiado desde la 43.", "%02d_todo_frente_a_partida.png" % (k + 1),
	"Contorno amarillo = lo que ha cambiado respecto a la 43 (el agua, la jugadora y las llamas se ignoran: se mueven solas).")
