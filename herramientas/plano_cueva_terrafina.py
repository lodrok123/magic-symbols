# Plano legible de Cueva_Terrafina (7/12/2026): el mapa del generador con cada sala coloreada por su papel en el recorrido
# (pasillo principal, puzle que abre el paso, ramal con premio) y su nombre. Lee el .txt y la receta; las salas salen de las líneas `; camara`
# (una por sala, en el orden de los nodos de la receta y luego los pasillos que añade el plano).
# Uso: python herramientas/plano_cueva_terrafina.py <salida.png>
import json, sys
from PIL import Image, ImageDraw, ImageFont

R = r"E:\magic-symbols"
mapa = open(R + r"\mundo\datos_nivel\mapas\Cueva_Terrafina.txt", encoding="utf-8").read().split("\n")
receta = json.load(open(R + r"\herramientas\generador_mapas\recetas\cueva_terrafina.json", encoding="utf-8"))
filas = [l for l in mapa if l and not l.startswith(";")]
camaras = []
for l in mapa:
	if l.startswith("; camara "):
		a, b = l[9:].split("..")
		x0, y0 = map(int, a.split(","))
		x1, y1 = map(int, b.split(","))
		camaras.append((x0, y0, x1, y1))
PRINCIPAL = {"boca", "pas1", "galeria", "pas2", "pas3", "linea", "fin", "salida"}
ABRE = {"p1", "p2", "p3", "p4"}
COLOR = {"principal": (92, 112, 130), "abre": (214, 128, 58), "ramal": (88, 160, 110), "pasillo": (70, 84, 98)}
C = 22
W, H = len(filas[0]), len(filas)
img = Image.new("RGB", (W * C, H * C + 150), (24, 26, 30))
d = ImageDraw.Draw(img)
try:
	f = ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", 17)
	fb = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 22)
except OSError:
	f = fb = ImageFont.load_default()
for y, fila in enumerate(filas):
	for x, ch in enumerate(fila):
		if ch != "#":
			d.rectangle([x * C, y * C, x * C + C - 1, y * C + C - 1], fill=(48, 54, 60))
nodos = receta["nodos"]
for i, cam in enumerate(camaras):
	x0, y0, x1, y1 = cam
	if i < len(nodos):
		nd = nodos[i]
		papel = "abre" if nd["id"] in ABRE else ("principal" if nd["id"] in PRINCIPAL else "ramal")
		if nd["tipo"] == "pasillo":
			papel = "pasillo"
	else:
		nd, papel = None, "pasillo"
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if 0 <= y < H and 0 <= x < W and filas[y][x] != "#":
				d.rectangle([x * C, y * C, x * C + C - 1, y * C + C - 1], fill=COLOR[papel])
	if nd is not None and nd["tipo"] != "pasillo":
		t = nd.get("titulo") or nd.get("plantilla") or nd["id"]
		cx, cy = (x0 + x1 + 1) * C / 2, (y0 + y1 + 1) * C / 2
		bb = d.textbbox((0, 0), t, font=f)
		tw = bb[2] - bb[0]
		d.rectangle([cx - tw / 2 - 5, cy - 13, cx + tw / 2 + 5, cy + 13], fill=(16, 18, 22))
		d.text((cx - tw / 2, cy - 11), t, font=f, fill=(240, 236, 226))
for l in mapa:
	if l.startswith("; pieza "):
		t = l.split()
		if t[3] in ("puerta",):
			x, y = int(t[4]), int(t[5])
			d.rectangle([x * C + 3, y * C + 3, x * C + C - 4, y * C + C - 4], fill=(230, 70, 60))
		if t[3] == "cofre":
			x, y = int(t[4]), int(t[5])
			leg = "legendario" in l
			d.ellipse([x * C + 4, y * C + 4, x * C + C - 4, y * C + C - 4], fill=(240, 200, 80) if leg else (200, 170, 110))
		if t[3] == "gatopedro":
			x, y = int(t[4]), int(t[5])
			d.polygon([(x * C + C / 2, y * C + 3), (x * C + C - 3, y * C + C - 3), (x * C + 3, y * C + C - 3)], fill=(170, 90, 200))
y = H * C + 14
d.text((14, y), "Cueva de Terra Fina · pasillo con ramales (semilla 2)", font=fb, fill=(240, 220, 170))
ley = [("principal", "camino principal"), ("abre", "puzle que abre el paso"), ("ramal", "ramal con premio"), ("pasillo", "pasillo")]
x = 14
for k, txt in ley:
	d.rectangle([x, y + 44, x + 22, y + 66], fill=COLOR[k])
	d.text((x + 30, y + 44), txt, font=f, fill=(225, 225, 225))
	x += 60 + int(d.textlength(txt, font=f))
d.rectangle([x, y + 47, x + 16, y + 63], fill=(230, 70, 60)); d.text((x + 24, y + 44), "puerta que abre su puzle", font=f, fill=(225, 225, 225)); x += 230
d.ellipse([x, y + 47, x + 16, y + 63], fill=(240, 200, 80)); d.text((x + 24, y + 44), "cofre legendario", font=f, fill=(225, 225, 225)); x += 180
d.polygon([(x + 8, y + 46), (x + 16, y + 63), (x, y + 63)], fill=(170, 90, 200)); d.text((x + 24, y + 44), "gatopedro", font=f, fill=(225, 225, 225))
d.text((14, y + 84), "Entrada abajo a la izquierda (Monte Sumicio) · salida arriba a la derecha (Bosque_01)", font=f, fill=(190, 190, 190))
img.save(sys.argv[1])
print("ok", img.size)
