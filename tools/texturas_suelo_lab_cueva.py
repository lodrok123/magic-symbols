"""Texturas de prueba para el LABORATORIO DE SUELO de la Cueva de Terra Fina (4/12/2026, pruebas 10-12 y 22 del plan de Pablo).

Uso (desde la raíz del repo; numpy y Pillow):   python tools/texturas_suelo_lab_cueva.py

Todas se repiten sin costura (ruido y Voronoi en un toro). Se guardan en escala de grises (el shader las tiñe con el color de la prueba)
con su mapa de normales, en arte/lostcave/texturas/lab/ (fuera de git, como el resto de texturas de la cueva):
    lajas      grandes lajas irregulares con juntas finas y canto biselado            (prueba 10)
    continua   roca casi continua: tono suave y pocas grietas largas                    (prueba 11)
    erosionada piedra redondeada, «almohadas» sin aristas                               (prueba 12)
    grava      cantos pequeños redondeados, para el pie de las paredes                  (prueba 22)
"""
import os
import numpy as np
from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DESTINO = os.path.join(RAIZ, "arte", "lostcave", "texturas", "lab")
N = 1024
rng = np.random.default_rng(20261204)


def ruido(escala_px, semilla):
	"""Ruido suave que se repite: ruido blanco filtrado con una gaussiana en frecuencia (periódico por construcción). Devuelve 0..1."""
	r = np.random.default_rng(semilla).standard_normal((N, N))
	f = np.fft.fftfreq(N)
	fx, fy = np.meshgrid(f, f)
	g = np.exp(-(fx ** 2 + fy ** 2) * (np.pi * escala_px) ** 2)
	o = np.real(np.fft.ifft2(np.fft.fft2(r) * g))
	o = (o - o.min()) / (o.max() - o.min() + 1e-9)
	return o


def voronoi(n_celdas, semilla, deform=0.0):
	"""F1, F2 (en fracciones del lado) e id de celda, en un toro. `deform` tuerce las juntas con ruido."""
	r = np.random.default_rng(semilla)
	pts = r.random((n_celdas, 2))
	ys, xs = np.mgrid[0:N, 0:N] / N
	if deform > 0:
		xs = xs + (ruido(90, semilla + 1) - 0.5) * deform
		ys = ys + (ruido(90, semilla + 2) - 0.5) * deform
	f1 = np.full((N, N), 9.0)
	f2 = np.full((N, N), 9.0)
	ide = np.zeros((N, N), dtype=np.int32)
	for i, (px, py) in enumerate(pts):
		dx = np.abs(xs - px)
		dx = np.minimum(dx, 1 - np.abs(dx))
		dy = np.abs(ys - py)
		dy = np.minimum(dy, 1 - np.abs(dy))
		d = np.sqrt(dx * dx + dy * dy)
		menor = d < f1
		f2 = np.where(menor, f1, np.minimum(f2, d))
		ide = np.where(menor, i, ide)
		f1 = np.where(menor, d, f1)
	return f1, f2, ide


def normales(alto, fuerza):
	gx = (np.roll(alto, -1, axis=1) - np.roll(alto, 1, axis=1)) * fuerza
	gy = (np.roll(alto, -1, axis=0) - np.roll(alto, 1, axis=0)) * fuerza
	n = np.dstack([-gx, gy, np.ones_like(alto)])        # convención OpenGL (la de Godot): Y hacia arriba en la imagen = +V
	n /= np.linalg.norm(n, axis=2, keepdims=True)
	return ((n * 0.5 + 0.5) * 255).astype(np.uint8)


def guardar(nombre, luma, alto, fuerza_normal):
	os.makedirs(DESTINO, exist_ok=True)
	Image.fromarray((np.clip(luma, 0, 1) * 255).astype(np.uint8), "L").convert("RGB").save(os.path.join(DESTINO, nombre + ".png"))
	Image.fromarray(normales(alto, fuerza_normal), "RGB").save(os.path.join(DESTINO, nombre + "_n.png"))
	print("escrito", nombre)


# --- 10 · lajas: ~7 lajas por repetición, juntas finas, canto biselado, cada laja con su tono ---
f1, f2, ide = voronoi(7, 10, deform=0.05)
junta = f2 - f1
canto = np.clip(junta / 0.035, 0, 1) ** 0.6
tono_laja = np.random.default_rng(11).uniform(-0.06, 0.06, 7)[ide]
grano = ruido(6, 12) - 0.5
luma = 0.80 + tono_laja + grano * 0.06 - (1 - canto) * 0.38
alto = canto * 1.0 + tono_laja * 2 + grano * 0.05
guardar("lajas", luma, alto, 22.0)

# --- 11 · continua: tono casi liso, pocas grietas largas (juntas de un Voronoi grande, solo donde el ruido lo deja) ---
f1, f2, _ = voronoi(4, 20, deform=0.12)
grieta = np.clip((f2 - f1) / 0.012, 0, 1)
visible = np.clip((ruido(120, 21) - 0.45) * 4, 0, 1)        # la grieta solo aparece en parte de su recorrido
grieta = 1 - (1 - grieta) * visible
suave = ruido(150, 22) - 0.5
luma = 0.82 + suave * 0.10 - (1 - grieta) * 0.30
alto = suave * 0.6 + grieta * 0.5
guardar("continua", luma, alto, 14.0)

# --- 12 · erosionada: almohadas redondeadas (perfil circular sobre F1/F2), sin aristas, con hoyuelos suaves ---
f1, f2, ide = voronoi(9, 30, deform=0.08)
borde = np.clip((f2 - f1) / 0.09, 0, 1)
almohada = np.sqrt(1 - (1 - borde) ** 2)                     # perfil de cuarto de círculo: canto redondo, sin filo
hoyos = ruido(18, 31)
tono = np.random.default_rng(32).uniform(-0.04, 0.04, 9)[ide]
luma = 0.70 + almohada * 0.16 + tono + (hoyos - 0.5) * 0.05
alto = almohada * 1.0 + (hoyos - 0.5) * 0.12
guardar("erosionada", luma, alto, 16.0)

# --- ruido suave (máscaras de musgo, humedad, ondulación) ---
r = ruido(70, 50) * 0.7 + ruido(22, 51) * 0.3
r = (r - r.min()) / (r.max() - r.min())
Image.fromarray((r * 255).astype(np.uint8), "L").convert("RGB").save(os.path.join(DESTINO, "ruido.png"))
print("escrito ruido")

# --- 22 · grava: muchos cantos pequeños y redondos ---
f1, f2, ide = voronoi(220, 40, deform=0.0)
canto = np.clip((f2 - f1) / 0.02, 0, 1)
bola = np.sqrt(np.clip(canto, 0, 1))
tono = np.random.default_rng(41).uniform(-0.12, 0.12, 220)[ide]
luma = 0.55 + bola * 0.25 + tono
alto = bola
guardar("grava", luma, alto, 10.0)
