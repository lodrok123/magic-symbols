#!/usr/bin/env python3
# KIT DEL TÚNEL DE LOS CUSTODIOS (30/12/2026, Pablo: «busca algo parecido a la referencia del PPTX; si no hay, créala con Blender»). Referencia: lámina 37 de Terra-Fina.pdf.
#   blender -b -P arte/tunel_custodios/hacer_kit.py          (o  python hacer_kit.py  con el módulo bpy)
# Escribe un .gltf por pieza (todas con la misma hoja de textura, ver hacer_texturas.py) y su escena arte/piezas/tc_*.tscn, que es donde la busca `; atrezo`.
# Medidas en unidades del juego: casilla 2,3 u; jugadora 1 u. El origen es el suelo, en el centro de la casilla; la cara tallada mira a -Y (el +Z del juego: la cámara).
import hashlib
import json
import math
import os
import random
import sys
import bpy                       # antes que bmesh, si Blender va como módulo
import bmesh
from mathutils import Matrix, Vector

AQUI = os.path.dirname(os.path.abspath(__file__))
PIEZAS = os.path.join(os.path.dirname(AQUI), "piezas")
AZAR = random.Random(37)
PX = 1.0 / 1024
PIEDRA_U = 3.4                    # u que ocupa la hoja a lo ancho
VANO = 1.03                       # media luz del arco
ARRANQUE = 1.35                   # altura a la que empieza la curva


class Pieza:
	def __init__(self):
		self.v, self.f, self.uv, self.col, self.liso = [], [], [], [], []

	def _cara(self, pts, uvs, cols, liso=False):
		i = len(self.v)
		self.v += [tuple(p) for p in pts]
		self.f.append(tuple(range(i, i + len(pts))))
		self.uv.append(uvs)
		self.col.append(cols)
		self.liso.append(liso)

	def bloque(self, esquinas, bisel=0.028, talla=None, tiembla=0.010, musgo=0.55, tono=None):
		"""Sillar: 8 esquinas (abajo 0-3, arriba 4-7; 0-1 es la arista de delante). `talla` = (cara, función punto->uv) para la cara de delante o la de detrás."""
		tono = AZAR.uniform(0.62, 0.92) if tono is None else tono
		bm = bmesh.new()
		vs = [bm.verts.new(Vector(e) + Vector([AZAR.uniform(-tiembla, tiembla) for _ in range(3)])) for e in esquinas]
		for q in ((0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 6, 7), (3, 2, 1, 0)):
			bm.faces.new([vs[k] for k in q])
		bm.normal_update()
		centro = sum((v.co for v in bm.verts), Vector()) / 8
		grandes = [(f.normal.copy(), k) for k, f in enumerate(bm.faces)]
		bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bisel, segments=1, affect="EDGES", profile=0.5)
		bm.normal_update()
		ou, ov = AZAR.random(), AZAR.uniform(0.0, 0.18)
		for f in bm.faces:
			n = f.normal
			cual = max(grandes, key=lambda g: g[0].dot(n))
			plana = cual[0].dot(n) > 0.97
			ax = max(range(3), key=lambda k: abs(n[k]))
			uvs, cols = [], []
			for v in f.verts:
				p = v.co
				q = p - centro
				if talla and plana and cual[1] in talla[0]:
					uvs.append(talla[1](p))
				else:
					a, b = {0: (q.y, q.z), 1: (q.x, q.z), 2: (q.x, q.y)}[ax]
					# dentro de la franja de piedra lisa (v de 0,40 a 0,98 contando desde abajo)
					uvs.append((ou + a / PIEDRA_U, 0.69 + max(-0.27, min(0.27, (b + ov) / PIEDRA_U))))
				k = tono * (1.0 if plana else 1.22)                                    # el canto, gastado y más claro
				k *= 0.55 + 0.45 * min(1.0, max(0.0, p.z) / 0.45)                      # el pie, en sombra
				if n.z < -0.3:
					k *= 0.6
				m = musgo * max(0.0, n.z) * (0.5 + 0.5 * math.sin(p.x * 5.1 + p.y * 7.3 + ou * 9))
				k = min(k, 1.0)
				cols.append((k * (1 - m) + 0.40 * m, k * (1 - m) + 0.50 * m, k * (1 - m) + 0.22 * m, 1.0))
			self._cara([v.co.copy() for v in f.verts], uvs, cols)
		bm.free()

	def caja(self, x0, x1, y0, y1, z0, z1, **k):
		self.bloque([(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0), (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], **k)

	def torno(self, perfil, lados, mat, tira=None, tono=0.9, bronce=False, metal=False):
		"""Sólido de revolución: perfil [(radio, z)]. `tira` = tramo del perfil que lleva el trenzado."""
		largo = [0.0]
		for (r0, z0), (r1, z1) in zip(perfil, perfil[1:]):
			largo.append(largo[-1] + math.hypot(r1 - r0, z1 - z0))
		largo = [q / largo[-1] for q in largo]
		for i in range(len(perfil) - 1):
			(r0, z0), (r1, z1) = perfil[i], perfil[i + 1]
			for j in range(lados):
				a0, a1 = 2 * math.pi * j / lados, 2 * math.pi * (j + 1) / lados
				pts = [mat @ Vector((r * math.cos(a), r * math.sin(a), z)) for r, a, z in ((r0, a0, z0), (r0, a1, z0), (r1, a1, z1), (r1, a0, z1))]
				u0, u1 = j / lados, (j + 1) / lados
				if tira == i:
					vuelta = max(1, round(2 * math.pi * r0 / 1.1))
					uvs = [(u0 * vuelta, 0.19), (u1 * vuelta, 0.19), (u1 * vuelta, 0.373), (u0 * vuelta, 0.373)]
				elif bronce:
					uvs = [(u * 0.46 + 0.02, 0.01 + 0.165 * t) for u, t in ((u0, largo[i]), (u1, largo[i]), (u1, largo[i + 1]), (u0, largo[i + 1]))]
				elif abs(r1 - r0) > abs(z1 - z0):
					uvs = [(0.3 + r * math.cos(a) / PIEDRA_U, 0.69 + r * math.sin(a) / PIEDRA_U) for r, a in ((r0, a0), (r0, a1), (r1, a1), (r1, a0))]
				else:
					uvs = [(u * 0.5, 0.45 + min(0.5, z * 0.28)) for u, z in ((u0, z0), (u1, z0), (u1, z1), (u0, z1))]
				cols = []
				for p in pts:
					k = tono * (0.55 + 0.45 * min(1.0, max(0.0, p.z) / 0.45))
					cols.append((k, k * 0.68, k * 0.42, 1.0) if metal else (k, k, k, 1.0))
				if r0 < 1e-5:
					pts, uvs, cols = pts[1:], uvs[1:], cols[1:]
				elif r1 < 1e-5:
					pts, uvs, cols = pts[:3], uvs[:3], cols[:3]
				self._cara(pts, uvs, cols, True)

	def guardar(self, nombre):
		malla = bpy.data.meshes.new(nombre)
		malla.from_pydata(self.v, [], self.f)
		uv, col = malla.uv_layers.new(name="UVMap"), malla.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
		i = 0
		for us, cs in zip(self.uv, self.col):
			for u, c in zip(us, cs):
				uv.data[i].uv = u
				col.data[i].color = c
				i += 1
		malla.polygons.foreach_set("use_smooth", self.liso)
		if any(self.liso):
			bm = bmesh.new()
			bm.from_mesh(malla)
			bmesh.ops.remove_doubles(bm, verts=[v for v in bm.verts if any(f.smooth for f in v.link_faces)], dist=0.0005)
			for e in bm.edges:
				e.smooth = len(e.link_faces) == 2 and e.calc_face_angle(0) < math.radians(38)
			bm.to_mesh(malla)
			bm.free()
		malla.materials.append(material())
		o = bpy.data.objects.new(nombre, malla)
		bpy.context.scene.collection.objects.link(o)
		HECHAS.append(o)


HECHAS = []
_MAT = None


def material():
	global _MAT
	if _MAT is None:
		_MAT = bpy.data.materials.new("tunel_custodios")
		_MAT.use_nodes = True
		nt = _MAT.node_tree
		bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
		bsdf.inputs["Roughness"].default_value = 0.88
		img = nt.nodes.new("ShaderNodeTexImage")
		img.image = bpy.data.images.load(os.path.join(AQUI, "tunel_color.png"))
		vc = nt.nodes.new("ShaderNodeVertexColor")
		vc.layer_name = "Color"
		mul = nt.nodes.new("ShaderNodeMix")
		mul.data_type, mul.blend_type = "RGBA", "MULTIPLY"
		mul.inputs[0].default_value = 1.0
		nt.links.new(img.outputs["Color"], mul.inputs[6])
		nt.links.new(vc.outputs["Color"], mul.inputs[7])
		nt.links.new(mul.outputs[2], bsdf.inputs["Base Color"])
		rel = nt.nodes.new("ShaderNodeTexImage")
		rel.image = bpy.data.images.load(os.path.join(AQUI, "tunel_relieve.png"))
		rel.image.colorspace_settings.name = "Non-Color"
		nm = nt.nodes.new("ShaderNodeNormalMap")
		nt.links.new(rel.outputs["Color"], nm.inputs["Color"])
		nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
	return _MAT


# --- tallas: punto -> uv en la hoja ---
V0, V1 = 193 * PX, 383 * PX           # la franja del trenzado (v contado desde abajo)

def tira_h(z0, z1, desde=0.0):        # trenzado tumbado
	return lambda p: ((p.x - desde) / ((z1 - z0) * 5.33), V0 + (V1 - V0) * (p.z - z0) / (z1 - z0))

def tira_v(x0, x1):                   # trenzado de pie
	return lambda p: (p.z / ((x1 - x0) * 5.33), V0 + (V1 - V0) * (p.x - x0) / (x1 - x0))

def tira_arco(r0, r1):                # trenzado siguiendo la rosca
	rm = (r0 + r1) / 2
	return lambda p: (math.atan2(p.z - ARRANQUE, -p.x) * rm / ((r1 - r0) * 5.33), V0 + (V1 - V0) * (math.hypot(p.x, p.z - ARRANQUE) - r0) / (r1 - r0))

def medalla(cx, cz, r, cual):         # 0 trisquel, 1 espiral
	u0 = (512 + 192 * cual) * PX
	return lambda p: (u0 + (0.5 + (p.x - cx) / (2 * r)) * 192 * PX, (0.5 + (p.z - cz) / (2 * r)) * 192 * PX)


# --- arco y sus restos ---
def pie(k, lado, alto=ARRANQUE, talla=True, fondo=0.27):
	"""Pilastra del arco: zócalo, fuste de sillares con su tira de trenzado y capitel. `alto` menor = rota."""
	a, b = (VANO, VANO + 0.62) if lado > 0 else (-VANO - 0.62, -VANO)
	da, db = (0.0, 0.06) if lado > 0 else (0.06, 0.0)                                # hacia el paso no vuela nada: el vano queda libre
	k.caja(a - da, b + db, -fondo - 0.07, fondo + 0.07, -0.12, 0.20, bisel=0.04)
	z = 0.20
	entera = alto >= ARRANQUE - 0.01
	tope = ARRANQUE - 0.20 if entera else alto
	hiladas = [0.33, 0.30, 0.32]
	for i, h in enumerate(hiladas):
		if z >= tope - 0.05:
			break
		z1 = min(z + h, tope)
		if i == 2 and entera:
			z1 = tope
		if i % 2:
			c = a + 0.31 + AZAR.uniform(-0.05, 0.05)
			k.caja(a, c, -fondo, fondo, z, z1)
			k.caja(c, b, -fondo, fondo, z, z1)
		else:
			k.caja(a, b, -fondo, fondo, z, z1)
		z = z1
	if talla and z > 0.5:
		m = a + 0.19 if lado > 0 else b - 0.19                                         # cerca del paso: más afuera la taparía la roca
		for s in (-1, 1):
			y0, y1 = sorted((s * (fondo - 0.02), s * (fondo + 0.045)))
			k.caja(m - 0.16, m + 0.16, y0, y1, 0.24, z - 0.03, bisel=0.018, talla=((0,) if s < 0 else (2,), tira_v(m - 0.16, m + 0.16)), tiembla=0.004, tono=0.95)
	if entera:
		k.caja(a - da, b + db, -fondo - 0.09, fondo + 0.09, tope, ARRANQUE, bisel=0.035, tono=0.96)


def rosca(k, a0, a1, r0, r1, y0, y1, n, talla=None, alma=None):
	"""Dovelas del ángulo a0 al a1 (grados, 0 = arranque izquierdo, 180 = derecho)."""
	paso = 180.0 / n
	if alma:                                                                         # alma oscura en ese tramo: que no pase luz por las juntas
		for i in range(18):
			if i * 10 >= alma[0] and i * 10 + 10 <= alma[1]:
				g = [math.radians(180 - i * 10), math.radians(170 - i * 10)]
				q = lambda r, t, y: (r * math.cos(t), y, ARRANQUE + r * math.sin(t))
				k.bloque([q(r0 + 0.05, g[0], -0.17), q(r0 + 0.05, g[1], -0.17), q(r0 + 0.05, g[1], 0.17), q(r0 + 0.05, g[0], 0.17),
					q(r1 + 0.2, g[0], -0.17), q(r1 + 0.2, g[1], -0.17), q(r1 + 0.2, g[1], 0.17), q(r1 + 0.2, g[0], 0.17)], bisel=0.004, tiembla=0, tono=0.36, musgo=0)
	for i in range(n):
		if i * paso < a0 - 0.1 or (i + 1) * paso > a1 + 0.1:
			continue
		g = [math.radians(180 - (i + e) * paso) for e in (0.02, 0.98)]
		sale = AZAR.uniform(-0.012, 0.012) if talla is None else 0.0
		q = lambda r, t, y: (r * math.cos(t), y, ARRANQUE + r * math.sin(t))
		clave = 0.05 if (talla is None and i == n // 2) else 0.0
		k.bloque([q(r0, g[0], y0 + sale - clave), q(r0, g[1], y0 + sale - clave), q(r0, g[1], y1), q(r0, g[0], y1),
			q(r1 + clave, g[0], y0 + sale - clave), q(r1 + clave, g[1], y0 + sale - clave), q(r1 + clave, g[1], y1), q(r1 + clave, g[0], y1)],
			bisel=0.026 if talla is None else 0.012, talla=talla, tiembla=0.007 if talla is None else 0.002, musgo=0.8, tono=0.95 if talla else None)


R0, R1, R2 = VANO, VANO + 0.36, VANO + 0.62
TALLA_ARCO = ((0, 2), tira_arco(R1, R2))

def arco():
	k = Pieza()
	pie(k, -1), pie(k, 1)
	rosca(k, 0, 180, R0, R1, -0.24, 0.24, 11, alma=(0, 180))
	rosca(k, 0, 180, R1, R2, -0.31, 0.31, 18, talla=TALLA_ARCO)
	k.guardar("tc_arco")


def arco_roto():
	k = Pieza()
	pie(k, -1), pie(k, 1)
	rosca(k, 0, 83, R0, R1, -0.24, 0.24, 11, alma=(0, 52))
	rosca(k, 0, 61, R1, R2, -0.31, 0.31, 18, talla=TALLA_ARCO)
	rosca(k, 146, 180, R0, R1, -0.24, 0.24, 11, alma=(165, 180))
	rosca(k, 159, 180, R1, R2, -0.31, 0.31, 18, talla=TALLA_ARCO)
	k.guardar("tc_arco_roto")


def costilla(nombre, hasta, alto=ARRANQUE):
	"""Un lado de un arco caído: la pilastra y lo que queda de la rosca. Va a la izquierda del paso; girada 180 grados, a la derecha."""
	k = Pieza()
	pie(k, -1, alto)
	if hasta:
		rosca(k, 0, hasta, R0, R1, -0.24, 0.24, 11, alma=(0, hasta - 25) if hasta > 40 else None)
		rosca(k, 0, hasta - 15, R1, R2, -0.31, 0.31, 18, talla=TALLA_ARCO)
	k.guardar(nombre)


# --- muros de sillares (2,3 de ancho; la cara, en y = -0,16) ---
def muro(nombre, perfil=None, adorno=None, friso=True):
	k = Pieza()
	z, hil = -0.10, [0.42, 0.31, 0.29, 0.27, 0.25]
	k.caja(-1.13, 1.13, 0.0, 0.10, -0.1, 0.35 if perfil else 1.44, tono=0.4, tiembla=0, musgo=0)                # fondo oscuro tras las juntas
	for i, h in enumerate(hil):
		for x, fin in (((-1.15, -0.66), (0.66, 1.15)) if adorno is not None and i > 0 else ((-1.15, 1.15),)):
			while x < fin - 0.02:
				w = AZAR.uniform(0.38, 0.68)
				x1 = fin if fin - (x + w) < 0.28 else x + w
				cima = perfil((x + x1) / 2) if perfil else 9
				if z + h * 0.6 < cima:
					s = AZAR.uniform(-0.025, 0.02)
					k.caja(x + 0.006, x1 - 0.006, -0.16 + s, 0.14, z + 0.005, z + h - 0.005)
				x = x1
		z += h
	if adorno is not None:                                                           # hornacina ciega con su medallón, entre jambas y bajo un dintel tallado
		k.caja(-0.42, 0.42, -0.135, 0.14, 0.32, 1.16, talla=((0,), medalla(0, 0.74, 0.445, adorno)), tiembla=0.003, tono=0.96, bisel=0.012)
		for s in (-1, 1):
			a, b = sorted((s * 0.42, s * 0.66))
			k.caja(a, b, -0.20, 0.14, 0.32, 1.16)
		k.caja(-0.70, 0.70, -0.185, 0.14, 1.16, 1.44, talla=((0,), tira_h(1.16, 1.44)), tiembla=0.003, tono=0.96, bisel=0.016)
	if friso:
		for a, b in ((-1.15, -0.40), (-0.40, 0.37), (0.37, 1.15)):
			k.caja(a + 0.004, b - 0.004, -0.22, 0.15, z, z + 0.25, talla=((0,), tira_h(z, z + 0.25)), tiembla=0.003, tono=0.97, bisel=0.018, musgo=0.6)
	k.guardar(nombre)


# --- enlosado (como mucho 5 cm: se pisa) ---
def suelo(nombre, faltan):
	k = Pieza()
	losas = []
	def partir(x0, x1, y0, y1, n):
		w, h = x1 - x0, y1 - y0
		if n == 0 or (w < 0.75 and h < 0.75):
			losas.append((x0, x1, y0, y1))
		elif w > h:
			c = x0 + w * AZAR.uniform(0.36, 0.64)
			partir(x0, c, y0, y1, n - 1), partir(c, x1, y0, y1, n - 1)
		else:
			c = y0 + h * AZAR.uniform(0.36, 0.64)
			partir(x0, x1, y0, c, n - 1), partir(x0, x1, c, y1, n - 1)
	partir(-1.15, 1.15, -1.15, 1.15, 4)
	AZAR.shuffle(losas)
	losas.sort(key=lambda q: -math.hypot((q[0] + q[1]) / 2, (q[2] + q[3]) / 2) + AZAR.uniform(-0.5, 0.5))      # faltan antes las de fuera
	for x0, x1, y0, y1 in losas[int(len(losas) * faltan):]:
		z = AZAR.uniform(0.022, 0.046)
		q = 0.018
		es = [(x0 + q, y0 + q), (x1 - q, y0 + q), (x1 - q, y1 - q), (x0 + q, y1 - q)]
		k.bloque([(x, y, -0.06) for x, y in es] + [(x, y, z + AZAR.uniform(-0.006, 0.006)) for x, y in es], bisel=0.02, tiembla=0.022, musgo=0.75, tono=AZAR.uniform(0.80, 1.30))
	k.guardar(nombre)


# --- columnas y restos sueltos ---
def giro(x, y, z, rx=0.0, ry=0.0, rz=0.0):
	return Matrix.Translation((x, y, z)) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Rotation(ry, 4, "Y") @ Matrix.Rotation(rx, 4, "X")


def tambor(k, m, r, h, tallado=False, tono=0.9):
	k.torno([(0, 0), (r - 0.03, 0), (r, 0.03), (r, h - 0.03), (r - 0.03, h), (0, h)], 14, m, tira=2 if tallado else None, tono=tono)


def columna(nombre, tambores, capitel):
	k = Pieza()
	k.caja(-0.42, 0.42, -0.42, 0.42, -0.12, 0.16, bisel=0.04)
	z = 0.16
	for i in range(tambores):
		h = 0.34
		tambor(k, giro(AZAR.uniform(-0.015, 0.015), AZAR.uniform(-0.015, 0.015), z, rz=AZAR.random() * 6), 0.31, h, i == 1, AZAR.uniform(0.8, 0.95))
		z += h
	if capitel:
		k.torno([(0.30, 0), (0.36, 0.14), (0, 0.14)], 14, giro(0, 0, z), tono=0.92)
		k.caja(-0.37, 0.37, -0.37, 0.37, z + 0.14, z + 0.30, bisel=0.035, musgo=0.7)
	else:                                                                            # quebrada: una lasca en pie y otra tumbada
		k.bloque([(-0.27, -0.14, z - 0.02), (0.20, -0.20, z - 0.02), (0.18, 0.20, z - 0.02), (-0.25, 0.18, z - 0.02), (-0.24, -0.10, z + 0.27), (0.05, -0.12, z + 0.10), (0.05, 0.12, z + 0.08), (-0.20, 0.14, z + 0.20)], tiembla=0.02)
	k.guardar(nombre)


def columna_caida():
	k = Pieza()
	x = -0.85
	for i, (h, g) in enumerate(((0.36, 0.0), (0.34, 0.10), (0.36, -0.16))):
		tambor(k, giro(x, 0.06 * i, 0.25, ry=math.pi / 2, rz=g), 0.31, h, i == 1, AZAR.uniform(0.8, 0.95))
		x += h + 0.05 + 0.10 * i
	k.bloque([tuple(giro(0.75, 0.1, 0.05, ry=0.35, rz=0.5) @ Vector(e)) for e in ((-.4, -.4, 0), (.4, -.4, 0), (.4, .4, 0), (-.4, .4, 0), (-.4, -.4, .2), (.4, -.4, .2), (.4, .4, .2), (-.4, .4, .2))], bisel=0.035, musgo=0.7)
	k.guardar("tc_columna_caida")


def escombro(nombre, n, ancho):
	k = Pieza()
	for i in range(n):
		a, r = AZAR.uniform(0, 6.28), ancho * math.sqrt(AZAR.random())
		s = [AZAR.uniform(0.10, 0.22), AZAR.uniform(0.09, 0.16), AZAR.uniform(0.07, 0.13)]
		m = giro(r * math.cos(a), 0.6 * r * math.sin(a), s[2] * 0.75 + (0.14 if i > n * 0.7 else 0), AZAR.uniform(-0.45, 0.45), AZAR.uniform(-0.45, 0.45), AZAR.uniform(0, 6.28))
		es = [(-1, -1, -1), (1, -1, -1), (1, 1, -1), (-1, 1, -1), (-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)]
		inv = m.inverted()
		talla = None
		if i % 4 == 0:                                                               # trozos de la rosca tallada, para que se sepa de dónde cayeron
			talla = ((4,), lambda p, inv=inv, s=s: ((inv @ p).x / 1.3, V0 + (V1 - V0) * (0.5 + (inv @ p).y / (2 * s[1]))))
		k.bloque([tuple(m @ Vector((e[0] * s[0], e[1] * s[1], e[2] * s[2]))) for e in es], talla=talla, tiembla=0.015, musgo=0.5)
	k.guardar(nombre)


def estela():
	k = Pieza()
	k.caja(-0.52, 0.52, -0.30, 0.30, -0.12, 0.14, bisel=0.04)
	k.caja(-0.36, 0.36, -0.13, 0.13, 0.14, 0.92, talla=((0,), lambda p: (p.z / 3.2, V0 + (V1 - V0) * (0.5 + p.x / 0.72))), tiembla=0.005, tono=0.95)
	k.bloque([(-0.46, -0.14, 0.92), (0.46, -0.14, 0.92), (0.46, 0.14, 0.92), (-0.46, 0.14, 0.92), (-0.46, -0.13, 1.84), (0.45, -0.13, 1.80), (0.45, 0.13, 1.80), (-0.46, 0.13, 1.84)],
		talla=((0,), medalla(0, 1.37, 0.475, 0)), tiembla=0.006, tono=0.96, bisel=0.05, musgo=0.8)
	k.guardar("tc_estela")


# --- los mecanismos de los custodios, parados ---
def engranaje():
	"""Rueda de bronce caída contra la pared: apoyada y medio hundida."""
	k = Pieza()
	m = giro(0, 0.02, 0.56, rx=math.radians(64))
	R, e = 0.72, 0.075
	n = 16
	k.torno([(0.50, -e), (R, -e), (R, e), (0.50, e), (0.50, -e)], 32, m, bronce=True, tono=1.0)
	k.torno([(0.52, e + 0.004), (R - 0.02, e + 0.004)], 32, m, tira=0, tono=0.95, metal=True)
	k.torno([(0, -0.10), (0.17, -0.10), (0.17, 0.13), (0.07, 0.13), (0.07, 0.05), (0, 0.05)], 14, m, bronce=True, tono=0.95)
	def barra(m2, x0, x1, y0, y1, z):
		es = [(x0, -y0, -z), (x1, -y1, -z), (x1, y1, -z), (x0, y0, -z), (x0, -y0, z), (x1, -y1, z), (x1, y1, z), (x0, y0, z)]
		i0 = len(k.uv)
		k.bloque([tuple(m2 @ Vector(q)) for q in es], bisel=0.014, tiembla=0.002, musgo=0.0, tono=0.95)
		for i in range(i0, len(k.uv)):                                               # a la franja del bronce
			us, vs = [u for u, _ in k.uv[i]], [v for _, v in k.uv[i]]
			k.uv[i] = [(0.05 + 0.03 * (i % 9) + min(0.18, u - min(us)), 0.02 + min(0.15, v - min(vs))) for u, v in k.uv[i]]
	for i in range(n):
		if i not in (2, 3, 9):                                                       # dientes perdidos
			barra(m @ Matrix.Rotation(2 * math.pi * i / n, 4, "Z"), R - 0.02, R + 0.13, 0.085, 0.055, e * 0.9)
	for i in range(5):
		barra(m @ Matrix.Rotation(2 * math.pi * i / 5 + 0.3, 4, "Z"), 0.14, 0.53, 0.055, 0.045, 0.05)
	k.guardar("tc_engranaje")


def caldero():
	"""Caldero frío, volcado sobre lo que queda de su poyo."""
	k = Pieza()
	k.caja(-0.55, 0.10, -0.42, 0.42, -0.12, 0.20, bisel=0.04)
	k.caja(0.14, 0.55, -0.38, 0.30, -0.12, 0.10, bisel=0.04)
	m = giro(0.02, 0, 0.56, ry=math.radians(38), rz=0.5)
	k.torno([(0, -0.40), (0.24, -0.36), (0.42, -0.20), (0.46, 0.0), (0.42, 0.16), (0.37, 0.24), (0.46, 0.32), (0.42, 0.32), (0.33, 0.24), (0.38, 0.0), (0.22, -0.28), (0, -0.32)], 24, m, bronce=True, tono=0.85)
	k.torno([(0.472, 0.0), (0.432, 0.16)], 24, m, tira=0, tono=0.95, metal=True)
	k.guardar("tc_caldero")


def escena(o):
	ruta = os.path.join(AQUI, o.name + ".gltf")
	bpy.ops.object.select_all(action="DESELECT")
	o.select_set(True)
	bpy.ops.export_scene.gltf(filepath=ruta, export_format="GLTF_SEPARATE", use_selection=True, export_keep_originals=True, export_apply=True, export_tangents=True,
		export_yup=True, export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
	# Godot solo mira si cambia el .gltf, no su .bin: la huella del .bin va dentro para que se reimporte
	d = json.load(open(ruta, encoding="utf-8"))
	d["asset"]["extras"] = {"bin": hashlib.md5(open(ruta[:-5] + ".bin", "rb").read()).hexdigest()}
	with open(ruta, "w", encoding="utf-8", newline="\n") as f:
		json.dump(d, f, separators=(",", ":"))
	with open(os.path.join(PIEZAS, o.name + ".tscn"), "w", encoding="utf-8", newline="\n") as f:
		f.write('[gd_scene format=3]\n\n[ext_resource type="PackedScene" path="res://arte/tunel_custodios/%s.gltf" id="1"]\n\n[node name="%s" type="Node3D"]\nmetadata/id = "%s"\nmetadata/bloquea = false\n'
			'metadata/reactivo = false\nmetadata/inflamable = false\nmetadata/categoria = "atrezo"\n\n[node name="modelo" parent="." instance=ExtResource("1")]\n' % ((o.name,) * 3))


def hacer():
	bpy.ops.wm.read_factory_settings(use_empty=True)
	arco()
	arco_roto()
	costilla("tc_costilla", 50)
	costilla("tc_costilla_baja", 17)
	costilla("tc_costilla_rota", 0, 0.80)
	muro("tc_muro_a")
	muro("tc_muro_trisquel", adorno=0)
	muro("tc_muro_espiral", adorno=1)
	muro("tc_muro_roto_a", perfil=lambda x: 1.45 - 1.0 * max(0.0, x + 0.25), friso=False)
	muro("tc_muro_roto_b", perfil=lambda x: 0.75 + 0.75 * abs(x) ** 1.5, friso=False)
	muro("tc_muro_bajo", perfil=lambda x: 0.68 + 0.12 * math.sin(5 * x), friso=False)
	suelo("tc_suelo_a", 0.0)
	suelo("tc_suelo_b", 0.25)
	suelo("tc_suelo_c", 0.55)
	suelo("tc_suelo_d", 0.40)
	suelo("tc_suelo_e", 0.72)
	columna("tc_columna", 4, True)
	columna("tc_columna_rota", 2, False)
	columna_caida()
	escombro("tc_escombro_a", 9, 0.42)
	escombro("tc_escombro_b", 5, 0.30)
	estela()
	engranaje()
	caldero()


if __name__ == "__main__":
	hacer()
	for o in HECHAS:
		escena(o)
		o.data.calc_loop_triangles()
		print("PIEZA %s: %d triángulos, %s" % (o.name, len(o.data.loop_triangles), " x ".join("%.2f" % d for d in o.dimensions)))
	# version.txt: tools/probar_cueva_concepto.cmd importa los modelos cuando cambia
	h = hashlib.md5()
	for n in sorted(f for f in os.listdir(AQUI) if f.endswith((".gltf", ".bin", ".png"))):
		h.update(open(os.path.join(AQUI, n), "rb").read())
	with open(os.path.join(AQUI, "version.txt"), "w", newline="\n") as f:
		f.write(h.hexdigest() + "\n")
