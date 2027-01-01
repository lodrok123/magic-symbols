#!/usr/bin/env python3
# Hoja de texturas del TÚNEL DE LOS CUSTODIOS (lámina 37 de Terra-Fina.pdf): color y relieve, hechos por código (numpy + Pillow).
#   python arte/tunel_custodios/hacer_texturas.py
# Reparto de la hoja (1024 x 1024, de arriba abajo): 0-639 piedra lisa · 640-831 trenzado celta (se repite a lo ancho) · 832-1023 bronce (0-511), trisquel (512-703), espiral (704-895).
import hashlib
import os
import numpy as np
from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
N = 1024


def ruido(h, w, exp, semilla):
	r = np.random.default_rng(semilla)
	fy, fx = np.fft.fftfreq(h)[:, None] * h / N, np.fft.fftfreq(w)[None, :] * w / N
	f = np.hypot(fy * N / h, fx * N / w)
	f[0, 0] = 1
	n = np.real(np.fft.ifft2(np.fft.fft2(r.standard_normal((h, w))) / f ** exp))
	return (n - n.mean()) / n.std()


def suave(a, b, x):
	t = np.clip((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)


def piedra(h, w, s):
	"""Piedra pintada: manchas grandes, picado del cincel y alguna muesca."""
	manchas = ruido(h, w, 1.7, s)
	grano = ruido(h, w, 0.7, s + 1)
	picado = suave(1.1, 2.2, ruido(h, w, 1.15, s + 2))
	alto = 0.16 * manchas + 0.045 * grano - 0.55 * picado
	luz = 1.0 + 0.055 * np.round(manchas * 1.6) / 1.6 + 0.022 * grano - 0.16 * picado
	return alto, luz


def cinta(d, medio):
	"""Perfil de una cinta tallada: lomo plano con un surco a cada lado del centro."""
	x = d / medio
	return np.where(x < 1, 1 - 0.30 * np.exp(-((x - 0.0) / 0.16) ** 2) - suave(0.78, 1.0, x), 0.0)


def trenza(h, w):
	"""Trenza de tres cabos, por encima y por debajo, entre dos listeles."""
	y, x = np.mgrid[0:h, 0:w].astype(float)
	alto, cima = np.zeros((h, w)), np.full((h, w), -9.0)
	per = w / 4
	amp, medio = h * 0.255, h * 0.088
	for k in range(3):
		t = 2 * np.pi * (x / per + k / 3)
		c = h / 2 + amp * np.sin(t)
		pend = amp * np.cos(t) * 2 * np.pi / per
		d = np.abs(y - c) / np.sqrt(1 + pend ** 2)
		z = np.sin(2 * t)
		dentro = d < medio * 1.45                    # el cabo de encima abre una rendija oscura alrededor
		pone = dentro & (z > cima)
		alto = np.where(pone, cinta(d, medio), alto)
		cima = np.where(pone, z, cima)
	borde = np.minimum(y, h - 1 - y)
	alto = np.maximum(alto, np.where(borde < h * 0.105, suave(0, 4, borde) * suave(h * 0.105, h * 0.085, borde), 0))
	return alto


def trazo(h, lineas, medio):
	y, x = np.mgrid[0:h, 0:h].astype(float)
	d = np.full((h, h), 1e9)
	for pts in lineas:
		for px, py in pts:
			d = np.minimum(d, np.hypot(x - px, y - py))
	return np.where(d < medio, 1 - suave(0.6 * medio, medio, d), 0.0)


def medallon(h, tipo):
	c, lineas = h / 2, []
	a = np.linspace(0, 1, 420)
	if tipo == "trisquel":
		for k in range(3):
			g = 2 * np.pi * k / 3 - np.pi / 2
			ox, oy = c + 0.215 * h * np.cos(g), c + 0.215 * h * np.sin(g)
			th = g + np.pi + a * 2.6 * 2 * np.pi
			r = 0.205 * h * (1 - a) ** 0.85
			lineas.append(list(zip(ox + r * np.cos(th), oy + r * np.sin(th))))
	else:
		th = a * 3.6 * 2 * np.pi
		lineas.append(list(zip(c + 0.36 * h * a * np.cos(th), c + 0.36 * h * a * np.sin(th))))
	th = np.linspace(0, 2 * np.pi, 900)
	lineas.append(list(zip(c + 0.452 * h * np.cos(th), c + 0.452 * h * np.sin(th))))
	return trazo(h, lineas, h * 0.026)


alto, luz = piedra(N, N, 5)
tono = np.ones((N, N, 3)) * np.array([0.61, 0.535, 0.44])        # la piedra cálida de Terra Fina (#918574, tirando a pardo, como la lámina)
frio = suave(-0.4, 1.4, ruido(N, N, 2.0, 40))[..., None]
tono = tono * (1 - 0.35 * frio) + np.array([0.50, 0.49, 0.44]) * 0.35 * frio
# 30/12/2026 (Pablo: «ajusta el tono de la piedra del túnel a la roca del pack»): el matiz de la roca de los muros (suelo_lc_roca con el TONO de cueva_muros_macizos.gd,
# que ya pintada tira a 0,44 · 0,40 · 0,35) y un 12 % más clara que ella. Igual de oscura, las losas se perdían en el suelo y dejaban de marcar el camino.
# Elegido en pantalla con herramientas/captura_cueva_concepto.gd (tonos=). El bronce se pinta después: no cambia.
A_LA_ROCA = np.array([0.883, 0.908, 0.977])
tono = tono * A_LA_ROCA


def tallar(y0, x0, talla, fondo=0.56):
	h, w = talla.shape
	s = (slice(y0, y0 + h), slice(x0, x0 + w))
	alto[s] = alto[s] * 0.45 + talla * 2.6
	luz[s] = luz[s] * (fondo + (1.06 - fondo) * suave(0.05, 0.75, talla))


tallar(640, 0, trenza(192, N))
tallar(832, 512, medallon(192, "trisquel"))
tallar(832, 704, medallon(192, "espiral"))
# bronce viejo: pardo oscuro con verdín en los huecos
b = (slice(832, 1024), slice(0, 512))
verdin = suave(0.2, 1.5, ruido(192, 512, 1.5, 61))[..., None]
tono[b] = np.array([0.40, 0.27, 0.15]) * (1 - 0.7 * verdin) + np.array([0.27, 0.38, 0.31]) * 0.7 * verdin
alto[b] *= 0.5

color = np.clip(tono * luz[..., None], 0, 1)
Image.fromarray((color * 255).astype("uint8")).save(os.path.join(AQUI, "tunel_color.png"), optimize=True)
k = 2.2
gx, gy = (np.roll(alto, -1, 1) - np.roll(alto, 1, 1)) * k, (np.roll(alto, -1, 0) - np.roll(alto, 1, 0)) * k
l = np.sqrt(gx ** 2 + gy ** 2 + 1)
Image.fromarray(((np.stack([-gx / l, gy / l, 1 / l], -1) * 0.5 + 0.5) * 255).astype("uint8")).save(os.path.join(AQUI, "tunel_relieve.png"), optimize=True)
# version.txt: tools/probar_cueva_concepto.cmd vuelve a importar cuando cambia (la misma cuenta que hacer_kit.py)
h = hashlib.md5()
for n in sorted(f for f in os.listdir(AQUI) if f.endswith((".gltf", ".bin", ".png"))):
	h.update(open(os.path.join(AQUI, n), "rb").read())
with open(os.path.join(AQUI, "version.txt"), "w", newline="\n") as f:
	f.write(h.hexdigest() + "\n")
