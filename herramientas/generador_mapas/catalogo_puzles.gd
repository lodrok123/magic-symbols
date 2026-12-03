extends RefCounted
## CATÁLOGO DE PUZLES del generador de mapas (17/11/2026). Cada puzle es un `.txt` de `herramientas/generador_mapas/catalogo/`, escrito
## con el mismo idioma que los mapas del juego, pero con las casillas contadas desde la esquina de la plantilla (0,0 arriba a la izquierda):
##
##   ; catalogo <id>                 nombre corto (el del archivo)
##   ; titulo <texto>                lo que se lee en la herramienta
##   ; tipo premio | paso | salida | combate   premio: al resolverlo aparece algo dentro de la sala · paso: el puzle ES la barrera (se cruza al
##                                   resolverlo; su agua cuenta como cruzable) · salida: al resolverlo emite una señal que se puede
##                                   enlazar a una puerta o un puente del mapa (pincel «enlazar»)
##                                   · combate (30/11): SALA DE COMBATE, una plantilla más del catálogo (se pide en la pestaña «Puzles», en las tablas de los generadores de niveles y con el
##                                   parámetro `puzles_combate`; el reparto automático `puzles` NO las reparte). Se comporta como `premio` (su cofre aparece, o se abre, al limpiar la sala) y
##                                   el generador las cuenta aparte (`stats.tipos_sala`: puzle · combate · campamento · jefe). Sin `; tipo` vale «premio»: todo lo que no es combate es «puzle».
##                                   LO QUE PUEDE LLEVAR UNA SALA DE COMBATE (todo con las piezas que el juego ya tiene, nada nuevo en el formato):
##                                     · enemigos goblin por LETRA en el plano: `W` guerrero, `A` arquero (suelo con esa letra; el generador los cuenta como enemigos);
##                                     · enemigos por PIEZA: `; pieza <id> limo|chaman|gatopedro|mouro|golem|asesino x y [elemento=…]` (se cuentan igual y se dibujan con su icono; el `asesino` (1/12) es un Combate3D que el vigía cuenta, pero va casi invisible: lo revela el fuego o la luz);
##                                       · el JABALÍ: `; pieza <id> verraco x y mira=s barda=piedra|madera`. OJO: no es un Combate3D, así que un VIGÍA NO lo cuenta: su sala no lleva vigía y la flag de limpieza
##                                         la pone una regla `; puzle <r> cuando=<id>.derrotado hace=flag.poner($NIVEL.$ID.limpio)` (ver `jabali_barda_piedra`);
##                                     · un VIGÍA: `; pieza vg vigia x y de=x0,y0..x1,y1 flag=$NIVEL.$ID.limpio [puesto=si]` (cuenta a los enemigos que NACEN dentro de `de` y pone la flag cuando han
##                                       caído todos; `puesto=si`: sus arqueros no persiguen). La sala con vigía no deja sacar de ella a sus enemigos al moverlos a mano;
##                                     · un CERROJO (opcional): `; pieza cj cerrojo x y celdas=x,y sala=x0,y0..x1,y1 hasta=$NIVEL.$ID.limpio` + `; puzle abre cuando=vg.todos_derrotados hace=cj.abrir`
##                                       (se cierra al pisar `sala`, se abre al limpiar); la puerta tiene que ser un pasillo de dos casillas entre paredes (la prueba del generador no admite paredes «de punta»);
##                                     · el PREMIO: un cofre `aparece_si=flag.$NIVEL.$ID.limpio` (aparece al limpiar) o `abre_si=flag.$NIVEL.$ID.limpio` (a la vista, sellado hasta limpiar);
##                                     · `; resuelto vg.todos_derrotados` (para enlazar otro cofre con el pincel «enlazar»), `; necesita` (lo mínimo para ganar) y `; bioma` si el enemigo es de un bioma.
##                                   Para el comprobador (`comprobar_puzles_agua.gd`): los pasos `vida`, `derrota todos` y `no_abre` (ver ese archivo).
##   ; pide <elementos>              qué necesita la jugadora (solo informativo)
##   ; necesita <runas>              (24/11) lo que tiene que tener la jugadora para RESOLVERLO, en runas del libro: sellos (fuego, agua, tierra…)
##                                   y glifos (flecha, linea, barrera, raido…) unidos con «+»; varias maneras, separadas con «|».
##                                   Ej.: `fuego+flecha | agua+flecha`. Sin esta línea (o `necesita -`), no pide ninguna runa (se resuelve empujando).
##                                   El generador solo reparte solo las que se pueden resolver con las runas elegidas (kit o casillas).
##   ; validacion <estado>           (24/11) cómo va su PLAYTEST: pendiente (sin jugar) · ajustes (jugado, hay que cambiar algo) · aceptado (Pablo lo da
##                                   por bueno: vale para mapas oficiales) · rechazado. Sin la línea, pendiente. Con «Solo puzles aceptados» (pestaña
##                                   Mapa) el generador solo reparte los aceptados. Lo decide Pablo (hoja maestra, pestaña Puzzles, filas `cat_<id>`).
##   ; nota_playtest <texto>         (24/11) lo que dijo Pablo al jugarlo (qué ajustar). Puede haber varias líneas.
##   ; activa <pieza>.<señal>        solo `salida`: la señal que cuenta como «resuelto»
##   ; resuelto <pieza>.<señal>      (24/11) la señal que cuenta como «resuelto» para enlazar un COFRE al puzle (pincel «enlazar»: el
##                                   cofre aparece al resolverlo). Sin ella vale la de `activa`; sin ninguna, el puzle no se puede enlazar
##   ; barrera si                    solo `salida`: el generador puede elegirla él solo como activador de una barrera (puerta o puente).
##                                   Sin esto la plantilla solo se pone a mano o con «Puzles del catálogo».
##   ; cofre_salida x y              (24/11) solo `salida` con paredes propias: casilla de SUELO de la plantilla (coordenadas locales) donde va el
##                                   cofre común que lo premia en los niveles de playtest, a la vista al resolverlo. Sin ella, junto a la pieza que
##                                   da la señal o, si no cabe, fuera de las paredes (el suelo de dentro es del puzle)
##   ; estira x                      la plantilla es una franja: cada fila se repite hasta el ancho de la sala. Una letra por fila: se repite entera.
##                                   23/11: con varias letras («ccc»), las n-1 primeras son la CABEZA fija (pegada a la izquierda) y la ÚLTIMA se repite hasta
##                                   el ancho de la sala (se ignoran los espacios del final). Una sala más estrecha que la fila más larga no sirve.
##   ; ancho_min <n>                 solo con `estira x`: ancho mínimo de la sala (para que los comodines `$XC` y `$X1` no choquen con la cabeza)
##   ; prueba anchos 5 8 12          (26/11) solo para el COMPROBADOR AUTOMÁTICO (`herramientas/comprobar_puzles_agua.gd`, que documenta el formato entero): los anchos de sala a los que probar
##                                   la plantilla (solo con `estira x`; el generador los fuerza con el parámetro `ancho_puzle`).
##   ; prueba mapa ancho=70 alto=60 sala_min=4  parámetros del mapa generado donde se prueba (para plantillas grandes que no caben en el mapa por defecto).
##   ; prueba solucion A: golpe fuego cuerda | espera puente tendido | max 6
##                                   una prueba jugada con hechizos reales: golpes, esperas hasta una condición, tope de tiempo. También `prueba nada: …` con `nunca … | durante <s>`.
##                                   26/11: más pasos (todos documentados en `comprobar_puzles_agua.gd`): `cruza x:y a x:y sin_dano|con_dano` (anda de verdad y mide la vida), `empuja <pieza> n|e|s|o [veces]`
##                                   y `abre <cofre> [desde x:y]` (E de verdad). Toda plantilla nueva lleva una solución que RESUELVE y una prueba `nada` que no resuelve sin hacer nada.
##   ; cueva pieza …               una línea que solo se escribe si el estilo del mapa es «cueva» (el brasero con el modelo de la Cueva)
##   ; bioma ruinas [cueva …]      (27/11) los ESTILOS del mapa (`estilo` del generador: cueva | bosque | pantano | ruinas) donde el REPARTO AUTOMÁTICO puede poner la plantilla. Sin la línea, vale en todos
##                                   (las 41 de antes). Solo filtra el reparto automático (`puzles` > 0): a mano (pestaña «Puzles» o `; puzles` del mapa) se puede poner en cualquier estilo.
##   ; solo_mano si                (27/11) el reparto automático NUNCA la elige (las salas «muestrario» de piezas, que solo tienen sentido en los niveles de revisión de assets)
##   <filas del plano>               # pared · . suelo · ~ agua · c cauce del juego (suelo ocupado, SIN icono «?» por casilla; la vista lo pinta azul) ·
##                                   espacio = no tocar · cualquier otra letra = suelo con esa letra del juego (y un icono «?» en la vista)
##   ; pieza … / ; puzle …           como en un mapa. Los ids son locales (al colocar se les pone delante `cat<n>_`). Las casillas de la plantilla (x y de la pieza y las listas de
##                                   `celdas`, `de`, `sala`, `en`, `camino`, `canal`, `bloque`, `ruta` y `enlaces`) se trasladan a donde cae la plantilla.
##                                   26/11: una `trampa_dragon` o `trampa_flechas` (no `exenta=si`) va sobre una `#` de la plantilla (la cabeza metida en el muro); cualquier otra pieza, sobre suelo.
##                                   Cuidado con los ids: el generador cambia por `cat<n>_<id>` todo valor que sea EXACTAMENTE el id de otra pieza de la plantilla, así que un id no puede llamarse como el valor de una
##                                   clave (`agua`, `fuego`, `s`, `e`, `n`, `o`, `si`, `no`…).
##
## Comodines en las líneas: `$NIVEL` (el nivel en minúsculas), `$ID` (`cat<n>`, para flags: `$NIVEL.$ID.hecho`), `$X1` y `$Y1`
## (última columna y fila de la plantilla ya estirada), `$XC` (la columna central de la plantilla ya estirada, `(ancho-1)/2` entero; 23/11) y `$MODELO` (`modelo=cueva` si el estilo del mapa es «cueva»; si no, nada). Añadir un puzle = añadir un archivo; no hay que tocar código.
##
## 3/12 · FASE 2 DEL GENERADOR (docs/ANALISIS_GENERADOR_2026-12-02.md, «el recorrido lo dibuja Pablo»). Directivas nuevas, todas opcionales:
##   ; tipo lugar                    LUGAR ÚNICO del guion (la cárcel, el portón…): NO se reparte solo nunca (ni cuenta para el barajado del reparto automático), no se repite
##                                   en un nivel y se estampa antes que ningún otro puzle. Se pone con un nodo `lugar` de la receta o a mano en una sala (`; puzles`).
##   ; entrada s [o e n]             lados por los que se ENTRA a la plantilla (desde la sala anterior del recorrido). Sin la línea, «s» (la fila de abajo es la antesala).
##   ; bocas s e                     (solo lugar) lados por los que pueden SALIR puertas hacia las salas siguientes (sin la línea, los cuatro). La puerta se abre junto a
##                                   una casilla de suelo del borde del lugar; elige los lados para no saltarse una reja (una celda no puede tener puerta al pasillo de atrás).
##   ; desde_mapa <Nombre>           (solo lugar) el plano y las líneas salen de `mundo/datos_nivel/mapas/<Nombre>.txt` CADA VEZ QUE SE GENERA (el lugar se sigue editando y
##                                   probando en su propio nivel). Se recorta al rectángulo de todo lo que no es pared (`#`) ni vacío; la `S` de ese mapa es la casilla de
##                                   entrada del lugar (queda como suelo). Se trasladan sus líneas `; pieza`, `; puzle`, `; zona`, `; camara`, `; techo` (recortado al lugar),
##                                   `; boquete`, `; ss`, `; atrezo`, `; muestrario_ss`, `; giro`, `; nombre`, `; marcador` y `; decorado`; los ids de pieza y de regla se
##                                   prefijan como los de cualquier plantilla y las flags `<nivel de origen>.…` pasan a `<nivel>.<prefijo>.…`. `; azar_suelo` (va por filas
##                                   enteras del mapa) y los comentarios no se trasladan.
##   ; recorte x1 y1 x2 y2           (solo con desde_mapa) el rectángulo (casillas del mapa de origen, ambas esquinas incluidas) en vez del automático.
##   ; pide_escena clave=valor …     opciones GLOBALES de la escena que el exportador pone si el mapa lleva el lugar (p. ej. `ruinas_completas=true`), salvo que ya estén.

const CARPETA: String = "res://herramientas/generador_mapas/catalogo/"
const DIR_MAPAS: String = "res://mundo/datos_nivel/mapas/"
const TIPOS: Array[String] = ["premio", "paso", "salida", "combate", "lugar"]
## 3/12: las líneas `;` de un mapa que se trasladan con un lugar `desde_mapa` (ver `resolver_lugar`).
const LINEAS_LUGAR: Array[String] = ["pieza", "puzle", "zona", "camara", "techo", "boquete", "ss", "atrezo", "muestrario_ss", "giro", "nombre", "marcador", "decorado"]
## Las que se reconocen pero NO se pueden trasladar (se cuentan en `no_trasladadas`).
const LINEAS_LUGAR_NO: Array[String] = ["azar_suelo", "generador", "plano", "retoques", "enlaces", "puzles", "movidos", "anadidos", "apariciones"]
const VALIDACIONES: Array[String] = ["pendiente", "ajustes", "aceptado", "rechazado"]
## Cómo se ve cada estado en la herramienta.
const MARCA_VALIDACION: Dictionary = {"pendiente": "○", "ajustes": "✎", "aceptado": "✔", "rechazado": "✖"}


static func aceptado(e: Dictionary) -> bool:
	return String(e.get("validacion", "pendiente")) == "aceptado"


## 27/11: ¿puede el reparto AUTOMÁTICO poner la plantilla en un mapa de este estilo? Sin `; bioma` vale en todos; `; solo_mano si` no se reparte nunca solo.
static func vale_en_estilo(e: Dictionary, estilo: String) -> bool:
	if bool(e.get("solo_mano", false)):
		return false
	var b: Array = e.get("bioma", [])
	return b.is_empty() or b.has(estilo)

## 30/11: ¿es una SALA DE COMBATE (`; tipo combate`)? Todo lo demás (premio, paso, salida) es «puzle».
static func es_combate(e: Dictionary) -> bool:
	return String(e.get("tipo", "premio")) == "combate"


## 3/12: ¿es un LUGAR ÚNICO (`; tipo lugar`)? No se reparte solo nunca.
static func es_lugar(e: Dictionary) -> bool:
	return String(e.get("tipo", "premio")) == "lugar"


## 3/12: los lados por los que se entra a la plantilla (`; entrada`), en letras n|e|s|o. Sin la línea, ["s"].
static func entradas(e: Dictionary) -> Array:
	var l: Array = e.get("entrada", [])
	return ["s"] if l.is_empty() else l.duplicate()


## 3/12 · El lugar `e` listo para estamparse: con `; desde_mapa`, lee AHORA el mapa de origen (así lleva siempre su versión actual) y devuelve una copia de `e` con
##   filas / ancho / alto     el plano recortado (sin el anillo de pared de alrededor, que en el mapa generado son las paredes de su sala), la `S` ya como suelo;
##   lineas                   las líneas trasladables, EN COORDENADAS DEL MAPA DE ORIGEN (quien estampa suma `sitio - origen`);
##   origen                   la casilla del mapa de origen que cae en la esquina (0, 0) del plano recortado;
##   marco                    el rectángulo recortado más su anillo de pared, en coordenadas del mapa de origen (todo lo trasladado tiene que caer dentro);
##   entrada_c                la casilla de la `S` en coordenadas del plano recortado ((-1, -1) si no hay);
##   fuente                   el nombre del mapa de origen en minúsculas (para cambiar sus flags); no_trasladadas: las líneas que se dejan fuera; error: "" si todo bien.
## Sin `desde_mapa` (plano escrito en la plantilla): las mismas claves, con origen (0, 0) y la `S` del plano, si la hay, como entrada.
static func resolver_lugar(e: Dictionary) -> Dictionary:
	var r: Dictionary = e.duplicate(true)
	r["error"] = ""
	r["no_trasladadas"] = []
	r["fuente"] = ""
	var nombre: String = String(e.get("desde_mapa", ""))
	var filas: Array = []
	var lineas: Array = []
	if nombre == "":
		filas = (e["filas"] as Array).duplicate()
		lineas = (e["lineas"] as Array).duplicate()
		r["origen"] = Vector2i.ZERO
	else:
		var ruta: String = DIR_MAPAS + nombre + ".txt"
		if not FileAccess.file_exists(ruta):
			r["error"] = "el mapa de origen %s no existe." % ruta
			return r
		r["fuente"] = nombre.to_lower()
		var todas: Array = []
		var plano: Array = []
		for linea in FileAccess.get_file_as_string(ruta).split("\n"):
			var l: String = String(linea).replace("\r", "")
			if l.strip_edges() == "":
				continue
			if l.begins_with(";"):
				todas.append(l)
			else:
				plano.append(l)
		var caja: Rect2i = Rect2i()
		var rec: Array = e.get("recorte", [])
		if rec.size() == 4:
			caja = Rect2i(mini(int(rec[0]), int(rec[2])), mini(int(rec[1]), int(rec[3])), absi(int(rec[2]) - int(rec[0])) + 1, absi(int(rec[3]) - int(rec[1])) + 1)
		else:
			var hay: bool = false
			for y in range(plano.size()):
				for x in range(String(plano[y]).length()):
					var ch: String = String(plano[y])[x]
					if ch != "#" and ch != " ":
						caja = caja.expand(Vector2i(x, y)) if hay else Rect2i(x, y, 0, 0)
						hay = true
			if not hay:
				r["error"] = "el mapa de origen %s no tiene suelo." % ruta
				return r
			caja.size += Vector2i.ONE
		for y in range(caja.position.y, caja.end.y):
			var f: String = String(plano[y]) if y >= 0 and y < plano.size() else ""
			var fila: String = ""
			for x in range(caja.position.x, caja.end.x):
				fila += f[x] if x >= 0 and x < f.length() else "#"
			filas.append(fila)
		r["origen"] = caja.position
		var marco: Rect2i = caja.grow(1)
		for l in todas:
			var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
			if t.is_empty():
				continue
			if LINEAS_LUGAR.has(t[0]):
				lineas.append("; " + " ".join(t))
			elif LINEAS_LUGAR_NO.has(t[0]):
				(r["no_trasladadas"] as Array).append(String(l))
		r["marco_origen"] = marco
	# La S: entrada del lugar, y suelo (el mapa generado tiene su propia S).
	r["entrada_c"] = Vector2i(-1, -1)
	var ancho: int = 0
	for y in range(filas.size()):
		var f2: String = String(filas[y])
		var i_s: int = f2.find("S")
		if i_s >= 0:
			r["entrada_c"] = Vector2i(i_s, y)
			filas[y] = f2.replace("S", ".")
		ancho = maxi(ancho, String(filas[y]).length())
	for y in range(filas.size()):
		filas[y] = String(filas[y]) + " ".repeat(ancho - String(filas[y]).length())
	r["filas"] = filas
	r["lineas"] = lineas
	r["lineas_cueva"] = []
	r["ancho"] = ancho
	r["alto"] = filas.size()
	r["marco"] = r.get("marco_origen", Rect2i(-1, -1, ancho + 2, filas.size() + 2))
	if ancho == 0 or filas.is_empty():
		r["error"] = "el lugar no tiene plano."
	return r


## 30/11: cuántas salas de cada tipo hay en `puestos` (sala → id del catálogo, el `puzles` del mapa generado): {puzle, combate, campamento, jefe}. El campamento y las salas del
## jefe no son del catálogo: se les pasa su id (`campamento_id`) y los ids de jefe (`jefes`).
static func contar_tipos(puestos: Dictionary, campamento_id: String = "campamento", jefes: Array = []) -> Dictionary:
	var res: Dictionary = {"puzle": 0, "combate": 0, "campamento": 0, "jefe": 0}
	var cat: Dictionary = todos()
	for sid in puestos:
		var id: String = String(puestos[sid])
		if id == campamento_id:
			res["campamento"] = int(res["campamento"]) + 1
		elif jefes.has(id):
			res["jefe"] = int(res["jefe"]) + 1
		elif cat.has(id) and es_combate(cat[id]):
			res["combate"] = int(res["combate"]) + 1
		else:
			res["puzle"] = int(res["puzle"]) + 1
	return res


static var _cache: Dictionary = {}


static func todos() -> Dictionary:
	if _cache.is_empty():
		_cache = _leer()
	return _cache


static func recargar() -> void:
	_cache = _leer()


static func _leer() -> Dictionary:
	var res: Dictionary = {}
	var archivos: PackedStringArray = DirAccess.get_files_at(CARPETA)
	archivos.sort()
	for f in archivos:
		if not f.ends_with(".txt"):
			continue
		var e: Dictionary = leer_texto(FileAccess.get_file_as_string(CARPETA + f), f.get_basename())
		res[String(e["id"])] = e
	return res


static func leer_texto(texto: String, id_defecto: String = "") -> Dictionary:
	var e: Dictionary = {"id": id_defecto, "titulo": id_defecto, "tipo": "premio", "pide": "", "activa": "", "resuelto": "", "estira": "", "ancho_min": 0, "barrera": false, "filas": [], "lineas": [], "lineas_cueva": [], "ancho": 0, "alto": 0,
		"necesita": [], "validacion": "pendiente", "notas": [], "cofre_salida": Vector2i(-1, -1), "anchos": [], "pruebas": [], "mapa": {}, "bioma": [], "solo_mano": false,
		"entrada": [], "bocas": [], "desde_mapa": "", "recorte": [], "pide_escena": {}}       # 3/12: las de la fase 2 (ver arriba)
	for linea in texto.split("\n"):
		var l: String = String(linea).replace("\r", "")
		if l.strip_edges() == "":
			continue
		if l.begins_with(";"):
			var t: String = l.substr(1).strip_edges()
			var p: PackedStringArray = t.split(" ", false)
			if p.is_empty():
				continue
			var resto: String = t.substr(p[0].length()).strip_edges()
			match p[0]:
				"catalogo":
					e["id"] = resto
				"titulo":
					e["titulo"] = resto
				"tipo":
					e["tipo"] = resto if TIPOS.has(resto) else "premio"
				"pide":
					e["pide"] = resto
				"necesita":
					e["necesita"] = leer_necesita(resto)
				"validacion":
					e["validacion"] = resto if VALIDACIONES.has(resto) else "pendiente"
				"bioma":
					for b in resto.split(" ", false):
						(e["bioma"] as Array).append(String(b))
				"solo_mano":
					e["solo_mano"] = resto == "si"
				"nota_playtest":
					(e["notas"] as Array).append(resto)
				"activa":
					e["activa"] = resto
				"resuelto":
					e["resuelto"] = resto
				"cofre_salida":
					if p.size() >= 3:
						e["cofre_salida"] = Vector2i(p[1].to_int(), p[2].to_int())
				"estira":
					e["estira"] = resto
				"ancho_min":
					e["ancho_min"] = resto.to_int()
				"barrera":
					e["barrera"] = resto == "si"
				"prueba":
					# Líneas del comprobador (`herramientas/comprobar_puzles_agua.gd`): el generador no las usa.
					if resto.begins_with("anchos"):
						for n in resto.substr(6).strip_edges().split(" ", false):
							(e["anchos"] as Array).append(n.to_int())
					elif resto.begins_with("mapa "):
						for kv in resto.substr(5).split(" ", false):
							var par: PackedStringArray = kv.split("=", true, 1)
							if par.size() == 2:
								(e["mapa"] as Dictionary)[par[0]] = par[1].to_int() if par[1].is_valid_int() else (par[1].to_float() if par[1].is_valid_float() else par[1])
					else:
						(e["pruebas"] as Array).append(resto)
				"cueva":
					if resto.begins_with("pieza ") or resto.begins_with("puzle "):
						(e["lineas_cueva"] as Array).append("; " + resto)
				"entrada", "bocas":
					# 3/12: lados n|e|s|o (los que no lo son se ignoran)
					for lado in resto.split(" ", false):
						if ["n", "e", "s", "o"].has(String(lado)) and not (e[p[0]] as Array).has(String(lado)):
							(e[p[0]] as Array).append(String(lado))
				"desde_mapa":
					e["desde_mapa"] = resto
				"recorte":
					if p.size() >= 5:
						e["recorte"] = [p[1].to_int(), p[2].to_int(), p[3].to_int(), p[4].to_int()]
				"pide_escena":
					for kv in resto.split(" ", false):
						var par_e: PackedStringArray = String(kv).split("=", true, 1)
						if par_e.size() == 2:
							(e["pide_escena"] as Dictionary)[par_e[0]] = par_e[1]
				"pieza", "puzle":
					(e["lineas"] as Array).append("; " + t)
			continue
		(e["filas"] as Array).append(l)
	var ancho: int = 0
	for f in e["filas"]:
		ancho = maxi(ancho, String(f).length())
	for i in range((e["filas"] as Array).size()):
		e["filas"][i] = String(e["filas"][i]) + " ".repeat(ancho - String(e["filas"][i]).length())
	e["ancho"] = ancho
	e["alto"] = (e["filas"] as Array).size()
	if String(e["resuelto"]) == "" and String(e["activa"]).contains("."):
		e["resuelto"] = e["activa"]                  # un activador está resuelto cuando da su señal
	return e


## «fuego+flecha | agua+flecha» → [["fuego", "flecha"], ["agua", "flecha"]]. «-» o vacío → [] (no pide nada).
static func leer_necesita(texto: String) -> Array:
	var res: Array = []
	if texto.strip_edges() == "" or texto.strip_edges() == "-":
		return res
	for alt in texto.split("|", false):
		var una: Array = []
		for r in String(alt).split("+", false):
			var t: String = String(r).strip_edges()
			if t != "":
				una.append(t)
		if not una.is_empty():
			res.append(una)
	return res


## ¿Se puede resolver la plantilla `e` con estas runas (sellos y glifos que tiene la jugadora)? Basta una de sus maneras.
static func se_puede(e: Dictionary, runas: Array) -> bool:
	var nec: Array = e.get("necesita", [])
	if nec.is_empty():
		return true
	for una in nec:
		var vale: bool = true
		for r in una:
			if not runas.has(String(r)):
				vale = false
				break
		if vale:
			return true
	return false


## Lo que pide, dicho para leerlo: «fuego + flecha, o agua + flecha». "" si no pide ninguna runa.
static func necesita_dicho(e: Dictionary) -> String:
	var partes: PackedStringArray = PackedStringArray()
	for una in e.get("necesita", []):
		partes.append(" + ".join(PackedStringArray(una)))
	return ", o ".join(partes)
