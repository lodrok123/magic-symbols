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
## v5: TRENZA del aro del medallón generada por fórmula (dos listones que se cruzan alrededor del aro; cada liston se dibuja con sus dos BORDES, que son los surcos tallados; en cada
## cruce el liston «de abajo» se corta donde lo tapa el de arriba). Medida sobre la tira polar (`anillo_polar.png`, modo debug): centro algo por debajo del círculo del medallón,
## radio medio de la hebra, 18 cruces (= 9 periodos), un cruce hacia los 3 grados. Se retoca con los argumentos `ring_*=`.
var _ring_cx: float = 0.007
var _ring_cy: float = 2.332
var _ring_r: float = 0.46                    ## radio medio de la trenza (m)
var _ring_a: float = 0.04                    ## amplitud de cada hebra (m)
var _ring_hw: float = 0.011                  ## medio ancho del liston (el surco va en cada borde) (m)
var _ring_n: int = 9                         ## periodos de la trenza (cruces = 2N)
var _ring_th0: float = 12.0                  ## ángulo (grados) de un cruce
var _linea_m: float = 0.009                  ## ANCHO_LINEA de la trenza en metros (ancho total del trazo)
var _ring_ajuste: bool = false             ## `ring_ajuste=1`: busca por rejilla los parámetros que mejor caen sobre el surco real
var _ring_rmin: float = 0.36
var _ring_rmax: float = 0.56
## v6: CÍRCULO PEQUEÑO DE LA BASE (los anillos concéntricos tallados del «botón» de abajo): cuarta zona. Se marca en el PNG con R y B a la vez (R = hombros, B = medallón, R+B = base).
## v7 (Pablo: «ES ESTE», rodeando la banda de nudos curvada bajo el círculo mediano): la zona 4 ya NO es el círculo de la base sino la BANDA DE NUDOS (el panel con la trenza celta entre
## el círculo mediano y el círculo pequeño). Polígono medido sobre la foto frontal de depuración a doble resolución (1800x2000: x = (px-40)/660,8 - 0,8908 ; y = (1960-py)/660,8).
const BANDA_PX: PackedVector2Array = [Vector2(235, 1450), Vector2(300, 1390), Vector2(420, 1320), Vector2(540, 1285), Vector2(640, 1275), Vector2(740, 1285), Vector2(860, 1320),
		Vector2(980, 1390), Vector2(1040, 1450), Vector2(1030, 1510), Vector2(960, 1560), Vector2(840, 1610), Vector2(740, 1635), Vector2(640, 1645), Vector2(540, 1635),
		Vector2(440, 1610), Vector2(320, 1560), Vector2(250, 1510)]
## La trenza de la banda es regular: dos listones que se cruzan a lo largo de una curva (parábola) casi horizontal. Parámetros en metros de la pieza: u0 = x del cruce central,
## y0 = y de la curva en u0, k = curvatura (y = y0 + k·u²), A = amplitud de cada hebra, hw = medio ancho del liston (los surcos van en sus bordes), P = periodo (dos cruces por periodo),
## L = semilargo del tramo trenzado. Se ajustan con `banda_ajuste=1` (descenso por coordenadas sobre la cavidad de la normal) y se pueden fijar con `banda_<clave>=valor`.
var _bn: Dictionary = {"u0": -0.003, "y0": 0.7067, "k": 0.369, "A": 0.0694, "hw": 0.0208, "P": 0.4253, "L": 0.42}
var _banda_modo: String = "trenza"           ## «trenza» (fórmula) o «esqueleto»
var _banda_ajuste: bool = false
const BASE_CENTRO: Vector2 = Vector2(0.011, 0.2875)
const BASE_RADIO_ZONA: float = 0.16
var _base_cx: float = 0.008                  ## v6: ajustados por rejilla sobre la cavidad de la normal (`base_ajuste=1`)
var _base_cy: float = 0.2815
var _base_radios: Array = [0.1245, 0.0745]    ## circunferencias de luz: borde exterior del anillo y borde del botón central (m)
var _base_ajuste: bool = false
var _aro_modo: String = "bordes"            ## «trenza» (v5), «bordes» (dos circunferencias sobre el borde exterior e interior reales del aro) o «ambos»
var _aro_radios: Array = [0.5095, 0.405]     ## radios de los bordes exterior e interior del aro (m)
var _aro_ajuste_c: bool = false
const RPOLAR_MIN: float = 0.28
const RPOLAR_MAX: float = 0.56
const FOTO_X_MIN: float = -0.8908
const FOTO_ESCALA: float = 330.4
const EJE_ESPEJO: float = 0.011
const PISO_LISO: float = 0.0                ## 28/11 v2: la piedra lisa de la zona no brilla nada (solo el trazo tallado)
const BORDE_ZONA: int = 3                    ## v3: texels de suavizado del borde de la zona (hacia dentro)
var _radio_a: int = 3                        ## radio del desenfoque con el que se compara cada texel (más pequeño = solo líneas finas)
const RADIO_NORMAL: int = 8
const DILATAR: int = 1                       ## texels que engorda el trazo (que a distancia de juego no se rompa en puntos)
const SUAVIZAR: int = 1                      ## desenfoque final del borde (contra el parpadeo del mipmap)
var _fuente: String = "n"
var _u0: float = 0.13                        ## umbral inferior/superior del trazo sobre el detalle elegido (albedo: p90 ≈ 0,043; ~14 % de la zona queda como trazo)
var _u1: float = 0.05
var _signo_n: float = 1.0
var _umax: float = 0.0                       ## v4: cavidad de la normal por encima de la cual es un BISEL (borde de panel), no un surco de nudo
var _modo: String = "esqueleto"              ## v5: "esqueleto" = líneas vectorizadas (esqueleto de la cavidad, sin cabos, cortes unidos) a ANCHO_LINEA constante; "umbral" = la v4
var _u_lo: float = 0.13                      ## v5: umbral bajo (más completo) con el que se busca el surco antes de adelgazarlo a esqueleto
var _cierre_lo: int = 2
var _ancho: int = 3                          ## ANCHO_LINEA: radio en texels (2048) de la línea; el ancho total es 2*radio+1
var _poda_final: int = 12                    ## v7: poda final de ramas cortas (antes 6)
var _esq_min: int = 80                       ## v7: esqueleto con menos texels (engordado 1) que esto = punto suelto, se tira
var _ancho_h: int = 2                        ## v7: radio de la línea de los HOMBROS (más fina que la banda)
var _poda: int = 14                          ## cabos de esqueleto más cortos que esto se podan
var _puente: int = 24                        ## texels máximos para unir el cabo de una línea con otra línea cercana
var _salida: String = ""                     ## ruta absoluta alternativa (`salida=`): para probar sin tocar el PNG bueno
var _banda_borde: int = 7                   ## v4: ancho (texels) de la franja junto al borde de la zona donde una línea se considera contorno del panel
var _margen_bisel: int = 4                  ## texels que se engorda el bisel antes de restarlo
var _area_min: int = 150                     ## v4: componentes de línea con menos texels que esto se tiran (motas sueltas)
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
		if String(a).begins_with("ring_"):
			var kv: PackedStringArray = String(a).substr(5).split("=")
			match kv[0]:
				"cx": _ring_cx = kv[1].to_float()
				"cy": _ring_cy = kv[1].to_float()
				"r": _ring_r = kv[1].to_float()
				"a": _ring_a = kv[1].to_float()
				"hw": _ring_hw = kv[1].to_float()
				"n": _ring_n = kv[1].to_int()
				"th0": _ring_th0 = kv[1].to_float()
				"ancho": _linea_m = kv[1].to_float()
				"ajuste": _ring_ajuste = kv[1] == "1"
		if String(a).begins_with("banda_"):
			var kbn: PackedStringArray = String(a).substr(6).split("=")
			if kbn[0] == "modo":
				_banda_modo = kbn[1]
			elif kbn[0] == "ajuste":
				_banda_ajuste = kbn[1] == "1"
			else:
				_bn[kbn[0]] = kbn[1].to_float()
		if String(a).begins_with("base_"):
			var kb: PackedStringArray = String(a).substr(5).split("=")
			match kb[0]:
				"cx": _base_cx = kb[1].to_float()
				"cy": _base_cy = kb[1].to_float()
				"r": _base_radios = Array(kb[1].split(",")).map(func(t): return float(t))
				"ajuste": _base_ajuste = kb[1] == "1"
		if String(a).begins_with("aro_"):
			var ka: PackedStringArray = String(a).substr(4).split("=")
			match ka[0]:
				"modo": _aro_modo = ka[1]
				"r": _aro_radios = Array(ka[1].split(",")).map(func(t): return float(t))
				"ajuste": _aro_ajuste_c = ka[1] == "1"
		if String(a).begins_with("modo="):
			_modo = String(a).substr(5)
		if String(a).begins_with("lo="):
			_u_lo = String(a).substr(3).to_float()
		if String(a).begins_with("cierrelo="):
			_cierre_lo = String(a).substr(9).to_int()
		if String(a).begins_with("ancho="):
			_ancho = String(a).substr(6).to_int()
		if String(a).begins_with("podafinal="):
			_poda_final = String(a).substr(10).to_int()
		if String(a).begins_with("esqmin="):
			_esq_min = String(a).substr(7).to_int()
		if String(a).begins_with("anchoh="):
			_ancho_h = String(a).substr(7).to_int()
		if String(a).begins_with("poda="):
			_poda = String(a).substr(5).to_int()
		if String(a).begins_with("puente="):
			_puente = String(a).substr(7).to_int()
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
	var banda_poly: PackedVector2Array = PackedVector2Array()
	for bp in BANDA_PX:
		banda_poly.append(Vector2((bp.x - 40.0) / 660.8 + FOTO_X_MIN, (1960.0 - bp.y) / 660.8))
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
	var pos_x: PackedFloat32Array = PackedFloat32Array()
	var pos_y: PackedFloat32Array = PackedFloat32Array()
	pos_x.resize(TAM * TAM)
	pos_y.resize(TAM * TAM)
	var cargada: bool = _cache != "" and FileAccess.file_exists(_cache)
	if cargada:
		var fc0: FileAccess = FileAccess.open(_cache, FileAccess.READ)
		zona = fc0.get_buffer(TAM * TAM)
		pos_x = fc0.get_buffer(TAM * TAM * 4).to_float32_array()
		pos_y = fc0.get_buffer(TAM * TAM * 4).to_float32_array()
		fc0.close()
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
				elif Geometry2D.is_point_in_polygon(q, banda_poly):
					z = 4
				elif Geometry2D.is_point_in_polygon(q, izq) or Geometry2D.is_point_in_polygon(q, der):
					z = 1       # los dos hombros comparten isla de UV (espejo): una sola máscara, el lado lo decide el shader por la posición
				if z == 0:
					neg[y * TAM + x] = 1
				else:
					var antes: int = zona[y * TAM + x]
					if antes != 0 and antes != z:
						choques += 1                    # el mismo texel lo piden dos zonas (UV compartida entre dos caras)
					zona[y * TAM + x] = z
					pos_x[y * TAM + x] = p.x
					pos_y[y * TAM + x] = p.y
	print("texels con conflicto entre zonas (medallón/hombros): ", choques)
	var contaminados: int = 0
	for i in TAM * TAM:
		if zona[i] != 0 and neg[i] != 0:
			contaminados += 1
	print("texels de zona que otra cara frontal usa FUERA de la zona (se encenderían ahí también): ", contaminados)
	if _cache != "" and not cargada:
		var fc: FileAccess = FileAccess.open(_cache, FileAccess.WRITE)
		fc.store_buffer(zona)
		fc.store_buffer(pos_x.to_byte_array())
		fc.store_buffer(pos_y.to_byte_array())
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
		if nombre == "n" and _modo == "esqueleto":
			lineas_por[nombre] = _lineas_esqueleto(campo2, zona)
			if _ring_ajuste:
				_ajustar_trenza(pos_x, pos_y, zona, campo2)
			var trenza: PackedFloat32Array = _anillo_trenza(pos_x, pos_y, zona)
			var lp: PackedFloat32Array = lineas_por[nombre]
			if _base_ajuste:
				var fb: Array = _ajustar_circulos(pos_x, pos_y, zona, campo2, 4, _base_cx, _base_cy, _base_radios, 0.006, 0.012)
				_base_cx = fb[0]
				_base_cy = fb[1]
				_base_radios = fb.slice(2)
			if _aro_ajuste_c:
				var fa: Array = _ajustar_circulos(pos_x, pos_y, zona, campo2, 3, _ring_cx, _ring_cy, _aro_radios, 0.008, 0.02)
				_aro_radios = fa.slice(2)
				_ring_cx = fa[0]
				_ring_cy = fa[1]
			if _banda_modo == "trenza" and _banda_ajuste:
				_ajustar_banda(pos_x, pos_y, zona, campo2)
			print("BANDA: ", str(_bn))
			print("BASE: cx=%.4f cy=%.4f radios=%s   ARO bordes: cx=%.4f cy=%.4f radios=%s" % [_base_cx, _base_cy, str(_base_radios), _ring_cx, _ring_cy, str(_aro_radios)])
			for i in TAM * TAM:
				if zona[i] == 3:
					var vb: float = _valor_circulos(pos_x[i], pos_y[i], _ring_cx, _ring_cy, _aro_radios)
					if _aro_modo == "trenza":
						lp[i] = trenza[i]        # el aro por fórmula de trenza
					elif _aro_modo == "bordes":
						lp[i] = vb
					else:
						lp[i] = maxf(vb, trenza[i])
				elif zona[i] == 4 and _banda_modo == "trenza":
					lp[i] = _valor_banda(pos_x[i], pos_y[i])
			lineas_por[nombre] = lp
	var detalle: PackedFloat32Array = lineas_por[_fuente]
	var cuenta: Array = [0, 0, 0, 0, 0]
	var img: Image = Image.create(TAM, TAM, false, Image.FORMAT_RGB8)
	for i in TAM * TAM:
		var z: int = zona[i]
		cuenta[z] += 1
		if z == 0:
			continue
		# v4: R = zona de los hombros, B = zona del medallón (binarias: dicen QUÉ zona es, no se ve), G = LÍNEA tallada (surco) con el borde suave.
		img.set_pixel(i % TAM, i / TAM, Color(1.0 if (z == 1 or z == 4) else 0.0, detalle[i], 1.0 if (z == 3 or z == 4) else 0.0))
	print("texels por zona (ninguna, hombros, -, medallon, base): ", cuenta)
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
		var im0: Image = Image.create(TAM, TAM, false, Image.FORMAT_RGB8)
		_debug(debug, "alb", malla, v, uv, idx, im0, alb)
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


## v5: la trenza del aro por fórmula. Para cada texel del medallón (posición en la pieza -> polares alrededor del centro del aro) se mide la distancia, perpendicular a la hebra, a los dos
## bordes de cada uno de los dos listones r_k(t) = R + A * sin(N * (t - t0) + k * PI); el liston de abajo se corta donde lo tapa el de arriba (el de arriba alterna en cada cruce).
func _anillo_trenza(pos_x: PackedFloat32Array, pos_y: PackedFloat32Array, zona: PackedByteArray) -> PackedFloat32Array:
	var res: PackedFloat32Array = PackedFloat32Array()
	res.resize(TAM * TAM)
	for i in TAM * TAM:
		if zona[i] == 3:
			res[i] = _valor_trenza(pos_x[i], pos_y[i])
	return res


## Valor 0..1 de un juego de circunferencias concéntricas (radios en m, ancho `_linea_m`) en el punto (x, y) de la pieza.
func _valor_circulos(x: float, y: float, cx: float, cy: float, radios: Array) -> float:
	var dx: float = x - cx
	var dy: float = y - cy
	var r: float = sqrt(dx * dx + dy * dy)
	var mejor: float = 1e9
	for rr in radios:
		mejor = minf(mejor, absf(r - float(rr)))
	return 1.0 - smoothstep(_linea_m * 0.5 - 0.0012, _linea_m * 0.5 + 0.0012, mejor)


## Ajusta por rejilla el centro y los radios de circunferencias a los surcos reales (cavidad de la normal): para cada centro, cada radio se busca por separado en +-`rango` (paso 1/4 del rango).
func _ajustar_circulos(pos_x: PackedFloat32Array, pos_y: PackedFloat32Array, zona: PackedByteArray, campo: PackedFloat32Array, zid: int, cx0: float, cy0: float, radios0: Array, rango_c: float, rango_r: float) -> Array:
	var pts: PackedInt32Array = PackedInt32Array()
	for y in range(0, TAM, 2):
		for x in range(0, TAM, 2):
			if zona[y * TAM + x] == zid:
				pts.append(y * TAM + x)
	var mejor_total: float = -1.0
	var mejor: Array = []
	var pasos_c: Array = [-1.0, -0.5, 0.0, 0.5, 1.0]
	for ix in pasos_c:
		for iy in pasos_c:
			var cx: float = cx0 + float(ix) * rango_c
			var cy: float = cy0 + float(iy) * rango_c
			# radio de cada texel respecto a este centro y la cavidad ahí
			var total: float = 0.0
			var elegidos: Array = []
			for r0 in radios0:
				var mejor_r: float = float(r0)
				var mejor_s: float = -1.0
				for kr in range(-8, 9):
					var rr: float = float(r0) + rango_r * float(kr) / 8.0
					var suma: float = 0.0
					var peso: float = 0.0
					for i in pts:
						var dx: float = pos_x[i] - cx
						var dy: float = pos_y[i] - cy
						var d: float = absf(sqrt(dx * dx + dy * dy) - rr)
						if d < _linea_m * 0.5:
							suma += minf(campo[i], 0.4)
							peso += 1.0
					var sc: float = suma / maxf(peso, 1.0)
					if sc > mejor_s:
						mejor_s = sc
						mejor_r = rr
				total += mejor_s
				elegidos.append(mejor_r)
			if total > mejor_total:
				mejor_total = total
				mejor = [cx, cy] + elegidos
	print("AJUSTE CIRCULOS zona %d: puntuación %.4f  %s" % [zid, mejor_total, str(mejor)])
	return mejor


## Valor 0..1 de la trenza de la banda en un punto de la pieza (misma construcción que el aro, pero a lo largo de una parábola).
func _valor_banda(x: float, y: float) -> float:
	var u: float = x - float(_bn["u0"])
	if absf(u) > float(_bn["L"]):
		return 0.0
	var a: float = float(_bn["A"])
	var hw: float = float(_bn["hw"])
	var w: float = TAU / float(_bn["P"])
	var yc: float = float(_bn["y0"]) + float(_bn["k"]) * u * u
	var sl_c: float = 2.0 * float(_bn["k"]) * u
	var v: float = y - yc
	var fase: float = w * u
	var j: int = int(round(fase / PI))
	var arriba: int = posmod(j, 2)
	var dist_eje: Array = [0.0, 0.0]
	for k in 2:
		var ph: float = fase + float(k) * PI
		var vk: float = a * sin(ph)
		var sl: float = a * w * cos(ph) + sl_c
		dist_eje[k] = (v - vk) / sqrt(1.0 + sl * sl)
	var d_arriba: float = absf(float(dist_eje[arriba]))
	var mejor: float = 1e9
	for k in 2:
		for e in [-1.0, 1.0]:
			var d: float = absf(float(dist_eje[k]) - e * hw)
			if k != arriba and d_arriba < hw + _linea_m * 0.5:
				continue
			mejor = minf(mejor, d)
	return 1.0 - smoothstep(_linea_m * 0.5 - 0.0012, _linea_m * 0.5 + 0.0012, mejor)


## Descenso por coordenadas de los parámetros de la trenza de la banda: media de la cavidad a lo largo de la línea (con una cobertura mínima para que no se encoja).
func _ajustar_banda(pos_x: PackedFloat32Array, pos_y: PackedFloat32Array, zona: PackedByteArray, campo: PackedFloat32Array) -> void:
	var pts: PackedInt32Array = PackedInt32Array()
	for y in range(0, TAM, 4):
		for x in range(0, TAM, 4):
			if zona[y * TAM + x] == 4:
				pts.append(y * TAM + x)
	var claves: Array = ["u0", "y0", "k", "A", "hw", "P"]
	var pasos: Dictionary = {"u0": 0.02, "y0": 0.02, "k": 0.12, "A": 0.015, "hw": 0.006, "P": 0.03}
	var peso0: float = -1.0
	var mejor_s: float = -1.0
	for ronda in 4:
		for cl in claves:
			var base_v: float = float(_bn[cl])
			var st: float = float(pasos[cl]) / pow(2.0, float(ronda))
			var elegido: float = base_v
			for cand in [base_v - st, base_v, base_v + st]:
				_bn[cl] = cand
				var suma: float = 0.0
				var peso: float = 0.0
				for i in pts:
					var v: float = _valor_banda(pos_x[i], pos_y[i])
					if v > 0.0:
						suma += v * minf(campo[i], 0.4)
						peso += v
				if peso0 < 0.0:
					peso0 = maxf(peso, 1.0)
				var sc: float = suma / maxf(peso, 1.0) * minf(1.0, peso / (0.8 * peso0))
				if sc > mejor_s:
					mejor_s = sc
					elegido = cand
			_bn[cl] = elegido
		print("  ronda %d: puntuación %.4f  %s" % [ronda, mejor_s, str(_bn)])


## Valor 0..1 de la trenza en un punto de la pieza (x, y en metros).
func _valor_trenza(x: float, y: float) -> float:
	var t0: float = deg_to_rad(_ring_th0)
	var nn: float = float(_ring_n)
	var suav: float = 0.0012
	var dx: float = x - _ring_cx
	var dy: float = y - _ring_cy
	var r: float = sqrt(dx * dx + dy * dy)
	if r < _ring_rmin or r > _ring_rmax:
		return 0.0
	var th: float = atan2(dy, dx)
	var fase: float = nn * (th - t0)
	var j: int = int(round(fase / PI))
	var arriba: int = posmod(j, 2)         # qué hebra queda por encima en el cruce más cercano (alterna)
	var dist_eje: Array = [0.0, 0.0]
	for k in 2:
		var ph: float = fase + float(k) * PI
		var rk: float = _ring_r + _ring_a * sin(ph)
		var sl: float = _ring_a * nn * cos(ph) / maxf(r, 0.05)
		dist_eje[k] = (r - rk) / sqrt(1.0 + sl * sl)
	var d_arriba: float = absf(float(dist_eje[arriba]))
	var mejor: float = 1e9
	for k in 2:
		for e in [-1.0, 1.0]:
			var d: float = absf(float(dist_eje[k]) - e * _ring_hw)
			if k != arriba and d_arriba < _ring_hw + _linea_m * 0.5:
				continue                        # el liston de abajo no se ve dentro del cuerpo del de arriba
			mejor = minf(mejor, d)
	return 1.0 - smoothstep(_linea_m * 0.5 - suav, _linea_m * 0.5 + suav, mejor)


## Busca los parámetros de la trenza que mejor caen sobre los surcos reales (cavidad de la normal): media de la cavidad a lo largo de la línea, con muestreo de 1 texel de cada 3.
func _ajustar_trenza(pos_x: PackedFloat32Array, pos_y: PackedFloat32Array, zona: PackedByteArray, campo: PackedFloat32Array) -> void:
	var pts: PackedInt32Array = PackedInt32Array()
	for y in range(0, TAM, 3):
		for x in range(0, TAM, 3):
			if zona[y * TAM + x] == 3:
				pts.append(y * TAM + x)
	var mejor_p: Array = []
	var mejor_s: float = -1.0
	var th0_orig: float = _ring_th0
	var r_orig: float = _ring_r
	var a_orig: float = _ring_a
	var hw_orig: float = _ring_hw
	var cy_orig: float = _ring_cy
	var cx_orig: float = _ring_cx
	for cy in [cy_orig - 0.006, cy_orig, cy_orig + 0.006]:
		for cx in [cx_orig - 0.006, cx_orig, cx_orig + 0.006]:
			for rr in [r_orig - 0.01, r_orig, r_orig + 0.01]:
				for aa in [a_orig - 0.01, a_orig, a_orig + 0.01]:
					for hw in [hw_orig - 0.003, hw_orig, hw_orig + 0.003]:
						for th in range(0, 20, 2):
							_ring_cx = cx
							_ring_cy = cy
							_ring_r = rr
							_ring_a = aa
							_ring_hw = hw
							_ring_th0 = float(th)
							var suma: float = 0.0
							var peso: float = 0.0
							for i in pts:
								var v: float = _valor_trenza(pos_x[i], pos_y[i])
								if v > 0.0:
									suma += v * minf(campo[i], 0.4)
									peso += v
							var sc: float = suma / maxf(peso, 1.0)
							if sc > mejor_s:
								mejor_s = sc
								mejor_p = [cx, cy, rr, aa, hw, float(th)]
	print("AJUSTE TRENZA: puntuación %.4f  cx=%.4f cy=%.4f r=%.4f a=%.4f hw=%.4f th0=%.1f" % [mejor_s, mejor_p[0], mejor_p[1], mejor_p[2], mejor_p[3], mejor_p[4], mejor_p[5]])
	_ring_cx = mejor_p[0]
	_ring_cy = mejor_p[1]
	_ring_r = mejor_p[2]
	_ring_a = mejor_p[3]
	_ring_hw = mejor_p[4]
	_ring_th0 = mejor_p[5]


## v5: líneas vectorizadas. 1) los contornos de bisel se detectan con el umbral alto y la regla de la franja de borde, y se restan engordados; 2) con un umbral más bajo se busca el
## surco completo, se cierra y se limpia; 3) se adelgaza a esqueleto (Zhang-Suen), se podan los cabos cortos y se UNEN los cortes (cabo -> línea cercana); 4) se engorda a ancho constante
## (círculo de radio _ancho) y se suaviza el borde (antialias + una caída corta que hace de halo).
func _lineas_esqueleto(campo: PackedFloat32Array, zona: PackedByteArray) -> PackedFloat32Array:
	var m0: PackedFloat32Array = PackedFloat32Array()
	m0.resize(TAM * TAM)
	for i in TAM * TAM:
		m0[i] = 1.0 if (zona[i] != 0 and campo[i] > _u0) else 0.0
	m0 = _minimo(m0, 1)
	m0 = _maximo(m0, 1)
	var zin: PackedFloat32Array = PackedFloat32Array()
	zin.resize(TAM * TAM)
	for i in TAM * TAM:
		zin[i] = 1.0 if zona[i] != 0 else 0.0
	zin = _minimo(zin, _banda_borde)
	var banda: PackedFloat32Array = PackedFloat32Array()
	banda.resize(TAM * TAM)
	for i in TAM * TAM:
		banda[i] = 1.0 if (zona[i] != 0 and zin[i] < 0.5) else 0.0
	var k1: PackedFloat32Array = _quitar_motas(m0, _area_min)
	var k2: PackedFloat32Array = _quitar_motas(m0, _area_min, banda)
	var bis: PackedFloat32Array = PackedFloat32Array()
	bis.resize(TAM * TAM)
	for i in TAM * TAM:
		bis[i] = 1.0 if (k1[i] > 0.5 and k2[i] < 0.5) else 0.0
	bis = _maximo(bis, _margen_bisel)
	var lo: PackedFloat32Array = PackedFloat32Array()
	lo.resize(TAM * TAM)
	for i in TAM * TAM:
		lo[i] = 1.0 if (zona[i] != 0 and campo[i] > _u_lo and bis[i] < 0.5) else 0.0
	if _cierre_lo > 0:
		lo = _maximo(lo, _cierre_lo)
		lo = _minimo(lo, _cierre_lo)
	for i in TAM * TAM:
		if zona[i] == 0 or bis[i] > 0.5:
			lo[i] = 0.0
	lo = _quitar_motas(lo, _area_min)
	var sk: PackedByteArray = _esqueleto(lo)
	_podar(sk, _poda)
	_unir_cortes(sk, _puente)
	_podar(sk, _poda_final)
	var fin: PackedFloat32Array = PackedFloat32Array()
	fin.resize(TAM * TAM)
	for i in TAM * TAM:
		fin[i] = 1.0 if (sk[i] != 0 and zona[i] != 0) else 0.0
	# v7: fuera los trozos de esqueleto muy cortos (puntos sueltos): se engordan 1 texel, se quitan los componentes pequeños y se vuelve al esqueleto
	var unidos: PackedFloat32Array = _quitar_motas(_maximo(fin, 1), _esq_min)
	for i in TAM * TAM:
		if unidos[i] < 0.5:
			fin[i] = 0.0
	var fin_h: PackedFloat32Array = _maximo(fin, _ancho_h)
	var fin_b: PackedFloat32Array = _maximo(fin, _ancho)
	for i in TAM * TAM:
		fin[i] = fin_b[i] if zona[i] == 4 else fin_h[i]
	fin = _caja(fin, 1)
	for i in TAM * TAM:
		fin[i] = smoothstep(0.25, 0.75, fin[i]) if zona[i] != 0 else 0.0
	return _caja(fin, SUAVIZAR)


const _VECINOS8: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]


## Adelgazado de Zhang-Suen sobre una máscara 0/1: devuelve 1 en el esqueleto de 1 texel.
func _esqueleto(src: PackedFloat32Array) -> PackedByteArray:
	var g: PackedByteArray = PackedByteArray()
	g.resize(TAM * TAM)
	var fg: PackedInt32Array = PackedInt32Array()
	for i in TAM * TAM:
		if src[i] > 0.5 and (i % TAM) > 1 and (i % TAM) < TAM - 2 and (i / TAM) > 1 and (i / TAM) < TAM - 2:
			g[i] = 1
			fg.append(i)
	var cambio: bool = true
	while cambio:
		cambio = false
		for paso in 2:
			var borrar: PackedInt32Array = PackedInt32Array()
			for i in fg:
				var p2: int = g[i - TAM]
				var p3: int = g[i - TAM + 1]
				var p4: int = g[i + 1]
				var p5: int = g[i + TAM + 1]
				var p6: int = g[i + TAM]
				var p7: int = g[i + TAM - 1]
				var p8: int = g[i - 1]
				var p9: int = g[i - TAM - 1]
				var b: int = p2 + p3 + p4 + p5 + p6 + p7 + p8 + p9
				if b < 2 or b > 6:
					continue
				var a: int = (1 if (p2 == 0 and p3 == 1) else 0) + (1 if (p3 == 0 and p4 == 1) else 0) + (1 if (p4 == 0 and p5 == 1) else 0) + (1 if (p5 == 0 and p6 == 1) else 0) \
						+ (1 if (p6 == 0 and p7 == 1) else 0) + (1 if (p7 == 0 and p8 == 1) else 0) + (1 if (p8 == 0 and p9 == 1) else 0) + (1 if (p9 == 0 and p2 == 1) else 0)
				if a != 1:
					continue
				if paso == 0:
					if p2 * p4 * p6 != 0 or p4 * p6 * p8 != 0:
						continue
				else:
					if p2 * p4 * p8 != 0 or p2 * p6 * p8 != 0:
						continue
				borrar.append(i)
			if not borrar.is_empty():
				cambio = true
				for i in borrar:
					g[i] = 0
				var resto: PackedInt32Array = PackedInt32Array()
				for i in fg:
					if g[i] != 0:
						resto.append(i)
				fg = resto
	return g


func _n_vecinos(g: PackedByteArray, i: int) -> int:
	var n: int = 0
	for d in _VECINOS8:
		n += g[i + d.y * TAM + d.x]
	return n


## Recorre desde un cabo (1 vecino) hasta un cruce (>= 3 vecinos) o `max_len` texels; devuelve los índices recorridos y si llegó a un cruce.
func _recorrer_cabo(g: PackedByteArray, ini: int, max_len: int) -> Dictionary:
	var camino: PackedInt32Array = PackedInt32Array([ini])
	var previo: int = -1
	var actual: int = ini
	var cruce: bool = false
	for _k in max_len:
		var sig: int = -1
		var cuantos: int = 0
		for d in _VECINOS8:
			var j: int = actual + d.y * TAM + d.x
			if g[j] != 0 and j != previo and not camino.has(j):
				sig = j
				cuantos += 1
		if cuantos == 0:
			break
		if cuantos > 1 or _n_vecinos(g, sig) >= 3:
			cruce = true
			break
		previo = actual
		actual = sig
		camino.append(actual)
	return {"camino": camino, "cruce": cruce}


## Poda los cabos de esqueleto más cortos que `largo` que acaban en un cruce (las «barbas»).
func _podar(g: PackedByteArray, largo: int) -> void:
	for _pasada in 2:
		var extremos: PackedInt32Array = PackedInt32Array()
		for i in range(TAM * 2, TAM * (TAM - 2)):
			if g[i] != 0 and (i % TAM) > 1 and (i % TAM) < TAM - 2 and _n_vecinos(g, i) == 1:
				extremos.append(i)
		for e in extremos:
			if g[e] == 0:
				continue
			var r: Dictionary = _recorrer_cabo(g, e, largo)
			if r["cruce"]:
				for c in (r["camino"] as PackedInt32Array):
					g[c] = 0


## Une cada extremo suelto con el punto de otra línea más cercano (hasta `dist` texels, hacia delante) trazando un segmento recto: arregla los cortes de la cavidad.
func _unir_cortes(g: PackedByteArray, dist: int) -> void:
	var extremos: PackedInt32Array = PackedInt32Array()
	for i in range(TAM * 2, TAM * (TAM - 2)):
		if g[i] != 0 and (i % TAM) > 1 and (i % TAM) < TAM - 2 and _n_vecinos(g, i) == 1:
			extremos.append(i)
	for e in extremos:
		var propio: Dictionary = _recorrer_cabo(g, e, dist + 6)
		var camino: PackedInt32Array = propio["camino"]
		var ex: int = e % TAM
		var ey: int = e / TAM
		var dirx: float = 0.0
		var diry: float = 0.0
		if camino.size() > 4:
			var c4: int = camino[mini(camino.size() - 1, 6)]
			dirx = float(ex - c4 % TAM)
			diry = float(ey - c4 / TAM)
			var l: float = sqrt(dirx * dirx + diry * diry)
			if l > 0.0:
				dirx /= l
				diry /= l
		var mejor: int = -1
		var mejor_d: float = 1e9
		for yy in range(maxi(ey - dist, 2), mini(ey + dist, TAM - 3) + 1):
			for xx in range(maxi(ex - dist, 2), mini(ex + dist, TAM - 3) + 1):
				var j: int = yy * TAM + xx
				if g[j] == 0 or camino.has(j):
					continue
				var vx: float = float(xx - ex)
				var vy: float = float(yy - ey)
				var d: float = sqrt(vx * vx + vy * vy)
				if d < 2.0 or d > float(dist):
					continue
				if (vx * dirx + vy * diry) / d < 0.4:
					continue                    # solo hacia donde sigue la línea
				if d < mejor_d:
					mejor_d = d
					mejor = j
		if mejor >= 0:
			var x0: int = ex
			var y0: int = ey
			var x1: int = mejor % TAM
			var y1: int = mejor / TAM
			var pasos: int = maxi(absi(x1 - x0), absi(y1 - y0))
			for k in pasos + 1:
				var t: float = float(k) / float(maxi(pasos, 1))
				g[int(round(lerpf(float(y0), float(y1), t))) * TAM + int(round(lerpf(float(x0), float(x1), t)))] = 1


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
	if nombre == "alb":
		var plano: Image = Image.create(W, H, false, Image.FORMAT_RGB8)
		plano.copy_from(out)
		# tira polar del aro: x = ángulo (0..2π desde +x, antihorario visto de frente), y = radio de RPOLAR_MIN a RPOLAR_MAX
		var pw: int = 3600
		var ph: int = int((RPOLAR_MAX - RPOLAR_MIN) * s)
		var polar: Image = Image.create(pw, ph, false, Image.FORMAT_RGB8)
		for yy in ph:
			var rr: float = RPOLAR_MAX - float(yy) / s
			for xx in pw:
				var th: float = TAU * float(xx) / float(pw)
				var qx: float = MEDALLON_CENTRO.x + rr * cos(th)
				var qy: float = MEDALLON_CENTRO.y + rr * sin(th)
				var ix: int = int((qx - xmin) * s + 20.0 * esc)
				var iy: int = int(980.0 * esc - qy * s)
				if ix >= 0 and iy >= 0 and ix < W and iy < H:
					polar.set_pixel(xx, yy, plano.get_pixel(ix, iy))
		polar.save_png(dir.path_join("anillo_polar.png"))
	var zona_alta: Image = out.get_region(Rect2i(0, int(250 * esc), W, int(450 * esc)))     # medallón y hombros
	zona_alta.save_png(dir.path_join("lineas_zonas_%s.png" % nombre))
