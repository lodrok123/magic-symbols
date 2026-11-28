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
var _radio_a: int = 3                        ## radio del desenfoque con el que se compara cada texel (más pequeño = solo líneas finas)
const RADIO_NORMAL: int = 8
const DILATAR: int = 1                       ## texels que engorda el trazo (que a distancia de juego no se rompa en puntos)
const SUAVIZAR: int = 1                      ## desenfoque final del borde (contra el parpadeo del mipmap)
var _fuente: String = "a"
var _u0: float = 0.02                        ## umbral inferior/superior del trazo sobre el detalle elegido (albedo: p90 ≈ 0,043; ~14 % de la zona queda como trazo)
var _u1: float = 0.05
var _signo_n: float = 1.0
var _umax: float = 0.3                       ## v4: cavidad de la normal por encima de la cual es un BISEL (borde de panel), no un surco de nudo
var _salida: String = ""                     ## ruta absoluta alternativa (`salida=`): para probar sin tocar el PNG bueno
var _banda_borde: int = 14                   ## v4: ancho (texels) de la franja junto al borde de la zona donde una línea se considera contorno del panel
var _margen_bisel: int = 4                  ## texels que se engorda el bisel antes de restarlo
var _area_min: int = 60                      ## v4: componentes de línea con menos texels que esto se tiran (motas sueltas)
var _cierre: int = 2                         ## v4: texels del cierre morfológico (une cortes pequeños de una línea)
var _cache: String = ""                      ## fichero donde se guarda/lee el raster de zonas (tarda un minuto; con la misma geometría vale siempre)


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
		if String(a).begins_with("salida="):
			_salida = String(a).substr(7)
		if String(a).begins_with("banda="):
			_banda_borde = String(a).substr(6).to_int()
		if String(a).begins_with("umax="):
			_umax = String(a).substr(5).to_float()
		if String(a).begins_with("bisel="):
			_margen_bisel = String(a).substr(6).to_int()
		if String(a).begins_with("radio="):
			_radio_a = String(a).substr(6).to_int()
		if String(a).begins_with("signo="):
			_signo_n = String(a).substr(6).to_float()
		if String(a).begins_with("area="):
			_area_min = String(a).substr(5).to_int()
		if String(a).begins_with("cierre="):
			_cierre = String(a).substr(7).to_int()
		if String(a).begins_with("cache="):
			_cache = String(a).substr(6)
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
	# 28/11 v4 (Pablo: «solo los CANALES tallados, líneas limpias»): la señal es CON SIGNO, solo lo hundido.
	#   a: lo MÁS OSCURO que su entorno en el albedo (las líneas de contorno oscuras de los nudos y del aro): desenfoque - luminancia, solo positivo.
	#   n: la cavidad de la normal: divergencia del campo (nx, ny) del mapa de normales (negativa/positiva según sea hundido o saliente; se prueba el signo con `signo=`).
	var borroso: PackedFloat32Array = _caja(lum, _radio_a)
	var d_a: PackedFloat32Array = PackedFloat32Array()
	d_a.resize(TAM * TAM)
	for i in TAM * TAM:
		d_a[i] = maxf(borroso[i] - lum[i], 0.0)
	d_a = _caja(d_a, 1)
	var nx: PackedFloat32Array = PackedFloat32Array()
	var ny: PackedFloat32Array = PackedFloat32Array()
	nx.resize(TAM * TAM)
	ny.resize(TAM * TAM)
	for y in TAM:
		for x in TAM:
			var q: Color = nor.get_pixel(x, y)
			nx[y * TAM + x] = (q.r - 0.5) * 2.0
			ny[y * TAM + x] = (q.g - 0.5) * 2.0
	nx = _caja(nx, 1)
	ny = _caja(ny, 1)
	var d_n: PackedFloat32Array = PackedFloat32Array()
	d_n.resize(TAM * TAM)
	for y in range(2, TAM - 2):
		for x in range(2, TAM - 2):
			# y de imagen crece hacia abajo y la g del mapa hacia arriba: de ahí el menos en la derivada de ny
			var div: float = (nx[y * TAM + x + 2] - nx[y * TAM + x - 2]) - (ny[(y + 2) * TAM + x] - ny[(y - 2) * TAM + x])
			d_n[y * TAM + x] = maxf(div * _signo_n, 0.0)
	d_n = _caja(d_n, 1)

	# --- zonas por texel ---
	var zona: PackedByteArray = PackedByteArray()      # 0 ninguna, 1 hombro izq, 2 hombro der, 3 medallón
	zona.resize(TAM * TAM)
	var choques: int = 0
	var neg: PackedByteArray = PackedByteArray()      # texels que alguna cara frontal NO quiere en ninguna zona
	neg.resize(TAM * TAM)
	var cargada: bool = _cache != "" and FileAccess.file_exists(_cache)
	if cargada:
		zona = FileAccess.get_file_as_bytes(_cache)
	for t in range(0, 0 if cargada else idx.size(), 3):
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
	if _cache != "" and not cargada:
		var fc: FileAccess = FileAccess.open(_cache, FileAccess.WRITE)
		fc.store_buffer(zona)
		fc.close()
	# Percentiles de cada señal DENTRO de las zonas (para elegir el umbral).
	for nombre in ["a", "n"]:
		var campo: PackedFloat32Array = d_a if nombre == "a" else d_n
		var vals: PackedFloat32Array = PackedFloat32Array()
		for i in TAM * TAM:
			if zona[i] != 0:
				vals.append(campo[i])
		vals.sort()
		print("señal ", nombre, " en zonas: p50=%.4f p70=%.4f p80=%.4f p90=%.4f p95=%.4f" % [vals[int(vals.size() * 0.5)], vals[int(vals.size() * 0.7)], vals[int(vals.size() * 0.8)], vals[int(vals.size() * 0.9)], vals[int(vals.size() * 0.95)]])
	# Limpieza: umbral -> apertura (quita motas) -> componentes pequeños fuera -> cierre (une cortes) -> suavizar el borde.
	var lineas_por: Dictionary = {}
	for nombre in ["a", "n"]:
		var campo2: PackedFloat32Array = d_a if nombre == "a" else d_n
		var m: PackedFloat32Array = PackedFloat32Array()
		m.resize(TAM * TAM)
		for i in TAM * TAM:
			m[i] = 1.0 if (zona[i] != 0 and campo2[i] > _u0) else 0.0
		if nombre == "n" and _umax > 0.0:
			# los BISELES de los paneles y del aro son cavidades mucho más fuertes (> umax) que los surcos de los nudos: se marcan, se engordan y se restan
			var fuerte: PackedFloat32Array = PackedFloat32Array()
			fuerte.resize(TAM * TAM)
			for i in TAM * TAM:
				fuerte[i] = 1.0 if campo2[i] > _umax else 0.0
			fuerte = _maximo(fuerte, _margen_bisel)
			for i in TAM * TAM:
				if fuerte[i] > 0.5:
					m[i] = 0.0
		m = _minimo(m, 1)
		m = _maximo(m, 1)
		# v4: las líneas que tocan el BORDE de la zona son el bisel del panel/aro (su contorno), no una inscripción: se tiran enteras.
		var banda: PackedFloat32Array = PackedFloat32Array()
		if _banda_borde > 0:
			var zin: PackedFloat32Array = PackedFloat32Array()
			zin.resize(TAM * TAM)
			for i in TAM * TAM:
				zin[i] = 1.0 if zona[i] != 0 else 0.0
			zin = _minimo(zin, _banda_borde)
			banda.resize(TAM * TAM)
			for i in TAM * TAM:
				banda[i] = 1.0 if (zona[i] != 0 and zin[i] < 0.5) else 0.0
		m = _quitar_motas(m, _area_min, banda)
		if _cierre > 0:
			m = _maximo(m, _cierre)
			m = _minimo(m, _cierre)
		for i in TAM * TAM:
			if zona[i] == 0:
				m[i] = 0.0
		lineas_por[nombre] = _caja(m, SUAVIZAR)
	var detalle: PackedFloat32Array = lineas_por[_fuente]
	var cuenta: Array = [0, 0, 0, 0]
	var img: Image = Image.create(TAM, TAM, false, Image.FORMAT_RGB8)
	for i in TAM * TAM:
		var z: int = zona[i]
		cuenta[z] += 1
		if z == 0:
			continue
		# v4: R = zona de los hombros, B = zona del medallón (binarias: dicen QUÉ zona es, no se ve), G = LÍNEA tallada (surco) con el borde suave.
		img.set_pixel(i % TAM, i / TAM, Color(1.0 if z == 1 else 0.0, detalle[i], 1.0 if z == 3 else 0.0))
	print("texels por zona (ninguna, hombros, -, medallon): ", cuenta)
	_dilatar(img, zona)
	var ruta_png: String = _salida if _salida != "" else ProjectSettings.globalize_path(SALIDA)
	var dir_salida: String = ruta_png.get_base_dir()
	DirAccess.make_dir_recursive_absolute(dir_salida)
	var err: int = img.save_png(ruta_png)
	print("guardado ", ruta_png, " err=", err, " fuente=", _fuente)
	if debug != "":
		for nombre in ["a", "n"]:
			var im2: Image = Image.create(TAM, TAM, false, Image.FORMAT_RGB8)
			var dd: PackedFloat32Array = lineas_por[nombre]
			for i in TAM * TAM:
				if zona[i] != 0:
					im2.set_pixel(i % TAM, i / TAM, Color(0.0, dd[i], 0.0))
			_debug(debug, nombre, malla, v, uv, idx, im2, alb)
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


## Mínimo separable (adelgaza lo brillante r texels).
func _minimo(src: PackedFloat32Array, r: int) -> PackedFloat32Array:
	var inv: PackedFloat32Array = PackedFloat32Array()
	inv.resize(TAM * TAM)
	for i in TAM * TAM:
		inv[i] = 1.0 - src[i]
	inv = _maximo(inv, r)
	for i in TAM * TAM:
		inv[i] = 1.0 - inv[i]
	return inv


## Quita las componentes conexas (4 vecinos) de la máscara 0/1 con menos de `area` texels.
func _quitar_motas(src: PackedFloat32Array, area: int, banda: PackedFloat32Array = PackedFloat32Array(), min_en_banda: int = 12) -> PackedFloat32Array:
	var dst: PackedFloat32Array = src.duplicate()
	var visto: PackedByteArray = PackedByteArray()
	visto.resize(TAM * TAM)
	var pila: PackedInt32Array = PackedInt32Array()
	for ini in TAM * TAM:
		if src[ini] < 0.5 or visto[ini] != 0:
			continue
		var comp: PackedInt32Array = PackedInt32Array()
		pila.clear()
		pila.append(ini)
		visto[ini] = 1
		while not pila.is_empty():
			var c: int = pila[pila.size() - 1]
			pila.resize(pila.size() - 1)
			comp.append(c)
			var cx: int = c % TAM
			var cy: int = c / TAM
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx2: int = cx + d.x
				var ny2: int = cy + d.y
				if nx2 < 0 or ny2 < 0 or nx2 >= TAM or ny2 >= TAM:
					continue
				var ni: int = ny2 * TAM + nx2
				if src[ni] >= 0.5 and visto[ni] == 0:
					visto[ni] = 1
					pila.append(ni)
		var en_banda: int = 0
		if not banda.is_empty():
			for c in comp:
				if banda[c] > 0.5:
					en_banda += 1
		if comp.size() < area or (not banda.is_empty() and en_banda >= min_en_banda):
			for c in comp:
				dst[c] = 0.0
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
func _debug(dir: String, nombre: String, malla: MeshInstance3D, v: PackedVector3Array, uv: PackedVector2Array, idx: PackedInt32Array, mascara: Image, alb: Image) -> void:
	var esc: float = 2.0                  # el doble de resolución que la foto de referencia de las zonas: para ver si las líneas son limpias
	var W: int = int(900 * esc)
	var H: int = int(1000 * esc)
	var xmin: float = -0.8908
	var s: float = 330.4 * esc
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
			p.append(Vector3((q.x - xmin) * s + 20.0 * esc, 980.0 * esc - q.y * s, q.z))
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
				# v4: solo el canal G (las líneas) en amarillo sobre la piedra apagada; así se ve exactamente lo que encendería el juego
				out.set_pixel(x, y, (base * 0.35).lerp(Color(1.0, 0.9, 0.25), m.g))
	out.save_png(dir.path_join("lineas_frente_%s.png" % nombre))
	var zona_alta: Image = out.get_region(Rect2i(0, int(250 * esc), W, int(450 * esc)))     # medallón y hombros
	zona_alta.save_png(dir.path_join("lineas_zonas_%s.png" % nombre))
