extends SceneTree
## HORNEA LAS MÁSCARAS DE RELIEVE DEL TÓTEM (28/11/2026, Pablo: «ilumina los símbolos marcados en amarillo brillante, uno por cada activación»).
## El modelo `lost_totem_a` no tiene geometría separada para sus tres relieves (la cara delantera es un polígono casi plano grande y el detalle está en
## la textura), así que no se pueden aislar por triángulos: se aíslan POR TEXEL. Para cada texel de la textura (UV) que cae en una cara que mira al frente se
## calcula en qué punto del tótem cae y se mira si ese punto está dentro de una de las tres zonas (el medallón de arriba y los dos paneles de nudos de los hombros).
## Resultado: `res://presentacion/vfx/totem_relieve_mascaras.png`, R = los dos hombros (comparten UV por espejo: izquierdo/derecho lo separa el shader por posición), B = medallón, ya multiplicado por el
## DETALLE del relieve (alta frecuencia del albedo + bordes del mapa de normales: los surcos y nudos valen ~1, la piedra lisa de dentro de la zona vale PISO_LISO).
## No toca nada de `arte/lostcave` (solo lo lee). Si el pack se regenera, vuelve a pasarse:
##   godot --headless --path . --script res://herramientas/hornear_totem_relieve.gd [-- debug=<carpeta>]
## Con `debug=<carpeta>` escribe además un frente del tótem con las zonas marcadas (para comprobar los recortes a ojo).

const PIEZA: String = "res://arte/lostcave/piezas/lost_totem_a.tscn"
const ALBEDO: String = "res://arte/lostcave/texturas/T_Totem_a_BC.png"
const NORMAL: String = "res://arte/lostcave/texturas/T_Totem_a_N.png"
const SALIDA: String = "res://presentacion/vfx/totem_relieve_mascaras.png"
const TAM: int = 2048
## Zonas, en el espacio de la pieza (la malla ya con su transform: x a la derecha, y arriba, +z hacia la cámara). Salen de la foto frontal del tótem:
const MEDALLON_CENTRO: Vector2 = Vector2(0.011, 2.345)
const MEDALLON_RADIO: float = 0.545          ## aro con nudo celta + disco central
## Panel del hombro izquierdo (x negativa); el derecho es su espejo respecto a x = 0,011.
## Medido sobre la foto frontal de 900x1000 px de este mismo script (modo debug): px = (x + 0,8908) * 330,4 + 20 ; py = 980 - y * 330,4.
const HOMBRO_IZQ_PX: PackedVector2Array = [Vector2(15, 490), Vector2(40, 400), Vector2(100, 318), Vector2(135, 300), Vector2(205, 395), Vector2(190, 450),
		Vector2(165, 500), Vector2(150, 560), Vector2(160, 610), Vector2(110, 640), Vector2(55, 655), Vector2(15, 560)]
const FOTO_X_MIN: float = -0.8908
const FOTO_ESCALA: float = 330.4
const EJE_ESPEJO: float = 0.011
const PISO_LISO: float = 0.0                ## 28/11 v2: la piedra lisa de la zona no brilla nada (solo el trazo tallado)
const BORDE_ZONA: int = 3                    ## v3: texels de suavizado del borde de la zona (hacia dentro)
const RADIO_ALBEDO: int = 5
const RADIO_NORMAL: int = 8
const DILATAR: int = 1                       ## texels que engorda el trazo (que a distancia de juego no se rompa en puntos)
const SUAVIZAR: int = 1                      ## desenfoque final del borde (contra el parpadeo del mipmap)
var _fuente: String = "a"
var _u0: float = 0.02                        ## umbral inferior/superior del trazo sobre el detalle elegido (albedo: p90 ≈ 0,043; ~14 % de la zona queda como trazo)
var _u1: float = 0.05


func _initialize() -> void:
	var debug: String = ""
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("debug="):
			debug = String(a).substr(6)
		if String(a).begins_with("fuente="):
			_fuente = String(a).substr(7)
		if String(a).begins_with("u0="):
			_u0 = String(a).substr(3).to_float()
		if String(a).begins_with("u1="):
			_u1 = String(a).substr(3).to_float()
	var n: Node3D = (load(PIEZA) as PackedScene).instantiate()
	var malla: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	var arr: Array = (malla.mesh as ArrayMesh).surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var xf: Transform3D = malla.transform
	var der:PackedVector2Array = PackedVector2Array()
	var izq: PackedVector2Array = PackedVector2Array()
	for p in HOMBRO_IZQ_PX:
		var m := Vector2((p.x - 20.0) / FOTO_ESCALA + FOTO_X_MIN, (980.0 - p.y) / FOTO_ESCALA)
		izq.append(m)
		der.append(Vector2(2.0 * EJE_ESPEJO - m.x, m.y))

	# --- detalle: alta frecuencia del albedo + desviación del mapa de normales, ambos a TAM ---
	# Mejor la textura grande de `_fuente` (el pack la trae a más resolución que la del juego); si no está, la del juego.
	var ra: String = ALBEDO.replace("/texturas/", "/_fuente/texturas/")
	var rn: String = NORMAL.replace("/texturas/", "/_fuente/texturas/")
	var alb: Image = Image.load_from_file(ProjectSettings.globalize_path(ra if FileAccess.file_exists(ra) else ALBEDO))
	alb.convert(Image.FORMAT_RGB8)
	alb.resize(TAM, TAM, Image.INTERPOLATE_LANCZOS)
	var nor: Image = Image.load_from_file(ProjectSettings.globalize_path(rn if FileAccess.file_exists(rn) else NORMAL))
	nor.convert(Image.FORMAT_RGB8)
	nor.resize(TAM, TAM, Image.INTERPOLATE_LANCZOS)
	var lum: PackedFloat32Array = PackedFloat32Array()
	lum.resize(TAM * TAM)
	var ndev: PackedFloat32Array = PackedFloat32Array()
	ndev.resize(TAM * TAM)
	for y in TAM:
		for x in TAM:
			var c: Color = alb.get_pixel(x, y)
			lum[y * TAM + x] = c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722
			var q: Color = nor.get_pixel(x, y)
			ndev[y * TAM + x] = Vector2(q.r - 0.5, q.g - 0.5).length() * 2.0
	# 28/11 v2 (Pablo: «solo las inscripciones»): el detalle ya no es un relleno sino el TRAZO. Dos candidatos, se elige con `fuente=` (a = surco del albedo, n = curvatura de la normal, an = los dos):
	#   a: |albedo - albedo desenfocado| (los surcos son más claros/oscuros que la piedra de al lado); n: la desviación de la normal menos su media local (quita los biseles anchos).
	var borroso: PackedFloat32Array = _caja(lum, RADIO_ALBEDO)
	var d_a: PackedFloat32Array = PackedFloat32Array()
	d_a.resize(TAM * TAM)
	for i in TAM * TAM:
		d_a[i] = absf(lum[i] - borroso[i])
	d_a = _caja(d_a, 1)
	var nb: PackedFloat32Array = _caja(ndev, RADIO_NORMAL)
	var d_n: PackedFloat32Array = PackedFloat32Array()
	d_n.resize(TAM * TAM)
	for i in TAM * TAM:
		d_n[i] = maxf(ndev[i] - nb[i], 0.0)
	d_n = _caja(d_n, 1)
	var detalle: PackedFloat32Array = PackedFloat32Array()
	detalle.resize(TAM * TAM)

	# --- zonas por texel ---
	var zona: PackedByteArray = PackedByteArray()      # 0 ninguna, 1 hombro izq, 2 hombro der, 3 medallón
	zona.resize(TAM * TAM)
	var choques: int = 0
	var neg: PackedByteArray = PackedByteArray()      # texels que alguna cara frontal NO quiere en ninguna zona
	neg.resize(TAM * TAM)
	for t in range(0, idx.size(), 3):
		var pa: Vector3 = xf * v[idx[t]]
		var pb: Vector3 = xf * v[idx[t + 1]]
		var pc: Vector3 = xf * v[idx[t + 2]]
		# Normal real de la cara (las de vértice, en espacio de la pieza). Con el producto vectorial a pelo salía al revés: Godot enrolla las caras en sentido horario.
		var nrm: Vector3 = xf.basis * (nr[idx[t]] + nr[idx[t + 1]] + nr[idx[t + 2]])
		if nrm.z <= 0.0:
			continue
		var ua: Vector2 = uv[idx[t]] * TAM
		var ub: Vector2 = uv[idx[t + 1]] * TAM
		var uc: Vector2 = uv[idx[t + 2]] * TAM
		var den: float = (ub.y - uc.y) * (ua.x - uc.x) + (uc.x - ub.x) * (ua.y - uc.y)
		if absf(den) < 1e-9:
			continue
		for y in range(maxi(int(floor(minf(ua.y, minf(ub.y, uc.y)))), 0), mini(int(ceil(maxf(ua.y, maxf(ub.y, uc.y)))) + 1, TAM)):
			for x in range(maxi(int(floor(minf(ua.x, minf(ub.x, uc.x)))), 0), mini(int(ceil(maxf(ua.x, maxf(ub.x, uc.x)))) + 1, TAM)):
				var fx: float = x + 0.5
				var fy: float = y + 0.5
				var l1: float = ((ub.y - uc.y) * (fx - uc.x) + (uc.x - ub.x) * (fy - uc.y)) / den
				var l2: float = ((uc.y - ua.y) * (fx - uc.x) + (ua.x - uc.x) * (fy - uc.y)) / den
				var l3: float = 1.0 - l1 - l2
				if l1 < 0.0 or l2 < 0.0 or l3 < 0.0:
					continue
				var p: Vector3 = pa * l1 + pb * l2 + pc * l3
				var q := Vector2(p.x, p.y)
				var z: int = 0
				if q.distance_to(MEDALLON_CENTRO) < MEDALLON_RADIO:
					z = 3
				elif Geometry2D.is_point_in_polygon(q, izq) or Geometry2D.is_point_in_polygon(q, der):
					z = 1       # los dos hombros comparten isla de UV (espejo): una sola máscara, el lado lo decide el shader por la posición
				if z == 0:
					neg[y * TAM + x] = 1
				else:
					var antes: int = zona[y * TAM + x]
					if antes != 0 and antes != z:
						choques += 1                    # el mismo texel lo piden dos zonas (UV compartida entre dos caras)
					zona[y * TAM + x] = z
	print("texels con conflicto entre zonas (medallón/hombros): ", choques)
	var contaminados: int = 0
	for i in TAM * TAM:
		if zona[i] != 0 and neg[i] != 0:
			contaminados += 1
	print("texels de zona que otra cara frontal usa FUERA de la zona (se encenderían ahí también): ", contaminados)
	# Percentiles del detalle DENTRO de las zonas (para elegir umbrales) y el trazo: umbral duro -> dilatar -> suavizar.
	for nombre in ["a", "n"]:
		var campo: PackedFloat32Array = d_a if nombre == "a" else d_n
		var vals: PackedFloat32Array = PackedFloat32Array()
		for i in TAM * TAM:
			if zona[i] != 0:
				vals.append(campo[i])
		vals.sort()
		print("detalle ", nombre, " en zonas: p50=%.4f p70=%.4f p80=%.4f p90=%.4f p95=%.4f" % [vals[int(vals.size() * 0.5)], vals[int(vals.size() * 0.7)], vals[int(vals.size() * 0.8)], vals[int(vals.size() * 0.9)], vals[int(vals.size() * 0.95)]])
	var crudo: PackedFloat32Array = PackedFloat32Array()
	crudo.resize(TAM * TAM)
	for i in TAM * TAM:
		var d: float = d_a[i] if _fuente == "a" else (d_n[i] if _fuente == "n" else maxf(d_a[i], d_n[i]))
		crudo[i] = smoothstep(_u0, _u1, d) if zona[i] != 0 else 0.0
	if DILATAR > 0:
		crudo = _maximo(crudo, DILATAR)
	if SUAVIZAR > 0:
		crudo = _caja(crudo, SUAVIZAR)
	for i in TAM * TAM:
		detalle[i] = crudo[i]
	var zf: PackedFloat32Array = PackedFloat32Array()
	zf.resize(TAM * TAM)
	for i in TAM * TAM:
		zf[i] = 1.0 if zona[i] != 0 else 0.0
	var zsoft: PackedFloat32Array = _caja(zf, BORDE_ZONA)
	for i in TAM * TAM:
		zsoft[i] *= zf[i]
	var cuenta: Array = [0, 0, 0, 0]
	var img: Image = Image.create(TAM, TAM, false, Image.FORMAT_RGB8)
	for i in TAM * TAM:
		var z: int = zona[i]
		cuenta[z] += 1
		if z == 0:
			continue
		# v3 (Pablo: «ilumina la textura»): R = zona de los hombros, B = zona del medallón (suaves hacia dentro: el borde no se corta en seco), G = detalle del trazo
		# (surcos/nudos ~1) para dar contraste. El shader pone encima el ALBEDO del tótem: la piedra brilla, no un trazo plano.
		var zs: float = zsoft[i]
		img.set_pixel(i % TAM, i / TAM, Color(zs if z == 1 else 0.0, detalle[i], zs if z == 3 else 0.0))
	print("texels por zona (ninguna, izq, der, medallon): ", cuenta)
	_dilatar(img, zona)
	var dir_salida: String = ProjectSettings.globalize_path(SALIDA).get_base_dir()
	DirAccess.make_dir_recursive_absolute(dir_salida)
	var err: int = img.save_png(ProjectSettings.globalize_path(SALIDA))
	print("guardado ", SALIDA, " err=", err)
	if debug != "":
		_debug(debug, malla, v, uv, idx, img, alb)
	quit()


## Máximo separable (engorda lo brillante r texels).
func _maximo(src: PackedFloat32Array, r: int) -> PackedFloat32Array:
	var tmp: PackedFloat32Array = PackedFloat32Array()
	tmp.resize(TAM * TAM)
	var dst: PackedFloat32Array = PackedFloat32Array()
	dst.resize(TAM * TAM)
	for y in TAM:
		for x in TAM:
			var m: float = 0.0
			for k in range(maxi(x - r, 0), mini(x + r, TAM - 1) + 1):
				m = maxf(m, src[y * TAM + k])
			tmp[y * TAM + x] = m
	for y in TAM:
		for x in TAM:
			var m: float = 0.0
			for k in range(maxi(y - r, 0), mini(y + r, TAM - 1) + 1):
				m = maxf(m, tmp[k * TAM + x])
			dst[y * TAM + x] = m
	return dst


## Desenfoque de caja separable (radio r) sobre un campo TAM×TAM.
func _caja(src: PackedFloat32Array, r: int) -> PackedFloat32Array:
	var tmp: PackedFloat32Array = PackedFloat32Array()
	tmp.resize(TAM * TAM)
	var dst: PackedFloat32Array = PackedFloat32Array()
	dst.resize(TAM * TAM)
	for y in TAM:
		var suma: float = 0.0
		for x in range(-r, r + 1):
			suma += src[y * TAM + clampi(x, 0, TAM - 1)]
		for x in TAM:
			tmp[y * TAM + x] = suma / float(2 * r + 1)
			suma += src[y * TAM + clampi(x + r + 1, 0, TAM - 1)] - src[y * TAM + clampi(x - r, 0, TAM - 1)]
	for x in TAM:
		var suma: float = 0.0
		for y in range(-r, r + 1):
			suma += tmp[clampi(y, 0, TAM - 1) * TAM + x]
		for y in TAM:
			dst[y * TAM + x] = suma / float(2 * r + 1)
			suma += tmp[clampi(y + r + 1, 0, TAM - 1) * TAM + x] - tmp[clampi(y - r, 0, TAM - 1) * TAM + x]
	return dst


## Extiende 2 texels el valor de cada zona hacia fuera (para que el filtro bilineal y los mipmaps no saquen un borde oscuro en el límite de la isla).
func _dilatar(img: Image, zona: PackedByteArray) -> void:
	for _paso in 2:
		var copia: Image = img.duplicate()
		for y in TAM:
			for x in TAM:
				if zona[y * TAM + x] != 0 or copia.get_pixel(x, y) != Color(0, 0, 0):
					continue
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var px: int = x + d.x
					var py: int = y + d.y
					if px >= 0 and py >= 0 and px < TAM and py < TAM:
						var c: Color = copia.get_pixel(px, py)
						if c != Color(0, 0, 0):
							img.set_pixel(x, y, c)
							break


## Frente del tótem (z-buffer) con el albedo y, encima, las zonas en amarillo: para ver si el recorte coincide con lo marcado.
func _debug(dir: String, malla: MeshInstance3D, v: PackedVector3Array, uv: PackedVector2Array, idx: PackedInt32Array, mascara: Image, alb: Image) -> void:
	var W: int = 900
	var H: int = 1000
	var xmin: float = -0.8908
	var s: float = 330.4
	var out: Image = Image.create(W, H, false, Image.FORMAT_RGB8)
	out.fill(Color(0.08, 0.08, 0.08))
	var zb: PackedFloat32Array = PackedFloat32Array()
	zb.resize(W * H)
	zb.fill(-1e9)
	var xf: Transform3D = malla.transform
	for t in range(0, idx.size(), 3):
		var p: Array = []
		var c: Array = []
		for k in 3:
			var q: Vector3 = xf * v[idx[t + k]]
			p.append(Vector3((q.x - xmin) * s + 20.0, 980.0 - q.y * s, q.z))
			c.append(uv[idx[t + k]])
		var den: float = (p[1].y - p[2].y) * (p[0].x - p[2].x) + (p[2].x - p[1].x) * (p[0].y - p[2].y)
		if absf(den) < 1e-9:
			continue
		for y in range(maxi(int(floor(minf(p[0].y, minf(p[1].y, p[2].y)))), 0), mini(int(ceil(maxf(p[0].y, maxf(p[1].y, p[2].y)))) + 1, H)):
			for x in range(maxi(int(floor(minf(p[0].x, minf(p[1].x, p[2].x)))), 0), mini(int(ceil(maxf(p[0].x, maxf(p[1].x, p[2].x)))) + 1, W)):
				var l1: float = ((p[1].y - p[2].y) * (x - p[2].x) + (p[2].x - p[1].x) * (y - p[2].y)) / den
				var l2: float = ((p[2].y - p[0].y) * (x - p[2].x) + (p[0].x - p[2].x) * (y - p[2].y)) / den
				var l3: float = 1.0 - l1 - l2
				if l1 < 0.0 or l2 < 0.0 or l3 < 0.0:
					continue
				var z: float = l1 * p[0].z + l2 * p[1].z + l3 * p[2].z
				if z <= zb[y * W + x]:
					continue
				zb[y * W + x] = z
				var u: Vector2 = c[0] * l1 + c[1] * l2 + c[2] * l3
				var tx: int = clampi(int(u.x * TAM), 0, TAM - 1)
				var ty: int = clampi(int(u.y * TAM), 0, TAM - 1)
				var base: Color = alb.get_pixel(tx, ty)
				var m: Color = mascara.get_pixel(tx, ty)
				var e: float = maxf(m.r, maxf(m.g, m.b))
				var tinte: Color = Color(1.0, 0.85, 0.2)
				if m.r > 0.0:
					tinte = Color(1.0, 0.5, 0.2)
				out.set_pixel(x, y, (base * 0.45).lerp(tinte, e * 0.9) if e > 0.0 else base * 0.45)
	out.save_png(dir.path_join("totem_zonas_frente.png"))
	mascara.save_png(dir.path_join("totem_mascaras.png"))
