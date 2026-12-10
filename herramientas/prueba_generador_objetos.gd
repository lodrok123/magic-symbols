extends "res://herramientas/escenario_base.gd"
## GENERADOR: OBJETOS PROCEDURALES (30/11/2026, Pablo: «revisa el inventario de objetos, inventarialo y mételo proceduralmente en el generador bosque 01 como recolectables o como
## recompensas para cofres»). Los tres parámetros opcionales y apagados: `recolectables`, `jarrones_zona`, `cofres_variados` (ver `parametros_defecto` del generador).
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_generador_objetos.gd
## 1. APAGADOS (ausentes o a false/0) el mapa es el mismo: BosqueGen01 y BosqueGen02 con los parámetros de su cabecera, sin los tres, salen igual con ellos puestos a false/0. Y ENCENDIDOS solo
##    cambian lo que tienen que cambiar (la pieza `rec_zona`, el `botin=` de jarrones y zonas y el `da=` de los cofres comunes y del tesoro): el plano, el resto de líneas y los avisos, no.
## 2. RECOLECTABLES (1/12: SITIOS candidatos en una pieza `rec_zona`; el sorteo, al cargar, lo prueba prueba_recolectables_azar.gd): sobre suelo libre, ninguno en el inicio, las entradas y salidas,
##    las puertas, las piezas ni las salas de puzle, campamento, cabaña o jefe; separados; con `bioma`, `min`, `max` y `rebrota=90`; deterministas con la semilla (y otra semilla da otros sitios).
## 3. JARRONES: todos con `botin=zona`; la zona (la del mapa entero y cada claro) lleva `botin=<bioma>` y `Botin.tabla_de_zona` da `jarron_<bioma>` (el campamento conserva `botin=campamento`).
## 4. COFRES: cada premio de la lista ampliada existe en el catálogo, lleva oro y no es de fuera de la demo (hielo, rayo, viento, pulso, lanzables pendientes…); no se repite el premio
##    de un cofre al siguiente; con un kit de demo el cofre épico del campamento no da la capa de escarcha. Todos los `da=` y `botin=` del mapa son ids válidos de la demo.
## 5. EN EL JUEGO: el BosqueGen01 exportado (con los tres encendidos, `generar_niveles_bosque.gd -- nivel=BosqueGen01`) carga sin avisos, los recolectables son `Recolectable3D` y se
##    pueden coger (llegan a la mochila) y los jarrones son `Rompible3D` que tiran la tabla `jarron_bosque`.

const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exportador = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const Catalogo = preload("res://herramientas/generador_mapas/catalogo_puzles.gd")
const RecAzar = preload("res://mundo/recolectables_azar.gd")
const NUEVOS: Array = ["recolectables", "jarrones_zona", "cofres_variados", "fuentes_reactivas"]      # (las fuentes tienen su propia prueba: prueba_generador_fuentes.gd)
const ENCENDIDOS: Dictionary = {"recolectables": 3.0, "jarrones_zona": true, "cofres_variados": true}
## Lo que la demo (fuego, agua y tierra) no tiene: lanzamientos de hielo, rayo, viento o imán, y objetos hechos para eso (aunque en el catálogo estén como utilizables).
const LANZA_FUERA: Array = ["hielo", "rayo", "viento", "iman", "ruido", "raices"]
const IDS_FUERA: Array = ["bola_helada", "fruto_chispa", "abrigo", "savia_aislante", "elixir_filtro", "elixir_templado", "capa_escarcha", "pigmento_escarcha", "pigmento_ambar",
	"odre_rocio", "piedra_repique", "ovillo_raices", "saquito_vendaval", "semilla_imantada", "nucleo_eco", "geoda_resonante", "glifo_resonancia"]
const DECORADO_SIN_PIEZA: Array = ["sin pieza seta_amarilla_alta", "sin pieza musgo_suelo", "sin pieza flor_heliconia", "sin pieza seta_amarilla_fina", "sin pieza margarita_amarilla_suelo",
	"sin pieza margarita_blanca_suelo", "sin pieza seta_pradera"]
const ZONA_TEXTO: String ="res://mundo/datos_nivel/mapas/%s.txt"


func _escenario() -> void:
	Catalogo.recargar()
	_apagados()
	_recolectables_en_bosque()
	_otros_biomas()
	_jarrones_y_zonas()
	_cofres()
	_epico_de_demo()
	await _en_el_juego()


# --- utilidades -------------------------------------------------------------------------------------------------------------

func _texto(nivel: String) -> String:
	return FileAccess.get_file_as_string(ZONA_TEXTO % nivel)


## Genera con los parámetros de la cabecera de `nivel` (y sus puzles, cofres enlazados y retoques), poniendo `extra` encima y quitando los `quitar`.
func _gen(nivel: String, extra: Dictionary = {}, quitar: Array = []) -> Array:
	var texto: String = _texto(nivel)
	var par: Dictionary = Exportador.parametros_de(texto)
	for k in quitar:
		par.erase(k)
	par.merge(extra, true)
	var gen: RefCounted = Generador.new()
	var m: Dictionary = gen.generar(Exportador._tipar(par), Exportador.retoques_de(texto), Exportador.enlaces_de(texto), Exportador.puzles_de(texto), Exportador.movidos_de(texto),
		Exportador.anadidos_de(texto), Exportador.apariciones_de(texto), Exportador.plano_de(texto))       # 3/12: y el plano fijado, si lo guarda
	return [m, gen]


func _lineas(m: Dictionary) -> PackedStringArray:
	return PackedStringArray(Exportador._sin_fecha(Exportador.texto_mapa(m)).split("\n"))


## El texto del mapa sin la cabecera `; generador` (que lleva los parámetros), para comparar dos mapas por lo que dibujan.
func _sin_cabecera(m: Dictionary) -> String:
	var res: PackedStringArray = PackedStringArray()
	for l in _lineas(m):
		if not l.begins_with("; generador "):
			res.append(l)
	return "\n".join(res)


## Lo mismo pero quitando lo que los tres parámetros cambian a propósito: las piezas `rec_`, el `botin=` de los jarrones y de las zonas y el `da=` de los cofres comunes y del tesoro.
func _sin_lo_nuevo(m: Dictionary) -> String:
	var re_da: RegEx = RegEx.create_from_string(" da=\\S+")
	var re_botin: RegEx = RegEx.create_from_string(" botin=\\S+")
	var res: PackedStringArray = PackedStringArray()
	for l in _lineas(m):
		if l.begins_with("; generador ") or l.begins_with("; pieza rec_") or l.begins_with("; anadidos "):
			continue                                   # (`; anadidos` guarda el premio sorteado de los cofres comunes)
		if l.begins_with("; pieza jarron_") or l.begins_with("; zona "):
			l = re_botin.sub(l, "")
		elif l.begins_with("; pieza tesoro ") or l.begins_with("; pieza cofre_m") or (l.begins_with("; pieza camp") and l.contains("_cofre cofre ")):
			l = re_da.sub(l, "")
		res.append(l)
	return "\n".join(res)


func _pieza_celda(l: String) -> Array:
	var t: PackedStringArray = l.substr(1).strip_edges().split(" ", false)
	if t.size() >= 5 and t[0] == "pieza" and t[3].is_valid_int() and t[4].is_valid_int():
		return [t[1], t[2], Vector2i(t[3].to_int(), t[4].to_int())]
	return []


func _cheb(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


## Por qué `id` no vale en la demo ("" = vale): no existe, tiene el lanzamiento pendiente, lanza algo de fuera o cura/da inmunidad a frío o rayo.
func _fuera_de_demo(id: String) -> String:
	if id == "oro":
		return ""
	if not Objetos.existe(id):
		return "no existe en el catálogo"
	if IDS_FUERA.has(id):
		return "es de fuera de la demo"
	var ef: Dictionary = Objetos.efecto(id)
	if bool(ef.get("lanzamiento_pendiente", false)):
		return "lanzamiento pendiente"
	if LANZA_FUERA.has(String(ef.get("lanza", ""))):
		return "lanza " + String(ef.get("lanza", ""))
	for k in ["cura_estado", "inmune"]:
		var v: String = str(ef.get(k, ""))
		if v.contains("frio") or v.contains("rayo") or v.contains("viento"):
			return "%s %s" % [k, v]
	return ""


## Todos los ids que da un texto de `da=` ("oro:60+pocion:1", "tabla:cofre_pequeno"): [{id, tabla}].
func _ids_de_da(da: String) -> Array:
	var res: Array = []
	for t in da.split("+", false):
		if t.begins_with("tabla:"):
			res.append({"id": t.substr(6), "tabla": true})
		else:
			res.append({"id": t.get_slice(":", 0), "tabla": false})
	return res


# --- 1 · apagado ------------------------------------------------------------------------------------------------------------

func _apagados() -> void:
	for nivel in ["BosqueGen01", "BosqueGen02"]:
		var ausentes: Array = _gen(nivel, {}, NUEVOS)
		var a_cero: Array = _gen(nivel, {"recolectables": 0.0, "jarrones_zona": false, "cofres_variados": false}, NUEVOS)
		var m_aus: Dictionary = ausentes[0]
		var m_cero: Dictionary = a_cero[0]
		_ok("1 %s: con los tres ausentes, el mapa tiene 0 recolectables y ningún `botin=zona`" % nivel, (m_aus["recolectables"] as Array).is_empty() and not Exportador.texto_mapa(m_aus).contains("botin=zona")
			and String(m_aus["botin_zona"]) == "")
		_ok("1 %s: ausentes == a false/0 (mismo texto salvo la cabecera de parámetros)" % nivel, _sin_cabecera(m_aus) == _sin_cabecera(m_cero))
		_ok("1 %s: ausentes == a false/0 en el plano y los avisos" % nivel, str(m_aus["filas"]) == str(m_cero["filas"]) and str(m_aus["avisos"]) == str(m_cero["avisos"]))
		_ok("1 %s: sin los tres, la cabecera `; generador` no los nombra (los mapas viejos no cambian)" % nivel, not "\n".join(_lineas(m_aus)).contains("recolectables"))
		var enc: Array = _gen(nivel, ENCENDIDOS, NUEVOS)
		var m_enc: Dictionary = enc[0]
		_ok("1 %s: encendidos, el plano y los avisos son los mismos" % nivel, str(m_enc["filas"]) == str(m_aus["filas"]) and str(m_enc["avisos"]) == str(m_aus["avisos"]), str(m_enc["avisos"]))
		_ok("1 %s: encendidos, solo cambian las piezas `rec_`, el `botin=` y el `da=` de cofres comunes y tesoro (el resto de líneas, igual)" % nivel, _sin_lo_nuevo(m_enc) == _sin_lo_nuevo(m_aus))
		_ok("1 %s: encendidos, el mapa se exporta sin errores" % nivel, Exportador.validar(m_enc).is_empty(), "\n".join(Exportador.validar(m_enc)))
		_ok("1 %s: el archivo de disco sale de sus propios parámetros (regenerarlo da lo mismo)" % nivel, Exportador._sin_fecha(Exportador._regenerado(_texto(nivel))) == Exportador._sin_fecha(_texto(nivel)))


# --- 2 · recolectables ------------------------------------------------------------------------------------------------------

## Las comprobaciones de un mapa con recolectables (1/12: el mapa lleva SITIOS CANDIDATOS en una pieza `rec_zona`; el reparto se sortea al cargar el nivel, ver prueba_recolectables_azar.gd).
## `bioma` = el de la tabla que le toca.
func _revisar_recolectables(titulo: String, m: Dictionary, bioma: String) -> void:
	var sitios: Array = m["recolectables"]
	_ok("2 %s: hay sitios candidatos (%d)" % [titulo, sitios.size()], sitios.size() > 0)
	var filas: Array = m["filas"]
	var inicio: Vector2i = m["inicio"]
	var otras: Array = []                              # [id, tipo, celda] de todas las piezas que no son la zona de recolectables
	var cercanas: Array = []                            # entradas y salidas
	var lineas_zona: Array = []                         # 1/12: una pieza `rec_zona_<sala> zona_recolectables` por claro elegible con sitios
	var mal_formadas: PackedStringArray = PackedStringArray()
	for l in m["lineas"]:
		var pc: Array = _pieza_celda(String(l))
		if pc.is_empty():
			continue
		if String(pc[0]).begins_with("rec_"):
			lineas_zona.append(String(l))
			if not String(pc[0]).begins_with("rec_zona_") or String(pc[1]) != "zona_recolectables":
				mal_formadas.append(String(l).substr(0, 60))
		else:
			otras.append(pc)
			if String(pc[1]) == "entrada" or String(pc[1]) == "salida":
				cercanas.append(pc[2])
	var salas_con_sitios: Dictionary = {}
	for r in sitios:
		salas_con_sitios[int((r as Dictionary)["sala"])] = true
	_ok("2 %s: una pieza `rec_zona_<sala> zona_recolectables` por claro con sitios (%d) y ninguna planta fija `rec_N`" % [titulo, salas_con_sitios.size()], lineas_zona.size() == salas_con_sitios.size() and not lineas_zona.is_empty() and mal_formadas.is_empty(), "\n".join(mal_formadas))
	var celdas: Dictionary = {}
	var malas: PackedStringArray = PackedStringArray()
	for r in sitios:
		var c: Vector2i = r["c"]
		celdas[c] = true
		var ch: String = String(filas[c.y])[c.x]
		if ch == "#" or ch == "~" or ch == " ":
			malas.append("%s sobre «%s»" % [str(c), ch])
		if absi(c.x - inicio.x) + absi(c.y - inicio.y) < 4:
			malas.append("%s junto al inicio" % str(c))
		for e in cercanas:
			if _cheb(c, e) <= 3:
				malas.append("%s junto a una entrada/salida %s" % [str(c), str(e)])
		for pu in (m["puertas"] as Array):
			if _cheb(c, pu["c"]) <= 2:
				malas.append("%s junto a una puerta" % str(c))
		for o in otras:
			if _cheb(c, o[2]) <= 1:
				malas.append("%s pegado a la pieza %s (%s)" % [str(c), str(o[0]), str(o[1])])
		for s in (m["salas"] as Array):
			var rol: String = String(s["rol"])
			if (rol == "puzle" or rol == "campamento" or rol == "cabana" or rol == "jefe") and (s["rect"] as Rect2i).has_point(c):
				malas.append("%s dentro de la sala %d (%s)" % [str(c), int(s["id"]), rol])
	_ok("2 %s: los sitios están sobre suelo libre, lejos del inicio, las entradas y salidas, las puertas, las piezas y las salas de puzle" % titulo, malas.is_empty(), "\n".join(malas.slice(0, 6)))
	var juntas: PackedStringArray = PackedStringArray()
	for i in range(sitios.size()):
		for j in range(i + 1, sitios.size()):
			if _cheb(sitios[i]["c"], sitios[j]["c"]) < 2:
				juntas.append("%s y %s" % [str(sitios[i]["c"]), str(sitios[j]["c"])])
	_ok("2 %s: ningún sitio se repite ni toca a otro (separados por una casilla como mínimo)" % titulo, celdas.size() == sitios.size() and juntas.is_empty(), "\n".join(juntas.slice(0, 4)))
	_ok("2 %s: todos los sitios están en la lista de objetos del generador (icono `r`, marcados como sitio)" % titulo, _n_objetos(m, "recolectable") == sitios.size() and _n_sitios(m) == sitios.size())
	# La línea: bioma, min, max, rebrota y los mismos sitios que el mapa.
	var en_linea: Dictionary = {}
	var detalle: PackedStringArray = PackedStringArray()
	var malas_lineas: PackedStringArray = PackedStringArray()
	for lz in lineas_zona:
		var kv: Dictionary = {}
		for tr in String(lz).split(" ", false):
			if tr.contains("="):
				kv[tr.get_slice("=", 0)] = tr.substr(tr.find("=") + 1)
		var propios: Dictionary = {}
		for tr in String(kv.get("sitios", "")).split("+", false):
			var c: Vector2i = Vector2i(tr.get_slice(",", 0).to_int(), tr.get_slice(",", 1).to_int())
			propios[c] = true
			en_linea[c] = true
		var sala: int = String(String(lz).split(" ", false)[2]).trim_prefix("rec_zona_").to_int()
		var de_sala: int = 0                       # los sitios que el generador contó para esa sala: la pieza lleva exactamente esos
		for r in sitios:
			if int((r as Dictionary)["sala"]) == sala:
				de_sala += 1 if propios.has((r as Dictionary)["c"]) else 100
		var mn: int = int(kv.get("min", "0"))
		var mx: int = int(kv.get("max", "0"))
		detalle.append("sala %d: %d sitios, %d-%d" % [sala, propios.size(), mn, mx])
		if String(kv.get("bioma", "")) != bioma or String(kv.get("rebrota", "")) != "90" or mn < 1 or mn > mx or mx > propios.size() or de_sala != propios.size():
			malas_lineas.append(String(lz).substr(0, 120))
	_ok("2 %s: cada línea dice bioma=%s, rebrota=90, 1 <= min <= max <= los sitios de SU sala, y entre todas llevan exactamente los sitios del mapa (%s)" % [titulo, bioma, " · ".join(detalle)],
		malas_lineas.is_empty() and en_linea.size() == sitios.size() and en_linea.keys().all(func(c: Variant) -> bool: return celdas.has(c)), "\n".join(malas_lineas.slice(0, 3)))
	var texto_zonas: String = "\n".join(PackedStringArray(lineas_zona))
	# Una sola tabla: la del generador ES la de RecolectablesAzar, y todas sus plantas son piezas de mapa que Puzle3D monta.
	var fuera: PackedStringArray = PackedStringArray()
	for t in (Generador.RECOLECTABLES_POR_BIOMA[bioma] as Array):
		if not Puzle3D.CLAVES.has(String((t as Array)[0])):
			fuera.append(String((t as Array)[0]))
	_ok("2 %s: la tabla del bioma es la de `RecolectablesAzar` (una sola) y todas sus plantas son piezas de mapa" % titulo, Generador.RECOLECTABLES_POR_BIOMA == RecAzar.POR_BIOMA and fuera.is_empty(), ", ".join(fuera))
	# 10/12: la tabla VIVA (`RecAzar.tabla`: para bosque/ruinas sale del TSV de loot) también solo lleva piezas de mapa válidas; `rebusca` vale.
	var fuera_viva: PackedStringArray = PackedStringArray()
	for t in RecAzar.tabla(bioma):
		var pieza_viva: String = String((t as Array)[0])
		if pieza_viva != RecAzar.REBUSCA and not Puzle3D.CLAVES.has(pieza_viva):
			fuera_viva.append(pieza_viva)
	_ok("2 %s: la tabla viva del bioma (`RecAzar.tabla`) solo lleva piezas de mapa válidas" % titulo, fuera_viva.is_empty(), ", ".join(fuera_viva))
	_ok("2 %s: Puzle3D lee la línea sin avisos" % titulo, (Puzle3D.parsear(texto_zonas)["avisos"] as Array).is_empty() and (Puzle3D.parsear(texto_zonas)["piezas"] as Array).size() == lineas_zona.size(), str(Puzle3D.parsear(texto_zonas)["avisos"]))
	_ok("2 %s: el mapa pasa la validación del exportador" % titulo, Exportador.validar(m).is_empty(), "\n".join(Exportador.validar(m)))


## La suma de los `max` de todas las zonas de recolectables de un mapa generado (las plantas que pueden salir como mucho en una carga).
func _suma_max(m: Dictionary) -> int:
	var n: int = 0
	for z in (m["zonas_recolectables"] as Array):
		n += int((z as Dictionary)["max"])
	return n


func _n_sitios(m: Dictionary) -> int:
	var n: int = 0
	for o in m["objetos"]:
		n += 1 if String(o["tipo"]) == "recolectable" and bool((o as Dictionary).get("sitio", false)) else 0
	return n


func _n_objetos(m: Dictionary, tipo: String) -> int:
	var n: int = 0
	for o in m["objetos"]:
		n += 1 if String(o["tipo"]) == tipo else 0
	return n


func _recolectables_en_bosque() -> void:
	var r: Array = _gen("BosqueGen01", ENCENDIDOS, NUEVOS)
	var m: Dictionary = r[0]
	_revisar_recolectables("BosqueGen01", m, "bosque")
	# Determinista con la semilla; otra semilla (otro mapa) da otro reparto.
	var m2: Dictionary = _gen("BosqueGen01", ENCENDIDOS, NUEVOS)[0]
	_ok("2 BosqueGen01: dos generaciones con la misma semilla dan los mismos sitios de recolectables", str(m["recolectables"]) == str(m2["recolectables"]))
	var m3: Dictionary = _gen("BosqueGen01", ENCENDIDOS.merged({"semilla": 2}, true), NUEVOS)[0]
	_ok("2 BosqueGen01: otra semilla da otros sitios", str(m["recolectables"]) != str(m3["recolectables"]))
	var mas: Dictionary = _gen("BosqueGen01", ENCENDIDOS.merged({"recolectables": 1.0}, true), NUEVOS)[0]
	_ok("2 BosqueGen01: más densidad, más sitios y más plantas por carga (%d sitios y hasta %d con 1 · %d y %d con 3)" % [(mas["recolectables"] as Array).size(), _suma_max(mas),
		(m["recolectables"] as Array).size(), _suma_max(m)],
		(m["recolectables"] as Array).size() > (mas["recolectables"] as Array).size() and _suma_max(m) > _suma_max(mas))
	_revisar_recolectables("BosqueGen01 (1,0)", mas, "bosque")
	# Los otros bosques de la demo (con puzles, campamento…).
	for nivel in ["BosqueGen02", "BosqueCabana"]:
		_revisar_recolectables(nivel, _gen(nivel, ENCENDIDOS, NUEVOS)[0], "bosque")


func _otros_biomas() -> void:
	var base: Dictionary = {"algoritmo": "cueva", "semilla": 5, "ancho": 56, "alto": 44, "estilo": "cueva", "luz": "cueva", "nombre": "ZzObjetosCueva", "enemigos": 0.6, "recolectables": 2.0}
	var cueva: Dictionary = Generador.new().generar(base)
	_revisar_recolectables("cueva", cueva, "cueva")
	var ruinas: Dictionary = Generador.new().generar({"algoritmo": "bosque", "semilla": 7, "ancho": 64, "alto": 52, "claros": 6, "estilo": "ruinas", "luz": "ruinas", "nombre": "ZzObjetosRuinas", "recolectables": 2.0})
	_revisar_recolectables("ruinas", ruinas, "ruinas")
	var salas: Dictionary = Generador.new().generar({"algoritmo": "salas", "semilla": 4, "estilo": "bosque", "luz": "bosque", "nombre": "ZzObjetosSalas", "recolectables": 1.0, "campamentos": 1})
	_revisar_recolectables("salas (bosque)", salas, "bosque")
	var sin: Dictionary = Generador.new().generar(base.merged({"recolectables": 0.0}, true))
	_ok("2 con recolectables = 0 no hay ningún sitio (ni pieza `rec_zona`)", (sin["recolectables"] as Array).is_empty() and (sin["zonas_recolectables"] as Array).is_empty() and not Exportador.texto_mapa(sin).contains("rec_"))


# --- 3 · jarrones y zonas ---------------------------------------------------------------------------------------------------

func _jarrones_y_zonas() -> void:
	var m: Dictionary = _gen("BosqueGen01", ENCENDIDOS, NUEVOS)[0]
	var texto: String = Exportador.texto_mapa(m)
	var n_jar: int = 0
	var sin_zona: PackedStringArray = PackedStringArray()
	for l in m["lineas"]:
		if String(l).begins_with("; pieza jarron_"):
			n_jar += 1
			if not String(l).ends_with(" botin=zona"):
				sin_zona.append(String(l))
	_ok("3 los %d jarrones de BosqueGen01 llevan `botin=zona`" % n_jar, n_jar > 0 and sin_zona.is_empty(), "\n".join(sin_zona.slice(0, 3)))
	var z: Zonas3D = Zonas3D.new()
	z.leer_texto(texto)
	_ok("3 las zonas se leen sin avisos", z.avisos.is_empty(), str(z.avisos))
	_ok("3 la zona del mapa entero declara `botin=bosque`", String(m["botin_zona"]) == "bosque" and texto.contains("rotulo=El_umbral_del_bosque botin=bosque"))
	var malos: PackedStringArray = PackedStringArray()
	for l in m["lineas"]:
		var pc: Array = _pieza_celda(String(l))
		if not pc.is_empty() and String(pc[1]) == "jarron":
			var c: Vector2i = pc[2]
			var tabla: String = Botin.tabla_de_zona("jarron", z.nombre_en(c), z.luz_en(c), z.botin_en(c))
			if tabla != "jarron_bosque" or z.botin_en(c) != "bosque":
				malos.append("%s → %s (botin %s)" % [str(c), tabla, z.botin_en(c)])
	_ok("3 cada jarrón cae en una zona que tira `jarron_bosque`", malos.is_empty(), "\n".join(malos.slice(0, 4)))
	z.free()
	_ok("3 las tablas jarron_bosque, jarron_ruinas, jarron_cueva y jarron_campamento existen", Botin.existe("jarron_bosque") and Botin.existe("jarron_ruinas") and Botin.existe("jarron_cueva") and Botin.existe("jarron_campamento"))
	# Cada bioma da su tabla, y el campamento conserva la suya aunque el claro (declarado después) lo pise.
	for par_b in [["cueva", {"algoritmo": "cueva", "semilla": 5, "ancho": 56, "alto": 44, "estilo": "cueva", "luz": "cueva", "nombre": "ZzObjetosCueva"}],
			["ruinas", {"algoritmo": "bosque", "semilla": 7, "ancho": 64, "alto": 52, "claros": 6, "estilo": "ruinas", "luz": "ruinas", "nombre": "ZzObjetosRuinas"}]]:
		var mb: Dictionary = Generador.new().generar((par_b[1] as Dictionary).merged({"jarrones_zona": true}, true))
		_ok("3 %s: la zona del mapa declara `botin=%s` y hay jarrones con `botin=zona`" % [par_b[0], par_b[0]], String(mb["botin_zona"]) == String(par_b[0]) and Exportador.texto_mapa(mb).contains(" botin=" + String(par_b[0]))
			and "\n".join(mb["lineas"]).contains(" botin=zona") and not "\n".join(mb["lineas"]).contains(" botin=pocion"))
		_ok("3 %s: y su tabla de jarrón (`jarron_%s`) existe" % [par_b[0], par_b[0]], Botin.existe("jarron_" + String(par_b[0])))
	var camp: Dictionary = _gen("BosqueGen02", ENCENDIDOS, NUEVOS)[0]
	var camp_zonas: PackedStringArray = PackedStringArray()
	for l in camp["lineas"]:
		if String(l).begins_with("; zona ") and (String(l).contains("campamento_")):
			camp_zonas.append(String(l))
	var todas_camp: bool = not camp_zonas.is_empty()
	for l in camp_zonas:
		todas_camp = todas_camp and l.contains(" botin=campamento")
	_ok("3 BosqueGen02: las zonas del campamento (la suya y la del claro) conservan `botin=campamento` (%d)" % camp_zonas.size(), todas_camp, "\n".join(camp_zonas))
	# Sin el rótulo del mapa entero también hay zona con `botin=`.
	var sin_rotulo: Dictionary = Generador.new().generar({"algoritmo": "cueva", "semilla": 5, "ancho": 40, "alto": 30, "estilo": "cueva", "luz": "cueva", "nombre": "ZzObjetosSinRotulo", "rotulo": false, "jarrones_zona": true})
	_ok("3 con `rotulo` apagado, la zona del mapa se declara igual con `botin=cueva`", Exportador.texto_mapa(sin_rotulo).contains("; zona 1,1..38,28 cueva mezcla=0.8 botin=cueva"))


# --- 4 · cofres -------------------------------------------------------------------------------------------------------------

func _cofres() -> void:
	# La lista, para cada bioma: ids válidos en la demo y siempre con oro.
	var malos: PackedStringArray = PackedStringArray()
	var sin_oro: PackedStringArray = PackedStringArray()
	var total: Dictionary = {}
	for bioma in ["bosque", "ruinas", "cueva"]:
		var gen: RefCounted = Generador.new()
		gen.p = {"estilo": "cueva" if bioma == "cueva" else ("ruinas" if bioma == "ruinas" else "bosque")}
		for premio in gen.premios_variados():
			total[premio] = true
			var con_oro: bool = false
			for x in _ids_de_da(String(premio)):
				var id: String = String(x["id"])
				if bool(x["tabla"]):
					if not Botin.existe(id):
						malos.append("%s: la tabla %s no existe" % [premio, id])
					# `cofre_pequeno`: el oro es una fila independiente que siempre sale (botin_tablas.tsv).
					for f in BD.tabla(id):
						if String(f.get("objeto", f.get("que", ""))) == "oro" and String(f.get("independiente", "")) == "si":
							con_oro = true
					continue
				con_oro = con_oro or id == "oro"
				var por_que: String = _fuera_de_demo(id)
				if por_que != "":
					malos.append("%s (%s): %s" % [id, bioma, por_que])
				elif Objetos.calidad(id) != "comun":
					malos.append("%s (%s): no es común" % [id, bioma])
			if not con_oro:
				sin_oro.append("%s (%s)" % [premio, bioma])
	_ok("4 los %d premios comunes (bosque, ruinas, cueva) existen en el catálogo y valen en la demo" % total.size(), malos.is_empty() and total.size() >= 25, "\n".join(malos.slice(0, 8)))
	_ok("4 todos llevan oro (o una tabla con oro seguro)", sin_oro.is_empty(), ", ".join(sin_oro))
	var nuevos: Array = ["pigmento_carmesi", "pigmento_rocio", "pigmento_ocre", "bulbo_luz", "bomba_resina", "bomba_humo", "tarro_baba", "cebo_miel", "balsamo_protector", "infusion_brezo", "frescor", "antidoto",
		"tonico_tinta", "seta_asada", "resina"]
	var faltan: PackedStringArray = PackedStringArray()
	var texto_total: String = "|".join(PackedStringArray(total.keys()))
	for id in nuevos:
		if not texto_total.contains(String(id) + ":"):
			faltan.append(String(id))
	_ok("4 la lista ampliada trae los 15 objetos pedidos", faltan.is_empty(), ", ".join(faltan))
	var pendientes: PackedStringArray = PackedStringArray()
	for id in IDS_FUERA:
		if texto_total.contains(String(id) + ":"):
			pendientes.append(String(id))
	_ok("4 y ninguno de los excluidos (lanzables pendientes, hielo, rayo, viento…)", pendientes.is_empty(), ", ".join(pendientes))
	# Las tablas que se tiran (`tabla:cofre_pequeno`): lo de fuera de la demo es AVISO (la tabla no es del generador).
	for f in BD.tabla("cofre_pequeno"):
		var id_t: String = String(f.get("objeto", f.get("que", "")))
		if id_t != "" and _fuera_de_demo(id_t) != "":
			_aviso("4 la tabla cofre_pequeno da «%s», que no vale en la demo (%s): es de botin_tablas.tsv, no se toca aquí" % [id_t, _fuera_de_demo(id_t)])
	# Sin repetir el premio del cofre anterior, con la misma semilla siempre lo mismo.
	var g1: Array = _gen("BosqueGen01", ENCENDIDOS, NUEVOS)
	var gen1: RefCounted = g1[1]
	var seguidos: int = 0
	var vistos: Dictionary = {}
	var anterior: String = ""
	for i in range(1, 61):
		var p: String = String(gen1._premio_variado("cofre %d" % i, false))
		seguidos += 1 if p == anterior else 0
		anterior = p
		vistos[p] = true
	_ok("4 60 cofres seguidos: ningún premio igual al anterior (%d distintos)" % vistos.size(), seguidos == 0 and vistos.size() >= 12)
	var m: Dictionary = g1[0]
	var da_tesoro: String = ""
	var da_cofre: String = ""
	for l in m["lineas"]:
		var s: String = String(l)
		if s.begins_with("; pieza tesoro "):
			da_tesoro = s.split(" da=")[1].split(" ")[0]
		if s.begins_with("; pieza cofre_m1 "):
			da_cofre = s.split(" da=")[1].split(" ")[0]
	_ok("4 BosqueGen01: el tesoro lleva `oro:60` y algo más (%s)" % da_tesoro, da_tesoro.begins_with("oro:60") and (da_tesoro.contains("+") or da_tesoro.contains("tabla:")), da_tesoro)
	_ok("4 BosqueGen01: el cofre común lleva oro y no repite lo del tesoro (%s | %s)" % [da_tesoro, da_cofre], da_cofre != "" and (da_cofre.contains("oro:") or da_cofre.begins_with("tabla:")) and _resto(da_cofre) != _resto(da_tesoro), "%s | %s" % [da_tesoro, da_cofre])
	# Todos los `da=` y `botin=` del mapa (también los de las plantillas del catálogo): ids del catálogo y de la demo.
	for nivel in ["BosqueGen01", "BosqueGen02", "BosqueCabana"]:
		var mm: Dictionary = _gen(nivel, ENCENDIDOS, NUEVOS)[0]
		var ids_malos: PackedStringArray = PackedStringArray()
		var n_ids: int = 0
		for l in mm["lineas"]:
			if not String(l).begins_with("; pieza "):
				continue                               # (las líneas `; zona` llevan `botin=<bioma>`, que no es un objeto)
			for trozo in String(l).split(" ", false):
				if trozo.begins_with("da="):
					for x in _ids_de_da(trozo.substr(3)):
						n_ids += 1
						var id2: String = String(x["id"])
						if bool(x["tabla"]):
							if not Botin.existe(id2):
								ids_malos.append("tabla %s" % id2)
						elif _fuera_de_demo(id2) != "":
							ids_malos.append("%s: %s" % [id2, _fuera_de_demo(id2)])
				elif trozo.begins_with("botin="):
					var b: String = trozo.substr(6)
					n_ids += 1
					if not (["oro", "pocion", "nada", "zona"].has(b) or Objetos.existe(b)) or (not ["oro", "pocion", "nada", "zona"].has(b) and _fuera_de_demo(b) != ""):
						ids_malos.append("botin=%s" % b)
				elif trozo.begins_with("glifo=") and Repertoire.GLIFOS_FUERA_DE_DEMO.has(trozo.substr(6)) and Repertoire.KITS_DE_DEMO.has(String(mm["parametros"].get("kit", ""))):
					ids_malos.append("glifo %s en un kit de demo" % trozo.substr(6))
		_ok("4 %s: sus %d ids de `da=`/`botin=` existen y valen en la demo" % [nivel, n_ids], ids_malos.is_empty() and n_ids > 0, "\n".join(ids_malos.slice(0, 6)))


## El cofre épico del campamento de BosqueGen02 (kit demo): hoy da la capa de escarcha (inmune al frío); con `cofres_variados` ya no, y sigue siendo un épico de la lista.
func _epico_de_demo() -> void:
	var antes: Dictionary = _gen("BosqueGen02", {}, NUEVOS)[0]
	var despues: Dictionary = _gen("BosqueGen02", {"cofres_variados": true}, NUEVOS)[0]
	var da_antes: String = _da_de(antes, "camp1_cofre")
	var da_despues: String = _da_de(despues, "camp1_cofre")
	_ok("4 BosqueGen02 (kit demo) sin `cofres_variados`: el épico del campamento es el de siempre (%s)" % da_antes, da_antes == "capa_escarcha:1", da_antes)
	var epicos: Array = (Generador.COFRES["epico"]["premios"] as Dictionary).keys()
	_ok("4 BosqueGen02 con `cofres_variados`: ya no da la capa de escarcha y sigue siendo un épico (%s)" % da_despues, da_despues != "" and da_despues != "capa_escarcha:1" and epicos.has(da_despues) and not da_despues.contains("tintero"), da_despues)
	var sin_demo: Dictionary = _gen("BosqueGen02", {"cofres_variados": true, "kit": "pruebas"}, NUEVOS)[0]
	_ok("4 con un kit que no es de demo ('pruebas') el épico no se filtra (%s)" % _da_de(sin_demo, "camp1_cofre"), _da_de(sin_demo, "camp1_cofre") == "capa_escarcha:1")
	_ok("4 los legendarios no cambian: el del jefe sigue sin glifo (JEFE_DA) y los premios de glifo son los de siempre", not Generador.JEFE_DA.contains("glifo") and (Generador.COFRES["legendario"]["premios"] as Dictionary).has("glifo:barrera"))


## Un `da=` sin su oro (para comparar premios).
func _resto(da: String) -> String:
	var res: PackedStringArray = PackedStringArray()
	for t in da.split("+", false):
		if not t.begins_with("oro:"):
			res.append(t)
	return "+".join(res)


func _da_de(m: Dictionary, id: String) -> String:
	for l in m["lineas"]:
		if String(l).begins_with("; pieza %s " % id):
			return String(l).split(" da=")[1].split(" ")[0]
	return ""


# --- 5 · en el juego --------------------------------------------------------------------------------------------------------

func _en_el_juego() -> void:
	Flags.nuevo()
	Estado.nuevo()
	var texto: String = _texto("BosqueGen01")
	var par: Dictionary = Exportador.parametros_de(texto)
	_ok("5 BosqueGen01 en disco lleva los tres parámetros encendidos (regenerado con `generar_niveles_bosque.gd -- nivel=BosqueGen01`)", float(par.get("recolectables", 0.0)) > 0.0 and bool(par.get("jarrones_zona", false)) and bool(par.get("cofres_variados", false)))
	await cargar(Exportador.ruta_escena("BosqueGen01"), true)
	if maqueta == null:
		return
	var pz: Puzle3D = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("5 Puzle3D sin avisos", pz != null and pz.avisos.is_empty(), str(pz.avisos.slice(0, 5)) if pz != null else "sin Puzle3D")
	var avisos_maqueta: Array = maqueta.get("_avisos") if maqueta.get("_avisos") != null else []
	# Los «sin pieza» del decorado de suelo (`riqueza_suelo`) salen igual en BosqueGen02 y BosqueCabana, que no se han tocado: son de la maqueta, no de los objetos nuevos (AVISO).
	var nuevos_avisos: Array = avisos_maqueta.filter(func(a: Variant) -> bool: return not DECORADO_SIN_PIEZA.has(String(a)))
	_ok("5 la maqueta no avisa de ninguna pieza sin modelo de los recolectables ni de los jarrones", nuevos_avisos.is_empty(), str(nuevos_avisos.slice(0, 6)))
	if not avisos_maqueta.is_empty():
		_aviso("5 la maqueta avisa de %d piezas de DECORADO sin modelo (también en niveles sin tocar)" % avisos_maqueta.size(), str(avisos_maqueta.slice(0, 7)))
	await avanzar_s(0.5)
	var zonas: Array = []
	var jarrones: Array = []
	for l in texto.split("\n"):
		var pc: Array = _pieza_celda(l)
		if pc.is_empty():
			continue
		if String(pc[0]).begins_with("rec_zona") and String(pc[1]) == "zona_recolectables":
			zonas.append(pc)
		elif String(pc[1]) == "jarron":
			jarrones.append(pc)
	_ok("5 el mapa de disco trae las zonas de recolectables (%d, una por claro) y jarrones (%d)" % [zonas.size(), jarrones.size()], zonas.size() >= 2 and jarrones.size() >= 6)
	# Los recolectables salen del sorteo de la carga (rec_azar_N): son Recolectable3D visibles que se pueden coger.
	var recs: Array = pz.reparto_azar()
	_ok("5 la carga sortea recolectables (%d)" % recs.size(), recs.size() >= 4)
	var no_son: PackedStringArray = PackedStringArray()
	var cogidos: PackedStringArray = PackedStringArray()
	for r in recs:
		if not (r["nodo"] is Recolectable3D):
			no_son.append("%s: %s" % [r["tipo"], str(r["nodo"])])
	_ok("5 los %d recolectables son nodos `Recolectable3D`" % recs.size(), no_son.is_empty(), "\n".join(no_son.slice(0, 4)))
	var visibles: int = 0
	for r in recs:
		if r["nodo"] is Recolectable3D and (r["nodo"] as Recolectable3D).visible_en_mundo():
			visibles += 1
	_ok("5 todos se ven (tienen su modelo: %d de %d)" % [visibles, recs.size()], visibles == recs.size())
	# Coger uno de cada tipo: llega a la mochila (`Recolectable3D.recoger()`, lo que hace E al llegar las manos).
	var vistos_tipos: Dictionary = {}
	for r in recs:
		var tipo: String = String(r["tipo"])
		if vistos_tipos.has(tipo):
			continue
		vistos_tipos[tipo] = true
		var nodo: Recolectable3D = r["nodo"] as Recolectable3D
		if nodo == null:
			continue
		var objeto: String = nodo.objeto
		var antes: int = Estado.i().cuenta(objeto)
		var ok_coger: bool = nodo.recoger()
		cogidos.append("%s→%s" % [tipo, objeto])
		_ok("5 coger «%s» (%s) lo mete en la mochila" % [tipo, objeto], ok_coger and Estado.i().cuenta(objeto) == antes + 1 and nodo.recogido_ya, str(Estado.i().cuenta(objeto)))
	# Romper los jarrones: la tabla es `jarron_bosque` y lo que cae es de esa tabla.
	var tabla_ids: Dictionary = {"nada": true}
	for f in BD.tabla("jarron_bosque"):
		tabla_ids[String(f.get("objeto", f.get("que", "")))] = true
	var otra_tabla: PackedStringArray = PackedStringArray()
	var dieron: PackedStringArray = PackedStringArray()
	var fuera_tabla: PackedStringArray = PackedStringArray()
	for pc in jarrones:
		var jr: Rompible3D = pz.nodo(String(pc[0])) as Rompible3D
		if jr == null:
			otra_tabla.append("%s no es Rompible3D" % pc[0])
			continue
		_ok("5 el jarrón %s monta `botin=zona`" % pc[0], jr.botin == "zona")
		jr.romper()
		if jr.tabla_usada != "jarron_bosque":
			otra_tabla.append("%s: %s" % [pc[0], jr.tabla_usada])
		for it in jr.soltado:
			var q: String = String((it as Dictionary).get("que", ""))
			dieron.append(q)
			if not tabla_ids.has(q):
				fuera_tabla.append(q)
	_ok("5 los %d jarrones tiran `jarron_bosque` (no la de la poción de antes)" % jarrones.size(), otra_tabla.is_empty(), "\n".join(otra_tabla.slice(0, 4)))
	_ok("5 todo lo que soltaron es de esa tabla (%s)" % ", ".join(dieron), fuera_tabla.is_empty() and dieron.size() > 0, str(fuera_tabla))
	await avanzar_s(0.3)
	maqueta.get_parent().remove_child(maqueta)
	maqueta.queue_free()
	maqueta = null
	await avanzar(5)
