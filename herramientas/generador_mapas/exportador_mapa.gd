extends RefCounted
## EXPORTADOR DEL GENERADOR DE MAPAS (17/11/2026). Pasa un mapa de `generador_mazmorra.gd` a los dos archivos que el juego ya sabe leer:
##   · `mundo/datos_nivel/mapas/<Nombre>.txt`   el plano de letras con sus líneas `; zona`, `; pieza` y `; puzle` (HorneadorNivel, Zonas3D, Puzle3D);
##   · `escenas/Prueba<Nombre>.tscn`            la maqueta (`prueba_test2.gd`) configurada con ese nivel y el nodo «Puzles».
## Regla de seguridad: SOLO pisa archivos que haya escrito él (los reconoce por `MARCA` en el .txt y por `metadata/generador_mapas` en la escena).
## Un mapa hecho a mano con el mismo nombre no se toca: se devuelve un error. Si el .txt generado se había retocado a mano, se guarda antes una copia.

const MARCA: String = "GENERADO por herramientas/generador_mapas"
const MARCA_ESCENA: String = "metadata/generador_mapas"
const DIR_MAPAS: String = "res://mundo/datos_nivel/mapas/"
const DIR_ESCENAS: String = "res://escenas/"
const DIR_NIVELES: String = "res://mundo/datos_nivel/"
## 2/12: zona muerta de la cámara (casillas: ancho, fondo) de las ruinas de interior. La vista de serie es de ~4,6 × 3,7 casillas.
const ZONA_MUERTA_RUINAS: Vector2 = Vector2(2.0, 1.4)
const ESTILOS: Array[String] =["cueva", "bosque", "pantano", "ruinas"]     ## 25/11: «ruinas» = bosque con muros finos del pack Stylescape
const LUCES: Array[String] = ["cueva", "cueva_lava", "cueva_goblin", "cueva_hielo", "cueva_ruinas", "santuario", "ruinas", "bosque", "atardecer", "pantano", "hielo", "fuego", "agua", "clasico", "mazmorra", "mazmorra_techada"]
## Letras que el generador puede poner en el plano.
const LETRAS_VALIDAS: String = "#.~SWAT"


static func ruta_mapa(nombre: String) -> String:
	return DIR_MAPAS + nombre + ".txt"


## La escena del nivel. Si el juego ya conoce ese nombre (`Niveles.ESCENAS`), es la escena que tiene apuntada, se llame como se llame
## (Bosque_02 → escenas/PruebaBosque02.tscn, sin el guion bajo): así, al sustituir un nivel, los viajes desde otros niveles llegan al nuevo.
static func ruta_escena(nombre: String) -> String:
	var conocidos: Dictionary = load("res://nucleo/niveles.gd").ESCENAS
	if conocidos.has(nombre):
		return String(conocidos[nombre])
	return DIR_ESCENAS + "Prueba" + nombre + ".tscn"


## "" si el nombre vale; si no, por qué no.
static func nombre_valido(nombre: String) -> String:
	if nombre == "":
		return "Falta el nombre del nivel."
	if nombre.length() > 40:
		return "El nombre es demasiado largo (40 como mucho)."
	for i in range(nombre.length()):
		var ch: String = nombre[i]
		if not ((ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") or ch == "_"):
			return "El nombre solo puede llevar letras sin acento, cifras y «_» (sin espacios)."
	if nombre[0] >= "0" and nombre[0] <= "9":
		return "El nombre no puede empezar por una cifra."
	return ""


## El archivo de esa carpeta que se llama igual sin mirar mayúsculas ("" si no hay). En Windows `Cueva.txt` y `cueva.txt` son el mismo archivo.
static func _existente(carpeta: String, archivo: String) -> String:
	var d: DirAccess = DirAccess.open(carpeta)
	if d == null:
		return ""
	for f in d.get_files():
		if f.to_lower() == archivo.to_lower():
			return carpeta + f
	return ""


## Qué hay ya en el proyecto con ese nombre: {mapa, mapa_nuestro, escena, escena_nuestra, horneado}.
static func estado_destino(nombre: String) -> Dictionary:
	var res: Dictionary = {"mapa": "", "mapa_nuestro": false, "escena": "", "escena_nuestra": false, "horneado": ""}
	res["mapa"] = _existente(DIR_MAPAS, nombre + ".txt")
	if String(res["mapa"]) != "":
		res["mapa_nuestro"] = FileAccess.get_file_as_string(String(res["mapa"])).contains(MARCA)
	var re: String = ruta_escena(nombre)
	res["escena"] = _existente(re.get_base_dir() + "/", re.get_file())
	if String(res["escena"]) != "":
		res["escena_nuestra"] = FileAccess.get_file_as_string(String(res["escena"])).contains(MARCA_ESCENA)
	res["horneado"] = _existente(DIR_NIVELES, "Nivel_" + nombre + ".tscn")
	return res


static func texto_mapa(m: Dictionary) -> String:
	var p: Dictionary = m["parametros"]
	var nombre: String = String(p["nombre"])
	var st: Dictionary = m["stats"]
	var l: PackedStringArray = PackedStringArray()
	l.append_array(filas_cuadradas(m["filas"]) if aspecto_piloto(p) and not piloto_cueva(p) else m["filas"])
	l.append("; " + "=".repeat(118))
	l.append(";  %s. %s. Nivel «%s», %d × %d, algoritmo «%s», semilla %d." % [MARCA, Time.get_date_string_from_system(), nombre, int(m["ancho"]), int(m["alto"]), String(p["algoritmo"]), int(p["semilla"])])
	l.append(";  %d salas, %d puertas, %d enemigos, %d cofres, %d jarrones. Escena: escenas/Prueba%s.tscn. Mientras esta cabecera siga aquí, la herramienta puede volver a escribir" % [int(st["salas"]), int(st["puertas"]), int(st["enemigos"]), int(st["cofres"]), int(st["jarrones"]), nombre])
	l.append(";  este archivo (guarda copia si lo has retocado). Para adoptarlo como nivel hecho a mano, borra la palabra GENERADO de la línea de arriba.")
	l.append("; " + "=".repeat(118))
	l.append("; # pared · . suelo · ~ agua honda · S inicio · W goblin guerrero · A goblin arquero · T brasero · g tierra pisada (pasillos) · R losas (o basalto bajo la lava) · G elemental del bosque")
	if String(p["algoritmo"]) == "bosque":
		l.append("; bosque: g camino de tierra · . claro · , hierba corta · v hierba alta (arde) · R vado de piedras · ~ río")
		if not (m.get("precipicio", []) as Array).is_empty():
			var f0: Vector2i = (m["precipicio"] as Array)[0]
			l.append("; PASO DE TIERRA: precipicio de %d casillas (letra espacio, sin suelo) desde (%d, %d), %d de hondo en el camino: se cruza con el puente de tierra (tierra + suelo + flecha, +1 casilla por línea) lanzado desde el borde." % [(m["precipicio"] as Array).size(), f0.x, f0.y, int(p.get("ancho_precipicio", 2))])
	for bp in m.get("barreras_precipicio", []):
		var pc: Vector2i = bp["pos"]
		l.append("; PRECIPICIO «%s» en (%d, %d): %d casillas sin suelo (letra espacio), %d de hondo. Barrera sin activador: se cruza con el puente de tierra (tierra + suelo + flecha, +1 casilla por línea) lanzado desde el borde." % [String(bp["id"]), pc.x, pc.y, (bp["celdas"] as Array).size(), int(bp["hondo"])])
	var limpio: Dictionary = {}
	for k in p:
		if String(k).begins_with("_"):
			continue
		if CLAVES_FASE4.has(String(k)) and (p[k] is Dictionary or p[k] is Array) and p[k].is_empty():
			continue                                    # 3/12: un retoque de la fase 4 vacío no se escribe
		limpio[k] = p[k]
	l.append("; generador " + JSON.stringify(limpio))
	var ret: Dictionary = m.get("retoques", {})
	if not ret.is_empty():
		var claves: Array = ret.keys()
		claves.sort()
		var t: PackedStringArray = PackedStringArray()
		for c in claves:
			t.append("%d,%d%s" % [int(c.x), int(c.y), String(ret[c])])
		l.append("; retoques " + " ".join(t))
	var enl: Dictionary = m.get("enlaces_mano", {})
	if not enl.is_empty():
		var ids_enl: Array = enl.keys()
		ids_enl.sort()
		var te: PackedStringArray = PackedStringArray()
		for id in ids_enl:
			te.append("%s>%s" % [String(id), String(enl[id])])
		l.append("; enlaces " + " ".join(te))
	var pzm: Dictionary = m.get("puzles_mano", {})
	if not pzm.is_empty():
		var salas_pz: Array = pzm.keys()
		salas_pz.sort()
		var tp: PackedStringArray = PackedStringArray()
		for sid in salas_pz:
			tp.append("%d>%s" % [int(sid), String(pzm[sid])])
		l.append("; puzles " + " ".join(tp))
	var mov: Dictionary = m.get("movidos", {})
	if not mov.is_empty():
		var origenes: Array = mov.keys()
		origenes.sort()
		var tm: PackedStringArray = PackedStringArray()
		for de in origenes:
			tm.append("%d,%d>%d,%d" % [int(de.x), int(de.y), int(mov[de].x), int(mov[de].y)])
		l.append("; movidos " + " ".join(tm))
	var an: Array = m.get("anadidos", [])
	if not an.is_empty():
		var ta: PackedStringArray = PackedStringArray()
		for a in an:
			ta.append("%s|%s|%s|%d,%d" % [String(a["que"]), String(a["tipo"]), String(a.get("premio", a.get("mira", ""))), int(a["c"].x), int(a["c"].y)])
		l.append("; anadidos " + " ".join(ta))
	var apa: Array = m.get("apariciones", [])
	if not apa.is_empty():
		var tap: PackedStringArray = PackedStringArray()
		for ap in apa:
			tap.append("%s<%s" % [String(ap["cofre"]), "+".join(PackedStringArray(ap["enemigos"]))])
		l.append("; apariciones " + " ".join(tap))
	l.append_array(lineas_plano(m.get("plano", {})))
	l.append(";")
	# 30/11 (`jarrones_zona`): con él, las zonas declaran `botin=<bioma>` y los jarrones de `botin=zona` tiran la tabla `jarron_<bioma>`.
	var botin_zona: String = (" botin=" + String(m["botin_zona"])) if String(m.get("botin_zona", "")) != "" else ""
	if bool(p["rotulo"]):
		# 26/11: `titulo_nivel` (opcional, no sale en el panel: se escribe en el `; generador` del .txt o lo pone la herramienta) = el rótulo del mapa entero en vez del nombre del nivel.
		var rotulo_nivel: String = String(p.get("titulo_nivel", "")).strip_edges()
		l.append("; zona 1,1..%d,%d %s mezcla=0.8 rotulo=%s%s" % [int(m["ancho"]) - 2, int(m["alto"]) - 2, String(p["luz"]), rotulo_nivel.replace(" ", "_") if rotulo_nivel != "" else nombre, botin_zona])
		l.append(";")
	elif botin_zona != "":
		l.append("; zona 1,1..%d,%d %s mezcla=0.8%s" % [int(m["ancho"]) - 2, int(m["alto"]) - 2, String(p["luz"]), botin_zona])
		l.append(";")
	# 20/11: las salas de cámara (CamaraSalas): la cámara se frena en su borde y se acerca en las pequeñas.
	var cam: Array = m.get("salas_camara", [])
	for r in cam:
		var rc: Rect2i = r
		l.append("; camara %d,%d..%d,%d" % [rc.position.x, rc.position.y, rc.end.x - 1, rc.end.y - 1])
	if not cam.is_empty():
		l.append(";")
	l.append_array(lineas_techo(m))
	l.append_array(m["lineas"])
	if lleva_techo(p):
		l = _zonas_techadas(l)
	return "\n".join(l) + "\n"



## 3/12/2026 (Pablo: «Sí, hazlo»: que las ruinas generadas salgan con el techo de la cárcel). TECHO DE SOMBRA del mapa entero (ver `_techos_del_mapa`
## en presentacion/prueba_test2.gd: no se ve, solo da sombra, y lleva bruma por debajo) y BOQUETES repartidos por el suelo con la semilla del mapa.
## Solo en las ruinas de interior con `techo_ruinas` (de serie encendido). Un boquete por cada BOQUETE_CASILLAS casillas de suelo, separados entre sí.
const BOQUETE_CASILLAS: int = 22
const BOQUETE_RADIO: Vector2 = Vector2(0.5, 1.05)     ## radio (casillas), mínimo y máximo
const BOQUETE_SEPARA: float = 3.2                      ## distancia mínima entre centros (casillas)
## 7/12 · LUZ SOBRE EL OBJETIVO (parámetro `luz_objetivo`, encendido en los mapas nuevos). El sol de «mazmorra_techada» va hacia (−0,54, −0,79, −0,29)
## y el techo queda 2,62 u sobre el suelo (ALTO_MURO 1,72 + TECHO_ALTO 0,9), así que el charco cae 0,79 casillas al oeste y 0,42 al norte del agujero:
## el boquete se corre lo contrario. Medido con herramientas/sonda_sol_techo.gd; si cambia la luz o el techo, volver a medir.
const BOQUETE_SOL_DESVIO: Vector2 = Vector2(0.79, 0.42)
const BOQUETE_RADIO_OBJETIVO: float = 0.75
## Lo que se alumbra en cada puzle, por orden: el premio y después lo que se acciona. El `mecanismo` (prensas, pinchos: lo que se esquiva) va el último.
const OBJETIVO_TIPOS: Array[String] = ["cofre", "palanca", "pulsador", "placa", "nivel", "brasero", "mecanismo"]


## Las casillas objetivo de los puzles del mapa (ver OBJETIVO_TIPOS), una por puzle. Las piezas de un puzle comparten el prefijo de su id
## (`cat4_…`, `cats6_…`: la plantilla colocada en el mapa); las sueltas del generador (`fte_`, `vest_`…) no cuentan.
static func objetivos_puzle(lineas: Array) -> Array:
	var re := RegEx.create_from_string("^cats?\\d+$")
	var por_puzle: Dictionary = {}          # prefijo -> [rango, casilla]
	var orden: Array = []
	for l in lineas:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() < 5 or t[0] != "pieza" or not t[3].is_valid_int() or not t[4].is_valid_int():
			continue
		var pre: String = t[1].get_slice("_", 0)
		var k: int = OBJETIVO_TIPOS.find(t[2])
		if k < 0 or re.search(pre) == null:
			continue
		if not por_puzle.has(pre):
			orden.append(pre)
			por_puzle[pre] = [k, Vector2i(t[3].to_int(), t[4].to_int())]
		elif k < int((por_puzle[pre] as Array)[0]):
			por_puzle[pre] = [k, Vector2i(t[3].to_int(), t[4].to_int())]
	var res: Array = []
	for pre in orden:
		res.append((por_puzle[pre] as Array)[1])
	return res


static func lleva_techo(p: Dictionary) -> bool:
	return String(p.get("estilo", "")) == "ruinas" and bool(p.get("ruinas_interior", true)) and bool(p.get("techo_ruinas", true))


## Con techo, la luz «mazmorra» (pensada para salas sin techo: bajo el techo quedaba casi negra) pasa a «mazmorra_techada» en todas las `; zona`
## (la del mapa entero y las de cada sala). Otra luz elegida a mano se respeta.
static func _zonas_techadas(l: PackedStringArray) -> PackedStringArray:
	var r := PackedStringArray()
	for linea in l:
		if linea.begins_with("; zona ") and linea.contains(" mazmorra "):
			linea = linea.replace(" mazmorra ", " mazmorra_techada ")
		r.append(linea)
	return r


static func lineas_techo(m: Dictionary) -> PackedStringArray:
	var l := PackedStringArray()
	var p: Dictionary = m["parametros"]
	if not lleva_techo(p):
		return l
	var filas: PackedStringArray = m["filas"]
	var suelo: Array = []
	for y in range(filas.size()):
		for x in range(filas[y].length()):
			if filas[y][x] != "#" and filas[y][x] != " ":
				suelo.append(Vector2i(x, y))
	if suelo.is_empty():
		return l
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["techo", int(p.get("semilla", 0))])
	var quiero: int = maxi(1, suelo.size() / BOQUETE_CASILLAS)
	var puestos: Array = []
	# 7/12 (tarjeta «la luz marca el objetivo del puzle»): con `luz_objetivo`, primero un boquete cuyo charco de sol cae sobre el objetivo de cada sala de
	# puzle; después, los de siempre, separados de estos. Sin el parámetro (los mapas que ya existen) no cambia nada.
	if bool(p.get("luz_objetivo", false)):
		for o in objetivos_puzle(m["lineas"]):
			var b := Vector2(o.x, o.y) + BOQUETE_SOL_DESVIO
			puestos.append(Vector3(b.x, b.y, BOQUETE_RADIO_OBJETIVO))
		quiero += puestos.size()
	var intentos: int = 0
	while puestos.size() < quiero and intentos < quiero * 40:
		intentos += 1
		var c: Vector2i = suelo[rng.randi_range(0, suelo.size() - 1)]
		var centro := Vector2(c.x + rng.randf_range(-0.4, 0.4), c.y + rng.randf_range(-0.4, 0.4))
		var lejos: bool = true
		for q in puestos:
			lejos = lejos and centro.distance_to(Vector2(q.x, q.y)) >= BOQUETE_SEPARA
		if lejos:
			puestos.append(Vector3(centro.x, centro.y, rng.randf_range(BOQUETE_RADIO.x, BOQUETE_RADIO.y)))
	l.append("; techo de sombra con boquetes y bruma (3/12, `techo_ruinas`): ver `_techos_del_mapa` en presentacion/prueba_test2.gd")
	l.append("; techo 0 0 %d %d" % [int(m["ancho"]) - 1, int(m["alto"]) - 1])
	for b in puestos:
		l.append("; boquete %.1f %.1f %.2f" % [b.x, b.y, b.z])
	l.append(";")
	return l


## 5/12/2026 (Pablo: «Sí, enlázalo»): ASPECTO PILOTO. Parámetro opcional `aspecto_piloto: true` (no está en `parametros_defecto()`: los mapas que ya existen
## no cambian), solo en el estilo «bosque», que es el único con piloto de arte. La escena sale con el guion `GUION_PILOTO` (el piloto de arte V8 con las
## anclas sacadas del mapa: laboratorios/piloto_gen/piloto_arte_gen.gd) en vez de la maqueta, arranca con la cámara A (persecución) y no enciende el
## decorado por bioma ni la riqueza del suelo (el piloto trae su vestido). El mapa se escribe CUADRADO (`filas_cuadradas`): el piloto recorre lado × lado.
const GUION_MAQUETA: String = "res://presentacion/prueba_test2.gd"
const GUION_PILOTO: String = "res://laboratorios/piloto_gen/piloto_arte_gen.gd"
## 11/12/2026 (Pablo: «Sí, sigue», a la tarjeta «Generador: aspecto de cueva … atado a las salas con nombre»): el mismo interruptor en el estilo «cueva». La escena sale con el guion
## `GUION_PILOTO_CUEVA` (laboratorios/piloto_gen/piloto_cueva_gen.gd: el piloto de cueva V5 con focos, hitos, recorrido y suelo sacados de las salas del mapa) y el nodo `Reglas`
## de escenas/cueva_terrafina_luz.gd, que lee del propio mapa el vestido (`; atrezo`, `; antorcha`, `; techo`) que escribe `_vestir_cueva` del generador. No hace falta `atrezo_en_cueva`:
## lo pondría la maqueta y las piezas saldrían dos veces. El mapa NO se escribe cuadrado (la cadena del piloto de cueva recorre ancho × alto, como Cueva_Terrafina).
const GUION_PILOTO_CUEVA: String = "res://laboratorios/piloto_gen/piloto_cueva_gen.gd"
const GUION_REGLAS_CUEVA: String = "res://escenas/cueva_terrafina_luz.gd"
static func aspecto_piloto(p: Dictionary) -> bool:
	return bool(p.get("aspecto_piloto", false)) and ["bosque", "cueva"].has(String(p.get("estilo", "")))


## 16/12/2026 (Pablo: «recuerda usarlo con cámara A»): CÁMARA A sin aspecto piloto. Parámetro opcional `camara_a: true` (no está en `parametros_defecto()`:
## los mapas que ya existen no cambian), en cualquier estilo. La escena usa el guion del laboratorio de cámara (hereda de la maqueta: el nivel se monta
## igual) y arranca en la cámara A (persecución), como la sala del Canouro. Con el aspecto piloto no hace falta: ya arranca en A.
const GUION_CAMARA_A: String = "res://laboratorios/lab_camara_perspectiva_3d.gd"
static func camara_a(p: Dictionary) -> bool:
	return bool(p.get("camara_a", false)) and not aspecto_piloto(p)


## ¿El aspecto piloto es el de la cueva?
static func piloto_cueva(p: Dictionary) -> bool:
	return aspecto_piloto(p) and String(p.get("estilo", "")) == "cueva"


## El guion de la escena: el del piloto que toque o la maqueta.
static func guion_de(p: Dictionary) -> String:
	if piloto_cueva(p):
		return GUION_PILOTO_CUEVA
	if camara_a(p):
		return GUION_CAMARA_A
	return GUION_PILOTO if aspecto_piloto(p) else GUION_MAQUETA


## Las filas del mapa completadas con masa `#` (por el este y por el sur) hasta que sea cuadrado. Las coordenadas de lo que ya había no cambian.
static func filas_cuadradas(filas: PackedStringArray) -> PackedStringArray:
	var lado: int = filas.size()
	for f in filas:
		lado = maxi(lado, String(f).length())
	var r := PackedStringArray()
	for f in filas:
		r.append(String(f) + "#".repeat(lado - String(f).length()))
	while r.size() < lado:
		r.append("#".repeat(lado))
	return r


static func texto_escena(m: Dictionary) -> String:
	var p: Dictionary = m["parametros"]
	var nombre: String = String(p["nombre"])
	var cueva: bool = String(p["estilo"]) == "cueva"
	var piloto: bool = aspecto_piloto(p)
	var l: PackedStringArray = PackedStringArray()
	l.append("[gd_scene format=3]")
	l.append("")
	l.append("[ext_resource type=\"Script\" path=\"%s\" id=\"1_poc\"]" % guion_de(p))
	l.append("[ext_resource type=\"Script\" path=\"res://escenas/puzle.gd\" id=\"2_pz\"]")
	if cueva:
		l.append("[ext_resource type=\"Script\" path=\"res://presentacion/luz_portatil_cueva.gd\" id=\"3_luz\"]")
	if piloto_cueva(p):
		l.append("[ext_resource type=\"Script\" path=\"%s\" id=\"5_reglas\"]" % GUION_REGLAS_CUEVA)
	# 26/11: con cabaña (parámetro `cabana`), la guardabosques (letra `m`) habla: un nodo con su diálogo (escenas/guardabosques_cabana_3d.gd).
	var con_cabana: bool = not (m.get("cabana", {}) as Dictionary).is_empty()
	if con_cabana:
		l.append("[ext_resource type=\"Script\" path=\"res://escenas/guardabosques_cabana_3d.gd\" id=\"4_gc\"]")
	l.append("")
	l.append("[node name=\"Prueba%s\" type=\"Node3D\"]" % nombre)
	l.append("script = ExtResource(\"1_poc\")")
	l.append("fuego_nuevo = true")
	l.append("nivel = \"%s\"" % nombre)
	l.append("estilo = \"%s\"" % String(p["estilo"]))
	if cueva and (String(p.get("paredes", "kit")) == "lostcave" or piloto_cueva(p)):
		l.append("paredes_cueva = \"lostcave\"")      # 24/11: paredes de rocas del pack Stylized Lost Cave (presentacion/paredes_lostcave.gd)
	l.append("zona_luz = \"%s\"" % ("mazmorra_techada" if lleva_techo(p) and String(p["luz"]) == "mazmorra" else String(p["luz"])))
	l.append("agua_fisica = true")
	l.append("agua_corre = false")
	if bool(m.get("arqueros", false)):
		l.append("arqueros = true")
	l.append("kit = \"%s\"" % String(p.get("kit", "pruebas")))     # 24/11: el kit elegido en el generador (antes, siempre «pruebas»)
	if not bool(p.get("acabado", true)):
		# El acabado del terreno (orillas y juntas) es de serie en la maqueta desde el 17/11; sin la casilla, se apaga en esta escena.
		l.append("orilla_integrada = false")
		l.append("juntas_entremezcladas = false")
	if piloto:
		if piloto_cueva(p):
			# Lo que lleva CuevaTerraFina.tscn (escena hecha a mano) y el piloto de cueva V5 da por hecho: transparencia del jugador, sin adornos de claros ni hierba en matas.
			l.append("radio_transparencia = 1.45")
			l.append("adornos_en_claros = false")
			l.append("hierba_en_matas = false")
			l.append("detalle_en_bloques = false")
			l.append("piedra_calida = 1.0")
			l.append("indice_escena = 1")
		l.append("usar_escena = false")
		l.append("modo_inicial = 1")      # cámara A (persecución elevada) del laboratorio de cámara
	if camara_a(p):
		l.append("modo_inicial = 1")      # 16/12: cámara A (persecución elevada) del laboratorio de cámara
	if not cueva and not piloto and bool(p.get("decorado", true)):
		# 26/11: la variedad de decorado por bioma (árboles, arbustos y rocas del pack Pure Nature mezclados con los de siempre, ver
		# presentacion/tabla_decorado_bioma.gd) y la capa de riqueza del suelo de hierba (hierba corta, flores, trébol, restos de ruina: presentacion/riqueza_suelo_3d.gd).
		# En la maqueta están APAGADAS por defecto (los niveles hechos a mano no cambian); las escenas generadas las encienden. `decorado = false` en los
		# parámetros del mapa las deja apagadas. La semilla del mapa entra en el reparto para que dos mapas distintos no repitan el decorado.
		l.append("decorado_bioma = true")
		l.append("riqueza_suelo = true")
		l.append("semilla_decorado = %d" % int(p.get("semilla", 0)))
	# 3/12: de serie ENCENDIDA (antes apagada): las ruinas generadas llevan el suelo de losas del pack, como la cárcel. Un mapa con `ruinas_completas: false` en su `; generador` sigue sin él.
	if String(p["estilo"]) == "ruinas" and bool(p.get("ruinas_completas", true)):
		# 27/11: el suelo de losas rotas y el vestido de piedra del bioma ruinas (presentacion/ruinas_completas_3d.gd). Apagado en la maqueta por defecto: las escenas de ruinas
		# que ya estaban exportadas no cambian; solo las que se exportan con el parámetro `ruinas_completas`.
		l.append("ruinas_completas = true")
	if String(p["estilo"]) == "ruinas" and bool(p.get("ruinas_interior", true)):
		# 2/12 (Pablo: «con ruinas no debe parecer un bosque sino un interior, como una mazmorra»): ruinas de INTERIOR, de serie en el estilo «ruinas»
		# (presentacion/prueba_test2.gd, `ruinas_interior`): todo losa, sin bosque alrededor, fondo oscuro y la pared sur cortada. `ruinas_interior = false`
		# en los parámetros del mapa = las ruinas al aire libre de antes.
		l.append("ruinas_interior = true")
		# 2/12: cámara más quieta en las salas grandes de las ruinas (ver `camara_zona_muerta` en prueba_test2.gd); ajustable aquí.
		l.append("camara_zona_muerta = Vector2(%s, %s)" % [ZONA_MUERTA_RUINAS.x, ZONA_MUERTA_RUINAS.y])
	if bool(p.get("camara_sala", true)):
		# 20/11: cámara confinada a la sala; en los mapas sin líneas `; camara` (algoritmo cueva), solo al mapa.
		l.append("camara_por_sala = true")
	# 3/12 (fase 2): las opciones GLOBALES de escena que piden los lugares únicos del mapa (`; pide_escena clave=valor` en su plantilla), si no están ya.
	# Las que el juego solo sabe aplicar al nivel entero y harían falta solo en la zona del lugar (muros gruesos, corte de la pared sur, inclinación de la
	# cámara) NO se piden: cambiarían el aspecto de todas las salas generadas.
	var cat_l: Dictionary = load("res://herramientas/generador_mapas/catalogo_puzles.gd").todos()
	for lp in m.get("lugares", []):
		var pide: Dictionary = (cat_l.get(String(lp["plantilla"]), {}) as Dictionary).get("pide_escena", {})
		for k in pide:
			# 11/12 (recorrido nuevo de Terra Fina): con el aspecto piloto de cueva el nodo `Reglas` (escenas/cueva_terrafina_luz.gd) ya lee del mapa TODAS las líneas `; atrezo`
			# (las del vestido y las propias del lugar, compuestas a mano). `atrezo_en_cueva` las pondría la maqueta otra vez: cada pieza del lugar saldría dos veces.
			if String(k) == "atrezo_en_cueva" and piloto_cueva(p):
				continue
			var ya: bool = false
			for linea in l:
				ya = ya or String(linea).begins_with(String(k) + " = ")
			if not ya:
				l.append("%s = %s" % [String(k), String(pide[k])])
	l.append("%s = true" % MARCA_ESCENA)
	if cueva:
		l.append("")
		l.append("[node name=\"LuzPortatilCueva\" type=\"OmniLight3D\" parent=\".\"]")
		l.append("light_color = Color(1, 0.91, 0.72, 1)")
		l.append("light_energy = 1.0")
		l.append("light_specular = 0.0")
		l.append("shadow_enabled = true")
		l.append("omni_attenuation = 0.48")
		l.append("script = ExtResource(\"3_luz\")")
	l.append("")
	l.append("[node name=\"Puzles\" type=\"Node\" parent=\".\"]")
	l.append("script = ExtResource(\"2_pz\")")
	if piloto_cueva(p):
		l.append("")
		l.append("[node name=\"Reglas\" type=\"Node\" parent=\".\"]")
		l.append("script = ExtResource(\"5_reglas\")")
	if con_cabana:
		l.append("")
		l.append("[node name=\"GuardabosquesCabana\" type=\"Node\" parent=\".\"]")
		l.append("script = ExtResource(\"4_gc\")")
	return "\n".join(l) + "\n"


## Comprueba que el mapa se puede jugar. Devuelve los errores (vacío = bien).
static func validar(m: Dictionary) -> PackedStringArray:
	var err: PackedStringArray = PackedStringArray()
	var filas: PackedStringArray = m["filas"]
	var w: int = int(m["ancho"])
	var h: int = int(m["alto"])
	if filas.size() != h or h < 3 or w < 3:
		err.append("El plano no mide lo que dice (%d filas, alto %d)." % [filas.size(), h])
		return err
	var n_s: int = 0
	var ini: Vector2i = Vector2i(-1, -1)
	for y in range(h):
		if filas[y].length() != w:
			err.append("La fila %d mide %d y no %d." % [y, filas[y].length(), w])
			return err
		for x in range(w):
			var ch: String = filas[y][x]
			if not LETRAS_VALIDAS.contains(ch) and not String(m.get("letras_extra", "")).contains(ch):
				err.append("Letra desconocida «%s» en (%d, %d)." % [ch, x, y])
			if (x == 0 or y == 0 or x == w - 1 or y == h - 1) and ch != "#":
				err.append("El borde no es pared en (%d, %d)." % [x, y])
			if ch == "S":
				n_s += 1
				ini = Vector2i(x, y)
	if n_s != 1:
		err.append("Tiene que haber un inicio (S) y hay %d." % n_s)
		return err
	if ini != (m["inicio"] as Vector2i):
		err.append("La S no está donde dice el mapa.")
	# Todo lo que se pisa se alcanza desde el inicio (el agua se nada).
	var visto: Dictionary = {ini: true}
	var cola: Array = [ini]
	var k: int = 0
	while k < cola.size():
		var c: Vector2i = cola[k]
		k += 1
		for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
			var v: Vector2i = c + d
			if v.x < 0 or v.y < 0 or v.x >= w or v.y >= h or visto.has(v) or filas[v.y][v.x] == "#":
				continue
			visto[v] = true
			cola.append(v)
	var pisables: int = 0
	for y in range(h):
		for x in range(w):
			if filas[y][x] != "#":
				pisables += 1
	if visto.size() != pisables:
		err.append("%d casillas no se alcanzan desde el inicio." % (pisables - visto.size()))
	# Lo que el propio generador da por imposible (una barrera sin enlazar, un enlace que deja el mapa sin solución).
	err.append_array(m.get("errores", PackedStringArray()))
	# Toda puerta, puente y cerrojo tiene que tener algo que lo abra: una llave o una regla `hace=<id>.abrir|tender|alternar`.
	var abre: Dictionary = {}
	for linea in m["lineas"]:
		for trozo in String(linea).split(" ", false):
			if trozo.begins_with("sostiene="):
				abre[trozo.substr(9)] = true             # 23/11: una cuerda que sostiene el puente (o la puerta) lo abre al quemarse
			if trozo.begins_with("hace=") or trozo.begins_with("y="):
				var accion: PackedStringArray = trozo.substr(trozo.find("=") + 1).split(".")
				if accion.size() >= 2 and (accion[1].begins_with("abrir") or accion[1].begins_with("tender") or accion[1].begins_with("alternar")):
					abre[accion[0]] = true
	for linea in m["lineas"]:
		var tp: PackedStringArray = String(linea).substr(1).strip_edges().split(" ", false)
		if tp.size() >= 5 and tp[0] == "pieza" and (tp[2] == "puerta" or tp[2] == "puente" or tp[2] == "cerrojo"):
			if not abre.has(tp[1]) and not String(linea).contains(" llave="):
				var aviso: String = "%s «%s» de (%s, %s) no tiene nada que la abra: enlázala con un activador." % [tp[2].capitalize(), tp[1], tp[3], tp[4]]
				if not err.has(aviso) and not "\n".join(err).contains("«%s»" % tp[1]):
					err.append(aviso)
	# Las piezas: sobre algo que se pisa, con id único.
	var ids: Dictionary = {}
	for linea in m["lineas"]:
		var t: PackedStringArray = String(linea).substr(1).strip_edges().split(" ", false)
		if t.size() < 2:
			err.append("Línea vacía: «%s»." % linea)
			continue
		# 3/12: solo las piezas y las reglas llevan id; las líneas de decorado de un lugar (`; atrezo <malla>`, `; ss <malla>`, `; boquete x y r`…) repiten su segunda palabra.
		if (t[0] == "pieza" or t[0] == "puzle") and ids.has(t[0] + " " + t[1]):
			err.append("Id repetido: %s." % t[1])
		ids[t[0] + " " + t[1]] = true
		if t[0] != "pieza":
			continue
		if t.size() < 5 or not t[3].is_valid_int() or not t[4].is_valid_int():
			err.append("Pieza mal escrita: «%s»." % linea)
			continue
		var cx: int = t[3].to_int()
		var cy: int = t[4].to_int()
		# 26/11: las trampas de pared (cabeza de dragón, mascarón) de las plantillas del catálogo van METIDAS en un muro; `exenta=si` es un tótem de suelo.
		var trampa_en_muro: bool = (t[2] == "trampa_dragon" or t[2] == "trampa_flechas") and not String(linea).contains("exenta=si")
		if cx < 1 or cy < 1 or cx > w - 2 or cy > h - 2 or (filas[cy][cx] == "#" and not trampa_en_muro):
			err.append("La pieza %s cae en pared o fuera del mapa (%d, %d)." % [t[1], cx, cy])
		elif filas[cy][cx] == "~" and t[2] != "puente" and t[2] != "coca" and not t[1].begins_with("cat"):       # 3/12: la Coca vive en el agua honda (pestaña «Enemigos»)
			err.append("La pieza %s cae en el agua (%d, %d)." % [t[1], cx, cy])
	return err


## Escribe el mapa y la escena. Devuelve {ok, error, escritos: [rutas], copia: ruta de la copia del .txt anterior o ""}.
## `sustituir` (18/11, Pablo: «Sustituir los viejos», por Bosque_01 y Bosque_02): permite ocupar el nombre de un nivel HECHO A MANO. Nada se
## borra: el .txt y la escena viejos se COPIAN al lado como `<nombre>_copia_<fecha>_a_mano.*` y el nivel horneado (`Nivel_<Nombre>.tscn`) se
## RENOMBRA a `..._copia_<fecha>.tscn` (si se quedara, la maqueta lo cargaría en vez del mapa nuevo). `apartados` lleva esas rutas.
## 3/12 (fase 4, «la escena exportada no pierde lo añadido a mano»): la escena ya no se pisa a ciegas. Los nodos que tiene y el exportador no genera se
## CONSERVAN (`escena_final`); si no es seguro (recursos internos, conexiones…), la escena no se reescribe y se dice en `avisos`. Antes de cambiarla se copia
## la anterior en output/copias_niveles/<fecha>/. `opciones` (todas opcionales):
##   "nodos_escena": [nodos que se añaden a la escena, formato de `escena_con_nodos`] (los post-pasos de los lotes, herramientas/generador_mapas/lotes.gd);
##   "dir_copias":   carpeta donde va la copia del .txt anterior, SIEMPRE que cambie (sin la opción, como siempre: en mapas/ y solo si se había retocado).
## El resultado lleva además `avisos` ([textos]) y `copias` ([rutas de las copias hechas]).
static func exportar(m: Dictionary, sustituir: bool = false, opciones: Dictionary = {}) -> Dictionary:
	var res: Dictionary = {"ok": false, "error": "", "escritos": [], "copia": "", "apartados": [], "avisos": [], "copias": []}
	var nombre: String = String((m["parametros"] as Dictionary)["nombre"])
	var mal: String = nombre_valido(nombre)
	if mal != "":
		res["error"] = mal
		return res
	var errores: PackedStringArray = validar(m)
	if not errores.is_empty():
		res["error"] = "El mapa no pasa la validación: " + errores[0]
		return res
	var est: Dictionary = estado_destino(nombre)
	var ajeno: bool = (String(est["mapa"]) != "" and not bool(est["mapa_nuestro"])) or (String(est["escena"]) != "" and not bool(est["escena_nuestra"]))
	if not (sustituir and ajeno):
		if String(est["mapa"]) != "" and not bool(est["mapa_nuestro"]):
			res["error"] = "Ya existe %s y no lo generó esta herramienta: no se pisa. Elige otro nombre." % String(est["mapa"]).get_file()
			return res
		if String(est["escena"]) != "" and not bool(est["escena_nuestra"]):
			res["error"] = "Ya existe %s y no la generó esta herramienta: no se pisa. Elige otro nombre." % String(est["escena"]).get_file()
			return res
		if String(est["horneado"]) != "":
			res["error"] = "Existe %s (nivel horneado): la maqueta cargaría ese y no el mapa nuevo. Elige otro nombre." % String(est["horneado"]).get_file()
			return res
	else:
		# Sustituir un nivel hecho a mano: primero se aparta TODO lo viejo; si algo no se puede apartar, no se escribe nada.
		var sello: String = Time.get_datetime_string_from_system().replace("-", "").replace(":", "").replace("T", "_")
		for clave in ["mapa", "escena"]:
			var viejo_r: String = String(est[clave])
			if viejo_r == "" or bool(est[clave + ("_nuestro" if clave == "mapa" else "_nuestra")]):
				continue
			var copia_r: String = "%s_copia_%s_a_mano.%s" % [viejo_r.get_basename(), sello, viejo_r.get_extension()]
			if DirAccess.copy_absolute(ProjectSettings.globalize_path(viejo_r), ProjectSettings.globalize_path(copia_r)) != OK:
				res["error"] = "No se pudo guardar la copia de %s: no se sustituye nada." % viejo_r.get_file()
				return res
			(res["apartados"] as Array).append(copia_r)
		if String(est["horneado"]) != "":
			var horno: String = String(est["horneado"])
			var copia_h: String = "%s_copia_%s.tscn" % [horno.get_basename(), sello]
			if DirAccess.rename_absolute(ProjectSettings.globalize_path(horno), ProjectSettings.globalize_path(copia_h)) != OK:
				res["error"] = "No se pudo apartar %s (¿lo tiene abierto Godot?): no se sustituye nada." % horno.get_file()
				return res
			(res["apartados"] as Array).append(copia_h)
	var texto: String = texto_mapa(m)
	var destino: String = String(est["mapa"]) if String(est["mapa"]) != "" else ruta_mapa(nombre)
	# 3/12: la escena que se escribirá, fusionada con la que hay (solo si es nuestra: una hecha a mano que se sustituye ya se ha apartado entera).
	var destino_e: String = String(est["escena"]) if String(est["escena"]) != "" else ruta_escena(nombre)
	var vieja_e: String = FileAccess.get_file_as_string(destino_e) if String(est["escena"]) != "" and bool(est["escena_nuestra"]) else ""
	var fin_e: Dictionary = escena_final(m, opciones.get("nodos_escena", []), vieja_e)
	if String(opciones.get("dir_copias", "")) != "" and String(est["mapa"]) != "" and bool(est["mapa_nuestro"]):
		# 3/12 (lotes y «Regenerar todos»): copia de lo anterior SIEMPRE que cambie, fuera de mapas/ (no ensucia el menú «Abrir»).
		var anterior: String = FileAccess.get_file_as_string(destino)
		if _sin_fecha(anterior) != _sin_fecha(texto):
			var cp: String = copiar_a(String(opciones["dir_copias"]), destino.get_file(), anterior)
			if cp == "":
				res["error"] = "No se pudo guardar la copia de %s en %s: no se escribe nada." % [destino.get_file(), String(opciones["dir_copias"])]
				return res
			res["copia"] = cp
			(res["copias"] as Array).append(cp)
	elif String(est["mapa"]) != "" and bool(est["mapa_nuestro"]):
		var viejo: String = FileAccess.get_file_as_string(destino)
		var previsto: int = viejo.find("; generador ")
		var hash_viejo: String = _sin_fecha(viejo)
		if previsto < 0 or hash_viejo != _sin_fecha(_regenerado(viejo)):
			# El archivo no es exactamente lo que sale de sus propios parámetros: alguien lo retocó. Copia antes de pisar.
			var copia: String = DIR_MAPAS + "%s_copia_%s.txt" % [nombre, Time.get_datetime_string_from_system().replace("-", "").replace(":", "").replace("T", "_")]
			var fc: FileAccess = FileAccess.open(copia, FileAccess.WRITE)
			if fc == null:
				res["error"] = "No se pudo guardar la copia de seguridad %s." % copia
				return res
			fc.store_string(viejo)
			fc.close()
			res["copia"] = copia
	var f: FileAccess = FileAccess.open(destino, FileAccess.WRITE)
	if f == null:
		res["error"] = "No se pudo escribir %s." % destino
		return res
	f.store_string(texto)
	f.close()
	(res["escritos"] as Array).append(destino)
	(res["avisos"] as Array).append_array(Array(fin_e["avisos"]))
	if not bool(fin_e["seguro"]):
		# 3/12: la escena tiene cosas hechas a mano que no se saben llevar a la nueva: se deja como está (el .txt sí se ha escrito).
		(res["avisos"] as Array).append("%s NO se ha reescrito: tiene cosas añadidas a mano que no se pueden conservar solas. Ábrela y pásalas a mano, o bórrala y vuelve a exportar." % destino_e.get_file())
		res["ok"] = true
		return res
	if vieja_e != "" and vieja_e != String(fin_e["texto"]):
		var cpe: String = copiar_a(dir_copias_hoy(), destino_e.get_file(), vieja_e)
		if cpe == "":
			res["error"] = "No se pudo guardar la copia de %s: la escena no se reescribe." % destino_e.get_file()
			return res
		(res["copias"] as Array).append(cpe)
	if not (fin_e["conservados"] as PackedStringArray).is_empty():
		(res["avisos"] as Array).append("%s: se conservan los nodos añadidos a mano %s." % [destino_e.get_file(), ", ".join(fin_e["conservados"])])
	var fe: FileAccess = FileAccess.open(destino_e, FileAccess.WRITE)
	if fe == null:
		res["error"] = "No se pudo escribir %s." % destino_e
		return res
	fe.store_string(String(fin_e["texto"]))
	fe.close()
	(res["escritos"] as Array).append(destino_e)
	res["ok"] = true
	return res


# =====================================================================================================================
#  3/12 · FASE 4: la escena exportada conserva lo añadido a mano (docs/ANALISIS_GENERADOR_2026-12-02.md, fase 4, punto 3)
# =====================================================================================================================
# Antes, `exportar` reescribía escenas/Prueba<Nombre>.tscn sin copia: un nodo puesto a mano (o por un script después de exportar, como el control de
# PruebaRuinasGlifos.tscn) se perdía en la siguiente exportación. Ahora la escena nueva = lo que genera el exportador + los nodos pedidos (`nodos_escena`) +
# los nodos que la escena de antes tenía y el exportador no genera (con sus ext_resource). Si el resultado, sin contar líneas en blanco, es lo mismo que había,
# se deja el texto de antes tal cual (byte a byte). No se sabe conservar (y la escena no se reescribe): sub_resource, connection, editable, nodos hijos de un nodo
# que ya no existe y referencias a recursos que no se encuentran.

const DIR_COPIAS: String = "res://output/copias_niveles/"
const _SECCIONES: Array[String] = ["gd_scene", "ext_resource", "sub_resource", "node", "connection", "editable", "gd_resource", "resource"]


## La carpeta de copias de hoy: output/copias_niveles/<aaaa-mm-dd>/ (con un .gdignore en output/copias_niveles: el editor no importa las escenas copiadas).
static func dir_copias_hoy() -> String:
	return DIR_COPIAS + Time.get_date_string_from_system() + "/"


## Guarda `texto` como `<carpeta>/<archivo>` (si ya existe una copia de hoy con ese nombre, `<base>_<hhmmss>.<ext>`). La ruta, o "" si no se pudo.
static func copiar_a(carpeta: String, archivo: String, texto: String) -> String:
	if not carpeta.ends_with("/"):
		carpeta += "/"
	DirAccess.make_dir_recursive_absolute(carpeta)
	if carpeta.begins_with(DIR_COPIAS) and not FileAccess.file_exists(DIR_COPIAS + ".gdignore"):
		var gi: FileAccess = FileAccess.open(DIR_COPIAS + ".gdignore", FileAccess.WRITE)
		if gi != null:
			gi.close()
	var ruta: String = carpeta + archivo
	if FileAccess.file_exists(ruta):
		ruta = carpeta + "%s_%s.%s" % [archivo.get_basename(), Time.get_time_string_from_system().replace(":", ""), archivo.get_extension()]
	var f: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(texto)
	f.close()
	return ruta


## La escena que escribiría `exportar`: {texto, seguro, avisos: PackedStringArray, conservados: PackedStringArray (nombres de nodos de la vieja que se llevan)}.
## `vieja` = la escena que hay ("" = ninguna). No escribe nada.
static func escena_final(m: Dictionary, nodos: Array = [], vieja: String = "") -> Dictionary:
	return fusionar_escena(escena_con_nodos(texto_escena(m), nodos), vieja)


## Añade a una escena nodos con script: [{"nombre", "tipo", "script": ruta, "id": id del ext_resource, "padre": "." (de serie), "propiedades": {clave: valor}}].
## Los ext_resource van tras el último de la escena (con una línea en blanco delante) y los nodos al final, cada uno con su línea en blanco delante.
static func escena_con_nodos(texto: String, nodos: Array) -> String:
	if nodos.is_empty():
		return texto
	var ext: PackedStringArray = PackedStringArray()
	var bloques: PackedStringArray = PackedStringArray()
	for n in nodos:
		if String(n.get("script", "")) != "":
			ext.append("[ext_resource type=\"Script\" path=\"%s\" id=\"%s\"]" % [String(n["script"]), String(n["id"])])
		var b: PackedStringArray = PackedStringArray()
		b.append("[node name=\"%s\" type=\"%s\" parent=\"%s\"]" % [String(n["nombre"]), String(n.get("tipo", "Node")), String(n.get("padre", "."))])
		if String(n.get("script", "")) != "":
			b.append("script = ExtResource(\"%s\")" % String(n["id"]))
		var props: Dictionary = n.get("propiedades", {})
		for k in props:
			b.append("%s = %s" % [String(k), var_to_str(props[k])])
		bloques.append("\n".join(b))
	return _con_extras(texto, ext, bloques)


## Mete líneas de ext_resource (tras la última) y bloques de nodo (al final) en el texto de una escena.
static func _con_extras(texto: String, ext: PackedStringArray, bloques: PackedStringArray) -> String:
	var l: PackedStringArray = texto.replace("\r", "").trim_suffix("\n").split("\n")
	if not ext.is_empty():
		var ult: int = -1
		for i in range(l.size()):
			if l[i].begins_with("[ext_resource"):
				ult = i
		var pos: int = ult + 1 if ult >= 0 else 1
		var ins: PackedStringArray = PackedStringArray([""])
		ins.append_array(ext)
		if ult < 0:
			ins.append("")
		for j in range(ins.size()):
			l.insert(pos + j, ins[j])
	var t: String = "\n".join(l) + "\n"
	for b in bloques:
		t += "\n" + b.trim_suffix("\n") + "\n"
	return t


## Trocea una escena de texto en bloques {tipo, cabecera, lineas: PackedStringArray, atr: {atributo: valor}}. El primero puede ser el de cabecera (`gd_scene`).
static func _bloques_escena(texto: String) -> Array:
	var res: Array = []
	var actual: Dictionary = {}
	for linea in texto.replace("\r", "").split("\n"):
		var l: String = String(linea)
		var tipo: String = ""
		if l.begins_with("["):
			var fin: int = l.find(" ")
			var cand: String = l.substr(1, (fin if fin > 0 else l.length() - 1) - 1).trim_suffix("]")
			if _SECCIONES.has(cand):
				tipo = cand
		if tipo != "":
			actual = {"tipo": tipo, "cabecera": l, "lineas": PackedStringArray([l]), "atr": _atributos(l)}
			res.append(actual)
		elif not actual.is_empty() and l != "":
			var ls: PackedStringArray = actual["lineas"]
			ls.append(l)
			actual["lineas"] = ls
	return res


## Los atributos `clave="valor"` (o `clave=valor`) de la cabecera de un bloque.
static func _atributos(cabecera: String) -> Dictionary:
	var res: Dictionary = {}
	var re: RegEx = RegEx.create_from_string("(\\w+)=(\"[^\"]*\"|[^ \\]]+)")
	for mt in re.search_all(cabecera):
		res[mt.get_string(1)] = mt.get_string(2).trim_prefix("\"").trim_suffix("\"")
	return res


## La ruta de un nodo dentro de la escena («.» la raíz, «Puzles», «Puzles/Hijo»…).
static func _ruta_nodo(b: Dictionary) -> String:
	var atr: Dictionary = b["atr"]
	if not atr.has("parent"):
		return "."
	var padre: String = String(atr["parent"])
	return String(atr["name"]) if padre == "." else padre + "/" + String(atr["name"])


## La clave de una propiedad (`clave = valor`), o "" si la línea es la continuación de un valor de varias líneas.
static func _clave_prop(linea: String) -> String:
	var i: int = linea.find(" = ")
	if i <= 0 or linea.begins_with(" ") or linea.begins_with("\t") or linea.begins_with("\""):
		return ""
	return linea.substr(0, i)


## Sin líneas en blanco ni retornos de carro: para saber si dos escenas son la misma.
static func _normalizada(texto: String) -> String:
	return "\n".join(texto.replace("\r", "").split("\n", false))


## Lleva a `nueva` los nodos de `vieja` que el exportador no genera. Ver el comentario de la sección.
static func fusionar_escena(nueva: String, vieja: String) -> Dictionary:
	var res: Dictionary = {"texto": nueva, "seguro": true, "avisos": PackedStringArray(), "conservados": PackedStringArray()}
	if vieja == "" or _normalizada(vieja) == _normalizada(nueva):
		res["texto"] = vieja if vieja != "" else nueva
		return res
	var bn: Array = _bloques_escena(nueva)
	var bv: Array = _bloques_escena(vieja)
	var ext_nueva: Dictionary = {}          # ruta → id
	var ids_nueva: Dictionary = {}
	var nodos_nueva: Dictionary = {}        # ruta del nodo → bloque
	for b in bn:
		if b["tipo"] == "ext_resource":
			ext_nueva[String(b["atr"].get("path", ""))] = String(b["atr"].get("id", ""))
			ids_nueva[String(b["atr"].get("id", ""))] = true
		elif b["tipo"] == "node":
			nodos_nueva[_ruta_nodo(b)] = b
	var mapa_ids: Dictionary = {}           # id en la vieja → id en la nueva
	var ext_extra: Array = []
	var nodos_extra: Array = []
	var rutas: Dictionary = nodos_nueva.duplicate()
	for b in bv:
		match String(b["tipo"]):
			"ext_resource":
				var ruta: String = String(b["atr"].get("path", ""))
				var id: String = String(b["atr"].get("id", ""))
				if ext_nueva.has(ruta):
					mapa_ids[id] = ext_nueva[ruta]
				else:
					var id2: String = id
					while ids_nueva.has(id2):
						id2 += "_m"
					ids_nueva[id2] = true
					mapa_ids[id] = id2
					ext_extra.append(b)
			"node":
				var rn: String = _ruta_nodo(b)
				if nodos_nueva.has(rn):
					# Un nodo que también genera el exportador: se queda el de ahora. Si tenía propiedades que el de ahora no lleva, se dice.
					var claves: Dictionary = {}
					for l in nodos_nueva[rn]["lineas"]:
						claves[_clave_prop(String(l))] = true
					for l in b["lineas"]:
						var k: String = _clave_prop(String(l))
						if k != "" and not claves.has(k):
							res["avisos"].append("El nodo «%s» tenía «%s», que el exportador ya no pone: no se conserva." % [rn, String(l).substr(0, 80)])
				else:
					var padre: String = String(b["atr"].get("parent", ""))
					if padre == "":
						res["seguro"] = false
						res["avisos"].append("La raíz de la escena se llama distinto («%s»)." % String(b["atr"].get("name", "")))
					elif padre != "." and not rutas.has(padre):
						res["seguro"] = false
						res["avisos"].append("El nodo «%s» cuelga de «%s», que ya no existe." % [rn, padre])
					rutas[rn] = b
					nodos_extra.append(b)
			"gd_scene":
				pass
			_:
				res["seguro"] = false
				res["avisos"].append("La escena tiene un bloque [%s] hecho a mano que no se sabe conservar." % String(b["tipo"]))
	if nodos_extra.is_empty() and ext_extra.is_empty():
		return res
	# Las referencias de los nodos que se llevan: a ids que existan en la escena nueva.
	var re_ext: RegEx = RegEx.create_from_string("ExtResource\\(\"([^\"]+)\"\\)")
	var re_sub: RegEx = RegEx.create_from_string("SubResource\\(")
	var lineas_ext: PackedStringArray = PackedStringArray()
	for b in ext_extra:
		var id_v: String = String(b["atr"].get("id", ""))
		lineas_ext.append(String(b["cabecera"]).replace("id=\"%s\"" % id_v, "id=\"%s\"" % String(mapa_ids[id_v])))
	var bloques: PackedStringArray = PackedStringArray()
	for b in nodos_extra:
		var t: String = "\n".join(b["lineas"])
		if re_sub.search(t) != null:
			res["seguro"] = false
			res["avisos"].append("El nodo «%s» usa recursos internos (SubResource)." % _ruta_nodo(b))
		for mt in re_ext.search_all(t):
			var id_r: String = mt.get_string(1)
			if not mapa_ids.has(id_r):
				res["seguro"] = false
				res["avisos"].append("El nodo «%s» usa el recurso «%s», que no está en la escena." % [_ruta_nodo(b), id_r])
		var t2: String = t
		for id_v2 in mapa_ids:
			if String(id_v2) != String(mapa_ids[id_v2]):
				t2 = t2.replace("ExtResource(\"%s\")" % String(id_v2), "ExtResource(\"%s\")" % String(mapa_ids[id_v2]))
		bloques.append(t2)
		res["conservados"].append(_ruta_nodo(b))
	if not bool(res["seguro"]):
		res["texto"] = vieja
		return res
	var t_final: String = _con_extras(nueva, lineas_ext, bloques)
	res["texto"] = vieja if _normalizada(t_final) == _normalizada(vieja) else t_final
	return res


# =====================================================================================================================
#  3/12 · FASE 4: lotes de niveles y «Regenerar todos» (el código está en herramientas/generador_mapas/lotes.gd)
# =====================================================================================================================

## Exporta los niveles de herramientas/generador_mapas/lotes/<nombre>.json. Ver `exportar_lote` en lotes.gd.
static func exportar_lote(nombre: String, opciones: Dictionary = {}) -> Dictionary:
	return load("res://herramientas/generador_mapas/lotes.gd").exportar_lote(nombre, opciones)


## Regenera todos los niveles generados con el código de hoy e informa de qué cambia. Ver `regenerar_todos` en lotes.gd.
static func regenerar_todos(opciones: Dictionary = {}) -> Dictionary:
	return load("res://herramientas/generador_mapas/lotes.gd").regenerar_todos(opciones)


## Los parámetros guardados en un mapa generado (la línea `; generador {…}`); vacío si no los tiene.
static func parametros_de(texto: String) -> Dictionary:
	for linea in texto.split("\n"):
		var l: String = String(linea).strip_edges()
		if l.begins_with("; generador "):
			var j: Variant = JSON.parse_string(l.substr(12))
			if j is Dictionary:
				return j
	return {}


## Lo que saldría hoy de los parámetros guardados en `texto` (para saber si el archivo se ha retocado a mano).
static func _regenerado(texto: String) -> String:
	var m: Dictionary = generar_desde_texto(texto)
	return texto_mapa(m) if not m.is_empty() else ""


## 2/12: el mapa que sale de un .txt generado con TODO lo que guarda: parámetros, retoques, enlaces, puzles, movidos, añadidos, apariciones y, si lo
## tiene, el plano congelado (`; plano`). {} si el texto no tiene la línea `; generador`. Lo que regenere un mapa desde su .txt debería usar esto.
static func generar_desde_texto(texto: String) -> Dictionary:
	var par: Dictionary = parametros_de(texto)
	if par.is_empty():
		return {}
	var gen: RefCounted = load("res://herramientas/generador_mapas/generador_mazmorra.gd").new()
	return gen.generar(_tipar(par), retoques_de(texto), enlaces_de(texto), puzles_de(texto), movidos_de(texto), anadidos_de(texto), apariciones_de(texto), plano_de(texto))


## 2/12 · EL PLANO CONGELADO en el .txt (ver `foto_plano` en generador_mazmorra.gd). El diccionario va en JSON, comprimido (deflate) y en base64, troceado en
## líneas de comentario que el juego no lee (HorneadorNivel se salta toda línea `;` que no conoce):
##   ; plano v1 <bytes del JSON sin comprimir>
##   ; plano <trozo de base64>          (las que hagan falta, de PLANO_TROZO caracteres; en orden)
## Sin plano congelado no se escribe ninguna (los mapas de siempre no cambian).
const PLANO_TROZO: int = 2000

static func lineas_plano(plano: Dictionary) -> PackedStringArray:
	var l: PackedStringArray = PackedStringArray()
	if plano.is_empty():
		return l
	var bytes: PackedByteArray = JSON.stringify(plano, "", true, true).to_utf8_buffer()
	var b64: String = Marshalls.raw_to_base64(bytes.compress(FileAccess.COMPRESSION_DEFLATE))
	l.append("; plano v1 %d" % bytes.size())
	for i in range(0, b64.length(), PLANO_TROZO):
		l.append("; plano " + b64.substr(i, PLANO_TROZO))
	return l


## El plano congelado guardado en un mapa generado (las líneas `; plano`); {} si no tiene o no se puede leer.
static func plano_de(texto: String) -> Dictionary:
	var tam: int = -1
	var b64: String = ""
	for linea in texto.split("\n"):
		var l: String = String(linea).strip_edges()
		if not l.begins_with("; plano "):
			continue
		var t: PackedStringArray = l.substr(8).split(" ", false)
		if t.size() == 2 and t[0] == "v1" and t[1].is_valid_int():
			tam = t[1].to_int()
		elif t.size() == 1:
			b64 += t[0]
	if tam <= 0 or b64 == "":
		return {}
	var bytes: PackedByteArray = Marshalls.base64_to_raw(b64).decompress(tam, FileAccess.COMPRESSION_DEFLATE)
	if bytes.size() != tam:
		return {}
	var j: Variant = JSON.parse_string(bytes.get_string_from_utf8())
	return _enteros(j) if j is Dictionary else {}


## JSON devuelve todos los números como decimales: se vuelven enteros los que lo son, menos los marcados como decimales a propósito ({"f": n}, ver `foto_plano`).
## Así el plano leído es igual al que se guardó y al volver a escribirlo sale el mismo texto.
static func _enteros(v: Variant) -> Variant:
	if v is float:
		return int(v) if v == floorf(v) and absf(v) < 9.0e15 else v
	if v is Array:
		var a: Array = []
		for x in v:
			a.append(_enteros(x))
		return a
	if v is Dictionary:
		if (v as Dictionary).size() == 1 and (v as Dictionary).has("f"):
			return v
		var d: Dictionary = {}
		for k in v:
			d[k] = _enteros(v[k])
		return d
	return v


## Los cofres que aparecen al caer enemigos (la línea `; apariciones cofre<enemigo+enemigo …`; cada extremo es `a<n>`, un añadido a
## mano, o `x,y`, la casilla donde el generador puso el elemento).
static func apariciones_de(texto: String) -> Array:
	var res: Array = []
	for linea in texto.split("\n"):
		var l: String = String(linea).strip_edges()
		if not l.begins_with("; apariciones "):
			continue
		for t in l.substr(14).split(" ", false):
			var ab: PackedStringArray = t.split("<")
			if ab.size() == 2 and ab[0] != "" and ab[1] != "":
				res.append({"cofre": ab[0], "enemigos": Array(ab[1].split("+", false))})
	return res


## Los enemigos y cofres añadidos a mano (la línea `; anadidos que|tipo|premio|x,y …`), en el orden en que se pusieron.
static func anadidos_de(texto: String) -> Array:
	var res: Array = []
	for linea in texto.split("\n"):
		var l: String = String(linea).strip_edges()
		if not l.begins_with("; anadidos "):
			continue
		for t in l.substr(11).split(" ", false):
			var trozos: PackedStringArray = t.split("|")
			if trozos.size() != 4:
				continue
			var xy: PackedStringArray = trozos[3].split(",")
			if xy.size() == 2 and xy[0].is_valid_int() and xy[1].is_valid_int():
				var a: Dictionary = {"que": trozos[0], "tipo": trozos[1], "c": Vector2i(xy[0].to_int(), xy[1].to_int())}
				if trozos[0] == "cofre" and trozos[1] != "comun":
					a["premio"] = trozos[2]
				elif trozos[0] == "enemigo" and ["n", "e", "s", "o"].has(trozos[2]):
					a["mira"] = trozos[2]                       # 7/12: hacia dónde mira una trampa de pared (tercer campo, como el premio de un cofre)
				elif trozos[0] == "salida":
					# El tercer campo de una salida es `modo;ancho;marca;llegada`.
					var ajustes: PackedStringArray = trozos[2].split(";")
					if ajustes.size() >= 4:
						a["modo"] = ajustes[0]
						a["ancho"] = ajustes[1].to_int()
						a["marca"] = ajustes[2] != "no"
						a["llegada"] = ajustes[3]
						a["acceso"] = ajustes[4] if ajustes.size() >= 5 else ""
				res.append(a)
	return res


## Los elementos movidos a mano (la línea `; movidos x,y>x,y …`): casilla donde lo puso el generador → casilla donde quedó.
static func movidos_de(texto: String) -> Dictionary:
	var res: Dictionary = {}
	for linea in texto.split("\n"):
		var l: String = String(linea).strip_edges()
		if not l.begins_with("; movidos "):
			continue
		for t in l.substr(10).split(" ", false):
			var ab: PackedStringArray = t.split(">")
			if ab.size() != 2:
				continue
			var de: PackedStringArray = ab[0].split(",")
			var a: PackedStringArray = ab[1].split(",")
			if de.size() == 2 and a.size() == 2 and de[0].is_valid_int() and de[1].is_valid_int() and a[0].is_valid_int() and a[1].is_valid_int():
				res[Vector2i(de[0].to_int(), de[1].to_int())] = Vector2i(a[0].to_int(), a[1].to_int())
	return res


## Los puzles del catalogo puestos a mano (la linea `; puzles sala>puzle`): sala -> id del puzle.
static func puzles_de(texto: String) -> Dictionary:
	var res: Dictionary = {}
	for linea in texto.split("\n"):
		var l: String = String(linea).strip_edges()
		if not l.begins_with("; puzles "):
			continue
		for t in l.substr(9).split(" ", false):
			var ab: PackedStringArray = t.split(">")
			if ab.size() == 2 and ab[0].is_valid_int():
				res[ab[0].to_int()] = ab[1]
	return res


## Los enlaces cambiados a mano guardados en un mapa generado (la línea `; enlaces barrera>activador …`): id de barrera → id de activador ("" = suelta).
static func enlaces_de(texto: String) -> Dictionary:
	var res: Dictionary = {}
	for linea in texto.split("\n"):
		var l: String = String(linea).strip_edges()
		if not l.begins_with("; enlaces "):
			continue
		for t in l.substr(10).split(" ", false):
			var ab: PackedStringArray = t.split(">")
			if ab.size() == 2:
				res[ab[0]] = ab[1]
	return res


## Los retoques a mano guardados en un mapa generado (la línea `; retoques x,y<letra> …`): casilla → letra.
static func retoques_de(texto: String) -> Dictionary:
	var res: Dictionary = {}
	for linea in texto.split("\n"):
		var l: String = String(linea).strip_edges()
		if not l.begins_with("; retoques "):
			continue
		for t in l.substr(11).split(" ", false):
			var xy: PackedStringArray = t.substr(0, t.length() - 1).split(",")
			if xy.size() == 2 and xy[0].is_valid_int() and xy[1].is_valid_int():
				res[Vector2i(xy[0].to_int(), xy[1].to_int())] = t.substr(t.length() - 1)
	return res


## JSON devuelve todos los números como float: se devuelven a su tipo según los valores por defecto.
static func _tipar(par: Dictionary) -> Dictionary:
	var defecto: Dictionary = load("res://herramientas/generador_mapas/generador_mazmorra.gd").parametros_defecto()
	var res: Dictionary = {}
	for k in par:
		if defecto.has(k) and defecto[k] is int:
			res[k] = int(par[k])
		elif defecto.has(k) and defecto[k] is bool:
			res[k] = bool(par[k])
		elif CLAVES_FASE1.has(String(k)) or CLAVES_FASE3.has(String(k)) or CLAVES_FASE4.has(String(k)) or String(k) == "receta":
			res[k] = _enteros(par[k])                 # 2/12: `v`, `semillas`, `tiradas`, `salas_fijas` y `salas_vacias` son enteros (las semillas fijadas, de hasta 48 bits); 3/12: y el `tam` de la receta
		else:
			res[k] = par[k]
	return res


## 2/12 · Las claves de la fase 1 del generador (no están en los parámetros de serie; ver generador_mazmorra.gd, junto a `generar`).
const CLAVES_FASE1: Array[String] = ["v", "semillas", "tiradas", "salas_fijas", "salas_vacias"]
## 3/12 · Las de la fase 3 que llevan números: `dificultad` (3 o [2, 4]) y `espejos` ({"sala": bool}; sus bool no cambian). `solo_con_dificultad` es bool.
const CLAVES_FASE3: Array[String] = ["dificultad", "espejos", "inicio_en"]
## 3/12 · Las de la fase 4 (retoques menores; ver la sección «Fase 4» de generador_mazmorra.gd): `piezas_mano` lleva casillas ([x, y]) que vuelven a enteros;
## las demás son textos. Vacías no se escriben en `; generador` (así un mapa al que se le quitan todos sus retoques vuelve a su línea de antes).
## 11/12: y los retoques del vestido de cueva (`vestido_movido` lleva casillas [x, y]; ver VESTIDO_RETOQUES en generador_mazmorra.gd).
const CLAVES_FASE4: Array[String] = ["piezas_mano", "quitados", "premios", "nombres_salas", "vestido_quitado", "vestido_movido", "sin_vestir"]


## 3/12 · RECETAS DEL RECORRIDO (fase 2; formato en la sección «Fase 2» de generador_mazmorra.gd). La receta de un mapa viaja dentro de sus parámetros
## (`receta`, en la línea `; generador`); estos archivos son recetas REUTILIZABLES: herramientas/generador_mapas/recetas/<nombre>.json.
const DIR_RECETAS: String = "res://herramientas/generador_mapas/recetas/"


static func ruta_receta(nombre: String) -> String:
	return DIR_RECETAS + nombre + ".json"


## Los nombres (sin .json) de las recetas guardadas, en orden.
static func recetas() -> PackedStringArray:
	var res: PackedStringArray = PackedStringArray()
	for f in DirAccess.get_files_at(DIR_RECETAS):
		if String(f).ends_with(".json"):
			res.append(String(f).get_basename())
	res.sort()
	return res


## La receta guardada con ese nombre ({} si no existe o no es JSON de un diccionario). Los números vuelven como enteros (`tam`).
static func leer_receta(nombre: String) -> Dictionary:
	var ruta: String = ruta_receta(nombre)
	if not FileAccess.file_exists(ruta):
		return {}
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(ruta))
	return _enteros(j) if j is Dictionary else {}


## Guarda la receta. "" si bien; si no, por qué. No comprueba que la receta valga: eso es `analizar_receta` del generador.
static func escribir_receta(nombre: String, receta: Dictionary) -> String:
	var mal: String = nombre_valido(nombre)
	if mal != "":
		return mal
	if not DirAccess.dir_exists_absolute(DIR_RECETAS):
		DirAccess.make_dir_recursive_absolute(DIR_RECETAS)
	var f: FileAccess = FileAccess.open(ruta_receta(nombre), FileAccess.WRITE)
	if f == null:
		return "No se pudo escribir %s." % ruta_receta(nombre)
	f.store_string(JSON.stringify(receta, "\t", false) + "\n")
	f.close()
	return ""


## El texto sin la línea de la cabecera que lleva la fecha (dos exportaciones del mismo mapa en días distintos son el mismo mapa).
static func _sin_fecha(texto: String) -> String:
	var l: PackedStringArray = PackedStringArray()
	for linea in texto.split("\n"):
		if not String(linea).contains(MARCA):
			l.append(String(linea).replace("\r", ""))
	return "\n".join(l)
